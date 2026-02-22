import 'package:flutter/material.dart';

/// Apple visionOS-inspired Liquid Glass Theme
class AppTheme {
  // ─── Color Palette — Deep Space ───────────────────────────────────
  static const Color primaryDeep   = Color(0xFF04040F);
  static const Color primaryDark   = Color(0xFF0A0A1E);
  static const Color primaryMid    = Color(0xFF0F0F28);

  // Apple system accent palette
  static const Color accentBlue    = Color(0xFF0A84FF); // iOS blue
  static const Color accentPurple  = Color(0xFFBF5AF2); // iOS purple
  static const Color accentPink    = Color(0xFFFF375F); // iOS pink/red
  static const Color accentCyan    = Color(0xFF32D2F7); // iOS teal
  static const Color accentGreen   = Color(0xFF30D158); // iOS green
  static const Color accentOrange  = Color(0xFFFF9F0A); // iOS orange
  static const Color accentIndigo  = Color(0xFF5E5CE6); // iOS indigo

  // Glass surfaces
  static const Color surfaceGlass      = Color(0x14FFFFFF); // 8% white
  static const Color surfaceGlassMid   = Color(0x1FFFFFFF); // 12% white
  static const Color surfaceGlassLight = Color(0x2BFFFFFF); // 17% white
  static const Color borderGlass       = Color(0x26FFFFFF); // 15% white
  static const Color borderGlassBright = Color(0x40FFFFFF); // 25% white

  // Typography
  static const Color textPrimary   = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xB3FFFFFF); // 70%
  static const Color textMuted     = Color(0x66FFFFFF); // 40%
  static const Color textTertiary  = Color(0x40FFFFFF); // 25%

  // Status
  static const Color successGreen  = Color(0xFF30D158);
  static const Color errorRed      = Color(0xFFFF453A);
  static const Color warningAmber  = Color(0xFFFF9F0A);

  // ─── Gradients ────────────────────────────────────────────────────
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF04040F),
      Color(0xFF080818),
      Color(0xFF0C0C20),
      Color(0xFF080815),
    ],
    stops: [0.0, 0.3, 0.7, 1.0],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x1FFFFFFF),
      Color(0x0AFFFFFF),
    ],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentBlue, accentPurple],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0A84FF),
      Color(0xFFBF5AF2),
    ],
  );

  static const LinearGradient shimmerGradient = LinearGradient(
    begin: Alignment(-1.0, -0.3),
    end: Alignment(1.0, 0.3),
    colors: [
      Color(0x00FFFFFF),
      Color(0x33FFFFFF),
      Color(0x00FFFFFF),
    ],
    stops: [0.0, 0.5, 1.0],
  );

  // ─── Border Radius ────────────────────────────────────────────────
  static const double radiusXS     = 8.0;
  static const double radiusSmall  = 14.0;
  static const double radiusMedium = 20.0;
  static const double radiusLarge  = 28.0;
  static const double radiusXL     = 36.0;
  static const double radiusPill   = 100.0;

  // ─── Shadows ──────────────────────────────────────────────────────
  static List<BoxShadow> glassShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.5),
      blurRadius: 30,
      spreadRadius: -8,
      offset: const Offset(0, 12),
    ),
    BoxShadow(
      color: accentBlue.withValues(alpha: 0.06),
      blurRadius: 60,
      spreadRadius: -15,
      offset: const Offset(0, 20),
    ),
  ];

  static List<BoxShadow> glowShadow(Color color) => [
        BoxShadow(
          color: color.withValues(alpha: 0.35),
          blurRadius: 24,
          spreadRadius: -4,
        ),
        BoxShadow(
          color: color.withValues(alpha: 0.15),
          blurRadius: 48,
          spreadRadius: -8,
        ),
      ];

  static List<BoxShadow> deepShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.6),
      blurRadius: 40,
      spreadRadius: -5,
      offset: const Offset(0, 16),
    ),
  ];

  // ─── ThemeData ────────────────────────────────────────────────────
  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: primaryDeep,
        colorScheme: const ColorScheme.dark(
          primary: accentBlue,
          secondary: accentPurple,
          surface: primaryDark,
          error: errorRed,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
          iconTheme: IconThemeData(color: textPrimary),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            color: textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
          headlineMedium: TextStyle(
            color: textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
          titleLarge: TextStyle(
            color: textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          titleMedium: TextStyle(
            color: textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          bodyLarge: TextStyle(
            color: textSecondary,
            fontSize: 16,
          ),
          bodyMedium: TextStyle(
            color: textSecondary,
            fontSize: 14,
          ),
          bodySmall: TextStyle(
            color: textMuted,
            fontSize: 12,
          ),
        ),
        iconTheme: const IconThemeData(
          color: textPrimary,
          size: 24,
        ),
      );
}
