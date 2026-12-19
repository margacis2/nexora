import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../core/design/design_system.dart';
import '../../core/design/nexora_tokens_extension.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Aurora Theme Engine appearance selector (`Settings > Appearance`).
///
/// Active only when `FeatureFlags.auroraThemes` is ON. Allows switching
/// Midnight / Amoled / Paper / Aurora presets, custom accent picking, and
/// `*.nexora-theme.json` import/export.
class AppearanceScreen extends ConsumerStatefulWidget {
  const AppearanceScreen({super.key});

  @override
  ConsumerState<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends ConsumerState<AppearanceScreen> {
  final _importCtrl = TextEditingController();
  String? _error;

  static const _accents = [
    Color(0xFF4F46E5),
    Color(0xFF7C3AED),
    Color(0xFF06B6D4),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
  ];

  @override
  void dispose() {
    _importCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportCurrent(NexoraTokensExt current) async {
    await Clipboard.setData(ClipboardData(text: current.encodeJson()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Theme JSON copied to clipboard.')),
      );
    }
  }

  Future<void> _importJson() async {
    try {
      setState(() => _error = null);
      final parsed = NexoraTokensExt.fromThemeJson(_importCtrl.text.trim());
      await ref.read(auroraThemeProvider.notifier).applyCustomTheme(parsed);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Applied theme "${parsed.name}"')),
        );
      }
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(auroraThemeProvider);
    final notifier = ref.read(auroraThemeProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Appearance & Themes'),
        actions: [
          IconButton(
            tooltip: 'Export theme JSON',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () => _exportCurrent(active),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(NexoraShapes.spaceMd),
        children: [
          const NexoraSectionHeader(
            title: 'Built-in Presets',
            subtitle: 'Live preview applies immediately without restart.',
          ),
          const SizedBox(height: NexoraShapes.spaceSm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in NexoraThemePresetId.values)
                ChoiceChip(
                  label: Text(preset.label),
                  selected: active.id == preset.name,
                  onSelected: (_) => notifier.selectPreset(preset),
                ),
            ],
          ),
          const SizedBox(height: NexoraShapes.spaceLg),
          const NexoraSectionHeader(
            title: 'Accent Color',
            subtitle: 'Auto-contrast keeps text at >= 4.5:1.',
          ),
          const SizedBox(height: NexoraShapes.spaceSm),
          Wrap(
            spacing: 10,
            children: [
              for (final color in _accents)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => notifier.setAccent(color),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        width: active.accent == color ? 3 : 1,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: NexoraShapes.spaceLg),
          const NexoraSectionHeader(
            title: 'Import Custom Theme JSON',
            subtitle: 'Paste a *.nexora-theme.json document (schemaVersion: 1).',
          ),
          const SizedBox(height: NexoraShapes.spaceSm),
          if (_error != null) ...[
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 8),
          ],
          TextField(
            controller: _importCtrl,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Theme JSON',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.color_lens_outlined),
            label: const Text('Validate & Apply Theme'),
            onPressed: _importJson,
          ),
        ],
      ),
    );
  }
}
