import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import 'core_providers.dart';

enum HomeLayoutMode { grid, list }

enum IconSizePreset {
  compact(0.85, 'Compact'),
  standard(1.0, 'Standard'),
  large(1.18, 'Large');

  const IconSizePreset(this.scale, this.label);
  final double scale;
  final String label;
}

enum WallpaperTintPreset {
  none('None'),
  indigoNebula('Indigo Nebula'),
  cyanAurora('Cyan Aurora'),
  emeraldMist('Emerald Mist'),
  roseDusk('Rose Dusk');

  const WallpaperTintPreset(this.label);
  final String label;

  List<Color> gradientColors(Brightness brightness) {
    final alpha = brightness == Brightness.dark ? 0.16 : 0.10;
    return switch (this) {
      WallpaperTintPreset.none => const [Colors.transparent, Colors.transparent],
      WallpaperTintPreset.indigoNebula => [
          const Color(0xFF4F46E5).withValues(alpha: alpha),
          const Color(0xFF7C3AED).withValues(alpha: alpha * 0.5),
        ],
      WallpaperTintPreset.cyanAurora => [
          const Color(0xFF06B6D4).withValues(alpha: alpha),
          const Color(0xFF3B82F6).withValues(alpha: alpha * 0.5),
        ],
      WallpaperTintPreset.emeraldMist => [
          const Color(0xFF10B981).withValues(alpha: alpha),
          const Color(0xFF06B6D4).withValues(alpha: alpha * 0.5),
        ],
      WallpaperTintPreset.roseDusk => [
          const Color(0xFFEC4899).withValues(alpha: alpha),
          const Color(0xFFF59E0B).withValues(alpha: alpha * 0.5),
        ],
    };
  }
}

class PersonalizationState {
  const PersonalizationState({
    this.homeLayout = HomeLayoutMode.grid,
    this.iconSize = IconSizePreset.standard,
    this.fontScale = 1.0,
    this.wallpaperTint = WallpaperTintPreset.none,
  });

  final HomeLayoutMode homeLayout;
  final IconSizePreset iconSize;
  final double fontScale;
  final WallpaperTintPreset wallpaperTint;

  PersonalizationState copyWith({
    HomeLayoutMode? homeLayout,
    IconSizePreset? iconSize,
    double? fontScale,
    WallpaperTintPreset? wallpaperTint,
  }) {
    return PersonalizationState(
      homeLayout: homeLayout ?? this.homeLayout,
      iconSize: iconSize ?? this.iconSize,
      fontScale: fontScale ?? this.fontScale,
      wallpaperTint: wallpaperTint ?? this.wallpaperTint,
    );
  }

  Map<String, dynamic> toJson() => {
        'homeLayout': homeLayout.name,
        'iconSize': iconSize.name,
        'fontScale': fontScale,
        'wallpaperTint': wallpaperTint.name,
      };

  factory PersonalizationState.fromJson(Map<String, dynamic> json) {
    return PersonalizationState(
      homeLayout: HomeLayoutMode.values.firstWhere(
        (e) => e.name == json['homeLayout'],
        orElse: () => HomeLayoutMode.grid,
      ),
      iconSize: IconSizePreset.values.firstWhere(
        (e) => e.name == json['iconSize'],
        orElse: () => IconSizePreset.standard,
      ),
      fontScale: (json['fontScale'] as num?)?.toDouble().clamp(0.85, 1.35) ?? 1.0,
      wallpaperTint: WallpaperTintPreset.values.firstWhere(
        (e) => e.name == json['wallpaperTint'],
        orElse: () => WallpaperTintPreset.none,
      ),
    );
  }
}

class PersonalizationNotifier extends Notifier<PersonalizationState> {
  static const _settingKey = 'nexora_personalization_v1';

  @override
  PersonalizationState build() {
    _load();
    return const PersonalizationState();
  }

  AppDatabase get _db => ref.read(appDatabaseProvider);

  Future<void> _load() async {
    final raw = await _db.getSetting(_settingKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      state = PersonalizationState.fromJson(decoded);
    } catch (_) {}
  }

  Future<void> _save(PersonalizationState next) async {
    state = next;
    await _db.setSetting(_settingKey, jsonEncode(next.toJson()));
  }

  Future<void> setHomeLayout(HomeLayoutMode mode) =>
      _save(state.copyWith(homeLayout: mode));

  Future<void> setIconSize(IconSizePreset size) =>
      _save(state.copyWith(iconSize: size));

  Future<void> setFontScale(double scale) =>
      _save(state.copyWith(fontScale: scale));

  Future<void> setWallpaperTint(WallpaperTintPreset tint) =>
      _save(state.copyWith(wallpaperTint: tint));
}

final personalizationProvider =
    NotifierProvider<PersonalizationNotifier, PersonalizationState>(
  PersonalizationNotifier.new,
);
