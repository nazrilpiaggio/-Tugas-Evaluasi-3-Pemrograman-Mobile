import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const red = Color(0xFFE8192C);
  static const redLight = Color(0xFFFF3347);
  static const pink = Color(0xFFFFEEF0); // latar ikon / tombol lembut
  static const pinkBorder = Color(0xFFFBD5D9);
  static const bg = Color(0xFFFAF6F6);
  static const border = Color(0xFFEFE7E8);
  static const ink = Color(0xFF14090B);
  static const muted = Color(0xFF9B9194);

  static const gradient = LinearGradient(
      colors: [red, redLight], begin: Alignment.centerLeft, end: Alignment.centerRight);

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: red, primary: red),
      scaffoldBackgroundColor: bg,
    );
    return base.copyWith(
      textTheme: GoogleFonts.nunitoTextTheme(base.textTheme).apply(bodyColor: ink, displayColor: ink),
      appBarTheme: const AppBarTheme(
          centerTitle: true, backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      cardTheme: CardThemeData(
          color: Colors.white, elevation: 1, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    );
  }
}
