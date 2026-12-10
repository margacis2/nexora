import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/design/design_system.dart';
import '../../core/miniapp_runtime/miniapp_session_manager.dart';
import '../../core/modules/module_registry.dart';
import '../../core/recents/app_recents_service.dart';
import '../../shared/widgets/nexora_ui_components.dart';

enum _RecentsLayoutMode { stack, grid, list }

/// Unified mobile-style Recents app switcher tracking BOTH built-in NEXORA
/// modules (Calculator, Browser, PDF, Files, etc.) and live/persisted Mini-App
/// WebView sessions, with Stack / Grid / List layouts, Lock, Options, & Swipe-Close.
class MiniAppRecentsScreen extends ConsumerStatefulWidget {
  const MiniAppRecentsScreen({super.key});

  @override
  ConsumerState<MiniAppRecentsScreen> createState() =>
      _MiniAppRecentsScreenState();
}

class _MiniAppRecentsScreenState extends ConsumerState<MiniAppRecentsScreen> {
  PageController _pageController = PageController(viewportFraction: 0.78);
  double _lastFraction = 0.78;
  _RecentsLayoutMode _layoutMode = _RecentsLayoutMode.stack;
  final Set<String> _pinnedMiniAppIds = <String>{};

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  PageController _controllerForFraction(double fraction) {
    if ((fraction - _lastFraction).abs() > 0.05) {
      final initial = _pageController.hasClients
          ? (_pageController.page?.round() ?? 0)
          : 0;
      final old = _pageController;
      _lastFraction = fraction;
      _pageController = PageController(
        viewportFraction: fraction,
        initialPage: initial,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    return _pageController;
  }

  bool _isPinned(_UnifiedRecentItem item) {
    if (item.isMiniApp) return _pinnedMiniAppIds.contains(item.id);
    return item.isPinned;
  }

  Future<void> _togglePin(
    _UnifiedRecentItem item,
    AppRecentsService appRecents,
  ) async {
    if (item.isMiniApp) {
      setState(() {
        if (_pinnedMiniAppIds.contains(item.id)) {
          _pinnedMiniAppIds.remove(item.id);
        } else {
          _pinnedMiniAppIds.add(item.id);
        }
      });
    } else {
      await appRecents.togglePin(item.id);
    }
  }

  Future<void> _closeTask(
    _UnifiedRecentItem item,
    MiniAppSessionManager miniMgr,
    AppRecentsService appRecents,
  ) async {
    if (item.isMiniApp) {
      _pinnedMiniAppIds.remove(item.id);
      await miniMgr.closeSession(item.id);
    } else {
      await appRecents.removeTask(item.id);
    }
  }

  Future<void> _closeAll(
    AppDatabase db,
    MiniAppSessionManager miniMgr,
    AppRecentsService appRecents,
  ) async {
    final persisted = await db.getMiniAppRecents();
    final current = _mergeAllTasks(
      liveMiniApps: miniMgr.activeSessions,
      persistedMiniApps: persisted,
      builtInTasks: appRecents.tasks,
    );
    await appRecents.clearUnlockedTasks();
    final pinnedMiniIds = Set<String>.of(_pinnedMiniAppIds);
    if (pinnedMiniIds.isEmpty) {
      await miniMgr.closeAllSessions();
    } else {
      for (final item in current) {
        if (item.isMiniApp && !pinnedMiniIds.contains(item.id)) {
          await miniMgr.closeSession(item.id);
        }
      }
    }
    if (!mounted) return;
    final lockedRemaining =
        current.where((e) => _isPinned(e)).length;
    if (lockedRemaining > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cleared unlocked apps ($lockedRemaining locked task(s) kept).',
          ),
          action: SnackBarAction(
            label: 'Clear Locked',
            onPressed: () async {
              _pinnedMiniAppIds.clear();
              await appRecents.clearAllTasks();
              await miniMgr.closeAllSessions();
            },
          ),
        ),
      );
    }
  }

  Future<void> _openTask(_UnifiedRecentItem item) async {
    if (!mounted) return;
    context.push(item.route);
  }

  Future<void> _restartFresh(
    _UnifiedRecentItem item,
    MiniAppSessionManager miniMgr,
    AppRecentsService appRecents,
  ) async {
    if (item.isMiniApp) {
      await miniMgr.closeSession(item.id);
    } else {
      await appRecents.resetTaskState(item.id);
    }
    if (mounted) {
      context.push(item.route);
    }
  }

  Future<void> _showInfoDialog(_UnifiedRecentItem item) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(ModuleRegistry.iconForKey(item.iconKey)),
        title: Text(item.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID: ${item.id}'),
            const SizedBox(height: 4),
            Text('Type: ${item.isMiniApp ? "Mini-App (${item.appType})" : "Built-in Module (${item.category})"}'),
            const SizedBox(height: 4),
            Text('Route: ${item.route}'),
            if (item.subtitle.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Saved context:\n${item.subtitle}',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ],
        ),
        actions: [
          if (item.isMiniApp)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.push('/store');
              },
              child: const Text('Store & Perms'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCardOptionsSheet(
    _UnifiedRecentItem item,
    MiniAppSessionManager miniMgr,
    AppRecentsService appRecents,
  ) async {
    final pinned = _isPinned(item);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  child: Icon(ModuleRegistry.iconForKey(item.iconKey)),
                ),
                title: Text(item.title),
                subtitle: Text(
                  item.subtitle.isEmpty ? item.category : item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.play_arrow_rounded),
                title: const Text('Resume App'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openTask(item);
                },
              ),
              ListTile(
                leading: Icon(
                  pinned ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                ),
                title: Text(pinned ? 'Unlock in Recents' : 'Lock / Pin in Recents'),
                subtitle: const Text('Locked apps stay open during Close All'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _togglePin(item, appRecents);
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('App Info & Session State'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showInfoDialog(item);
                },
              ),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded),
                title: const Text('Restart Fresh'),
                subtitle: const Text('Reset saved state and relaunch cleanly'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _restartFresh(item, miniMgr, appRecents);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.close_rounded,
                  color: Theme.of(ctx).colorScheme.error,
                ),
                title: Text(
                  'Close Task',
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _closeTask(item, miniMgr, appRecents);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final sessionMgr = ref.watch(miniAppSessionManagerProvider);
    final appRecents = ref.watch(appRecentsServiceProvider);
    final installedApps =
        ref.watch(installedMiniAppsProvider).value ?? const <InstalledMiniApp>[];
    final iconPathByAppId = {for (final a in installedApps) a.id: a.iconPath};

    return NexoraScaffold(
      title: 'Recent Apps',
      subtitle: 'Live tasks & suspended mini-apps',
      showModuleIcon: false,
      actions: [
          PopupMenuButton<_RecentsLayoutMode>(
            tooltip: 'Switch Recents layout',
            icon: Icon(switch (_layoutMode) {
              _RecentsLayoutMode.stack => Icons.view_carousel_outlined,
              _RecentsLayoutMode.grid => Icons.grid_view_rounded,
              _RecentsLayoutMode.list => Icons.view_agenda_outlined,
            }),
            onSelected: (m) => setState(() => _layoutMode = m),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _RecentsLayoutMode.stack,
                child: Text('Stack View'),
              ),
              PopupMenuItem(
                value: _RecentsLayoutMode.grid,
                child: Text('Grid View'),
              ),
              PopupMenuItem(
                value: _RecentsLayoutMode.list,
                child: Text('Compact List'),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: () => _closeAll(db, sessionMgr, appRecents),
            icon: const Icon(Icons.clear_all_rounded, size: 18),
            label: const Text('Close all'),
          ),
        ],
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([sessionMgr, appRecents]),
          builder: (context, _) {
            return StreamBuilder<List<MiniAppRecent>>(
              stream: db.watchMiniAppRecents(),
              builder: (context, snapshot) {
                final persistedMini = snapshot.data ?? const [];
                final merged = _mergeAllTasks(
                  liveMiniApps: sessionMgr.activeSessions,
                  persistedMiniApps: persistedMini,
                  builtInTasks: appRecents.tasks,
                  iconPathByAppId: iconPathByAppId,
                );

                if (merged.isEmpty) {
                  return ResponsivePageContainer(
                    child: Center(
                      child: NexoraEmptyState(
                        icon: Icons.layers_clear_outlined,
                        title: 'No recent apps yet',
                        message:
                            'Open any built-in tool (Browser, Calculator, PDF, Files) or mini-app and switch between active tasks here.',
                        actionLabel: 'Browse Apps & Store',
                        onAction: () => context.push('/store'),
                      ),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final fraction = constraints.maxWidth > 720
                        ? 0.42
                        : constraints.maxWidth > 520
                            ? 0.58
                            : 0.78;
                    final pageCtrl = _controllerForFraction(fraction);
                    final pinnedCount =
                        merged.where((e) => _isPinned(e)).length;

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: NexoraShapes.spaceMd,
                            vertical: NexoraShapes.spaceXs,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    StatusBadge(
                                      label:
                                          '${merged.length} Apps${sessionMgr.liveSessionCount > 0 ? " • ${sessionMgr.liveSessionCount} Web" : ""}',
                                      icon: Icons.layers_rounded,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                    if (pinnedCount > 0)
                                      StatusBadge(
                                        label: '$pinnedCount Locked',
                                        icon: Icons.lock_rounded,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .tertiary,
                                      ),
                                  ],
                                ),
                              ),
                              SegmentedButton<_RecentsLayoutMode>(
                                showSelectedIcon: false,
                                style: const ButtonStyle(
                                  visualDensity: VisualDensity.compact,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                segments: const [
                                  ButtonSegment(
                                    value: _RecentsLayoutMode.stack,
                                    tooltip: 'Stack View',
                                    icon: Icon(
                                      Icons.view_carousel_outlined,
                                      size: 16,
                                    ),
                                  ),
                                  ButtonSegment(
                                    value: _RecentsLayoutMode.grid,
                                    tooltip: 'Grid View',
                                    icon: Icon(
                                      Icons.grid_view_rounded,
                                      size: 16,
                                    ),
                                  ),
                                  ButtonSegment(
                                    value: _RecentsLayoutMode.list,
                                    tooltip: 'List View',
                                    icon: Icon(
                                      Icons.view_list_rounded,
                                      size: 16,
                                    ),
                                  ),
                                ],
                                selected: {_layoutMode},
                                onSelectionChanged: (s) =>
                                    setState(() => _layoutMode = s.first),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: switch (_layoutMode) {
                            _RecentsLayoutMode.stack => PageView.builder(
                                controller: pageCtrl,
                                itemCount: merged.length,
                                itemBuilder: (context, index) {
                                  final item = merged[index];
                                  return ListenableBuilder(
                                    listenable: pageCtrl,
                                    builder: (context, child) {
                                      var scale = 1.0;
                                      if (pageCtrl.hasClients &&
                                          pageCtrl
                                              .position.hasContentDimensions) {
                                        final page = pageCtrl.page ??
                                            index.toDouble();
                                        final dist = (page - index).abs();
                                        scale = (1 - (dist * 0.08))
                                            .clamp(0.86, 1.0);
                                      }
                                      return Transform.scale(
                                        scale: scale,
                                        child: child,
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 12,
                                      ),
                                      child: Dismissible(
                                        key: ValueKey('recent_stack_${item.id}'),
                                        direction: DismissDirection.up,
                                        onDismissed: (_) => _closeTask(
                                          item,
                                          sessionMgr,
                                          appRecents,
                                        ),
                                        background: Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.close_rounded,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .error,
                                                size: 32,
                                              ),
                                              const Text('Closing app'),
                                            ],
                                          ),
                                        ),
                                        child: _RecentAppTaskCard(
                                          item: item,
                                          pinned: _isPinned(item),
                                          onTap: () => _openTask(item),
                                          onLongPress: () =>
                                              _showCardOptionsSheet(
                                            item,
                                            sessionMgr,
                                            appRecents,
                                          ),
                                          onOptions: () =>
                                              _showCardOptionsSheet(
                                            item,
                                            sessionMgr,
                                            appRecents,
                                          ),
                                          onClose: () => _closeTask(
                                            item,
                                            sessionMgr,
                                            appRecents,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            _RecentsLayoutMode.grid => GridView.builder(
                                padding: const EdgeInsets.all(12),
                                itemCount: merged.length,
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 260,
                                  childAspectRatio: 0.78,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                ),
                                itemBuilder: (context, idx) {
                                  final item = merged[idx];
                                  return _RecentAppTaskCard(
                                    item: item,
                                    pinned: _isPinned(item),
                                    compact: true,
                                    onTap: () => _openTask(item),
                                    onLongPress: () => _showCardOptionsSheet(
                                      item,
                                      sessionMgr,
                                      appRecents,
                                    ),
                                    onOptions: () => _showCardOptionsSheet(
                                      item,
                                      sessionMgr,
                                      appRecents,
                                    ),
                                    onClose: () => _closeTask(
                                      item,
                                      sessionMgr,
                                      appRecents,
                                    ),
                                  );
                                },
                              ),
                            _RecentsLayoutMode.list => ListView.separated(
                                padding: const EdgeInsets.all(12),
                                itemCount: merged.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, idx) {
                                  final item = merged[idx];
                                  final pinned = _isPinned(item);
                                  return Dismissible(
                                    key: ValueKey('recent_list_${item.id}'),
                                    onDismissed: (_) => _closeTask(
                                      item,
                                      sessionMgr,
                                      appRecents,
                                    ),
                                    child: NexoraCard(
                                      padding: EdgeInsets.zero,
                                      child: ListTile(
                                        leading: item.isMiniApp
                                            ? NexoraMiniAppAvatar(
                                                appId: item.id,
                                                name: item.title,
                                                iconPath: item.iconPath,
                                                size: 40,
                                              )
                                            : ModuleIcon(
                                                moduleId: item.iconKey,
                                                size: 40,
                                              ),
                                        title: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (pinned)
                                              const Padding(
                                                padding:
                                                    EdgeInsets.only(left: 4),
                                                child: Icon(
                                                  Icons.lock_rounded,
                                                  size: 14,
                                                ),
                                              ),
                                          ],
                                        ),
                                        subtitle: Text(
                                          item.subtitle.isEmpty
                                              ? item.category
                                              : item.subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              tooltip: 'Task options',
                                              icon: const Icon(
                                                Icons.more_vert_rounded,
                                              ),
                                              onPressed: () =>
                                                  _showCardOptionsSheet(
                                                item,
                                                sessionMgr,
                                                appRecents,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Close session',
                                              icon: const Icon(
                                                Icons.close_rounded,
                                              ),
                                              onPressed: () => _closeTask(
                                                item,
                                                sessionMgr,
                                                appRecents,
                                              ),
                                            ),
                                          ],
                                        ),
                                        onTap: () => _openTask(item),
                                        onLongPress: () =>
                                            _showCardOptionsSheet(
                                          item,
                                          sessionMgr,
                                          appRecents,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          },
                        ),
                        if (_layoutMode == _RecentsLayoutMode.stack)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'Swipe card up to close • Long-press or tap ⋮ for options',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  List<_UnifiedRecentItem> _mergeAllTasks({
    required List<MiniAppSession> liveMiniApps,
    required List<MiniAppRecent> persistedMiniApps,
    required List<RecentAppTask> builtInTasks,
    Map<String, String?> iconPathByAppId = const {},
  }) {
    final liveById = {for (final s in liveMiniApps) s.appId: s};
    final out = <_UnifiedRecentItem>[];
    final seenMini = <String>{};

    for (final s in liveMiniApps) {
      seenMini.add(s.appId);
      out.add(
        _UnifiedRecentItem(
          id: s.appId,
          title: s.appName,
          subtitle: s.currentUrl,
          route: '/miniapp/${Uri.encodeComponent(s.appId)}',
          category: 'Mini-App',
          iconKey: s.appType == 'webapp' ? 'browser' : 'miniapp',
          appType: s.appType,
          isMiniApp: true,
          isLiveInMemory: true,
          isPinned: _pinnedMiniAppIds.contains(s.appId),
          iconPath: iconPathByAppId[s.appId],
          snapshotBytes: s.snapshotBytes,
          snapshotPath: s.snapshotPath,
          lastActiveAt: s.lastActiveAt,
        ),
      );
    }

    for (final pRow in persistedMiniApps) {
      if (seenMini.contains(pRow.appId)) continue;
      final s = liveById[pRow.appId];
      out.add(
        _UnifiedRecentItem(
          id: pRow.appId,
          title: pRow.appName,
          subtitle: pRow.lastUrl ?? '',
          route: '/miniapp/${Uri.encodeComponent(pRow.appId)}',
          category: 'Mini-App',
          iconKey: pRow.appType == 'webapp' ? 'browser' : 'miniapp',
          appType: pRow.appType,
          isMiniApp: true,
          isLiveInMemory: s != null,
          isPinned: _pinnedMiniAppIds.contains(pRow.appId),
          iconPath: iconPathByAppId[pRow.appId],
          snapshotBytes: s?.snapshotBytes,
          snapshotPath: pRow.snapshotPath,
          lastActiveAt: pRow.updatedAt,
        ),
      );
    }

    for (final t in builtInTasks) {
      out.add(
        _UnifiedRecentItem(
          id: t.id,
          title: t.title,
          subtitle: t.subtitle,
          route: t.route,
          category: t.category,
          iconKey: t.iconKey,
          appType: 'module',
          isMiniApp: false,
          isLiveInMemory: t.isLive,
          isPinned: t.isPinned,
          lastActiveAt: t.lastActiveAt,
        ),
      );
    }

    out.sort((a, b) => b.lastActiveAt.compareTo(a.lastActiveAt));
    return out;
  }
}

class _UnifiedRecentItem {
  const _UnifiedRecentItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.route,
    required this.category,
    required this.iconKey,
    required this.appType,
    required this.isMiniApp,
    required this.isLiveInMemory,
    required this.isPinned,
    required this.lastActiveAt,
    this.iconPath,
    this.snapshotBytes,
    this.snapshotPath,
  });

  final String id;
  final String title;
  final String subtitle;
  final String route;
  final String category;
  final String iconKey;
  final String appType;
  final bool isMiniApp;
  final bool isLiveInMemory;
  final bool isPinned;
  final DateTime lastActiveAt;
  final String? iconPath;
  final List<int>? snapshotBytes;
  final String? snapshotPath;
}

class _RecentAppTaskCard extends StatelessWidget {
  const _RecentAppTaskCard({
    required this.item,
    required this.pinned,
    required this.onTap,
    required this.onLongPress,
    required this.onOptions,
    required this.onClose,
    this.compact = false,
  });

  final _UnifiedRecentItem item;
  final bool pinned;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onOptions;
  final VoidCallback onClose;

  String _relativeTime(DateTime ts) {
    final diff = DateTime.now().toUtc().difference(ts.toUtc());
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusLabel = item.isMiniApp
        ? (item.isLiveInMemory ? 'Live in memory' : 'Saved state • reloads URL')
        : '${item.category} • ${_relativeTime(item.lastActiveAt)}';

    Widget preview = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primaryContainer.withValues(alpha: 0.42),
            colors.surfaceContainerLow,
          ],
        ),
      ),
      padding: EdgeInsets.all(compact ? 10 : 14),
      child: LayoutBuilder(
        builder: (context, box) {
          final showChip = !compact && box.maxHeight >= 150;
          final avatarRadius = (compact || box.maxHeight < 130) ? 20.0 : 30.0;
          return Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (item.isMiniApp)
                    NexoraMiniAppAvatar(
                      appId: item.id,
                      name: item.title,
                      iconPath: item.iconPath,
                      size: avatarRadius * 2,
                    )
                  else
                    ModuleIcon(
                      moduleId: item.iconKey,
                      size: avatarRadius * 2,
                    ),
                  const SizedBox(height: 8),
                  Text(
                    item.subtitle.isEmpty
                        ? 'Tap to resume ${item.title}'
                        : item.subtitle,
                    maxLines: compact || !showChip ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (showChip) ...[
                    const SizedBox(height: 8),
                    Chip(
                      avatar: const Icon(Icons.open_in_new_rounded, size: 14),
                      label: Text(
                        item.isMiniApp ? 'Resume Mini-App' : 'Switch to App',
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );

    if (item.snapshotBytes != null && item.snapshotBytes!.isNotEmpty) {
      preview = Image.memory(
        Uint8List.fromList(item.snapshotBytes!),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    } else if (item.snapshotPath != null &&
        File(item.snapshotPath!).existsSync()) {
      preview = Image.file(
        File(item.snapshotPath!),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 12,
                vertical: compact ? 6 : 8,
              ),
              color: colors.surfaceContainerHigh,
              child: Row(
                children: [
                  if (item.isMiniApp)
                    NexoraMiniAppAvatar(
                      appId: item.id,
                      name: item.title,
                      iconPath: item.iconPath,
                      size: 28,
                    )
                  else
                    ModuleIcon(
                      moduleId: item.iconKey,
                      size: 28,
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            if (pinned)
                              Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Icon(
                                  Icons.lock_rounded,
                                  size: 13,
                                  color: colors.primary,
                                ),
                              ),
                          ],
                        ),
                        Text(
                          statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: item.isLiveInMemory && item.isMiniApp
                                ? NexoraColors.success(theme.brightness)
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    tooltip: 'Task options',
                    onPressed: onOptions,
                    icon: const Icon(Icons.more_vert_rounded, size: 17),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    tooltip: 'Close session',
                    onPressed: onClose,
                    icon: const Icon(Icons.close_rounded, size: 17),
                  ),
                ],
              ),
            ),
            Expanded(child: preview),
          ],
        ),
      ),
    );
  }
}
