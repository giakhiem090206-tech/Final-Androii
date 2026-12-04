import 'package:flutter/material.dart';

enum AppSeedColor { green, blue, purple, orange, red, teal }

class AppTheme {
  static Color getSeedColor(AppSeedColor seed) {
    switch (seed) {
      case AppSeedColor.green:
        return Colors.green;
      case AppSeedColor.blue:
        return Colors.blue;
      case AppSeedColor.purple:
        return Colors.purple;
      case AppSeedColor.orange:
        return Colors.orange;
      case AppSeedColor.red:
        return Colors.red;
      case AppSeedColor.teal:
        return Colors.teal;
    }
  }

  static ThemeData lightTheme(AppSeedColor seedColor) {
    final color = getSeedColor(seedColor);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: color,
        brightness: Brightness.light,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
      ),
      cardTheme: CardTheme(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  static ThemeData darkTheme(AppSeedColor seedColor) {
    final color = getSeedColor(seedColor);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: color,
        brightness: Brightness.dark,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
      ),
      cardTheme: CardTheme(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
