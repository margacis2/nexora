import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/modules/module_registry.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Explore destination showcasing the Mini-App Store, built-in module catalog
/// by category, offline readiness indicators, and Maps & External integrations.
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
    final modulesAsync = ref.watch(allDashboardModulesProvider);
    final miniAppsCount =
        ref.watch(installedMiniAppsProvider).value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore NEXORA'),
      ),
      body: SafeArea(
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
              padding: const EdgeInsets.only(bottom: NexoraTokens.spaceXl),
              children: [
                ResponsivePageContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: NexoraTokens.spaceSm),
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => context.push('/store'),
                          child: Padding(
                            padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                            child: Row(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.storefront_rounded,
                                    color: theme.colorScheme.primary,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: NexoraTokens.spaceMd),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                        ),
                      ),
                      const SizedBox(height: NexoraTokens.spaceMd),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final cat in categories)
                            ChoiceChip(
                              label: Text(cat),
                              selected: _selectedCategory == cat,
                              onSelected: (_) =>
                                  setState(() => _selectedCategory = cat),
                            ),
                        ],
                      ),
                      const SizedBox(height: NexoraTokens.spaceMd),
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
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => context.push(mod.route),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        ModuleRegistry.iconForKey(mod.iconKey),
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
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
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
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
                                                style: theme
                                                    .textTheme.labelSmall,
                                              ),
                                              StatusBadge(
                                                label: mod.offlineReady
                                                    ? 'Offline'
                                                    : 'Hybrid',
                                                icon: mod.offlineReady
                                                    ? Icons.offline_pin_outlined
                                                    : Icons.language_outlined,
                                                color: mod.offlineReady
                                                    ? NexoraTokens.successGreen
                                                    : theme
                                                        .colorScheme.tertiary,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text(err.toString())),
        ),
      ),
    );
  }
}
