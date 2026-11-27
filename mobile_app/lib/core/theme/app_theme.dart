import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color royalBlue = Color(0xFF0D2B6B);
  static const Color deepNavy = Color(0xFF071638);
  static const Color cardNavy = Color(0xFF112654);
  static const Color goldPrimary = Color(0xFFFFD700);
  static const Color goldAmber = Color(0xFFF5A623);
  static const Color ludoRed = Color(0xFFE52521);
  static const Color ludoBlue = Color(0xFF1E88E5);
  static const Color ludoYellow = Color(0xFFFFC107);
  static const Color ludoGreen = Color(0xFF10A34A);

  static ThemeData buildTheme(String themeKey) {
    if (themeKey == 'light_royal') {
      return ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        primaryColor: royalBlue,
        scaffoldBackgroundColor: const Color(0xFFF2F5FC),
        colorScheme: const ColorScheme.light(
          primary: royalBlue,
          secondary: goldAmber,
          surface: Colors.white,
          error: ludoRed,
        ),
        textTheme: GoogleFonts.poppinsTextTheme(),
        appBarTheme: const AppBarTheme(
          backgroundColor: royalBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: goldPrimary,
            foregroundColor: deepNavy,
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      );
    }

    if (themeKey == 'emerald_vip') {
      return ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: ludoGreen,
        scaffoldBackgroundColor: const Color(0xFF071F17),
        colorScheme: const ColorScheme.dark(
          primary: goldPrimary,
          secondary: ludoGreen,
          surface: Color(0xFF0E3326),
          error: ludoRed,
        ),
        textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF071F17),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: goldPrimary,
            foregroundColor: const Color(0xFF071F17),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: royalBlue,
      scaffoldBackgroundColor: deepNavy,
      colorScheme: const ColorScheme.dark(
        primary: goldPrimary,
        secondary: ludoBlue,
        surface: cardNavy,
        error: ludoRed,
      ),
      textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: deepNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: goldPrimary,
          foregroundColor: deepNavy,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}