import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../core/miniapp_runtime/miniapp_session_manager.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// iPhone-style horizontal app switcher displaying live & persisted mini-app
/// sessions with snapshot previews, swipe-up-to-close, tap-to-resume, and Close all.
class MiniAppRecentsScreen extends ConsumerStatefulWidget {
  const MiniAppRecentsScreen({super.key});

  @override
  ConsumerState<MiniAppRecentsScreen> createState() =>
      _MiniAppRecentsScreenState();
}

class _MiniAppRecentsScreenState extends ConsumerState<MiniAppRecentsScreen> {
  PageController _pageController = PageController(viewportFraction: 0.78);
  double _lastFraction = 0.78;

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

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final sessionMgr = ref.watch(miniAppSessionManagerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recent Mini-Apps'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await sessionMgr.closeAllSessions();
            },
            icon: const Icon(Icons.clear_all_rounded, size: 18),
            label: const Text('Close all'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: sessionMgr,
          builder: (context, _) {
            return StreamBuilder<List<MiniAppRecent>>(
              stream: db.watchMiniAppRecents(),
              builder: (context, snapshot) {
                final persisted = snapshot.data ?? const [];
                if (persisted.isEmpty && sessionMgr.activeSessions.isEmpty) {
                  return ResponsivePageContainer(
                    child: Center(
                      child: NexoraEmptyState(
                        icon: Icons.layers_clear_outlined,
                        title: 'No recent mini-apps',
                        message:
                            'Open or minimize a mini-app to switch between active sessions here.',
                        actionLabel: 'Browse Mini-App Store',
                        onAction: () => context.push('/store'),
                      ),
                    ),
                  );
                }

                final merged = _mergeSessions(
                  live: sessionMgr.activeSessions,
                  persisted: persisted,
                );

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final fraction = constraints.maxWidth > 720
                        ? 0.42
                        : constraints.maxWidth > 520
                            ? 0.58
                            : 0.78;
                    final pageCtrl = _controllerForFraction(fraction);
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: NexoraTokens.spaceMd,
                            vertical: NexoraTokens.spaceXs,
                          ),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              StatusBadge(
                                label:
                                    '${sessionMgr.liveSessionCount}/${sessionMgr.maxActiveSessions} Live',
                                icon: Icons.memory_rounded,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              Text(
                                'Swipe card up to close',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: PageView.builder(
                            controller: pageCtrl,
                            itemCount: merged.length,
                            itemBuilder: (context, index) {
                              final item = merged[index];
                              return ListenableBuilder(
                                listenable: pageCtrl,
                                builder: (context, child) {
                                  var scale = 1.0;
                                  if (pageCtrl.hasClients &&
                                      pageCtrl.position.hasContentDimensions) {
                                    final page =
                                        pageCtrl.page ?? index.toDouble();
                                    final dist = (page - index).abs();
                                    scale =
                                        (1 - (dist * 0.08)).clamp(0.86, 1.0);
                                  }
                                  return Transform.scale(
                                    scale: scale,
                                    child: child,
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 16,
                                  ),
                                  child: Dismissible(
                                    key: ValueKey('recent_${item.appId}'),
                                    direction: DismissDirection.up,
                                    onDismissed: (_) =>
                                        sessionMgr.closeSession(item.appId),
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
                                          const Text('Closing session'),
                                        ],
                                      ),
                                    ),
                                    child: _RecentMiniAppCard(
                                      item: item,
                                      onTap: () => context.push(
                                        '/miniapp/${Uri.encodeComponent(item.appId)}',
                                      ),
                                      onClose: () =>
                                          sessionMgr.closeSession(item.appId),
                                    ),
                                  ),
                                ),
                              );
                            },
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

  List<_RecentItemView> _mergeSessions({
    required List<MiniAppSession> live,
    required List<MiniAppRecent> persisted,
  }) {
    final liveById = {for (final s in live) s.appId: s};
    final result = <_RecentItemView>[];
    final seen = <String>{};

    for (final s in live) {
      seen.add(s.appId);
      result.add(
        _RecentItemView(
          appId: s.appId,
          appName: s.appName,
          appType: s.appType,
          lastUrl: s.currentUrl,
          iconPath: s.iconPath,
          snapshotBytes: s.snapshotBytes,
          snapshotPath: s.snapshotPath,
          isLiveInMemory: true,
        ),
      );
    }

    for (final pRow in persisted) {
      if (seen.contains(pRow.appId)) continue;
      final s = liveById[pRow.appId];
      result.add(
        _RecentItemView(
          appId: pRow.appId,
          appName: pRow.appName,
          appType: pRow.appType,
          lastUrl: pRow.lastUrl,
          iconPath: pRow.iconPath,
          snapshotBytes: s?.snapshotBytes,
          snapshotPath: pRow.snapshotPath,
          isLiveInMemory: s != null,
        ),
      );
    }
    return result;
  }
}

class _RecentItemView {
  const _RecentItemView({
    required this.appId,
    required this.appName,
    required this.appType,
    required this.lastUrl,
    required this.iconPath,
    required this.snapshotBytes,
    required this.snapshotPath,
    required this.isLiveInMemory,
  });

  final String appId;
  final String appName;
  final String appType;
  final String? lastUrl;
  final String? iconPath;
  final List<int>? snapshotBytes;
  final String? snapshotPath;
  final bool isLiveInMemory;
}

class _RecentMiniAppCard extends StatelessWidget {
  const _RecentMiniAppCard({
    required this.item,
    required this.onTap,
    required this.onClose,
  });

  final _RecentItemView item;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Widget preview = Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: colors.primaryContainer,
            child: Text(
              item.appName.isNotEmpty ? item.appName[0].toUpperCase() : 'M',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              item.lastUrl ?? 'Tap to resume mini-app',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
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
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: colors.surfaceContainerHigh,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: colors.primary.withValues(alpha: 0.16),
                    child: Icon(
                      item.appType == 'webapp'
                          ? Icons.public_rounded
                          : Icons.widgets_outlined,
                      size: 16,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.appName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          item.isLiveInMemory
                              ? 'Live in memory'
                              : 'Saved state • reloads URL',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: item.isLiveInMemory
                                ? NexoraTokens.successGreen
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close session',
                    onPressed: onClose,
                    icon: const Icon(Icons.close_rounded, size: 18),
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
