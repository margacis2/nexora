import 'package:material_ui/material_ui.dart';

import '../../core/design/design_system.dart';

/// Backward-compatible token bridge delegating to [NexoraColors] & [NexoraShapes].
class NexoraTokens {
  const NexoraTokens._();

  static const Color primaryBlue = NexoraColors.primaryIndigo;
  static const Color secondaryBlue = NexoraColors.primaryViolet;
  static const Color primaryLightContainer = Color(0xFFE0E7FF);
  static const Color primaryDarkContainer = Color(0xFF1E1B4B);
  static const Color accentAmber = NexoraColors.accentCoral;
  static const Color accentTeal = NexoraColors.accentCyan;
  static const Color successGreen = NexoraColors.successLight;
  static const Color warningAmber = NexoraColors.warningLight;
  static const Color errorRed = NexoraColors.errorLight;

  static const Color darkBackground = NexoraColors.darkBackground;
  static const Color darkSurface = NexoraColors.darkSurface;
  static const Color darkSurfaceElevated = NexoraColors.darkSurfaceElevated;
  static const Color darkBorder = NexoraColors.darkBorder;
  static const Color darkTextPrimary = NexoraColors.darkTextPrimary;
  static const Color darkTextSecondary = NexoraColors.darkTextSecondary;

  static const Color lightBackground = NexoraColors.lightBackground;
  static const Color lightSurface = NexoraColors.lightSurface;
  static const Color lightSurfaceElevated = NexoraColors.lightSurfaceElevated;
  static const Color lightBorder = NexoraColors.lightBorder;
  static const Color lightTextPrimary = NexoraColors.lightTextPrimary;
  static const Color lightTextSecondary = NexoraColors.lightTextSecondary;

  static const double spaceXs = NexoraShapes.spaceXs;
  static const double spaceSm = NexoraShapes.spaceSm;
  static const double spaceMd = NexoraShapes.spaceMd;
  static const double spaceLg = NexoraShapes.spaceLg;
  static const double spaceXl = NexoraShapes.spaceXl;

  static const double radiusSm = NexoraShapes.radiusSm;
  static const double radiusMd = NexoraShapes.radiusMd;
  static const double radiusLg = NexoraShapes.radiusLg;

  static const double tabletBreakpoint = NexoraShapes.tabletBreakpoint;
  static const double maxContentWidth = NexoraShapes.maxContentWidth;
}

/// Builds NEXORA's custom Material 3 light and dark themes with bundled
/// typography, module palette extension, true-dark surfaces, and AA contrast.
class NexoraTheme {
  const NexoraTheme._();

  static ThemeData light({bool reduceMotion = false}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: NexoraColors.primaryIndigo,
      brightness: Brightness.light,
      primary: NexoraColors.primaryIndigo,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFE0E7FF),
      onPrimaryContainer: const Color(0xFF1E1B4B),
      secondary: NexoraColors.accentCyan,
      onSecondary: const Color(0xFF042F38),
      secondaryContainer: const Color(0xFFCFFAFE),
      onSecondaryContainer: const Color(0xFF083344),
      tertiary: NexoraColors.accentCoral,
      onTertiary: Colors.white,
      error: NexoraColors.errorLight,
      surface: NexoraColors.lightSurface,
      onSurface: NexoraColors.lightTextPrimary,
      onSurfaceVariant: NexoraColors.lightTextSecondary,
      surfaceContainerLowest: NexoraColors.lightBackground,
      surfaceContainerLow: NexoraColors.lightSurface,
      surfaceContainer: NexoraColors.lightSurfaceElevated,
      surfaceContainerHigh: NexoraColors.lightSurfaceHighest,
      outline: const Color(0xFF94A3B8),
      outlineVariant: NexoraColors.lightBorder,
    );

    return _buildTheme(
      scheme: scheme,
      moduleTheme: ModuleTheme.light(),
      scaffoldBg: NexoraColors.lightBackground,
      cardColor: NexoraColors.lightSurface,
      borderColor: NexoraColors.lightBorder,
      primaryText: NexoraColors.lightTextPrimary,
      secondaryText: NexoraColors.lightTextSecondary,
      reduceMotion: reduceMotion,
    );
  }

  static ThemeData dark({bool reduceMotion = false}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: NexoraColors.primaryIndigo,
      brightness: Brightness.dark,
      primary: NexoraColors.darkPrimary,
      onPrimary: NexoraColors.darkOnPrimary,
      primaryContainer: const Color(0xFF282461),
      onPrimaryContainer: const Color(0xFFE0E7FF),
      secondary: NexoraColors.darkSecondary,
      onSecondary: NexoraColors.darkOnSecondary,
      secondaryContainer: const Color(0xFF0B3B46),
      onSecondaryContainer: const Color(0xFFCFFAFE),
      tertiary: NexoraColors.darkTertiary,
      onTertiary: const Color(0xFF3B090C),
      error: NexoraColors.errorDark,
      surface: NexoraColors.darkSurface,
      onSurface: NexoraColors.darkTextPrimary,
      onSurfaceVariant: NexoraColors.darkTextSecondary,
      surfaceContainerLowest: NexoraColors.darkBackground,
      surfaceContainerLow: NexoraColors.darkSurface,
      surfaceContainer: NexoraColors.darkSurfaceElevated,
      surfaceContainerHigh: NexoraColors.darkSurfaceHighest,
      outline: const Color(0xFF475569),
      outlineVariant: NexoraColors.darkBorder,
    );

    return _buildTheme(
      scheme: scheme,
      moduleTheme: ModuleTheme.dark(),
      scaffoldBg: NexoraColors.darkBackground,
      cardColor: NexoraColors.darkSurface,
      borderColor: NexoraColors.darkBorder,
      primaryText: NexoraColors.darkTextPrimary,
      secondaryText: NexoraColors.darkTextSecondary,
      reduceMotion: reduceMotion,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required ModuleTheme moduleTheme,
    required Color scaffoldBg,
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required Color secondaryText,
    required bool reduceMotion,
  }) {
    final isDark = scheme.brightness == Brightness.dark;
    final textTheme = NexoraTypography.buildTextTheme(
      primaryText: primaryText,
      secondaryText: secondaryText,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: NexoraTypography.fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: textTheme,
      extensions: [moduleTheme],
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          TargetPlatform.android:
              NexoraMotion.androidTransition(reduceMotion: reduceMotion),
          TargetPlatform.windows:
              NexoraMotion.androidTransition(reduceMotion: reduceMotion),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: primaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: isDark ? 0 : 0.5,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: NexoraShapes.cardRadius,
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: NexoraShapes.sheetRadius),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: NexoraShapes.heroRadius),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: NexoraShapes.spaceMd,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NexoraShapes.radiusSm),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NexoraShapes.radiusSm),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NexoraShapes.radiusSm),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NexoraShapes.radiusSm),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 66,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: cardColor,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: NexoraShapes.chipRadius,
        ),
        side: BorderSide(color: borderColor),
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
