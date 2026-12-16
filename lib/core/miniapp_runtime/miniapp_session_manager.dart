import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:path/path.dart' as p;
import 'package:webview_flutter/webview_flutter.dart';

import '../database/app_database.dart';
import '../miniapp_installer/miniapp_manifest.dart';
import 'miniapp_local_server.dart';

/// Represents a live or freshly minimized mini-app WebView session held in
/// memory for instant resume from Recents.
class MiniAppSession {
  MiniAppSession({
    required this.appId,
    required this.appName,
    required this.appType,
    this.iconPath,
    this.manifest,
    this.server,
    this.controller,
    this.webViewIdentifier,
    this.onDispose,
    required this.currentUrl,
    this.canGoBack = false,
    this.canGoForward = false,
    this.snapshotBytes,
    this.snapshotPath,
    DateTime? lastActiveAt,
  }) : lastActiveAt = lastActiveAt ?? DateTime.now().toUtc();

  final String appId;
  final String appName;
  final String appType;
  final String? iconPath;
  final MiniAppManifest? manifest;
  final MiniAppLocalOriginServer? server;
  final WebViewController? controller;
  final int? webViewIdentifier;
  final Future<void> Function()? onDispose;

  String currentUrl;
  bool canGoBack;
  bool canGoForward;
  Uint8List? snapshotBytes;
  String? snapshotPath;
  DateTime lastActiveAt;
  bool isDisposed = false;

  Future<void> dispose() async {
    if (isDisposed) return;
    isDisposed = true;
    try {
      await server?.stop();
    } catch (_) {}
    if (onDispose != null) {
      await onDispose!();
    }
  }
}

/// Manages live WebView mini-app sessions with an LRU cap (`maxActiveSessions = 6`),
/// snapshot capture/persistence in Drift `MiniAppRecents`, and OS memory pressure eviction.
class MiniAppSessionManager extends ChangeNotifier {
  MiniAppSessionManager({
    required AppDatabase database,
    required this.snapshotRootProvider,
    this.maxActiveSessions = 6,
  }) : _db = database;

  final AppDatabase _db;
  final Future<Directory> Function() snapshotRootProvider;
  final int maxActiveSessions;

  /// Insertion-ordered map: earliest key is LRU, latest key is MRU.
  final LinkedHashMap<String, MiniAppSession> _sessions = LinkedHashMap();

  String? activeForegroundAppId;

  /// Active live sessions ordered MRU-first.
  List<MiniAppSession> get activeSessions =>
      _sessions.values.toList(growable: false).reversed.toList(growable: false);

  int get liveSessionCount => _sessions.length;

  MiniAppSession? getLiveSession(String appId) => _sessions[appId];

  void setForegroundApp(String? appId) {
    activeForegroundAppId = appId;
  }

  /// Registers a newly started session or promotes an existing one to MRU.
  ///
  /// When [maxActiveSessions] is exceeded, evicts the least-recently-used
  /// background session while preserving its last URL and snapshot in Drift.
  Future<List<String>> registerOrTouchSession(MiniAppSession session) async {
    session.lastActiveAt = DateTime.now().toUtc();
    final existing = _sessions.remove(session.appId);
    if (existing != null && !identical(existing, session)) {
      await existing.dispose();
    }
    _sessions[session.appId] = session;

    final evictedIds = <String>[];
    while (_sessions.length > maxActiveSessions) {
      final candidateKey = _findEvictionCandidate(excludeId: session.appId);
      if (candidateKey == null) break;
      await _evictAndPersistRecent(candidateKey);
      evictedIds.add(candidateKey);
    }

    await _persistSessionMetadata(session);
    notifyListeners();
    return evictedIds;
  }

  /// Records snapshot and current URL when minimizing back to NEXORA without
  /// destroying the live WebView session.
  Future<void> minimizeSession(
    String appId, {
    String? currentUrl,
    Uint8List? snapshotBytes,
  }) async {
    final session = _sessions[appId];
    if (session != null) {
      if (currentUrl != null && currentUrl.isNotEmpty) {
        session.currentUrl = currentUrl;
      }
      if (snapshotBytes != null && snapshotBytes.isNotEmpty) {
        session.snapshotBytes = snapshotBytes;
        session.snapshotPath = await _writeSnapshotFile(appId, snapshotBytes);
      }
      session.lastActiveAt = DateTime.now().toUtc();
      // Promote to MRU on minimize
      _sessions.remove(appId);
      _sessions[appId] = session;
      await _persistSessionMetadata(session);
    }
    if (activeForegroundAppId == appId) {
      activeForegroundAppId = null;
    }
    notifyListeners();
  }

  /// Updates URL and navigation stack state for an active session.
  Future<void> updateSessionNavigation(
    String appId, {
    required String url,
    required bool canGoBack,
    required bool canGoForward,
    Uint8List? snapshotBytes,
  }) async {
    final session = _sessions[appId];
    if (session == null) return;
    session.currentUrl = url;
    session.canGoBack = canGoBack;
    session.canGoForward = canGoForward;
    session.lastActiveAt = DateTime.now().toUtc();
    if (snapshotBytes != null && snapshotBytes.isNotEmpty) {
      session.snapshotBytes = snapshotBytes;
      session.snapshotPath = await _writeSnapshotFile(appId, snapshotBytes);
    }
    await _persistSessionMetadata(session);
    notifyListeners();
  }

  /// Responds to Android `ComponentCallbacks2.onTrimMemory` / `didHaveMemoryPressure`.
  ///
  /// Evicts oldest background session(s) while keeping persisted recent URL &
  /// snapshot intact so the user can resume cleanly from Recents.
  Future<List<String>> handleTrimMemory(int level) async {
    final evictedIds = <String>[];
    if (_sessions.isEmpty) return evictedIds;

    // TRIM_MEMORY_BACKGROUND (40) / MODERATE (60) / COMPLETE (80) evict all
    // backgrounded sessions; lower pressure levels (e.g. 15) evict the oldest one.
    final evictAllBackground = level >= 60;
    do {
      final candidateKey = _findEvictionCandidate(
        excludeId: activeForegroundAppId,
      );
      if (candidateKey == null) break;
      await _evictAndPersistRecent(candidateKey);
      evictedIds.add(candidateKey);
    } while (evictAllBackground);

    if (evictedIds.isNotEmpty) {
      notifyListeners();
    }
    return evictedIds;
  }

  /// Disposes a crashed/stopped WebView controller without deleting the
  /// persisted Recents URL, snapshot, or WebView cookies/storage.
  Future<void> recoverCrashedSession(String appId) async {
    final session = _sessions.remove(appId);
    if (session != null) {
      await _persistSessionMetadata(session);
      await session.dispose();
    }
    notifyListeners();
  }

  /// Explicitly closes a mini-app session and removes it from Recents.
  Future<void> closeSession(String appId) async {
    final session = _sessions.remove(appId);
    if (session != null) {
      await session.dispose();
    }
    if (activeForegroundAppId == appId) {
      activeForegroundAppId = null;
    }
    await _deleteSnapshotFile(appId);
    await _db.deleteMiniAppRecent(appId);
    notifyListeners();
  }

  /// Closes every active mini-app session and clears all Recents entries.
  Future<void> closeAllSessions() async {
    final all = _sessions.values.toList(growable: false);
    _sessions.clear();
    activeForegroundAppId = null;
    for (final s in all) {
      await s.dispose();
      await _deleteSnapshotFile(s.appId);
    }
    await _db.clearMiniAppRecents();
    notifyListeners();
  }

  String? _findEvictionCandidate({String? excludeId}) {
    for (final key in _sessions.keys) {
      if (key != excludeId) {
        return key;
      }
    }
    return null;
  }

  Future<void> _evictAndPersistRecent(String appId) async {
    final session = _sessions.remove(appId);
    if (session == null) return;
    await _persistSessionMetadata(session);
    await session.dispose();
  }

  Future<void> _persistSessionMetadata(MiniAppSession session) {
    return _db.upsertMiniAppRecent(
      appId: session.appId,
      appName: session.appName,
      appType: session.appType,
      iconPath: session.iconPath,
      lastUrl: session.currentUrl,
      snapshotPath: session.snapshotPath,
    );
  }

  Future<String?> _writeSnapshotFile(String appId, Uint8List pngBytes) async {
    try {
      final root = await snapshotRootProvider();
      final dir = Directory(p.join(root.path, 'nexora_recents'));
      await dir.create(recursive: true);
      final safeName = appId.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final file = File(p.join(dir.path, '$safeName.png'));
      await file.writeAsBytes(pngBytes, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _deleteSnapshotFile(String appId) async {
    try {
      final root = await snapshotRootProvider();
      final safeName = appId.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final file = File(p.join(root.path, 'nexora_recents', '$safeName.png'));
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
