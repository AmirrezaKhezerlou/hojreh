import 'package:flutter/material.dart';

/// Monochrome theme: strictly black, white, and grays. No purple.
class AppTheme {
  static const Color black = Color(0xFF111111);
  static const Color charcoal = Color(0xFF262626);
  static const Color darkGray = Color(0xFF525252);
  static const Color midGray = Color(0xFF737373);
  static const Color borderGray = Color(0xFFD4D4D4);
  static const Color softGray = Color(0xFFF3F3F3);
  static const Color white = Color(0xFFFFFFFF);

  static ThemeData get light {
    final scheme = const ColorScheme.light(
      primary: black,
      onPrimary: white,
      secondary: charcoal,
      onSecondary: white,
      surface: white,
      onSurface: black,
      error: Color(0xFF262626),
      onError: white,
      outline: borderGray,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Vazirmatn',
      colorScheme: scheme,
      scaffoldBackgroundColor: softGray,
      appBarTheme: const AppBarTheme(
        backgroundColor: black,
        foregroundColor: white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: white,
        ),
      ),
      cardTheme: CardThemeData(
        color: white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderGray, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: black, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: black,
          foregroundColor: white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: black,
          side: const BorderSide(color: black),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: black,
        foregroundColor: white,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: white,
        indicatorColor: const Color(0xFFE5E5E5),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: black,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: black);
          }
          return const IconThemeData(color: midGray);
        }),
      ),
      dividerTheme: const DividerThemeData(color: borderGray, thickness: 1),
    );
  }
}
