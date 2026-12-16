import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const ivory = Color(0xFFFAFAF8);
  static const evergreen = Color(0xFF003D05);
  static const flare = Color(0xFFFF4B00);

  static const surfaceLow = Color(0xFFF0F2EC);
  static const surfaceRaised = Color(0xFFE6EAE1);
  static const evergreenMuted = Color(0xFF365F3A);
  static const evergreenOutline = Color(0xFF769178);
  static const flareTint = Color(0xFFFFF0EB);
  static const flareOutline = Color(0xFFC43A00);
  static const evergreenTint = Color(0xFFDDE8DA);
}

abstract final class AppTheme {
  static ThemeData get light {
    const colors = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.evergreen,
      onPrimary: AppColors.ivory,
      primaryContainer: AppColors.evergreenTint,
      onPrimaryContainer: AppColors.evergreen,
      secondary: AppColors.evergreenMuted,
      onSecondary: AppColors.ivory,
      secondaryContainer: AppColors.surfaceRaised,
      onSecondaryContainer: AppColors.evergreen,
      tertiary: AppColors.flare,
      onTertiary: AppColors.ivory,
      tertiaryContainer: AppColors.flareTint,
      onTertiaryContainer: AppColors.flareOutline,
      error: AppColors.flare,
      onError: AppColors.ivory,
      errorContainer: AppColors.flareTint,
      onErrorContainer: AppColors.evergreen,
      surface: AppColors.ivory,
      onSurface: AppColors.evergreen,
      onSurfaceVariant: AppColors.evergreenMuted,
      outline: AppColors.evergreenOutline,
      outlineVariant: Color(0xFFCDD7C9),
      shadow: AppColors.evergreen,
      scrim: Color(0xB3003D05),
      inverseSurface: AppColors.evergreen,
      onInverseSurface: AppColors.ivory,
      inversePrimary: AppColors.ivory,
      surfaceTint: AppColors.evergreen,
      surfaceContainerLowest: AppColors.ivory,
      surfaceContainerLow: AppColors.surfaceLow,
      surfaceContainer: AppColors.surfaceRaised,
      surfaceContainerHigh: AppColors.surfaceRaised,
      surfaceContainerHighest: AppColors.evergreenTint,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: AppColors.ivory,
      canvasColor: AppColors.ivory,
      dividerColor: colors.outlineVariant,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.evergreen,
        foregroundColor: AppColors.ivory,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 68,
        titleTextStyle: TextStyle(
          color: AppColors.ivory,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFCDD7C9)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.evergreen,
          foregroundColor: AppColors.ivory,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.evergreen,
          minimumSize: const Size(64, 52),
          side: const BorderSide(color: AppColors.evergreen, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.evergreen,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.evergreenOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFCDD7C9)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.evergreen, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.evergreenMuted),
        hintStyle: const TextStyle(color: AppColors.evergreenMuted),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.evergreen,
        linearTrackColor: AppColors.surfaceRaised,
        circularTrackColor: AppColors.surfaceRaised,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.ivory
              : AppColors.evergreenMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.evergreen
              : AppColors.surfaceRaised,
        ),
        trackOutlineColor: WidgetStateProperty.all(AppColors.evergreenOutline),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.evergreen,
        contentTextStyle: TextStyle(color: AppColors.ivory),
        actionTextColor: AppColors.ivory,
        behavior: SnackBarBehavior.floating,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          color: AppColors.evergreen,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.8,
        ),
        displayMedium: TextStyle(
          color: AppColors.evergreen,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.2,
        ),
        headlineSmall: TextStyle(
          color: AppColors.evergreen,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.4,
        ),
        titleLarge: TextStyle(
          color: AppColors.evergreen,
          fontWeight: FontWeight.w800,
        ),
        titleMedium: TextStyle(
          color: AppColors.evergreen,
          fontWeight: FontWeight.w800,
        ),
        bodyLarge: TextStyle(color: AppColors.evergreen, height: 1.35),
        bodyMedium: TextStyle(color: AppColors.evergreen, height: 1.4),
        bodySmall: TextStyle(color: AppColors.evergreenMuted, height: 1.35),
        labelLarge: TextStyle(
          color: AppColors.evergreen,
          fontWeight: FontWeight.w800,
        ),
        labelMedium: TextStyle(
          color: AppColors.evergreen,
          fontWeight: FontWeight.w800,
        ),
        labelSmall: TextStyle(
          color: AppColors.evergreenMuted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
