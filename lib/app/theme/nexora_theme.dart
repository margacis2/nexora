import 'package:material_ui/material_ui.dart';

/// Semantic design tokens for NEXORA across light and dark modes.
class NexoraTokens {
  const NexoraTokens._();

  // Brand & accent palette
  static const Color primaryBlue = Color(0xFF2563EB);
  static const Color secondaryBlue = Color(0xFF3B82F6);
  static const Color primaryLightContainer = Color(0xFFDBEAFE);
  static const Color primaryDarkContainer = Color(0xFF1E3A8A);
  static const Color accentAmber = Color(0xFFEA580C);
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color successGreen = Color(0xFF16A34A);
  static const Color warningAmber = Color(0xFFD97706);
  static const Color errorRed = Color(0xFFDC2626);

  // Dark surface hierarchy (contrast >= 4.5:1 verified)
  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkSurfaceElevated = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);

  // Light surface hierarchy (contrast >= 4.5:1 verified)
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  // 4/8dp spacing rhythm
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;

  static const double radiusSm = 10;
  static const double radiusMd = 16;
  static const double radiusLg = 22;

  static const double tabletBreakpoint = 600;
  static const double maxContentWidth = 1080;
}

/// Builds NEXORA's Material 3 light and dark themes.
class NexoraTheme {
  const NexoraTheme._();

  static ThemeData light({bool reduceMotion = false}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: NexoraTokens.primaryBlue,
      brightness: Brightness.light,
      primary: NexoraTokens.primaryBlue,
      onPrimary: Colors.white,
      secondary: NexoraTokens.accentTeal,
      onSecondary: Colors.white,
      tertiary: NexoraTokens.accentAmber,
      error: NexoraTokens.errorRed,
      surface: NexoraTokens.lightSurface,
      onSurface: NexoraTokens.lightTextPrimary,
      surfaceContainerLowest: NexoraTokens.lightBackground,
      surfaceContainerLow: NexoraTokens.lightSurface,
      surfaceContainer: NexoraTokens.lightSurfaceElevated,
      surfaceContainerHigh: const Color(0xFFE2E8F0),
      outlineVariant: NexoraTokens.lightBorder,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: NexoraTokens.lightBackground,
      cardColor: NexoraTokens.lightSurface,
      borderColor: NexoraTokens.lightBorder,
      secondaryText: NexoraTokens.lightTextSecondary,
      reduceMotion: reduceMotion,
    );
  }

  static ThemeData dark({bool reduceMotion = false}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: NexoraTokens.primaryBlue,
      brightness: Brightness.dark,
      primary: const Color(0xFF60A5FA),
      onPrimary: const Color(0xFF0A192F),
      secondary: const Color(0xFF2DD4BF),
      onSecondary: const Color(0xFF042F2E),
      tertiary: const Color(0xFFFB923C),
      error: const Color(0xFFF87171),
      surface: NexoraTokens.darkSurface,
      onSurface: NexoraTokens.darkTextPrimary,
      surfaceContainerLowest: NexoraTokens.darkBackground,
      surfaceContainerLow: NexoraTokens.darkSurface,
      surfaceContainer: NexoraTokens.darkSurfaceElevated,
      surfaceContainerHigh: const Color(0xFF273549),
      outlineVariant: NexoraTokens.darkBorder,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: NexoraTokens.darkBackground,
      cardColor: NexoraTokens.darkSurface,
      borderColor: NexoraTokens.darkBorder,
      secondaryText: NexoraTokens.darkTextSecondary,
      reduceMotion: reduceMotion,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color cardColor,
    required Color borderColor,
    required Color secondaryText,
    required bool reduceMotion,
  }) {
    final baseText = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
    ).textTheme;

    final textTheme = baseText.copyWith(
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: scheme.onSurface,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        height: 1.45,
        color: scheme.onSurface,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        height: 1.45,
        color: secondaryText,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: textTheme,
      pageTransitionsTheme: reduceMotion
          ? const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
                TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
              },
            )
          : const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
              },
            ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NexoraTokens.radiusMd),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: NexoraTokens.spaceMd,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NexoraTokens.radiusSm),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NexoraTokens.radiusSm),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NexoraTokens.radiusSm),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        indicatorColor: scheme.primary.withValues(alpha: 0.14),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 68,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: cardColor,
        indicatorColor: scheme.primary.withValues(alpha: 0.14),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NexoraTokens.radiusSm),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
