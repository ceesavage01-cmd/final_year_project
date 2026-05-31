import 'package:flutter/material.dart';

/// Solarized Dark Color Palette
/// https://ethanschoonover.com/solarized/
class SolarizedDark {
  // Base colors
  static const Color base03 = Color(0xFF002B36);  // Darkest background
  static const Color base02 = Color(0xFF073642);  // Dark background
  static const Color base01 = Color(0xFF586E75);  // Comments, secondary text
  static const Color base00 = Color(0xFF657B83);  // Default text (light)
  static const Color base0 = Color(0xFF839496);   // Default text
  static const Color base1 = Color(0xFF93A1A1);   // Light text
  static const Color base2 = Color(0xFFEEE8D5);   // Light background
  static const Color base3 = Color(0xFFFDF6E3);   // Lightest background

  // Accent colors
  static const Color yellow = Color(0xFFB58900);  // Warning/Caution
  static const Color orange = Color(0xFFCB4B16);  // Error/Critical
  static const Color red = Color(0xFFDC322F);     // Error
  static const Color magenta = Color(0xFFD33682);  // Magenta
  static const Color violet = Color(0xFF6C71C4);  // Violet
  static const Color blue = Color(0xFF268BD2);    // Info/Primary
  static const Color cyan = Color(0xFF2AA198);    // Success
  static const Color green = Color(0xFF859900);   // Success

  // Custom theme colors
  static const Color primary = blue;
  static const Color success = cyan;
  static const Color warning = yellow;
  static const Color error = red;
  static const Color info = blue;

  // Background colors for this app
  static const Color bgPrimary = base03;       // Main background
  static const Color bgSecondary = base02;      // Card background
  static const Color textPrimary = base0;       // Primary text
  static const Color textSecondary = base01;    // Secondary text
}

/// Solarized Dark Theme
class SolarizedDarkTheme {
  static ThemeData get theme {
    return ThemeData(
      primaryColor: SolarizedDark.primary,
      scaffoldBackgroundColor: SolarizedDark.bgPrimary,
      
      // Color scheme
      colorScheme: ColorScheme.dark(
        primary: SolarizedDark.primary,
        secondary: SolarizedDark.cyan,
        surface: SolarizedDark.bgSecondary,
        error: SolarizedDark.error,
        onPrimary: SolarizedDark.base3,
        onSecondary: SolarizedDark.base03,
        onSurface: SolarizedDark.textPrimary,
        onError: SolarizedDark.base3,
      ),

      // AppBar Theme
      appBarTheme: AppBarTheme(
        color: SolarizedDark.base02,
        elevation: 0,
        iconTheme: IconThemeData(color: SolarizedDark.textPrimary),
        titleTextStyle: TextStyle(
          color: SolarizedDark.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),

      // Text Theme
      textTheme: TextTheme(
        displayLarge: TextStyle(
          color: SolarizedDark.textPrimary,
          fontSize: 32,
          fontWeight: FontWeight.w700,
        ),
        displayMedium: TextStyle(
          color: SolarizedDark.textPrimary,
          fontSize: 28,
          fontWeight: FontWeight.w700,
        ),
        headlineLarge: TextStyle(
          color: SolarizedDark.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w600,
        ),
        headlineMedium: TextStyle(
          color: SolarizedDark.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: TextStyle(
          color: SolarizedDark.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: SolarizedDark.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
        bodyMedium: TextStyle(
          color: SolarizedDark.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        bodySmall: TextStyle(
          color: SolarizedDark.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        labelLarge: TextStyle(
          color: SolarizedDark.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),

      // FloatingActionButton Theme
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: SolarizedDark.primary,
        foregroundColor: SolarizedDark.base3,
        elevation: 8,
      ),

      // Card Theme
      cardTheme: const CardThemeData(
        color: SolarizedDark.bgSecondary,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),

      // Icon Theme
      iconTheme: IconThemeData(
        color: SolarizedDark.textPrimary,
        size: 24,
      ),

      // Button theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: SolarizedDark.primary,
          foregroundColor: SolarizedDark.base3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SolarizedDark.primary,
          side: BorderSide(color: SolarizedDark.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),

      // Input decoration theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SolarizedDark.base02,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: SolarizedDark.base01),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: SolarizedDark.base01),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: SolarizedDark.primary, width: 2),
        ),
        labelStyle: TextStyle(color: SolarizedDark.textSecondary),
        hintStyle: TextStyle(color: SolarizedDark.base01),
      ),

      // Progress indicator theme
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: SolarizedDark.primary,
      ),

      // Divider theme
      dividerTheme: DividerThemeData(
        color: SolarizedDark.base01,
        thickness: 1,
      ),
    );
  }
}

/// Text styles builder
class SolarizedTextStyles {
  static TextStyle largeCounter = TextStyle(
    fontSize: 64,
    fontWeight: FontWeight.w700,
    color: SolarizedDark.primary,
  );

  static TextStyle largeCounterLabel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: SolarizedDark.textSecondary,
    letterSpacing: 1.5,
  );

  static TextStyle mediumValue = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: SolarizedDark.textPrimary,
  );

  static TextStyle mediumLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: SolarizedDark.textSecondary,
  );

  static TextStyle smallValue = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    color: SolarizedDark.textPrimary,
  );

  static TextStyle smallLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: SolarizedDark.textSecondary,
  );
}
