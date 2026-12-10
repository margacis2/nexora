import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/nexora_ui_components.dart';

class _NoticeItem {
  const _NoticeItem({
    required this.name,
    required this.license,
    required this.summary,
  });

  final String name;
  final String license;
  final String summary;
}

/// In-app Open-Source Licenses & NOTICE attribution screen required by
/// Section 12 and global license-compliance rules.
class OpenSourceNoticeScreen extends StatelessWidget {
  const OpenSourceNoticeScreen({super.key});

  static const List<_NoticeItem> _items = [
    _NoticeItem(
      name: 'Plus Jakarta Sans (Latin Subset)',
      license: 'SIL Open Font License 1.1',
      summary:
          'Variable UI typeface (assets/fonts/PlusJakartaSans-Latin.ttf, subsetted Latin-only for minimal APK footprint).',
    ),
    _NoticeItem(
      name: 'Flutter & Dart SDK',
      license: 'BSD-3-Clause',
      summary:
          'Cross-platform UI framework, Material 3 widgets, Dart VM/AOT runtime, and core toolchains.',
    ),
    _NoticeItem(
      name: 'llama.cpp (CPU arm64 C-ABI)',
      license: 'MIT License',
      summary:
          'ggml-org/llama.cpp compiled CPU-only into libnexora_llama.so via native/llama_bridge/ for offline GGUF inference.',
    ),
    _NoticeItem(
      name: 'AndroidX WebKit & Media3 ExoPlayer',
      license: 'Apache-2.0',
      summary:
          'ProxyController for local DoH routing, WebView asset/cookie controls, and ExoPlayer audio/video decoding.',
    ),
    _NoticeItem(
      name: 'Drift, SQLite, Riverpod & GoRouter',
      license: 'MIT / BSD-3-Clause',
      summary:
          'Local-first encrypted-ready persistence, typed reactive streams, and adaptive navigation routing.',
    ),
    _NoticeItem(
      name: 'image, archive, crypto & cryptography',
      license: 'MIT / Apache-2.0',
      summary:
          'Pure-Dart image filters/encoding, Zip-Slip hardened .nexora extraction, SHA-256, and AES-256-GCM.',
    ),
    _NoticeItem(
      name: 'ImageToolbox (Design Attribution)',
      license: 'Apache-2.0',
      summary:
          'Feature-set inspiration (github.com/T8RIN/ImageToolbox) implemented cleanly in Dart isolates & MediaStore Kotlin bridge without copying upstream code.',
    ),
    _NoticeItem(
      name: 'OpenStreetMap, Nominatim, Photon, OSRM & Valhalla',
      license: 'ODbL 1.0 / BSD-2-Clause / MIT',
      summary:
          'Map data © OpenStreetMap contributors; optional geocoding and open-source turn-by-turn routing endpoints.',
    ),
    _NoticeItem(
      name: 'Open Location Code (Plus Codes)',
      license: 'Apache-2.0',
      summary:
          'Pure-Dart OLC 8+2 coordinate encoder in lib/features/maps/maps_engine.dart.',
    ),
    _NoticeItem(
      name: 'flutter_map, table_calendar, just_audio, video_player',
      license: 'BSD-3-Clause / MIT',
      summary:
          'Tile map viewport, interactive calendar grids, gapless playback, and hardware video presentation.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return NexoraScaffold(
      title: 'Open-Source Licenses & NOTICE',
      subtitle: 'Third-party copyright & license notices',
      showModuleIcon: false,
      actions: [
        IconButton(
          tooltip: 'Dart Package Licenses',
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'NEXORA',
            applicationVersion: '0.1.0+1',
            applicationLegalese:
                'Modular, Offline-First Super App & Mini-App Ecosystem.\nSee NOTICE file in repository for full attributions.',
          ),
          icon: const Icon(Icons.article_outlined),
        ),
      ],
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              color: cs.surfaceContainerHigh,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'License & Attribution Notice',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'NEXORA bundles zero tracking or advertising SDKs. Open the "Dart Packages" view above for full machine-extracted Pub package license texts.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      onPressed: () => showLicensePage(
                        context: context,
                        applicationName: 'NEXORA',
                        applicationVersion: '0.1.0+1',
                      ),
                      icon: const Icon(Icons.library_books_outlined, size: 18),
                      label: const Text('View Full Package Licenses'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final item in _items)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            item.name,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          StatusBadge(
                            label: item.license,
                            icon: Icons.verified_outlined,
                            color: cs.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.summary,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
