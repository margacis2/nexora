import 'package:material_ui/material_ui.dart';

/// Spacing rhythm, 20–24 dp radii, 1 px dark hairline borders, and soft tonal depth.
class NexoraShapes {
  const NexoraShapes._();

  // 4/8 dp spacing rhythm
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;

  // Responsive layout breakpoints
  static const double tabletBreakpoint = 600;
  static const double maxContentWidth = 1080;

  // Component radii (20–24 dp primary cards)
  static const double radiusXs = 8;
  static const double radiusSm = 14;
  static const double radiusMd = 20;
  static const double radiusLg = 22;
  static const double radiusXl = 24;
  static const double radiusPill = 999;

  static BorderRadius get cardRadius => BorderRadius.circular(radiusLg);
  static BorderRadius get heroRadius => BorderRadius.circular(radiusXl);
  static BorderRadius get tileRadius => BorderRadius.circular(radiusMd);
  static BorderRadius get sheetRadius => const BorderRadius.vertical(
        top: Radius.circular(radiusXl),
      );
  static BorderRadius get chipRadius => BorderRadius.circular(radiusSm);

  static List<BoxShadow> softShadow(Brightness brightness, {Color? tint}) {
    if (brightness == Brightness.dark) {
      return [
        BoxShadow(
          color: (tint ?? Colors.black).withValues(alpha: 0.24),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ];
    }
    return [
      BoxShadow(
        color: (tint ?? const Color(0xFF1E293B)).withValues(alpha: 0.06),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ];
  }
}
