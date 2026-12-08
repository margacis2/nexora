import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../core/modules/module_registry.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Primary NEXORA dashboard featuring greeting, universal search entry,
/// pinned favorite modules, installed mini-apps, quick tools, media shortcut,
/// recent activity, and persistent customization (reorder, pin, hide).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greetingForNow(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _openModule(
    BuildContext context,
    WidgetRef ref,
    DashboardModule module,
  ) async {
    final db = ref.read(appDatabaseProvider);
    await db.recordActivity(
      moduleId: module.id,
      actionTitle: 'Opened ${module.title}',
      subtitle: module.category,
      route: module.route,
    );
    if (context.mounted) {
      context.push(module.route);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final modulesAsync = ref.watch(dashboardModulesProvider);
    final miniAppsAsync = ref.watch(installedMiniAppsProvider);
    final activitiesAsync = ref.watch(recentActivitiesProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider).value ?? 0;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: ResponsivePageContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: NexoraTokens.spaceMd),
                    _HomeHeader(
                      greeting: _greetingForNow(DateTime.now()),
                      unreadCount: unreadCount,
                      onOpenNotifications: () => context.push('/notifications'),
                      onCustomize: () => _showCustomizeSheet(context, ref),
                    ),
                    const SizedBox(height: NexoraTokens.spaceMd),
                    _SearchBarTrigger(
                      onTap: () => context.go('/search'),
                    ),
                    const SizedBox(height: NexoraTokens.spaceLg),
                    modulesAsync.when(
                      data: (modules) => _ModulesDashboardSection(
                        modules: modules,
                        onOpenModule: (m) => _openModule(context, ref, m),
                        onCustomize: () => _showCustomizeSheet(context, ref),
                      ),
                      loading: () => const Column(
                        children: [
                          NexoraSkeletonBox(height: 92),
                          SizedBox(height: NexoraTokens.spaceMd),
                          NexoraSkeletonBox(height: 120),
                        ],
                      ),
                      error: (err, _) => NexoraEmptyState(
                        icon: Icons.error_outline,
                        title: 'Could not load modules',
                        message: err.toString(),
                      ),
                    ),
                    const SizedBox(height: NexoraTokens.spaceLg),
                    NexoraSectionHeader(
                      title: 'Installed Mini-Apps',
                      subtitle: 'Sandboxed offline-first web & native modules',
                      actionLabel: 'Store',
                      onAction: () => context.push('/store'),
                    ),
                    const SizedBox(height: NexoraTokens.spaceSm),
                    miniAppsAsync.when(
                      data: (apps) => _InstalledMiniAppsStrip(apps: apps),
                      loading: () => const NexoraSkeletonBox(height: 84),
                      error: (err, _) => NexoraEmptyState(
                        icon: Icons.widgets_outlined,
                        title: 'Mini-app storage unavailable',
                        message: err.toString(),
                      ),
                    ),
                    const SizedBox(height: NexoraTokens.spaceLg),
                    _MediaShortcutBanner(
                      onTap: () => context.push('/media'),
                    ),
                    const SizedBox(height: NexoraTokens.spaceLg),
                    const NexoraSectionHeader(
                      title: 'Recent Activity',
                      subtitle: 'On-device history across modules',
                    ),
                    const SizedBox(height: NexoraTokens.spaceSm),
                    activitiesAsync.when(
                      data: (items) {
                        if (items.isEmpty) {
                          return const NexoraEmptyState(
                            icon: Icons.history_rounded,
                            title: 'No recent activity yet',
                            message:
                                'Open any built-in tool or mini-app and your local timeline will appear here.',
                          );
                        }
                        return Card(
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return ListTile(
                                leading: Icon(
                                  Icons.bolt_outlined,
                                  color: theme.colorScheme.primary,
                                ),
                                title: Text(
                                  item.actionTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: item.subtitle.isEmpty
                                    ? null
                                    : Text(
                                        item.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                ),
                                onTap: () => context.push(item.route),
                              );
                            },
                          ),
                        );
                      },
                      loading: () => const NexoraSkeletonBox(height: 96),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: NexoraTokens.spaceXl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCustomizeSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => const _CustomizeModulesSheet(),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.greeting,
    required this.unreadCount,
    required this.onOpenNotifications,
    required this.onCustomize,
  });

  final String greeting;
  final int unreadCount;
  final VoidCallback onOpenNotifications;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'NEXORA',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Offline-first ecosystem',
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(greeting, style: theme.textTheme.headlineSmall),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Customize dashboard',
          onPressed: onCustomize,
          icon: const Icon(Icons.dashboard_customize_outlined),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: onOpenNotifications,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Badge(
            isLabelVisible: unreadCount > 0,
            label: Text('$unreadCount'),
            child: const Icon(Icons.notifications_outlined),
          ),
        ),
      ],
    );
  }
}

class _SearchBarTrigger extends StatelessWidget {
  const _SearchBarTrigger({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: 'Search apps, notes, events, files, and bookmarks',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NexoraTokens.radiusMd),
        child: Ink(
          padding: const EdgeInsets.symmetric(
            horizontal: NexoraTokens.spaceMd,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(NexoraTokens.radiusMd),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Search tools, mini-apps, notes, events...',
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: 'Local',
                icon: Icons.lock_outline,
                color: theme.colorScheme.secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModulesDashboardSection extends StatelessWidget {
  const _ModulesDashboardSection({
    required this.modules,
    required this.onOpenModule,
    required this.onCustomize,
  });

  final List<DashboardModule> modules;
  final void Function(DashboardModule) onOpenModule;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context) {
    if (modules.isEmpty) {
      return NexoraEmptyState(
        icon: Icons.visibility_off_outlined,
        title: 'All modules hidden',
        message: 'Unhide modules in Customize Dashboard to restore your grid.',
        actionLabel: 'Customize',
        onAction: onCustomize,
      );
    }

    final pinned = modules.where((m) => m.isPinned).toList(growable: false);
    final quickTools = modules.where((m) => !m.isPinned).toList(growable: false);
    final scale = (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1.0, 2.0);
    final pinnedExtent = (114 * scale).ceilToDouble();
    final toolExtent = (110 * scale).ceilToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (pinned.isNotEmpty) ...[
          NexoraSectionHeader(
            title: 'Pinned Favorites',
            actionLabel: 'Edit',
            onAction: onCustomize,
          ),
          const SizedBox(height: NexoraTokens.spaceSm),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: pinned.length,
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: pinnedExtent,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemBuilder: (context, index) => _ModuleCard(
              module: pinned[index],
              isHighlighted: true,
              onTap: () => onOpenModule(pinned[index]),
            ),
          ),
          const SizedBox(height: NexoraTokens.spaceLg),
        ],
        if (quickTools.isNotEmpty) ...[
          NexoraSectionHeader(
            title: 'Quick Tools',
            subtitle: 'Core modules & integrations',
            actionLabel: pinned.isEmpty ? 'Customize' : null,
            onAction: pinned.isEmpty ? onCustomize : null,
          ),
          const SizedBox(height: NexoraTokens.spaceSm),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: quickTools.length,
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisExtent: toolExtent,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemBuilder: (context, index) => _ModuleCard(
              module: quickTools[index],
              isHighlighted: false,
              onTap: () => onOpenModule(quickTools[index]),
            ),
          ),
        ],
      ],
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.module,
    required this.isHighlighted,
    required this.onTap,
  });

  final DashboardModule module;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent =
        isHighlighted ? theme.colorScheme.primary : theme.colorScheme.secondary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      ModuleRegistry.iconForKey(module.iconKey),
                      size: 20,
                      color: accent,
                    ),
                  ),
                  const Spacer(),
                  if (module.offlineReady)
                    Icon(
                      Icons.offline_pin_outlined,
                      size: 16,
                      color: theme.colorScheme.secondary,
                    ),
                ],
              ),
              const Spacer(),
              Text(
                module.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                module.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InstalledMiniAppsStrip extends StatelessWidget {
  const _InstalledMiniAppsStrip({required this.apps});

  final List<InstalledMiniApp> apps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (apps.isEmpty) {
      return NexoraEmptyState(
        icon: Icons.widgets_outlined,
        title: 'No mini-apps installed yet',
        message:
            'Install lightweight HTML/CSS/JS .nexora mini-apps from the Mini-App Store or local storage.',
        actionLabel: 'Browse Mini-App Store',
        onAction: () => context.push('/store'),
      );
    }

    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: apps.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final app = apps[index];
          return SizedBox(
            width: 196,
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: app.isEnabled
                    ? () => context.push('/miniapp/${Uri.encodeComponent(app.id)}')
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.widgets_outlined,
                            color: app.isEnabled
                                ? theme.colorScheme.primary
                                : theme.disabledColor,
                          ),
                          const Spacer(),
                          StatusBadge(
                            label: app.offlineCapable ? 'Offline' : 'Online',
                            icon: app.offlineCapable
                                ? Icons.offline_bolt_outlined
                                : Icons.wifi_outlined,
                            color: app.offlineCapable
                                ? NexoraTokens.successGreen
                                : theme.colorScheme.tertiary,
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        app.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'v${app.version} • ${app.isEnabled ? app.developer : "Disabled"}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MediaShortcutBanner extends StatelessWidget {
  const _MediaShortcutBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(NexoraTokens.spaceMd),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: theme.colorScheme.tertiary,
                  size: 28,
                ),
              ),
              const SizedBox(width: NexoraTokens.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Media Center',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      'Local audio & video playback via Android Media3',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomizeModulesSheet extends ConsumerWidget {
  const _CustomizeModulesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modulesAsync = ref.watch(allDashboardModulesProvider);
    final db = ref.read(appDatabaseProvider);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: NexoraTokens.spaceMd,
                vertical: 8,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customize Dashboard',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          'Drag to reorder, pin favorites, or hide modules',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: modulesAsync.when(
                data: (modules) {
                  final sorted = [...modules]
                    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
                  return ReorderableListView.builder(
                    scrollController: scrollController,
                    itemCount: sorted.length,
                    onReorderItem: (oldIndex, newIndex) async {
                      final ids = sorted.map((m) => m.id).toList();
                      final moved = ids.removeAt(oldIndex);
                      ids.insert(newIndex, moved);
                      await db.reorderModules(ids);
                    },
                    itemBuilder: (context, index) {
                      final mod = sorted[index];
                      return ListTile(
                        key: ValueKey(mod.id),
                        leading: Icon(ModuleRegistry.iconForKey(mod.iconKey)),
                        title: Text(mod.title),
                        subtitle: Text(mod.category),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip:
                                  mod.isPinned ? 'Unpin module' : 'Pin module',
                              icon: Icon(
                                mod.isPinned
                                    ? Icons.push_pin_rounded
                                    : Icons.push_pin_outlined,
                                color: mod.isPinned
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                              ),
                              onPressed: () =>
                                  db.setModulePinned(mod.id, !mod.isPinned),
                            ),
                            IconButton(
                              tooltip:
                                  mod.isHidden ? 'Show module' : 'Hide module',
                              icon: Icon(
                                mod.isHidden
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                              onPressed: () =>
                                  db.setModuleHidden(mod.id, !mod.isHidden),
                            ),
                            ReorderableDragStartListener(
                              index: index,
                              child: const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Icon(Icons.drag_handle_rounded),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text(err.toString())),
              ),
            ),
          ],
        );
      },
    );
  }
}
