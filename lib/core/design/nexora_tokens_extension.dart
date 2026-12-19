import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// WCAG 2.2 relative luminance calculation.
double relativeLuminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// Computes WCAG contrast ratio between [a] and [b] (`1.0` to `21.0`).
double contrastRatio(Color a, Color b) {
  final la = relativeLuminance(a);
  final lb = relativeLuminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

/// Pure function ensuring text on [background] reaches at least [minRatio]
/// (default `4.5:1`), returning [preferred] when compliant or black/white.
Color ensureAccessibleTextColor(
  Color preferred,
  Color background, {
  double minRatio = 4.5,
}) {
  if (contrastRatio(preferred, background) >= minRatio) {
    return preferred;
  }
  const white = Colors.white;
  const black = Color(0xFF0B0D14);
  return contrastRatio(white, background) >= contrastRatio(black, background)
      ? white
      : black;
}

/// Built-in v0.1.1 theme presets for the Aurora Theme Engine.
enum NexoraThemePresetId {
  midnight('Midnight', Brightness.dark),
  amoled('Amoled', Brightness.dark),
  paper('Paper', Brightness.light),
  aurora('Aurora', Brightness.dark);

  const NexoraThemePresetId(this.label, this.brightness);
  final String label;
  final Brightness brightness;

  static NexoraThemePresetId parse(String? raw) {
    return switch ((raw ?? '').trim().toLowerCase()) {
      'amoled' => NexoraThemePresetId.amoled,
      'paper' => NexoraThemePresetId.paper,
      'aurora' => NexoraThemePresetId.aurora,
      _ => NexoraThemePresetId.midnight,
    };
  }
}

/// Extensible `ThemeExtension` carrying NEXORA v0.1.1 surface, accent, radii,
/// and motion tokens. Compatible with future `kind: "theme"` registry items.
@immutable
class NexoraTokensExt extends ThemeExtension<NexoraTokensExt> {
  const NexoraTokensExt({
    required this.id,
    required this.name,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.outline,
    required this.accent,
    required this.accent2,
    required this.success,
    required this.warning,
    required this.danger,
    this.pillRadius = 999,
    this.cardRadius = 22,
    this.sheetRadius = 24,
  });

  final String id;
  final String name;
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceHigh;
  final Color outline;
  final Color accent;
  final Color accent2;
  final Color success;
  final Color warning;
  final Color danger;
  final double pillRadius;
  final double cardRadius;
  final double sheetRadius;

  static const NexoraTokensExt midnight = NexoraTokensExt(
    id: 'midnight',
    name: 'Midnight',
    brightness: Brightness.dark,
    background: Color(0xFF0B0D14),
    surface: Color(0xFF141826),
    surfaceHigh: Color(0xFF1B2134),
    outline: Color(0xFF262E45),
    accent: Color(0xFF4F46E5),
    accent2: Color(0xFF7C3AED),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
  );

  static const NexoraTokensExt amoled = NexoraTokensExt(
    id: 'amoled',
    name: 'Amoled',
    brightness: Brightness.dark,
    background: Color(0xFF000000),
    surface: Color(0xFF0D0F14),
    surfaceHigh: Color(0xFF171A22),
    outline: Color(0xFF242A38),
    accent: Color(0xFF6366F1),
    accent2: Color(0xFF22D3EE),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
  );

  static const NexoraTokensExt paper = NexoraTokensExt(
    id: 'paper',
    name: 'Paper',
    brightness: Brightness.light,
    background: Color(0xFFF6F7FB),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFEEF1F8),
    outline: Color(0xFFDDE3F0),
    accent: Color(0xFF4F46E5),
    accent2: Color(0xFF06B6D4),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    danger: Color(0xFFDC2626),
  );

  static const NexoraTokensExt aurora = NexoraTokensExt(
    id: 'aurora',
    name: 'Aurora',
    brightness: Brightness.dark,
    background: Color(0xFF090B1A),
    surface: Color(0xFF131630),
    surfaceHigh: Color(0xFF1C2144),
    outline: Color(0xFF2D3566),
    accent: Color(0xFF8B5CF6),
    accent2: Color(0xFF06B6D4),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFFB7185),
  );

  static NexoraTokensExt forPreset(NexoraThemePresetId preset) => switch (preset) {
        NexoraThemePresetId.amoled => amoled,
        NexoraThemePresetId.paper => paper,
        NexoraThemePresetId.aurora => aurora,
        NexoraThemePresetId.midnight => midnight,
      };

  static String _toHex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  static Color _parseHex(Object? raw, String field) {
    if (raw is! String || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(raw.trim())) {
      throw FormatException('Invalid hex color for "$field": "$raw"');
    }
    return Color(int.parse('FF${raw.trim().substring(1)}', radix: 16));
  }

  /// Exports theme tokens as `*.nexora-theme.json`.
  Map<String, dynamic> toThemeJson() => {
        'schemaVersion': 1,
        'id': id,
        'name': name,
        'brightness': brightness == Brightness.light ? 'light' : 'dark',
        'colors': {
          'background': _toHex(background),
          'surface': _toHex(surface),
          'surfaceHigh': _toHex(surfaceHigh),
          'outline': _toHex(outline),
          'accent': _toHex(accent),
          'accent2': _toHex(accent2),
          'success': _toHex(success),
          'warning': _toHex(warning),
          'danger': _toHex(danger),
        },
        'radii': {
          'pill': pillRadius,
          'card': cardRadius,
          'sheet': sheetRadius,
        },
      };

  String encodeJson() =>
      const JsonEncoder.withIndent('  ').convert(toThemeJson());

  /// Parses and validates a `*.nexora-theme.json` document.
  static NexoraTokensExt fromThemeJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Theme JSON must be an object.');
    }
    final ver = decoded['schemaVersion'];
    if (ver != 1) {
      throw FormatException('Unsupported theme schemaVersion: $ver');
    }
    final id = (decoded['id'] as String?)?.trim() ?? '';
    final name = (decoded['name'] as String?)?.trim() ?? '';
    if (id.isEmpty || name.isEmpty) {
      throw const FormatException('Theme JSON must specify non-empty id and name.');
    }
    final bRaw = (decoded['brightness'] as String?)?.trim().toLowerCase();
    final brightness = switch (bRaw) {
      'light' => Brightness.light,
      'dark' => Brightness.dark,
      _ => throw FormatException('Invalid brightness "$bRaw": expected light or dark'),
    };
    final colors = decoded['colors'];
    if (colors is! Map<String, dynamic>) {
      throw const FormatException('Theme JSON missing colors object.');
    }
    final radii = (decoded['radii'] as Map<String, dynamic>?) ?? const {};
    return NexoraTokensExt(
      id: id,
      name: name,
      brightness: brightness,
      background: _parseHex(colors['background'], 'background'),
      surface: _parseHex(colors['surface'], 'surface'),
      surfaceHigh: _parseHex(colors['surfaceHigh'], 'surfaceHigh'),
      outline: _parseHex(colors['outline'], 'outline'),
      accent: _parseHex(colors['accent'], 'accent'),
      accent2: _parseHex(colors['accent2'], 'accent2'),
      success: _parseHex(colors['success'], 'success'),
      warning: _parseHex(colors['warning'], 'warning'),
      danger: _parseHex(colors['danger'], 'danger'),
      pillRadius: ((radii['pill'] as num?)?.toDouble() ?? 999).clamp(0, 999),
      cardRadius: ((radii['card'] as num?)?.toDouble() ?? 22).clamp(0, 48),
      sheetRadius: ((radii['sheet'] as num?)?.toDouble() ?? 24).clamp(0, 48),
    );
  }

  /// Builds a Material 3 [ThemeData] applying these tokens and WCAG AA contrast.
  ThemeData toThemeData() {
    final onBg = ensureAccessibleTextColor(
      brightness == Brightness.dark ? Colors.white : const Color(0xFF0F172A),
      background,
    );
    final onSurf = ensureAccessibleTextColor(onBg, surface);
    final onAccent = ensureAccessibleTextColor(Colors.white, accent);
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
      primary: accent,
      onPrimary: onAccent,
      secondary: accent2,
      surface: surface,
      onSurface: onSurf,
      surfaceContainerLowest: background,
      surfaceContainerLow: surface,
      surfaceContainer: surfaceHigh,
      outlineVariant: outline,
      error: danger,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      extensions: [this],
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: outline),
        ),
      ),
    );
  }

  @override
  NexoraTokensExt copyWith({
    String? id,
    String? name,
    Brightness? brightness,
    Color? background,
    Color? surface,
    Color? surfaceHigh,
    Color? outline,
    Color? accent,
    Color? accent2,
    Color? success,
    Color? warning,
    Color? danger,
    double? pillRadius,
    double? cardRadius,
    double? sheetRadius,
  }) {
    return NexoraTokensExt(
      id: id ?? this.id,
      name: name ?? this.name,
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      outline: outline ?? this.outline,
      accent: accent ?? this.accent,
      accent2: accent2 ?? this.accent2,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      pillRadius: pillRadius ?? this.pillRadius,
      cardRadius: cardRadius ?? this.cardRadius,
      sheetRadius: sheetRadius ?? this.sheetRadius,
    );
  }

  @override
  NexoraTokensExt lerp(ThemeExtension<NexoraTokensExt>? other, double t) {
    if (other is! NexoraTokensExt) return this;
    return NexoraTokensExt(
      id: t < 0.5 ? id : other.id,
      name: t < 0.5 ? name : other.name,
      brightness: t < 0.5 ? brightness : other.brightness,
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t) ?? surfaceHigh,
      outline: Color.lerp(outline, other.outline, t) ?? outline,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accent2: Color.lerp(accent2, other.accent2, t) ?? accent2,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      pillRadius: pillRadius + (other.pillRadius - pillRadius) * t,
      cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
      sheetRadius: sheetRadius + (other.sheetRadius - sheetRadius) * t,
    );
  }
}
