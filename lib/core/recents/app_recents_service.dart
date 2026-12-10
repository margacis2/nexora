import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../database/app_database.dart';
import '../modules/module_registry.dart';

/// Represents a built-in NEXORA app task tracked in the unified Recents stack.
class RecentAppTask {
  RecentAppTask({
    required this.id,
    required this.title,
    required this.route,
    required this.category,
    required this.iconKey,
    this.subtitle = '',
    this.isPinned = false,
    this.isLive = true,
    this.extraState = const {},
    DateTime? lastActiveAt,
  }) : lastActiveAt = lastActiveAt ?? DateTime.now().toUtc();

  final String id;
  final String title;
  final String route;
  final String category;
  final String iconKey;
  String subtitle;
  bool isPinned;
  bool isLive;
  Map<String, dynamic> extraState;
  DateTime lastActiveAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'route': route,
        'category': category,
        'iconKey': iconKey,
        'subtitle': subtitle,
        'isPinned': isPinned,
        'isLive': isLive,
        'extraState': extraState,
        'lastActiveAt': lastActiveAt.toUtc().toIso8601String(),
      };

  factory RecentAppTask.fromJson(Map<String, dynamic> json) {
    final extraRaw = json['extraState'];
    return RecentAppTask(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'NEXORA App',
      route: (json['route'] as String?) ?? '/home',
      category: (json['category'] as String?) ?? 'App',
      iconKey: (json['iconKey'] as String?) ?? 'apps',
      subtitle: (json['subtitle'] as String?) ?? '',
      isPinned: (json['isPinned'] as bool?) ?? false,
      isLive: (json['isLive'] as bool?) ?? true,
      extraState: extraRaw is Map<String, dynamic>
          ? Map<String, dynamic>.from(extraRaw)
          : const {},
      lastActiveAt: DateTime.tryParse((json['ts'] ?? json['lastActiveAt'])?.toString() ?? '')
              ?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }
}

/// Manages recent & background built-in app tasks across NEXORA alongside live
/// mini-app WebView sessions, with MRU ordering, state preservation, and pinning.
class AppRecentsService extends ChangeNotifier {
  AppRecentsService({
    required AppDatabase database,
    this.maxTasks = 20,
  }) : _db = database {
    load();
  }

  static const _settingKey = 'nexora_app_recents_v1';

  final AppDatabase _db;
  final int maxTasks;
  final List<RecentAppTask> _tasks = [];
  bool _loaded = false;

  /// Ordered MRU-first list of recent built-in app tasks.
  List<RecentAppTask> get tasks => List.unmodifiable(_tasks);

  int get taskCount => _tasks.length;

  /// Safely resolves [AppRecentsService] when a [ProviderScope] is present
  /// (returns null in isolated unit/widget tests wrapped only in [MaterialApp]).
  static AppRecentsService? maybeOf(BuildContext context) {
    try {
      return ProviderScope.containerOf(context, listen: false)
          .read(appRecentsServiceProvider);
    } catch (_) {
      return null;
    }
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = await _db.getSetting(_settingKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        _tasks
          ..clear()
          ..addAll(
            list
                .whereType<Map<String, dynamic>>()
                .map(RecentAppTask.fromJson)
                .where((t) => t.id.isNotEmpty),
          );
        _tasks.sort((a, b) => b.lastActiveAt.compareTo(a.lastActiveAt));
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Automatically resolves a [BuiltInModuleDefinition] from a GoRouter path
  /// and promotes it to the top of the Recents stack.
  Future<void> recordRouteOpened(String uriLocation) async {
    final uri = Uri.tryParse(uriLocation);
    if (uri == null) return;
    final path = uri.path;

    // Primary shell tabs, notifications, and direct mini-apps are excluded here
    // (mini-apps have dedicated live WebView tracking in MiniAppSessionManager).
    if (path == '/' ||
        path == '/home' ||
        path == '/explore' ||
        path == '/recents' ||
        path == '/search' ||
        path == '/settings' ||
        path == '/notifications' ||
        path.startsWith('/miniapp/')) {
      return;
    }

    final def = _matchModule(path);
    if (def == null) return;

    await _ensureLoadedBeforeMutate();
    final idx = _tasks.indexWhere((t) => t.id == def.id);
    if (idx >= 0) {
      final existing = _tasks.removeAt(idx);
      existing.lastActiveAt = DateTime.now().toUtc();
      existing.isLive = true;
      _tasks.insert(0, existing);
    } else {
      _tasks.insert(
        0,
        RecentAppTask(
          id: def.id,
          title: def.title,
          route: def.route,
          category: def.category,
          iconKey: def.iconKey,
          subtitle: def.subtitle,
          isLive: true,
        ),
      );
    }
    _trimOverflow();
    await _persist();
    notifyListeners();
  }

  Future<void> updateTaskContext(
    String moduleId, {
    String? subtitle,
    Map<String, dynamic>? extraState,
    bool? isLive,
  }) async {
    await _ensureLoadedBeforeMutate();
    var idx = _tasks.indexWhere((t) => t.id == moduleId);
    if (idx < 0) {
      final def = ModuleRegistry.builtInModules
          .where((m) => m.id == moduleId)
          .firstOrNull;
      if (def == null) return;
      _tasks.insert(
        0,
        RecentAppTask(
          id: def.id,
          title: def.title,
          route: def.route,
          category: def.category,
          iconKey: def.iconKey,
          subtitle: subtitle ?? def.subtitle,
          extraState: extraState ?? const {},
          isLive: isLive ?? true,
        ),
      );
    } else {
      final existing = _tasks.removeAt(idx);
      if (subtitle != null && subtitle.isNotEmpty) {
        existing.subtitle = subtitle;
      }
      if (extraState != null) {
        existing.extraState = extraState;
      }
      if (isLive != null) {
        existing.isLive = isLive;
      }
      existing.lastActiveAt = DateTime.now().toUtc();
      _tasks.insert(0, existing);
    }
    _trimOverflow();
    await _persist();
    notifyListeners();
  }

  Map<String, dynamic>? getSavedState(String moduleId) {
    final hit = _tasks.where((t) => t.id == moduleId).firstOrNull;
    if (hit == null || hit.extraState.isEmpty) return null;
    return Map<String, dynamic>.from(hit.extraState);
  }

  Future<void> togglePin(String taskId) async {
    await _ensureLoadedBeforeMutate();
    final hit = _tasks.where((t) => t.id == taskId).firstOrNull;
    if (hit == null) return;
    hit.isPinned = !hit.isPinned;
    await _persist();
    notifyListeners();
  }

  Future<void> resetTaskState(String taskId) async {
    await _ensureLoadedBeforeMutate();
    final hit = _tasks.where((t) => t.id == taskId).firstOrNull;
    if (hit == null) return;
    final def = ModuleRegistry.builtInModules
        .where((m) => m.id == taskId)
        .firstOrNull;
    hit.extraState = const {};
    hit.subtitle = def?.subtitle ?? '';
    await _persist();
    notifyListeners();
  }

  Future<void> removeTask(String taskId) async {
    await _ensureLoadedBeforeMutate();
    _tasks.removeWhere((t) => t.id == taskId);
    await _persist();
    notifyListeners();
  }

  /// Clears all unlocked built-in tasks (keeps pinned/locked cards safe).
  Future<int> clearUnlockedTasks() async {
    await _ensureLoadedBeforeMutate();
    final before = _tasks.length;
    _tasks.removeWhere((t) => !t.isPinned);
    final removed = before - _tasks.length;
    await _persist();
    notifyListeners();
    return removed;
  }

  Future<void> clearAllTasks() async {
    await _ensureLoadedBeforeMutate();
    _tasks.clear();
    await _persist();
    notifyListeners();
  }

  BuiltInModuleDefinition? _matchModule(String path) {
    for (final mod in ModuleRegistry.builtInModules) {
      if (path == mod.route || path.startsWith('${mod.route}/')) {
        return mod;
      }
    }
    return null;
  }

  Future<void> _ensureLoadedBeforeMutate() async {
    if (!_loaded) {
      await load();
    }
  }

  void _trimOverflow() {
    while (_tasks.length > maxTasks) {
      final unpinnedIdx = _tasks.lastIndexWhere((t) => !t.isPinned);
      if (unpinnedIdx >= 0) {
        _tasks.removeAt(unpinnedIdx);
      } else {
        _tasks.removeLast();
      }
    }
  }

  Future<void> _persist() async {
    try {
      final encoded = jsonEncode(_tasks.map((t) => t.toJson()).toList());
      await _db.setSetting(_settingKey, encoded);
    } catch (_) {}
  }
}
