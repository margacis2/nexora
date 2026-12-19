import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/core_providers.dart';
import '../../app/providers/personalization_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/design/design_system.dart';
import '../../core/recents/app_recents_service.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import '../../shared/widgets/update_dialogs.dart';

/// Primary NEXORA dashboard with gradient greeting hero, search entry,
/// recent active tasks strip, pinned favorites, colorful module grid, and mini-apps.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static bool _checkedUpdatesThisSession = false;

  void _scheduleUpdateCheck(BuildContext context, WidgetRef ref) {
    if (_checkedUpdatesThisSession ||
        Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    _checkedUpdatesThisSession = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!context.mounted) return;
      final report = await ref
          .read(githubUpdateServiceProvider)
          .checkAllUpdates(includeSkipped: false);
      if (!context.mounted || !report.hasAnyUpdate) return;
      if (report.appUpdate != null) {
        await showNexoraAppUpdateDialog(context, ref, report.appUpdate!);
      }
      if (context.mounted && report.miniAppUpdates.isNotEmpty) {
        await showMiniAppUpdatesDialog(context, ref, report.miniAppUpdates);
      }
    });
  }

  String _greetingForNow(DateTime now) {
    final hour = now.hour;
    if (hour < 5) return 'Good night';
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    if (hour < 21) return 'Good evening';
    return 'Good night';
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
    _scheduleUpdateCheck(context, ref);
    final theme = Theme.of(context);
    final modulesAsync = ref.watch(dashboardModulesProvider);
    final miniAppsAsync = ref.watch(installedMiniAppsProvider);
    final activitiesAsync = ref.watch(recentActivitiesProvider);
    final appRecents = ref.watch(appRecentsServiceProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider).value ?? 0;
    final pState = ref.watch(personalizationProvider);
    final tintColors = pState.wallpaperTint.gradientColors(theme.brightness);

    return Scaffold(
      body: Container(
        decoration: pState.wallpaperTint == WallpaperTintPreset.none
            ? null
            : BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: tintColors,
                ),
              ),
        child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: ResponsivePageContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: NexoraShapes.spaceMd),
                    _HomeHeroHeader(
                      greeting: _greetingForNow(DateTime.now()),
                      unreadCount: unreadCount,
                      onOpenNotifications: () => context.push('/notifications'),
                      onCustomize: () => _showCustomizeSheet(context, ref),
                    ),
                    const SizedBox(height: NexoraShapes.spaceMd),
                    _SearchBarTrigger(
                      onTap: () => context.go('/search'),
                    ),
                    const SizedBox(height: NexoraShapes.spaceLg),
                    ListenableBuilder(
                      listenable: appRecents,
                      builder: (context, _) {
                        if (appRecents.tasks.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NexoraSectionHeader(
                              title: 'Recent',
                              subtitle: 'Jump back into open tools',
                              actionLabel: 'Switcher',
                              onAction: () => context.go('/recents'),
                            ),
                            const SizedBox(height: NexoraShapes.spaceSm),
                            _RecentTasksRow(
                              tasks: appRecents.tasks,
                              onOpenTask: (t) => context.push(t.route),
                            ),
                            const SizedBox(height: NexoraShapes.spaceLg),
                          ],
                        );
                      },
                    ),
                    modulesAsync.when(
                      data: (modules) => _ModulesDashboardSection(
                        modules: modules,
                        layoutMode: pState.homeLayout,
                        iconScale: pState.iconSize.scale,
                        onOpenModule: (m) => _openModule(context, ref, m),
                        onCustomize: () => _showCustomizeSheet(context, ref),
                      ),
                      loading: () => const Column(
                        children: [
                          NexoraSkeletonBox(height: 108, radius: 22),
                          SizedBox(height: NexoraShapes.spaceMd),
                          NexoraSkeletonBox(height: 140, radius: 22),
                        ],
                      ),
                      error: (err, _) => NexoraEmptyState(
                        icon: Icons.error_outline,
                        title: 'Could not load modules',
                        message: err.toString(),
                      ),
                    ),
                    const SizedBox(height: NexoraShapes.spaceLg),
                    const NexoraSectionHeader(
                      title: 'Ecosystem',
                      subtitle: 'Create mini-apps, play games & share locally',
                    ),
                    const SizedBox(height: NexoraShapes.spaceSm),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.construction_rounded, size: 18),
                          label: const Text('Mini-App Studio'),
                          onPressed: () => context.push('/studio'),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.sports_esports_rounded, size: 18),
                          label: const Text('Games Hub'),
                          onPressed: () => context.push('/games'),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.devices_rounded, size: 18),
                          label: const Text('NEXORA Share'),
                          onPressed: () => context.push('/share'),
                        ),
                        if (ref.watch(featureFlagsProvider).blueskyNative)
                          ActionChip(
                            avatar: const Icon(Icons.cloud_outlined, size: 18),
                            label: const Text('Bluesky Native'),
                            onPressed: () => context.push('/social/bluesky'),
                          ),
                        if (ref.watch(featureFlagsProvider).declarativeApps)
                          ActionChip(
                            avatar: const Icon(Icons.bolt_rounded, size: 18),
                            label: const Text('Habit Tracker (Native)'),
                            onPressed: () => context.push('/declarative-demo'),
                          ),
                      ],
                    ),
                    const SizedBox(height: NexoraShapes.spaceLg),
                    NexoraSectionHeader(
                      title: 'Installed Mini-Apps',
                      subtitle: 'Sandboxed web & offline .nexora packages',
                      actionLabel: 'Store',
                      onAction: () => context.push('/store'),
                    ),
                    const SizedBox(height: NexoraShapes.spaceSm),
                    miniAppsAsync.when(
                      data: (apps) => _InstalledMiniAppsStrip(apps: apps),
                      loading: () =>
                          const NexoraSkeletonBox(height: 92, radius: 22),
                      error: (err, _) => NexoraEmptyState(
                        icon: Icons.widgets_outlined,
                        title: 'Mini-app storage unavailable',
                        message: err.toString(),
                      ),
                    ),
                    const SizedBox(height: NexoraShapes.spaceLg),
                    _MediaShortcutBanner(
                      onTap: () => context.push('/media'),
                    ),
                    const SizedBox(height: NexoraShapes.spaceLg),
                    const NexoraSectionHeader(
                      title: 'Recent Activity',
                      subtitle: 'Local encrypted timeline',
                    ),
                    const SizedBox(height: NexoraShapes.spaceSm),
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
                        return NexoraCard(
                          padding: EdgeInsets.zero,
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return ListTile(
                                leading: ModuleIcon(
                                  moduleId: item.moduleId,
                                  size: 38,
                                ),
                                title: Text(
                                  item.actionTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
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
                    // Clear space above the floating pill navigation bar
                    const SizedBox(height: 108),
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Future<void> _showCustomizeSheet(BuildContext context, WidgetRef ref) async {
    await showNexoraSheet<void>(
      context: context,
      builder: (context) => const _CustomizeModulesSheet(),
    );
  }
}

class _HomeHeroHeader extends StatelessWidget {
  const _HomeHeroHeader({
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
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(NexoraShapes.spaceMd),
      decoration: BoxDecoration(
        gradient: NexoraGradients.heroBanner(theme.brightness),
        borderRadius: NexoraShapes.heroRadius,
        border: Border.all(
          color: isDark
              ? NexoraColors.darkBorder
              : Colors.white.withValues(alpha: 0.25),
        ),
        boxShadow: NexoraShapes.softShadow(
          theme.brightness,
          tint: NexoraColors.primaryIndigo,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              'assets/branding/nexora_logo.webp',
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: NexoraGradients.brandPrimary,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'N',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'NEXORA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    Text(
                      'Offline-first ecosystem',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    greeting,
                    maxLines: 1,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Customize dashboard',
            onPressed: onCustomize,
            color: Colors.white,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            padding: const EdgeInsets.all(6),
            icon: const Icon(Icons.dashboard_customize_outlined),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: onOpenNotifications,
            color: Colors.white,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            padding: const EdgeInsets.all(6),
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              backgroundColor: NexoraColors.accentCoral,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
        ],
      ),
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
      child: NexoraPressableScale(
        borderRadius: NexoraShapes.cardRadius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: NexoraShapes.spaceMd,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: NexoraShapes.cardRadius,
            border: Border.all(color: theme.colorScheme.outlineVariant),
            boxShadow: theme.brightness == Brightness.dark
                ? null
                : NexoraShapes.softShadow(theme.brightness),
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

class _RecentTasksRow extends StatelessWidget {
  const _RecentTasksRow({
    required this.tasks,
    required this.onOpenTask,
  });

  final List<RecentAppTask> tasks;
  final ValueChanged<RecentAppTask> onOpenTask;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final modTheme = ModuleTheme.of(context);
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tasks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final task = tasks[index];
          final palette = modTheme.paletteFor(task.iconKey);
          return SizedBox(
            width: 184,
            child: NexoraTile(
              title: task.title,
              subtitle: task.subtitle,
              accentColor: palette.accent,
              leading: ModuleIcon(moduleId: task.iconKey, size: 38),
              trailing: task.isPinned
                  ? Icon(
                      Icons.push_pin_rounded,
                      size: 14,
                      color: palette.accent,
                    )
                  : Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
              onTap: () => onOpenTask(task),
            ),
          );
        },
      ),
    );
  }
}

class _ModulesDashboardSection extends StatelessWidget {
  const _ModulesDashboardSection({
    required this.modules,
    required this.onOpenModule,
    required this.onCustomize,
    this.layoutMode = HomeLayoutMode.grid,
    this.iconScale = 1.0,
  });

  final List<DashboardModule> modules;
  final void Function(DashboardModule) onOpenModule;
  final VoidCallback onCustomize;
  final HomeLayoutMode layoutMode;
  final double iconScale;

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
    final scale =
        (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1.0, 2.0);
    final pinnedExtent = (122 * scale).ceilToDouble();
    final toolExtent = (118 * scale).ceilToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (pinned.isNotEmpty) ...[
          NexoraSectionHeader(
            title: 'Pinned Favorites',
            subtitle: 'Quick access favorites',
            actionLabel: 'Edit',
            onAction: onCustomize,
          ),
          const SizedBox(height: NexoraShapes.spaceSm),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: pinned.length,
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: layoutMode == HomeLayoutMode.list ? 900 : 250,
              mainAxisExtent:
                  layoutMode == HomeLayoutMode.list ? 76 * iconScale : pinnedExtent,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemBuilder: (context, index) => NexoraStaggeredEntrance(
              index: index,
              child: _ModuleCard(
                module: pinned[index],
                isHighlighted: true,
                onTap: () => onOpenModule(pinned[index]),
              ),
            ),
          ),
          const SizedBox(height: NexoraShapes.spaceLg),
        ],
        if (quickTools.isNotEmpty) ...[
          NexoraSectionHeader(
            title: 'Modules',
            subtitle: 'Built-in offline tools & integrations',
            actionLabel: pinned.isEmpty ? 'Customize' : null,
            onAction: pinned.isEmpty ? onCustomize : null,
          ),
          const SizedBox(height: NexoraShapes.spaceSm),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: quickTools.length,
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: layoutMode == HomeLayoutMode.list ? 900 : 210,
              mainAxisExtent:
                  layoutMode == HomeLayoutMode.list ? 76 * iconScale : toolExtent,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemBuilder: (context, index) => NexoraStaggeredEntrance(
              index: index,
              child: _ModuleCard(
                module: quickTools[index],
                isHighlighted: false,
                onTap: () => onOpenModule(quickTools[index]),
              ),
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
    final isDark = theme.brightness == Brightness.dark;
    final palette = ModuleTheme.of(context).paletteFor(module.id);

    return NexoraPressableScale(
      borderRadius: NexoraShapes.tileRadius,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: NexoraShapes.tileRadius,
          gradient: isHighlighted
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    palette.accent.withValues(alpha: isDark ? 0.14 : 0.08),
                    theme.colorScheme.surface,
                  ],
                )
              : null,
          border: Border.all(
            color: palette.accent.withValues(
              alpha: isHighlighted ? (isDark ? 0.45 : 0.30) : (isDark ? 0.24 : 0.16),
            ),
            width: 1,
          ),
          boxShadow: isDark ? null : NexoraShapes.softShadow(theme.brightness),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ModuleIcon(
                  moduleId: module.id,
                  size: 40,
                  heroTag: 'home-module-${module.id}',
                ),
                const Spacer(),
                if (module.offlineReady)
                  Icon(
                    Icons.offline_pin_outlined,
                    size: 15,
                    color: palette.accent,
                  ),
              ],
            ),
            const Spacer(),
            Text(
              module.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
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
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: apps.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final app = apps[index];
          return SizedBox(
            width: 204,
            child: NexoraCard(
              padding: const EdgeInsets.all(13),
              onTap: app.isEnabled
                  ? () =>
                      context.push('/miniapp/${Uri.encodeComponent(app.id)}')
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      NexoraMiniAppAvatar(
                        appId: app.id,
                        name: app.name,
                        iconPath: app.iconPath,
                        size: 40,
                        enabled: app.isEnabled,
                      ),
                      const Spacer(),
                      StatusBadge(
                        label: app.offlineCapable ? 'Offline' : 'Online',
                        icon: app.offlineCapable
                            ? Icons.offline_bolt_outlined
                            : Icons.wifi_outlined,
                        color: app.offlineCapable
                            ? NexoraColors.success(theme.brightness)
                            : theme.colorScheme.tertiary,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    app.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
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
    final palette = ModuleTheme.of(context).paletteFor('media_center');
    return NexoraTile(
      title: 'Media Center',
      subtitle: 'Local audio & video playback via Android Media3',
      accentColor: palette.accent,
      padding: const EdgeInsets.all(NexoraShapes.spaceMd),
      leading: ModuleIcon(moduleId: 'media_center', size: 46),
      trailing: Icon(Icons.chevron_right_rounded, color: palette.accent),
      onTap: onTap,
    );
  }
}

class _CustomizeModulesSheet extends ConsumerWidget {
  const _CustomizeModulesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modulesAsync = ref.watch(allDashboardModulesProvider);
    final db = ref.read(appDatabaseProvider);

    return NexoraSheet(
      title: 'Customize Dashboard',
      subtitle: 'Drag to reorder, pin favorites, or hide modules',
      trailing: TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Done'),
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return modulesAsync.when(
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
                  final palette = ModuleTheme.of(context).paletteFor(mod.id);
                  return ListTile(
                    key: ValueKey(mod.id),
                    leading: ModuleIcon(moduleId: mod.id, size: 36),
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
                            color: mod.isPinned ? palette.accent : null,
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
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: NexoraSkeletonBox(height: 160),
            ),
            error: (err, _) => Center(child: Text(err.toString())),
          );
        },
      ),
    );
  }
}
