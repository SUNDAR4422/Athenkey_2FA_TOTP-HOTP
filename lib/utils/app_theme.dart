// lib/utils/app_theme.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ========== DESIGN TOKENS ==========

  // Border Radius
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 20.0;
  static const double radiusFull = 999.0;

  // Spacing
  static const double spaceXSmall = 4.0;
  static const double spaceSmall = 8.0;
  static const double spaceMedium = 16.0;
  static const double spaceLarge = 24.0;
  static const double spaceXLarge = 32.0;

  // Elevation
  static const double elevationNone = 0.0;
  static const double elevationLow = 2.0;
  static const double elevationMedium = 4.0;
  static const double elevationHigh = 8.0;

  // Icon Sizes
  static const double iconSmall = 20.0;
  static const double iconMedium = 24.0;
  static const double iconLarge = 32.0;
  static const double iconXLarge = 48.0;

  // ========== LIGHT THEME ==========

  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,

    colorScheme: const ColorScheme.light(
      primary: Color(0xFF0052D4),
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFD6E3FF),
      onPrimaryContainer: Color(0xFF001C3A),

      secondary: Color(0xFF007BFF),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFDDE1FF),
      onSecondaryContainer: Color(0xFF001551),

      tertiary: Color(0xFF6750A4),
      onTertiary: Colors.white,

      error: Color(0xFFD32F2F),
      onError: Colors.white,
      errorContainer: Color(0xFFF9DEDC),
      onErrorContainer: Color(0xFF410E0B),

      surface: Colors.white,
      onSurface: Color(0xFF1F2937),
      surfaceVariant: Color(0xFFF5F7FA),
      onSurfaceVariant: Color(0xFF6B7280),

      outline: Color(0xFFD1D5DB),
      outlineVariant: Color(0xFFE5E7EB),

      shadow: Color(0x1A000000),
      scrim: Color(0x80000000),
    ),

    textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme).copyWith(
      displayLarge: GoogleFonts.inter(fontSize: 57, fontWeight: FontWeight.w400, letterSpacing: -0.25),
      displayMedium: GoogleFonts.inter(fontSize: 45, fontWeight: FontWeight.w400),
      displaySmall: GoogleFonts.inter(fontSize: 36, fontWeight: FontWeight.w400),
      headlineLarge: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w600),
      headlineMedium: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w600),
      headlineSmall: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w600),
      titleLarge: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w600),
      titleMedium: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
      titleSmall: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      bodyLarge: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w400),
      bodyMedium: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400),
      bodySmall: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w400),
      labelLarge: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      labelMedium: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
      labelSmall: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600),
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFF5F7FA),
      foregroundColor: Color(0xFF1F2937),
      elevation: elevationNone,
      scrolledUnderElevation: elevationLow,
      surfaceTintColor: Color(0xFFE0E0E0),
      centerTitle: false,
    ),

    cardTheme: CardThemeData(
      elevation: elevationLow,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shadowColor: const Color(0x0D000000),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusMedium),
        side: const BorderSide(color: Color(0xFFD1D5DB), width: 1),
      ),
      margin: const EdgeInsets.symmetric(horizontal: spaceMedium, vertical: spaceSmall),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0052D4),
        foregroundColor: Colors.white,
        elevation: elevationNone,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
        padding: const EdgeInsets.symmetric(horizontal: spaceLarge, vertical: 14),
        textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
        padding: const EdgeInsets.symmetric(horizontal: spaceLarge, vertical: 14),
        textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
        padding: const EdgeInsets.symmetric(horizontal: spaceLarge, vertical: 14),
        textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
        side: const BorderSide(color: Color(0xFF0052D4), width: 1.5),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSmall)),
        padding: const EdgeInsets.symmetric(horizontal: spaceMedium, vertical: spaceSmall),
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),

    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: const Color(0xFF0052D4),
      foregroundColor: Colors.white,
      elevation: elevationMedium,
      highlightElevation: elevationHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusMedium),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: false,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
        borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
        borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
        borderSide: const BorderSide(color: Color(0xFF0052D4), width: 2.0),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
        borderSide: const BorderSide(color: Color(0xFFD32F2F)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
        borderSide: const BorderSide(color: Color(0xFFD32F2F), width: 2.0),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: spaceMedium, vertical: 14),
    ),

    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusXLarge)),
      elevation: elevationHigh,
      backgroundColor: Colors.white,
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
      contentTextStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white),
    ),

    bottomAppBarTheme: const BottomAppBarThemeData(
      color: Colors.white,
      elevation: elevationHigh,
      surfaceTintColor: Color(0xFFF5F7FA),
    ),

    dividerTheme: const DividerThemeData(
      color: Color(0xFFE5E7EB),
      thickness: 1,
      space: 1,
    ),

    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) return const Color(0xFF0052D4);
        return const Color(0xFFD1D5DB);
      }),
      trackColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) return const Color(0xFF0052D4).withOpacity(0.5);
        return const Color(0xFFE5E7EB);
      }),
    ),
  );

  // ========== DARK THEME ==========

  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,

    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF64B5F6),
      onPrimary: Color(0xFF121212),
      primaryContainer: Color(0xFF004A77),
      onPrimaryContainer: Color(0xFFD6E3FF),

      secondary: Color(0xFF82B1FF),
      onSecondary: Color(0xFF121212),
      secondaryContainer: Color(0xFF003C6B),
      onSecondaryContainer: Color(0xFFDDE1FF),

      tertiary: Color(0xFFCFBCFF),
      onTertiary: Color(0xFF121212),

      error: Color(0xFFEF9A9A),
      onError: Color(0xFF121212),
      errorContainer: Color(0xFF93000A),
      onErrorContainer: Color(0xFFFFDAD6),

      surface: Color(0xFF1E1E1E),
      onSurface: Color(0xFFE5E7EB),
      surfaceVariant: Color(0xFF2D2D2D),
      onSurfaceVariant: Color(0xFF9CA3AF),

      outline: Color(0xFF4B5563),
      outlineVariant: Color(0xFF374151),

      shadow: Color(0x80000000),
      scrim: Color(0xCC000000),
    ),

    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
      displayLarge: GoogleFonts.inter(fontSize: 57, fontWeight: FontWeight.w400, letterSpacing: -0.25, color: const Color(0xFFE5E7EB)),
      displayMedium: GoogleFonts.inter(fontSize: 45, fontWeight: FontWeight.w400, color: const Color(0xFFE5E7EB)),
      displaySmall: GoogleFonts.inter(fontSize: 36, fontWeight: FontWeight.w400, color: const Color(0xFFE5E7EB)),
      headlineLarge: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w600, color: const Color(0xFFE5E7EB)),
      headlineMedium: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w600, color: const Color(0xFFE5E7EB)),
      headlineSmall: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w600, color: const Color(0xFFE5E7EB)),
      titleLarge: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w600, color: const Color(0xFFE5E7EB)),
      titleMedium: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: const Color(0xFFE5E7EB)),
      titleSmall: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFFE5E7EB)),
      bodyLarge: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w400, color: const Color(0xFFE5E7EB)),
      bodyMedium: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400, color: const Color(0xFFE5E7EB)),
      bodySmall: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w400, color: const Color(0xFF9CA3AF)),
      labelLarge: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFFE5E7EB)),
      labelMedium: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFFE5E7EB)),
      labelSmall: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF9CA3AF)),
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF121212),
      foregroundColor: Color(0xFFE5E7EB),
      elevation: elevationNone,
      scrolledUnderElevation: elevationLow,
      surfaceTintColor: Color(0xFF303030),
      centerTitle: false,
    ),

    cardTheme: CardThemeData(
      elevation: elevationLow,
      color: const Color(0xFF2D2D2D),
      surfaceTintColor: Colors.transparent,
      shadowColor: const Color(0x40000000),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusMedium),
        side: const BorderSide(color: Color(0xFF4B5563), width: 1),
      ),
      margin: const EdgeInsets.symmetric(horizontal: spaceMedium, vertical: spaceSmall),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF64B5F6),
        foregroundColor: const Color(0xFF121212),
        elevation: elevationNone,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
        padding: const EdgeInsets.symmetric(horizontal: spaceLarge, vertical: 14),
        textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
        padding: const EdgeInsets.symmetric(horizontal: spaceLarge, vertical: 14),
        textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
        padding: const EdgeInsets.symmetric(horizontal: spaceLarge, vertical: 14),
        textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
        side: const BorderSide(color: Color(0xFF64B5F6), width: 1.5),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSmall)),
        padding: const EdgeInsets.symmetric(horizontal: spaceMedium, vertical: spaceSmall),
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),

    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: const Color(0xFF64B5F6),
      foregroundColor: const Color(0xFF121212),
      elevation: elevationMedium,
      highlightElevation: elevationHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusMedium),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: false,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
        borderSide: const BorderSide(color: Color(0xFF4B5563)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
        borderSide: const BorderSide(color: Color(0xFF4B5563)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
        borderSide: const BorderSide(color: Color(0xFF64B5F6), width: 2.0),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
        borderSide: const BorderSide(color: Color(0xFFEF9A9A)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
        borderSide: const BorderSide(color: Color(0xFFEF9A9A), width: 2.0),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: spaceMedium, vertical: 14),
    ),

    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusXLarge)),
      elevation: elevationHigh,
      backgroundColor: const Color(0xFF2D2D2D),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
      backgroundColor: const Color(0xFF2D2D2D),
      contentTextStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white),
    ),

    bottomAppBarTheme: const BottomAppBarThemeData(
      color: Color(0xFF2D2D2D),
      elevation: elevationHigh,
    ),

    dividerTheme: const DividerThemeData(
      color: Color(0xFF374151),
      thickness: 1,
      space: 1,
    ),

    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) return const Color(0xFF64B5F6);
        return const Color(0xFF4B5563);
      }),
      trackColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) return const Color(0xFF64B5F6).withOpacity(0.5);
        return const Color(0xFF374151);
      }),
    ),
  );
}