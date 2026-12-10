import 'package:material_ui/material_ui.dart';

import 'nexora_colors.dart';

/// Shared brand, dashboard hero, and module header gradients.
class NexoraGradients {
  const NexoraGradients._();

  /// Primary NEXORA identity gradient (#4F46E5 -> #7C3AED).
  static const LinearGradient brandPrimary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      NexoraColors.primaryIndigo,
      NexoraColors.primaryViolet,
    ],
  );

  /// Rich aurora gradient blending indigo, violet, and cyan accent.
  static const LinearGradient brandAurora = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      NexoraColors.primaryIndigo,
      NexoraColors.primaryViolet,
      NexoraColors.accentCyan,
    ],
  );

  /// Subtle tinted surface gradient for the Home hero banner.
  static LinearGradient heroBanner(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF1E1B4B),
          Color(0xFF1A1438),
          Color(0xFF0E2235),
        ],
      );
    }
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFF4F46E5),
        Color(0xFF7C3AED),
        Color(0xFF0891B2),
      ],
    );
  }

  /// Module app-bar gradient tint preserving clean surface contrast.
  static LinearGradient moduleHeaderTint(
    ModulePalette palette,
    Brightness brightness,
  ) {
    final isDark = brightness == Brightness.dark;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        palette.accent.withValues(alpha: isDark ? 0.28 : 0.16),
        palette.secondary.withValues(alpha: isDark ? 0.14 : 0.08),
        Colors.transparent,
      ],
    );
  }
}
