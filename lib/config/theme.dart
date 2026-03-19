import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ─── Colores principales ───
  static const Color primaryDark = Color(0xFF0D1B2A);
  static const Color primaryMid = Color(0xFF1B2838);
  static const Color accentOrange = Color(0xFFFF6B35);
  static const Color accentOrangeLight = Color(0xFFFF8F66);
  static const Color confirmGreen = Color(0xFF2ECC71);
  static const Color confirmGreenDark = Color(0xFF27AE60);
  static const Color alertYellow = Color(0xFFFFD700);
  static const Color alertRed = Color(0xFFE74C3C);
  static const Color cardDark = Color(0xFF1E3044);
  static const Color cardLight = Color(0xFF243B53);
  static const Color surfaceLight = Color(0xFF2C4A66);
  static const Color textWhite = Color(0xFFFFFFFF);
  static const Color textLight = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF8899AA);

  // ─── Gradientes ───
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0D1B2A), Color(0xFF1B3A5C)],
  );

  static const LinearGradient orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF6B35), Color(0xFFFF8F66)],
  );

  static const LinearGradient greenGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2ECC71), Color(0xFF27AE60)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E3044), Color(0xFF243B53)],
  );

  // ─── Sombras ───
  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.3),
      blurRadius: 15,
      offset: const Offset(0, 5),
    ),
  ];

  static List<BoxShadow> glowOrange = [
    BoxShadow(
      color: accentOrange.withValues(alpha: 0.4),
      blurRadius: 20,
      offset: const Offset(0, 5),
    ),
  ];

  static List<BoxShadow> glowGreen = [
    BoxShadow(
      color: confirmGreen.withValues(alpha: 0.4),
      blurRadius: 20,
      offset: const Offset(0, 5),
    ),
  ];

  // ─── Bordes ───
  static BorderRadius cardRadius = BorderRadius.circular(20);
  static BorderRadius buttonRadius = BorderRadius.circular(16);
  static BorderRadius inputRadius = BorderRadius.circular(14);

  // ─── Tipografía ───
  static TextStyle heading1 = GoogleFonts.outfit(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    color: textWhite,
    letterSpacing: -0.5,
  );

  static TextStyle heading2 = GoogleFonts.outfit(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: textWhite,
  );

  static TextStyle heading3 = GoogleFonts.outfit(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: textWhite,
  );

  static TextStyle bodyLarge = GoogleFonts.outfit(
    fontSize: 20,
    fontWeight: FontWeight.w400,
    color: textWhite,
  );

  static TextStyle bodyMedium = GoogleFonts.outfit(
    fontSize: 18,
    fontWeight: FontWeight.w400,
    color: textLight,
  );

  static TextStyle buttonText = GoogleFonts.outfit(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: textWhite,
    letterSpacing: 0.5,
  );

  static TextStyle labelText = GoogleFonts.outfit(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: textMuted,
  );

  static TextStyle captionText = GoogleFonts.outfit(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: textMuted,
  );

  // ─── ThemeData ───
  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: primaryDark,
    primaryColor: accentOrange,
    colorScheme: const ColorScheme.dark(
      primary: accentOrange,
      secondary: confirmGreen,
      surface: cardDark,
    ),
    textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: heading2,
      iconTheme: const IconThemeData(color: textWhite, size: 28),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: accentOrange,
      foregroundColor: textWhite,
      elevation: 8,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardDark,
      border: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      hintStyle: bodyMedium.copyWith(color: textMuted),
      labelStyle: bodyMedium,
    ),
  );

  static const Color backgroundLight = Color(0xFFF5F7FA);
  static const Color textMainLight = Color(0xFF1E293B);
  static const Color textMutedLight = Color(0xFF64748B);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE2E8F0);

  static ThemeData get lightTheme => ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: backgroundLight,
    primaryColor: accentOrange,
    colorScheme: const ColorScheme.light(
      primary: accentOrange,
      secondary: confirmGreen,
      surface: cardWhite,
      onSurface: textMainLight,
    ),
    textTheme: GoogleFonts.outfitTextTheme(ThemeData.light().textTheme)
        .copyWith(
          displayLarge: heading1.copyWith(color: textMainLight),
          displayMedium: heading2.copyWith(color: textMainLight),
          displaySmall: heading3.copyWith(color: textMainLight),
          bodyLarge: bodyLarge.copyWith(color: textMainLight),
          bodyMedium: bodyMedium.copyWith(color: textMutedLight),
          labelLarge: buttonText.copyWith(color: textWhite),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: heading2.copyWith(color: textMainLight),
      iconTheme: const IconThemeData(color: textMainLight, size: 28),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: accentOrange,
      foregroundColor: textWhite,
      elevation: 8,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF1F5F9),
      border: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: const BorderSide(color: borderLight),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      hintStyle: bodyMedium.copyWith(color: textMutedLight),
      labelStyle: bodyMedium.copyWith(color: textMainLight),
    ),
  );

  // ─── TEMAS DE ALTO CONTRASTE ───
  static ThemeData get highContrastDarkTheme => darkTheme.copyWith(
    scaffoldBackgroundColor: Colors.black,
    colorScheme: const ColorScheme.dark(
      primary: accentOrange,
      secondary: confirmGreen,
      surface: Colors.black,
    ),
    appBarTheme: darkTheme.appBarTheme.copyWith(
      backgroundColor: Colors.black,
    ),
    inputDecorationTheme: darkTheme.inputDecorationTheme.copyWith(
      fillColor: const Color(0xFF111111),
      border: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: const BorderSide(color: Colors.white, width: 2),
      ),
    ),
    textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme).copyWith(
      displayLarge: heading1.copyWith(color: Colors.white, fontWeight: FontWeight.w900),
      displayMedium: heading2.copyWith(color: Colors.white, fontWeight: FontWeight.w900),
      displaySmall: heading3.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
      bodyLarge: bodyLarge.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
      bodyMedium: bodyMedium.copyWith(color: Colors.white70, fontWeight: FontWeight.w600),
    ),
  );

  static ThemeData get highContrastLightTheme => lightTheme.copyWith(
    scaffoldBackgroundColor: Colors.white,
    colorScheme: const ColorScheme.light(
      primary: accentOrange,
      secondary: confirmGreen,
      surface: Colors.white,
      onSurface: Colors.black,
    ),
    appBarTheme: lightTheme.appBarTheme.copyWith(
      backgroundColor: Colors.white,
    ),
    inputDecorationTheme: lightTheme.inputDecorationTheme.copyWith(
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: const BorderSide(color: Colors.black, width: 2),
      ),
    ),
    textTheme: GoogleFonts.outfitTextTheme(ThemeData.light().textTheme).copyWith(
      displayLarge: heading1.copyWith(color: Colors.black, fontWeight: FontWeight.w900),
      displayMedium: heading2.copyWith(color: Colors.black, fontWeight: FontWeight.w900),
      displaySmall: heading3.copyWith(color: Colors.black, fontWeight: FontWeight.w800),
      bodyLarge: bodyLarge.copyWith(color: Colors.black, fontWeight: FontWeight.bold),
      bodyMedium: bodyMedium.copyWith(color: Colors.black87, fontWeight: FontWeight.w600),
    ),
  );
}
