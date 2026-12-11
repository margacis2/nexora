import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/core_providers.dart';
import '../../core/design/design_system.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Explore destination showcasing the Mini-App Store and built-in module
/// catalog grouped by category with per-module accent colors & vector icons.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  String _selectedCategory = 'All';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final modTheme = ModuleTheme.of(context);
    final modulesAsync = ref.watch(allDashboardModulesProvider);
    final miniAppsCount =
        ref.watch(installedMiniAppsProvider).value?.length ?? 0;

    return NexoraScaffold(
      title: 'Explore NEXORA',
      subtitle: 'Modules & sandboxed mini-app ecosystem',
      showModuleIcon: false,
      body: SafeArea(
        bottom: false,
        child: modulesAsync.when(
          data: (modules) {
            final categories = <String>{
              'All',
              ...modules.map((m) => m.category),
            }.toList();
            final filtered = _selectedCategory == 'All'
                ? modules
                : modules
                    .where((m) => m.category == _selectedCategory)
                    .toList();
            final scale =
                (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1.0, 2.0);
            final cardExtent = (146 * scale).ceilToDouble();

            return ListView(
              padding: const EdgeInsets.only(bottom: 112),
              children: [
                ResponsivePageContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: NexoraShapes.spaceSm),
                      NexoraCard(
                        accentColor: modTheme.paletteFor('miniapp_store').accent,
                        padding: const EdgeInsets.all(NexoraShapes.spaceMd),
                        onTap: () => context.push('/store'),
                        child: Row(
                          children: [
                            const ModuleIcon(
                              moduleId: 'miniapp_store',
                              size: 52,
                            ),
                            const SizedBox(width: NexoraShapes.spaceMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'NEXORA Mini-App Store',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$miniAppsCount installed • GitHub registry & local .nexora sideloading',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_rounded),
                          ],
                        ),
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
                        ],
                      ),
                      const SizedBox(height: NexoraShapes.spaceMd),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final cat in categories)
                            NexoraChip(
                              label: cat,
                              selected: _selectedCategory == cat,
                              onSelected: () =>
                                  setState(() => _selectedCategory = cat),
                            ),
                        ],
                      ),
                      const SizedBox(height: NexoraShapes.spaceMd),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filtered.length,
                        gridDelegate:
                            SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 420,
                          mainAxisExtent: cardExtent,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                        ),
                        itemBuilder: (context, index) {
                          final mod = filtered[index];
                          final palette = modTheme.paletteFor(mod.id);
                          return NexoraCard(
                            accentColor: palette.accent,
                            padding: const EdgeInsets.all(14),
                            onTap: () => context.push(mod.route),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ModuleIcon(moduleId: mod.id, size: 46),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        mod.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: 4),
                                      Expanded(
                                        child: Text(
                                          mod.subtitle,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            mod.category,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelSmall,
                                          ),
                                          StatusBadge(
                                            label: mod.offlineReady
                                                ? 'Offline'
                                                : 'Hybrid',
                                            icon: mod.offlineReady
                                                ? Icons.offline_pin_outlined
                                                : Icons.language_outlined,
                                            color: mod.offlineReady
                                                ? NexoraColors.success(
                                                    theme.brightness,
                                                  )
                                                : theme.colorScheme.tertiary,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
          loading: () => const ResponsivePageContainer(
            child: Column(
              children: [
                SizedBox(height: 16),
                NexoraSkeletonBox(height: 84),
                SizedBox(height: 12),
                NexoraSkeletonBox(height: 160),
              ],
            ),
          ),
          error: (err, _) => NexoraEmptyState(
            icon: Icons.error_outline,
            title: 'Could not load catalog',
            message: err.toString(),
          ),
        ),
      ),
    );
  }
}
