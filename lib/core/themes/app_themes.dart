import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppThemes {
  // ==========================================
  // --- LIGHT THEME COLORS ---
  // ==========================================
  static const Color primary = Color(0xFF0D9488);   // Teal
  static const Color secondary = Color(0xFF6366F1); // Indigo
  static const Color tertiary = Color(0xFFF43F5E);  // Rose/Red
  static const Color neutral = Color(0xFF64748B);   // Slate

  static const Color background = Color(0xFFEEF2F6);
  static const Color surface = Colors.white;
  static const Color textDark = Color(0xFF0F172A);

  // ==========================================
  // --- DARK THEME COLORS ---
  // ==========================================
  static const Color darkPrimary = Color(0xFF0D9488);   // Teal (Base)
  static const Color darkPrimaryLight = Color(0xFF5EEAD4); // Lighter teal for dark mode buttons
  static const Color darkSecondary = Color(0xFF38BDF8); // Light Blue
  static const Color darkTertiary = Color(0xFFC36D4B);  // Rust/Orange
  static const Color darkNeutral = Color(0xFF0F172A);   // Very Dark Slate

  static const Color darkBackground = Color(0xFF0B1120); // Deep background
  static const Color darkSurface = Color(0xFF1E293B);    // Slightly lighter card surface
  static const Color textLight = Color(0xFFF8FAFC);      // Off-white text

  // ==========================================
  // 1. LIGHT THEME DEFINITION
  // ==========================================
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      brightness: Brightness.light,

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

      // Typography (Plus Jakarta Sans & Work Sans)
      textTheme: TextTheme(
        displayLarge: GoogleFonts.plusJakartaSans(color: textDark, fontWeight: FontWeight.bold),
        displayMedium: GoogleFonts.plusJakartaSans(color: textDark, fontWeight: FontWeight.bold),
        headlineLarge: GoogleFonts.plusJakartaSans(color: textDark, fontWeight: FontWeight.w700),
        headlineMedium: GoogleFonts.plusJakartaSans(color: textDark, fontWeight: FontWeight.w600),
        titleLarge: GoogleFonts.plusJakartaSans(color: textDark, fontWeight: FontWeight.w600),
        bodyLarge: GoogleFonts.workSans(color: textDark, fontSize: 16),
        bodyMedium: GoogleFonts.workSans(color: textDark, fontSize: 14),
        labelLarge: GoogleFonts.workSans(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
      ),

      // Components
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.workSans(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textDark,
          side: const BorderSide(color: neutral, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.workSans(fontWeight: FontWeight.w600),
        ),
      ),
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
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: neutral,
        elevation: 0,
      ),
    );
  }

  // ==========================================
  // 2. DARK THEME DEFINITION
  // ==========================================
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: darkBackground,
      brightness: Brightness.dark,

      colorScheme: const ColorScheme.dark(
        primary: darkPrimaryLight, // Using lighter teal for better contrast in dark mode
        secondary: darkSecondary,
        tertiary: darkTertiary,
        error: darkTertiary,
        surface: darkSurface,
        onPrimary: darkNeutral, // Dark text on primary buttons
        onSecondary: darkNeutral,
        onSurface: textLight,
      ),

      // Typography (Hanken Grotesk, Inter, JetBrains Mono)
      textTheme: TextTheme(
        displayLarge: GoogleFonts.hankenGrotesk(color: textLight, fontWeight: FontWeight.bold),
        displayMedium: GoogleFonts.hankenGrotesk(color: textLight, fontWeight: FontWeight.bold),
        headlineLarge: GoogleFonts.hankenGrotesk(color: textLight, fontWeight: FontWeight.w700),
        headlineMedium: GoogleFonts.hankenGrotesk(color: textLight, fontWeight: FontWeight.w600),
        titleLarge: GoogleFonts.hankenGrotesk(color: textLight, fontWeight: FontWeight.w600),

        bodyLarge: GoogleFonts.inter(color: textLight, fontSize: 16),
        bodyMedium: GoogleFonts.inter(color: textLight, fontSize: 14),

        // JetBrains Mono for Labels (from the dark theme design board)
        labelLarge: GoogleFonts.jetBrainsMono(color: darkNeutral, fontWeight: FontWeight.w600, fontSize: 14),
      ),

      // Components
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: darkPrimaryLight, // Lighter teal button shown in image
          foregroundColor: darkNeutral,      // Dark text on the light button
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textLight,
          side: const BorderSide(color: Color(0xFF475569), width: 1), // Slightly lighter border for dark mode
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.transparent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.inter(color: Colors.white38),
        prefixIconColor: Colors.white38,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF334155), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: darkPrimaryLight, width: 2),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
        selectedItemColor: darkPrimaryLight,
        unselectedItemColor: Colors.white54,
        elevation: 0,
      ),
    );
  }
}