import 'dart:convert';

import 'package:dio/dio.dart';

import '../database/app_database.dart';
import '../logging/nexora_logger.dart';
import '../miniapp_installer/miniapp_manifest.dart';
import '../miniapp_registry/miniapp_registry_service.dart';

class NexoraAppUpdateInfo {
  const NexoraAppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseUrl,
    this.apkDownloadUrl,
    this.releaseNotes = '',
  });

  final String currentVersion;
  final String latestVersion;
  final String releaseUrl;
  final String? apkDownloadUrl;
  final String releaseNotes;
}

class MiniAppUpdateCandidate {
  const MiniAppUpdateCandidate({
    required this.installed,
    required this.remote,
  });

  final InstalledMiniApp installed;
  final RegistryAppEntry remote;
}

class GitHubUpdateReport {
  const GitHubUpdateReport({
    this.appUpdate,
    this.miniAppUpdates = const [],
  });

  final NexoraAppUpdateInfo? appUpdate;
  final List<MiniAppUpdateCandidate> miniAppUpdates;

  bool get hasAnyUpdate => appUpdate != null || miniAppUpdates.isNotEmpty;
}

/// Checks GitHub for newer NEXORA releases and newer `.nexora` mini-app
/// versions, supporting per-version Skip persistence in [AppDatabase].
class GitHubUpdateService {
  GitHubUpdateService({
    required AppDatabase database,
    required MiniAppRegistryService registryService,
    Dio? dio,
    this.currentAppVersion = MiniAppManifest.currentHostVersion,
    this.releasesApiUrl =
        'https://api.github.com/repos/margacis2/nexora/releases/latest',
  })  : _db = database,
        _registry = registryService,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 6),
                receiveTimeout: const Duration(seconds: 10),
                headers: const {
                  'Accept': 'application/vnd.github+json',
                  'User-Agent': 'NEXORA-Updater/0.1.0',
                },
              ),
            );

  final AppDatabase _db;
  final MiniAppRegistryService _registry;
  final Dio _dio;
  final String currentAppVersion;
  final String releasesApiUrl;

  static const String _skippedAppKey = 'skipped_nexora_release_version';
  static const String _skippedMiniAppsKey = 'skipped_miniapp_updates_v1';

  /// Parses a GitHub release JSON map into [NexoraAppUpdateInfo] if strictly newer.
  NexoraAppUpdateInfo? parseReleaseIfNewer(Map<String, dynamic> json) {
    final rawTag = (json['tag_name'] as String?)?.trim() ?? '';
    final normalized = rawTag.startsWith('v') || rawTag.startsWith('V')
        ? rawTag.substring(1).trim()
        : rawTag;
    if (normalized.isEmpty) return null;
    try {
      final remoteVer = SemVer.parse(normalized);
      final localVer = SemVer.parse(currentAppVersion);
      if (remoteVer.compareTo(localVer) <= 0) return null;
    } catch (_) {
      return null;
    }

    final htmlUrl = (json['html_url'] as String?)?.trim() ??
        'https://github.com/margacis2/nexora/releases';
    String? apkUrl;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets.whereType<Map<String, dynamic>>()) {
        final name = (asset['name'] as String?)?.toLowerCase() ?? '';
        final url = (asset['browser_download_url'] as String?)?.trim();
        if (url != null &&
            url.startsWith('https://') &&
            name.endsWith('.apk')) {
          if (name.contains('arm64')) {
            apkUrl = url;
            break;
          }
          apkUrl ??= url;
        }
      }
    }

    return NexoraAppUpdateInfo(
      currentVersion: currentAppVersion,
      latestVersion: normalized,
      releaseUrl: htmlUrl,
      apkDownloadUrl: apkUrl,
      releaseNotes: (json['body'] as String?)?.trim() ?? '',
    );
  }

  Future<NexoraAppUpdateInfo?> checkNexoraAppUpdate({
    bool includeSkipped = false,
  }) async {
    try {
      final res = await _dio.get<dynamic>(releasesApiUrl);
      final map = res.data is Map<String, dynamic>
          ? res.data as Map<String, dynamic>
          : jsonDecode(res.data.toString()) as Map<String, dynamic>;
      final update = parseReleaseIfNewer(map);
      if (update == null) return null;
      if (!includeSkipped) {
        final skipped = await _db.getSetting(_skippedAppKey);
        if (skipped == update.latestVersion) return null;
      }
      return update;
    } catch (e) {
      NexoraLogger.info('GitHubUpdate', 'App release check skipped/failed: $e');
      return null;
    }
  }

  Future<List<MiniAppUpdateCandidate>> checkMiniAppUpdates({
    bool includeSkipped = false,
    bool syncRemote = true,
  }) async {
    final catalog = syncRemote
        ? (await _registry.syncCatalog()).entries
        : await _registry.loadCachedOrBundled();
    final installed = await _db.select(_db.installedMiniApps).get();
    final updatesMap = _registry.findAvailableUpdates(installed, catalog);
    if (updatesMap.isEmpty) return const [];

    final skippedMap = includeSkipped
        ? const <String, String>{}
        : await _loadSkippedMiniApps();
    final candidates = <MiniAppUpdateCandidate>[];
    for (final app in installed) {
      final remote = updatesMap[app.id];
      if (remote == null) continue;
      if (!includeSkipped && skippedMap[app.id] == remote.version) continue;
      candidates.add(MiniAppUpdateCandidate(installed: app, remote: remote));
    }
    return candidates;
  }

  Future<GitHubUpdateReport> checkAllUpdates({
    bool includeSkipped = false,
  }) async {
    final results = await Future.wait([
      checkNexoraAppUpdate(includeSkipped: includeSkipped),
      checkMiniAppUpdates(includeSkipped: includeSkipped),
    ]);
    return GitHubUpdateReport(
      appUpdate: results[0] as NexoraAppUpdateInfo?,
      miniAppUpdates: results[1] as List<MiniAppUpdateCandidate>,
    );
  }

  Future<void> skipNexoraVersion(String version) async {
    await _db.setSetting(_skippedAppKey, version);
  }

  Future<void> skipMiniAppVersion(String appId, String version) async {
    final map = await _loadSkippedMiniApps();
    map[appId] = version;
    await _db.setSetting(_skippedMiniAppsKey, jsonEncode(map));
  }

  Future<Map<String, String>> _loadSkippedMiniApps() async {
    final raw = await _db.getSetting(_skippedMiniAppsKey);
    if (raw == null || raw.isEmpty) return <String, String>{};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return <String, String>{};
    }
  }
}
