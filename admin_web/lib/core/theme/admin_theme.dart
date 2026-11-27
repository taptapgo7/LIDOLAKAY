import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminTheme {
  static const Color royalBlue = Color(0xFF0D2B6B);
  static const Color deepNavy = Color(0xFF071638);
  static const Color sidebarNavy = Color(0xFF0A1D47);
  static const Color cardNavy = Color(0xFF112654);
  static const Color goldPrimary = Color(0xFFFFD700);
  static const Color ludoRed = Color(0xFFE52521);
  static const Color ludoBlue = Color(0xFF1E88E5);
  static const Color ludoGreen = Color(0xFF10A34A);

  static ThemeData get theme {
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
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: goldPrimary,
          foregroundColor: deepNavy,
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}