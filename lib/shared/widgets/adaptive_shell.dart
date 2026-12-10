import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../features/media_center/nexora_audio_controller.dart';

/// Top-level adaptive shell switching between a bottom [NavigationBar] on narrow
/// viewports and a [NavigationRail] when `constraints.maxWidth > 600`.
class AdaptiveShell extends ConsumerWidget {
  const AdaptiveShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    (
      label: 'Explore',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore_rounded,
    ),
    (
      label: 'Recents',
      icon: Icons.layers_outlined,
      selectedIcon: Icons.layers_rounded,
    ),
    (
      label: 'Search',
      icon: Icons.search_rounded,
      selectedIcon: Icons.search_rounded,
    ),
    (
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
    ),
  ];

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appRecents = ref.watch(appRecentsServiceProvider);
    final miniSessionMgr = ref.watch(miniAppSessionManagerProvider);

    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: ListenableBuilder(
        listenable: Listenable.merge([appRecents, miniSessionMgr]),
        builder: (context, _) {
          final activeCount =
              appRecents.taskCount + miniSessionMgr.liveSessionCount;

          Widget iconWithRecentsBadge(IconData iconData, int idx) {
            if (idx != 2 || activeCount <= 0) {
              return Icon(iconData);
            }
            return Badge(
              label: Text('$activeCount'),
              child: Icon(iconData),
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final useRail =
                  constraints.maxWidth > NexoraTokens.tabletBreakpoint;
              if (useRail) {
                return Scaffold(
                  body: SafeArea(
                    child: Row(
                      children: [
                        NavigationRail(
                          selectedIndex: navigationShell.currentIndex,
                          onDestinationSelected: _onDestinationSelected,
                          labelType: NavigationRailLabelType.all,
                          leading: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.14),
                              child: Text(
                                'N',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                          destinations: [
                            for (var i = 0; i < _destinations.length; i++)
                              NavigationRailDestination(
                                icon: iconWithRecentsBadge(
                                  _destinations[i].icon,
                                  i,
                                ),
                                selectedIcon: iconWithRecentsBadge(
                                  _destinations[i].selectedIcon,
                                  i,
                                ),
                                label: Text(_destinations[i].label),
                              ),
                          ],
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(
                          child: Column(
                            children: [
                              Expanded(child: navigationShell),
                              const NexoraMiniPlayerBar(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Scaffold(
                body: Column(
                  children: [
                    Expanded(child: navigationShell),
                    const NexoraMiniPlayerBar(),
                  ],
                ),
                bottomNavigationBar: NavigationBar(
                  labelBehavior: constraints.maxWidth < 360
                      ? NavigationDestinationLabelBehavior.onlyShowSelected
                      : NavigationDestinationLabelBehavior.alwaysShow,
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _onDestinationSelected,
                  destinations: [
                    for (var i = 0; i < _destinations.length; i++)
                      NavigationDestination(
                        icon: iconWithRecentsBadge(_destinations[i].icon, i),
                        selectedIcon: iconWithRecentsBadge(
                          _destinations[i].selectedIcon,
                          i,
                        ),
                        label: _destinations[i].label,
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
