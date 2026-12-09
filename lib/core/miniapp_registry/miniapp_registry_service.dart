import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart';

import '../database/app_database.dart';
import '../logging/nexora_logger.dart';
import '../miniapp_installer/miniapp_manifest.dart';

/// Machine-readable entry from `registry/apps.json` and `RegistryCacheEntries`.
class RegistryAppEntry {
  const RegistryAppEntry({
    required this.id,
    required this.name,
    required this.developer,
    required this.description,
    required this.category,
    required this.type,
    required this.version,
    required this.packageUrl,
    required this.sha256,
    required this.packageSizeBytes,
    required this.permissions,
    required this.networkRequired,
    required this.offlineCapable,
    required this.license,
    required this.addedAt,
    this.sourceRepo,
    this.bundledAsset,
    this.externalPackage,
    this.cssVersion,
    this.cssUrl,
    this.screenshots = const [],
    this.isFeatured = false,
  });

  final String id;
  final String name;
  final String developer;
  final String description;
  final String category;
  final String type;
  final String version;
  final String packageUrl;
  final String sha256;
  final int packageSizeBytes;
  final List<String> permissions;
  final bool networkRequired;
  final bool offlineCapable;
  final String license;
  final DateTime addedAt;
  final String? sourceRepo;
  final String? bundledAsset;
  final String? externalPackage;
  final String? cssVersion;
  final String? cssUrl;
  final List<String> screenshots;
  final bool isFeatured;

  factory RegistryAppEntry.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    final name = (json['name'] as String?)?.trim() ?? '';
    final version = (json['version'] as String?)?.trim() ?? '';
    SemVer.parse(version);
    final sha = (json['sha256'] as String?)?.trim() ?? '';
    if (id.isEmpty || name.isEmpty || sha.length != 64) {
      throw FormatException('Invalid registry entry metadata for "$id"');
    }
    return RegistryAppEntry(
      id: id,
      name: name,
      developer: (json['developer'] as String?)?.trim() ?? 'Community',
      description: (json['description'] as String?)?.trim() ?? '',
      category: (json['category'] as String?)?.trim() ?? 'utilities',
      type: (json['type'] as String?)?.trim() ?? 'web',
      version: version,
      packageUrl: (json['packageUrl'] as String?)?.trim() ?? '',
      sha256: sha,
      packageSizeBytes: (json['packageSizeBytes'] as int?) ?? 0,
      permissions: ((json['permissions'] as List<dynamic>?) ?? const [])
          .whereType<String>()
          .toList(growable: false),
      networkRequired: (json['network'] as bool?) ?? false,
      offlineCapable: (json['offline'] as bool?) ?? true,
      license: (json['license'] as String?)?.trim() ?? 'Unknown',
      addedAt: DateTime.tryParse((json['addedAt'] as String?) ?? '') ??
          DateTime.utc(2026, 12, 9),
      sourceRepo: (json['sourceRepo'] as String?)?.trim(),
      bundledAsset: (json['bundledAsset'] as String?)?.trim(),
      externalPackage: (json['externalPackage'] as String?)?.trim(),
      cssVersion: (json['cssVersion'] as String?)?.trim(),
      cssUrl: (json['cssUrl'] as String?)?.trim(),
      screenshots: ((json['screenshots'] as List<dynamic>?) ?? const [])
          .whereType<String>()
          .toList(growable: false),
      isFeatured: (json['featured'] as bool?) ?? false,
    );
  }
}

/// Result of syncing the mini-app catalog from remote or offline cache.
class RegistrySyncResult {
  const RegistrySyncResult({
    required this.entries,
    required this.fromCache,
    this.statusNotice,
  });

  final List<RegistryAppEntry> entries;
  final bool fromCache;
  final String? statusNotice;
}

/// Fetches, validates, caches, and downloads mini-apps from raw GitHub
/// registry files with offline fallback to cached entries and bundled seeds.
class MiniAppRegistryService {
  MiniAppRegistryService({
    required AppDatabase database,
    Dio? dio,
  })  : _db = database,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 20),
                headers: const {'User-Agent': 'NEXORA-Android/0.1.0'},
              ),
            );

  final AppDatabase _db;
  final Dio _dio;

  static const String defaultRegistryUrl =
      'https://raw.githubusercontent.com/margacis2/nexora-miniapps/main/registry/apps.json';
  static const String defaultFallbackUrl =
      'https://cdn.jsdelivr.net/gh/margacis2/nexora-miniapps@main/registry/apps.json';

  Future<String> getRegistryUrl() async {
    return (await _db.getSetting('miniapp_registry_url')) ?? defaultRegistryUrl;
  }

  Future<void> setRegistryUrl(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      throw const FormatException('Registry URL must use HTTPS');
    }
    await _db.setSetting('miniapp_registry_url', url.trim());
  }

  /// Ensures local SQLite cache is populated with bundled official seed entries
  /// when empty so the Store renders cleanly offline on first boot.
  Future<List<RegistryAppEntry>> loadCachedOrBundled() async {
    final rows = await _db.select(_db.registryCacheEntries).get();
    if (rows.isEmpty) {
      await _seedFromBundledAsset();
      return _readEntriesFromDb();
    }
    return _readEntriesFromDb();
  }

  /// Synchronizes catalog from primary raw URL -> fallback URL -> offline cache.
  Future<RegistrySyncResult> syncCatalog() async {
    final primaryUrl = await getRegistryUrl();
    final urls = <String>[
      primaryUrl,
      if (primaryUrl == defaultRegistryUrl) defaultFallbackUrl,
    ];

    String? lastError;
    for (final url in urls) {
      try {
        final response = await _fetchWithRetry(url);
        final rawText = response.data is String
            ? response.data as String
            : jsonEncode(response.data);
        final entries = parseAndValidateRegistry(rawText);
        await _persistEntries(entries);
        return RegistrySyncResult(
          entries: entries,
          fromCache: false,
          statusNotice: 'Synced ${entries.length} entries from remote registry',
        );
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status == 429 || status == 403) {
          lastError = 'Remote registry rate-limited (HTTP $status); using cache.';
        } else {
          lastError = 'Remote registry unreachable; showing offline cache.';
        }
        NexoraLogger.warn('MiniAppRegistry', 'Sync failed for $url', e);
      } catch (e) {
        lastError = 'Registry validation failed; showing offline cache.';
        NexoraLogger.warn('MiniAppRegistry', 'Invalid registry at $url', e);
      }
    }

    final cached = await loadCachedOrBundled();
    return RegistrySyncResult(
      entries: cached,
      fromCache: true,
      statusNotice: lastError ?? 'Offline catalog cache active',
    );
  }

  /// Parses and validates a raw JSON registry payload.
  List<RegistryAppEntry> parseAndValidateRegistry(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Registry JSON must be an object');
    }
    final rawApps = decoded['apps'];
    if (rawApps is! List) {
      throw const FormatException('Registry JSON must contain an "apps" list');
    }
    final entries = <RegistryAppEntry>[];
    final seenIds = <String>{};
    for (final item in rawApps.whereType<Map<String, dynamic>>()) {
      final entry = RegistryAppEntry.fromJson(item);
      if (seenIds.add(entry.id)) {
        entries.add(entry);
      }
    }
    return entries;
  }

  /// Downloads verified `.nexora` package bytes from [entry.packageUrl] (with
  /// bundled asset fallback when offline for local showcase packages).
  Future<Uint8List> fetchPackageBytes(
    RegistryAppEntry entry, {
    void Function(int received, int total)? onProgress,
  }) async {
    final uri = Uri.tryParse(entry.packageUrl);
    if (uri != null && uri.scheme.toLowerCase() == 'https') {
      try {
        final response = await _dio.get<List<int>>(
          entry.packageUrl,
          options: Options(responseType: ResponseType.bytes),
          onReceiveProgress: onProgress,
        );
        final data = response.data;
        if (data != null && data.isNotEmpty) {
          return Uint8List.fromList(data);
        }
      } catch (e) {
        NexoraLogger.warn(
          'MiniAppRegistry',
          'Remote package download failed for ${entry.id}, checking bundled seed',
          e,
        );
      }
    }

    if (entry.bundledAsset != null && entry.bundledAsset!.isNotEmpty) {
      final byteData = await rootBundle.load(entry.bundledAsset!);
      return byteData.buffer.asUint8List();
    }

    throw const HttpException(
      'Package could not be downloaded and no offline bundle is available.',
    );
  }

  /// Fetches and caches an independent CSS-only fix from [cssUrl] when the
  /// registry advertises a newer `cssVersion` than what is locally active.
  Future<String?> syncCssOverrideIfNeeded({
    required String appId,
    String? currentCssVersion,
  }) async {
    final row = await (_db.select(_db.registryCacheEntries)
          ..where((t) => t.id.equals(appId)))
        .getSingleOrNull();
    if (row == null ||
        row.cssUrl == null ||
        row.cssUrl!.isEmpty ||
        row.cssVersion == null ||
        row.cssVersion!.isEmpty) {
      return null;
    }

    final existingOverride = await _db.getMiniAppCssOverride(appId);
    final activeVer = existingOverride?.cssVersion ?? currentCssVersion;
    if (activeVer == row.cssVersion && existingOverride != null) {
      return existingOverride.cssContent;
    }

    final uri = Uri.tryParse(row.cssUrl!);
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      return existingOverride?.cssContent;
    }

    try {
      final res = await _dio.get<String>(row.cssUrl!);
      final css = res.data;
      if (css != null &&
          css.isNotEmpty &&
          css.length <= MiniAppManifest.maxInjectAssetBytes) {
        await _db.setMiniAppCssOverride(
          appId: appId,
          cssVersion: row.cssVersion!,
          cssContent: css,
        );
        return css;
      }
    } catch (e) {
      NexoraLogger.warn(
        'MiniAppRegistry',
        'CSS override fetch failed for $appId',
        e,
      );
    }
    return existingOverride?.cssContent;
  }

  Future<Response<dynamic>> _fetchWithRetry(String url) async {
    DioException? lastErr;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await _dio.get<dynamic>(url);
      } on DioException catch (e) {
        lastErr = e;
        if (e.response?.statusCode == 404 || e.response?.statusCode == 429) {
          rethrow;
        }
        await Future<void>.delayed(Duration(milliseconds: 300 * (attempt + 1)));
      }
    }
    throw lastErr!;
  }

  Future<void> _seedFromBundledAsset() async {
    try {
      final raw = await rootBundle.loadString('assets/registry/apps.json');
      final entries = parseAndValidateRegistry(raw);
      await _persistEntries(entries);
    } catch (e) {
      NexoraLogger.warn('MiniAppRegistry', 'No bundled registry seed found', e);
    }
  }

  Future<void> _persistEntries(List<RegistryAppEntry> entries) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await _db.delete(_db.registryCacheEntries).go();
      for (final e in entries) {
        await _db.into(_db.registryCacheEntries).insert(
          RegistryCacheEntriesCompanion.insert(
            id: e.id,
            name: e.name,
            developer: e.developer,
            description: e.description,
            category: e.category,
            appType: Value(e.type),
            version: e.version,
            cssVersion: Value(e.cssVersion),
            cssUrl: Value(e.cssUrl),
            packageUrl: e.packageUrl,
            sha256: e.sha256,
            packageSizeBytes: Value(e.packageSizeBytes),
            permissionsJson: Value(jsonEncode(e.permissions)),
            networkRequired: Value(e.networkRequired),
            offlineCapable: Value(e.offlineCapable),
            license: e.license,
            sourceRepo: Value(e.sourceRepo),
            screenshotsJson: Value(jsonEncode(e.screenshots)),
            isFeatured: Value(e.isFeatured),
            addedAt: e.addedAt,
            cachedAt: now,
          ),
        );
      }
    });
  }

  Future<List<RegistryAppEntry>> _readEntriesFromDb() async {
    final rows = await _db.select(_db.registryCacheEntries).get();
    Map<String, String> bundledMap = const {};
    try {
      final raw = await rootBundle.loadString('assets/registry/apps.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = (decoded['apps'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>();
      bundledMap = {
        for (final item in list)
          if (item['id'] is String && item['bundledAsset'] is String)
            item['id'] as String: item['bundledAsset'] as String,
      };
    } catch (_) {}

    return rows
        .map(
          (r) => RegistryAppEntry(
            id: r.id,
            name: r.name,
            developer: r.developer,
            description: r.description,
            category: r.category,
            type: r.appType,
            version: r.version,
            cssVersion: r.cssVersion,
            cssUrl: r.cssUrl,
            packageUrl: r.packageUrl,
            sha256: r.sha256,
            packageSizeBytes: r.packageSizeBytes,
            permissions: (jsonDecode(r.permissionsJson) as List<dynamic>)
                .whereType<String>()
                .toList(),
            networkRequired: r.networkRequired,
            offlineCapable: r.offlineCapable,
            license: r.license,
            addedAt: r.addedAt,
            sourceRepo: r.sourceRepo,
            bundledAsset: bundledMap[r.id],
            screenshots: (jsonDecode(r.screenshotsJson) as List<dynamic>)
                .whereType<String>()
                .toList(),
            isFeatured: r.isFeatured,
          ),
        )
        .toList(growable: false);
  }
}
