import 'package:material_ui/material_ui.dart';

/// Typographic scale built on the single bundled Latin subset of
/// Plus Jakarta Sans (`assets/fonts/PlusJakartaSans-Latin.ttf`).
class NexoraTypography {
  const NexoraTypography._();

  static const String fontFamily = 'PlusJakartaSans';

  static TextTheme buildTextTheme({
    required Color primaryText,
    required Color secondaryText,
  }) {
    const base = TextTheme(
      displaySmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 32,
        height: 1.18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 26,
        height: 1.22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.45,
      ),
      headlineSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 19,
        height: 1.28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        height: 1.32,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      titleSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        height: 1.35,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        height: 1.48,
        fontWeight: FontWeight.w400,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13.5,
        height: 1.45,
        fontWeight: FontWeight.w400,
      ),
      bodySmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w400,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13.5,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 11.5,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 10.5,
        height: 1.15,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.35,
      ),
    );

    return base.copyWith(
      displaySmall: base.displaySmall!.copyWith(color: primaryText),
      headlineMedium: base.headlineMedium!.copyWith(color: primaryText),
      headlineSmall: base.headlineSmall!.copyWith(color: primaryText),
      titleLarge: base.titleLarge!.copyWith(color: primaryText),
      titleMedium: base.titleMedium!.copyWith(color: primaryText),
      titleSmall: base.titleSmall!.copyWith(color: primaryText),
      bodyLarge: base.bodyLarge!.copyWith(color: primaryText),
      bodyMedium: base.bodyMedium!.copyWith(color: secondaryText),
      bodySmall: base.bodySmall!.copyWith(color: secondaryText),
      labelLarge: base.labelLarge!.copyWith(color: primaryText),
      labelMedium: base.labelMedium!.copyWith(color: secondaryText),
      labelSmall: base.labelSmall!.copyWith(color: secondaryText),
    );
  }
}
