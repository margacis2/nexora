import 'package:material_ui/material_ui.dart';

/// Semantic color tokens & hand-tuned light/dark brand palette for NEXORA.
class NexoraColors {
  const NexoraColors._();

  // Brand identity
  static const Color primaryIndigo = Color(0xFF4F46E5);
  static const Color primaryViolet = Color(0xFF7C3AED);
  static const Color accentCyan = Color(0xFF06B6D4);
  static const Color accentCoral = Color(0xFFFF6B6B);

  // Adaptive primary shades for WCAG AA contrast on light/dark surfaces
  static const Color darkPrimary = Color(0xFF818CF8);
  static const Color darkOnPrimary = Color(0xFF0F0B3A);
  static const Color darkSecondary = Color(0xFF22D3EE);
  static const Color darkOnSecondary = Color(0xFF042F38);
  static const Color darkTertiary = Color(0xFFFF8585);

  // True-dark surfaces
  static const Color darkBackground = Color(0xFF0B0D14);
  static const Color darkSurface = Color(0xFF141826);
  static const Color darkSurfaceElevated = Color(0xFF1B2134);
  static const Color darkSurfaceHighest = Color(0xFF232B42);
  static const Color darkBorder = Color(0xFF262E45);
  static const Color darkTextPrimary = Color(0xFFF4F6FB);
  static const Color darkTextSecondary = Color(0xFFA9B4CE);

  // Light surfaces
  static const Color lightBackground = Color(0xFFF6F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEEF1F8);
  static const Color lightSurfaceHighest = Color(0xFFE3E7F2);
  static const Color lightBorder = Color(0xFFDDE3F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  // Semantic colors (AA contrast verified against surface colors)
  static const Color successLight = Color(0xFF15803D);
  static const Color successDark = Color(0xFF4ADE80);
  static const Color warningLight = Color(0xFFB45309);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color errorLight = Color(0xFFDC2626);
  static const Color errorDark = Color(0xFFF87171);
  static const Color infoLight = Color(0xFF0284C7);
  static const Color infoDark = Color(0xFF38BDF8);

  static Color success(Brightness b) =>
      b == Brightness.dark ? successDark : successLight;
  static Color warning(Brightness b) =>
      b == Brightness.dark ? warningDark : warningLight;
  static Color error(Brightness b) =>
      b == Brightness.dark ? errorDark : errorLight;
  static Color info(Brightness b) =>
      b == Brightness.dark ? infoDark : infoLight;
}

/// Visual accent palette assigned to each built-in NEXORA module.
@immutable
class ModulePalette {
  const ModulePalette({
    required this.id,
    required this.accent,
    required this.secondary,
    required this.containerTint,
    required this.onAccent,
  });

  final String id;
  final Color accent;
  final Color secondary;
  final Color containerTint;
  final Color onAccent;

  LinearGradient get headerGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent, secondary],
      );

  ModulePalette lerp(ModulePalette other, double t) {
    return ModulePalette(
      id: t < 0.5 ? id : other.id,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      secondary: Color.lerp(secondary, other.secondary, t) ?? secondary,
      containerTint:
          Color.lerp(containerTint, other.containerTint, t) ?? containerTint,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
    );
  }
}

/// Exposes per-module accent colors & gradients cleanly via `ThemeData.extension`.
@immutable
class ModuleTheme extends ThemeExtension<ModuleTheme> {
  const ModuleTheme({
    required this.palettes,
    required this.fallback,
  });

  final Map<String, ModulePalette> palettes;
  final ModulePalette fallback;

  static ModuleTheme of(BuildContext context) {
    final ext = Theme.of(context).extension<ModuleTheme>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark() : light();
  }

  /// Resolves a module palette by canonical id (`pdf_tools`, `browser`, etc.) or alias.
  ModulePalette paletteFor(String moduleId) {
    final key = _aliases[moduleId] ?? moduleId;
    return palettes[key] ?? fallback;
  }

  static const Map<String, String> _aliases = {
    'store': 'miniapp_store',
    'miniapps': 'miniapp_store',
    'swap': 'converter',
    'pdf': 'pdf_tools',
    'image': 'image_editor',
    'photo': 'image_editor',
    'calc': 'calculator',
    'files': 'file_manager',
    'folder': 'file_manager',
    'media': 'media_center',
    'play': 'media_center',
    'docs': 'documents',
    'doc': 'documents',
    'chat': 'communication',
    'ai': 'ai_center',
    'map': 'maps',
    'receipt': 'expenses',
    'widgets': 'miniapp_store',
  };

  static ModuleTheme light() => _build(Brightness.light);
  static ModuleTheme dark() => _build(Brightness.dark);

  static ModuleTheme _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    ModulePalette p(String id, Color lightAccent, Color darkAccent, Color sec) {
      final accent = isDark ? darkAccent : lightAccent;
      return ModulePalette(
        id: id,
        accent: accent,
        secondary: sec,
        containerTint: accent.withValues(alpha: isDark ? 0.18 : 0.12),
        onAccent: isDark ? const Color(0xFF080A14) : Colors.white,
      );
    }

    final map = <String, ModulePalette>{
      // Converter = teal (5.4:1 vs white)
      'converter': p(
        'converter',
        const Color(0xFF0F766E),
        const Color(0xFF2DD4BF),
        const Color(0xFF06B6D4),
      ),
      // PDF = red-orange (5.18:1 vs white)
      'pdf_tools': p(
        'pdf_tools',
        const Color(0xFFC2410C),
        const Color(0xFFFB923C),
        const Color(0xFFEA580C),
      ),
      // Image Editor = pink (4.63:1 vs white)
      'image_editor': p(
        'image_editor',
        const Color(0xFFBE185D),
        const Color(0xFFF472B6),
        const Color(0xFFEC4899),
      ),
      // Browser = blue (5.17:1 vs white)
      'browser': p(
        'browser',
        const Color(0xFF1D4ED8),
        const Color(0xFF60A5FA),
        const Color(0xFF0284C7),
      ),
      // Calendar = green (5.13:1 vs white)
      'calendar': p(
        'calendar',
        const Color(0xFF15803D),
        const Color(0xFF4ADE80),
        const Color(0xFF10B981),
      ),
      // Calculator = amber (5.02:1 vs white)
      'calculator': p(
        'calculator',
        const Color(0xFFB45309),
        const Color(0xFFFBBF24),
        const Color(0xFFF59E0B),
      ),
      // Notes = yellow-ochre (4.9:1 vs white)
      'notes': p(
        'notes',
        const Color(0xFFA16207),
        const Color(0xFFFACC15),
        const Color(0xFFEAB308),
      ),
      // Expenses = emerald (5.48:1 vs white)
      'expenses': p(
        'expenses',
        const Color(0xFF047857),
        const Color(0xFF34D399),
        const Color(0xFF10B981),
      ),
      // Files = sky (5.05:1 vs white)
      'file_manager': p(
        'file_manager',
        const Color(0xFF0369A1),
        const Color(0xFF38BDF8),
        const Color(0xFF06B6D4),
      ),
      // Media = purple (5.25:1 vs white)
      'media_center': p(
        'media_center',
        const Color(0xFF7E22CE),
        const Color(0xFFC084FC),
        const Color(0xFF9333EA),
      ),
      // Documents = indigo (5.9:1 vs white)
      'documents': p(
        'documents',
        const Color(0xFF4338CA),
        const Color(0xFF818CF8),
        const Color(0xFF6366F1),
      ),
      // Communication = cyan (5.36:1 vs white)
      'communication': p(
        'communication',
        const Color(0xFF0E7490),
        const Color(0xFF22D3EE),
        const Color(0xFF06B6D4),
      ),
      // AI = violet (5.7:1 vs white)
      'ai_center': p(
        'ai_center',
        const Color(0xFF6D28D9),
        const Color(0xFFA78BFA),
        const Color(0xFF8B5CF6),
      ),
      // Maps = lime (5.1:1 vs white)
      'maps': p(
        'maps',
        const Color(0xFF4D7C0F),
        const Color(0xFFA3E635),
        const Color(0xFF84CC16),
      ),
      // Mini-App Store = brand indigo -> coral highlight
      'miniapp_store': p(
        'miniapp_store',
        NexoraColors.primaryIndigo,
        NexoraColors.darkPrimary,
        NexoraColors.accentCoral,
      ),
    };

    return ModuleTheme(
      palettes: map,
      fallback: map['miniapp_store']!,
    );
  }

  @override
  ModuleTheme copyWith({
    Map<String, ModulePalette>? palettes,
    ModulePalette? fallback,
  }) {
    return ModuleTheme(
      palettes: palettes ?? this.palettes,
      fallback: fallback ?? this.fallback,
    );
  }

  @override
  ModuleTheme lerp(ThemeExtension<ModuleTheme>? other, double t) {
    if (other is! ModuleTheme) return this;
    final merged = <String, ModulePalette>{};
    for (final entry in palettes.entries) {
      final otherP = other.palettes[entry.key];
      merged[entry.key] =
          otherP == null ? entry.value : entry.value.lerp(otherP, t);
    }
    return ModuleTheme(
      palettes: merged,
      fallback: fallback.lerp(other.fallback, t),
    );
  }
}
