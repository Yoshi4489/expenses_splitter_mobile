import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppThemes {
  // --- Exact Colors from Design System ---
  static const Color primary = Color(0xFF0D9488);   // Teal
  static const Color secondary = Color(0xFF6366F1); // Indigo
  static const Color tertiary = Color(0xFFF43F5E);  // Rose/Red
  static const Color neutral = Color(0xFF64748B);   // Slate

  // Inferred colors for background and text based on the image
  static const Color background = Color(0xFFEef2f6); // Light blue-grey background
  static const Color surface = Colors.white;
  static const Color textDark = Color(0xFF0F172A);
  static const Color invertedButton = Color(0xFF1E293B);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: background,

      // 1. Color Scheme Mapping
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: secondary,
        tertiary: tertiary,
        error: tertiary,
        surface: surface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textDark,
      ),

      // 2. Typography (Plus Jakarta Sans for Headlines, Work Sans for Body/Labels)
      textTheme: TextTheme(
        // Headlines
        displayLarge: GoogleFonts.plusJakartaSans(color: textDark, fontWeight: FontWeight.bold),
        displayMedium: GoogleFonts.plusJakartaSans(color: textDark, fontWeight: FontWeight.bold),
        headlineLarge: GoogleFonts.plusJakartaSans(color: textDark, fontWeight: FontWeight.w700),
        headlineMedium: GoogleFonts.plusJakartaSans(color: textDark, fontWeight: FontWeight.w600),
        titleLarge: GoogleFonts.plusJakartaSans(color: textDark, fontWeight: FontWeight.w600),

        // Body
        bodyLarge: GoogleFonts.workSans(color: textDark, fontSize: 16),
        bodyMedium: GoogleFonts.workSans(color: textDark, fontSize: 14),

        // Labels (Buttons, small text)
        labelLarge: GoogleFonts.workSans(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
      ),

      // 3. Component Themes (Matching the rounded styles in the image)

      // Elevated Buttons (Primary & Inverted)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8), // Slight rounding from image
          ),
          textStyle: GoogleFonts.workSans(fontWeight: FontWeight.w600),
        ),
      ),

      // Outlined Buttons
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textDark,
          side: const BorderSide(color: neutral, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: GoogleFonts.workSans(fontWeight: FontWeight.w600),
        ),
      ),

      // Text Fields (Search bar style from image)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.transparent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.workSans(color: neutral.withOpacity(0.7)),
        prefixIconColor: neutral,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: neutral.withOpacity(0.3), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
      ),

      // Bottom Navigation Bar (Pill shape container concept)
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: neutral,
        elevation: 0,
      ),
    );
  }
}