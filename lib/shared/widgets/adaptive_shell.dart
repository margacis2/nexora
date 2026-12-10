import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/core_providers.dart';
import '../../core/design/design_system.dart';
import '../../features/media_center/nexora_audio_controller.dart';

/// Top-level adaptive shell rendering a floating glass-pill navigation bar
/// on phones and a sleek [NavigationRail] on tablets/landscape (> 600px).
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
          final reduceMotion = NexoraMotion.reduceMotionOf(context);

          Widget buildNavIcon(
            IconData iconData,
            int idx, {
            required bool selected,
            Color? color,
          }) {
            final icon = AnimatedScale(
              scale: (!reduceMotion && selected) ? 1.12 : 1.0,
              duration: reduceMotion ? Duration.zero : NexoraMotion.quick,
              curve: Curves.easeOutBack,
              child: Icon(iconData, size: 22, color: color),
            );
            if (idx != 2 || activeCount <= 0) {
              return icon;
            }
            return Badge(
              label: Text('$activeCount'),
              child: icon,
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final useRail =
                  constraints.maxWidth > NexoraShapes.tabletBreakpoint;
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
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.asset(
                                'assets/branding/nexora_logo.webp',
                                width: 40,
                                height: 40,
                                errorBuilder: (_, _, _) => CircleAvatar(
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.16),
                                  child: Text(
                                    'N',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          destinations: [
                            for (var i = 0; i < _destinations.length; i++)
                              NavigationRailDestination(
                                icon: buildNavIcon(
                                  _destinations[i].icon,
                                  i,
                                  selected: false,
                                ),
                                selectedIcon: buildNavIcon(
                                  _destinations[i].selectedIcon,
                                  i,
                                  selected: true,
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
                extendBody: true,
                body: Column(
                  children: [
                    Expanded(child: navigationShell),
                    const NexoraMiniPlayerBar(),
                  ],
                ),
                bottomNavigationBar: NexoraBottomNavBar(
                  destinations: _destinations,
                  selectedIndex: navigationShell.currentIndex,
                  compact: constraints.maxWidth < 360,
                  reduceMotion: reduceMotion,
                  iconBuilder: (iconData, i, selected, color) => buildNavIcon(
                    iconData,
                    i,
                    selected: selected,
                    color: color,
                  ),
                  onSelect: _onDestinationSelected,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class NexoraBottomNavBar extends StatelessWidget {
  const NexoraBottomNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.compact,
    required this.reduceMotion,
    required this.iconBuilder,
    required this.onSelect,
  });

  final List<({String label, IconData icon, IconData selectedIcon})> destinations;
  final int selectedIndex;
  final bool compact;
  final bool reduceMotion;
  final Widget Function(IconData, int, bool, Color) iconBuilder;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final outerMargin = EdgeInsets.fromLTRB(
      compact ? 8 : 14,
      0,
      compact ? 8 : 14,
      (bottomPad > 0 ? bottomPad : 8) + 4,
    );

    return Padding(
      padding: outerMargin,
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              height: compact ? 60 : 66,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface
                    .withValues(alpha: isDark ? 0.86 : 0.90),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant,
                  width: 1,
                ),
                boxShadow: NexoraShapes.softShadow(theme.brightness),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    Expanded(
                      child: _FloatingPillItem(
                        label: destinations[i].label,
                        selected: i == selectedIndex,
                        compact: compact,
                        reduceMotion: reduceMotion,
                        icon: iconBuilder(
                          i == selectedIndex
                              ? destinations[i].selectedIcon
                              : destinations[i].icon,
                          i,
                          i == selectedIndex,
                          i == selectedIndex
                              ? Colors.white
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        onTap: () => onSelect(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingPillItem extends StatelessWidget {
  const _FloatingPillItem({
    required this.label,
    required this.selected,
    required this.compact,
    required this.reduceMotion,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool compact;
  final bool reduceMotion;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: reduceMotion ? Duration.zero : NexoraMotion.quick,
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 2 : 6,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            gradient: selected ? NexoraGradients.brandPrimary : null,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              if (!compact || selected) ...[
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: compact ? 9.5 : 10.5,
                    color: selected
                        ? Colors.white
                        : theme.colorScheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
