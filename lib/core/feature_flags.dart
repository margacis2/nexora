import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database/app_database.dart';

/// Runtime feature flags controlling phased v0.1.1 rollouts.
///
/// Every flag defaults to `false` so existing behavior stays unchanged until
/// explicitly enabled from Settings > Developer.
class FeatureFlags {
  const FeatureFlags({
    this.webShellV2 = false,
    this.permissionCenter = false,
    this.customMiniApps = false,
    this.auroraThemes = false,
  });

  final bool webShellV2;
  final bool permissionCenter;
  final bool customMiniApps;
  final bool auroraThemes;

  static const String keyWebShellV2 = 'ff_web_shell_v2';
  static const String keyPermissionCenter = 'ff_permission_center';
  static const String keyCustomMiniApps = 'ff_custom_mini_apps';
  static const String keyAuroraThemes = 'ff_aurora_themes';

  static const List<({String key, String label, String description})> catalog =
      [
    (
      key: keyWebShellV2,
      label: 'Web-Shell Runtime v2',
      description:
          'Launch web-shell mini-apps in the isolated native :web Activity with per-app Profile sessions.',
    ),
    (
      key: keyPermissionCenter,
      label: 'Permission Center & Consent',
      description:
          'Show risk-graded consent sheets, trust badges, and per-app permission toggles.',
    ),
    (
      key: keyCustomMiniApps,
      label: 'Custom Mini-Apps & Sharing',
      description:
          'Create mini-apps from URLs/JSON and submit them to the community GitHub registry.',
    ),
    (
      key: keyAuroraThemes,
      label: 'Aurora Theme Engine',
      description:
          'Enable Midnight, Amoled, Paper, Aurora, and custom JSON theme packs with auto-contrast.',
    ),
  ];

  bool getByKey(String key) => switch (key) {
        keyWebShellV2 => webShellV2,
        keyPermissionCenter => permissionCenter,
        keyCustomMiniApps => customMiniApps,
        keyAuroraThemes => auroraThemes,
        _ => false,
      };

  FeatureFlags copyWith({
    bool? webShellV2,
    bool? permissionCenter,
    bool? customMiniApps,
    bool? auroraThemes,
  }) {
    return FeatureFlags(
      webShellV2: webShellV2 ?? this.webShellV2,
      permissionCenter: permissionCenter ?? this.permissionCenter,
      customMiniApps: customMiniApps ?? this.customMiniApps,
      auroraThemes: auroraThemes ?? this.auroraThemes,
    );
  }

  static Future<FeatureFlags> load(AppDatabase db) async {
    final results = await Future.wait([
      db.getSetting(keyWebShellV2),
      db.getSetting(keyPermissionCenter),
      db.getSetting(keyCustomMiniApps),
      db.getSetting(keyAuroraThemes),
    ]);
    return FeatureFlags(
      webShellV2: results[0] == 'true',
      permissionCenter: results[1] == 'true',
      customMiniApps: results[2] == 'true',
      auroraThemes: results[3] == 'true',
    );
  }
}

/// Riverpod notifier persisting [FeatureFlags] in `app_settings`.
class FeatureFlagsNotifier extends Notifier<FeatureFlags> {
  FeatureFlagsNotifier(this._dbProvider);

  final AppDatabase Function(Ref ref) _dbProvider;

  @override
  FeatureFlags build() {
    _hydrate();
    return const FeatureFlags();
  }

  Future<void> _hydrate() async {
    final db = _dbProvider(ref);
    final loaded = await FeatureFlags.load(db);
    if (!ref.mounted) return;
    state = loaded;
  }

  Future<void> setFlag(String key, bool value) async {
    final db = _dbProvider(ref);
    await db.setSetting(key, value ? 'true' : 'false');
    state = switch (key) {
      FeatureFlags.keyWebShellV2 => state.copyWith(webShellV2: value),
      FeatureFlags.keyPermissionCenter =>
        state.copyWith(permissionCenter: value),
      FeatureFlags.keyCustomMiniApps => state.copyWith(customMiniApps: value),
      FeatureFlags.keyAuroraThemes => state.copyWith(auroraThemes: value),
      _ => state,
    };
  }
}
