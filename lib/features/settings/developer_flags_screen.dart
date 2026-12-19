import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../core/design/design_system.dart';
import '../../core/feature_flags.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Hidden developer settings screen for toggling v0.1.1 feature flags.
/// Reachable by tapping the version line in Settings > About 5 times.
class DeveloperFlagsScreen extends ConsumerWidget {
  const DeveloperFlagsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flags = ref.watch(featureFlagsProvider);
    final notifier = ref.read(featureFlagsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Developer Flags')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          NexoraShapes.spaceMd,
          NexoraShapes.spaceMd,
          NexoraShapes.spaceMd,
          108,
        ),
        children: [
          const NexoraSectionHeader(
            title: 'v0.1.1 & v0.2 Feature Flags',
            subtitle: 'All flags default to OFF. Changes take effect immediately.',
          ),
          const SizedBox(height: NexoraShapes.spaceSm),
          NexoraCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < FeatureFlags.catalog.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  SwitchListTile(
                    title: Text(FeatureFlags.catalog[i].label),
                    subtitle: Text(FeatureFlags.catalog[i].description),
                    value: flags.getByKey(FeatureFlags.catalog[i].key),
                    onChanged: (v) =>
                        notifier.setFlag(FeatureFlags.catalog[i].key, v),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
