import 'package:flutter/material.dart';

/// Brand tokens from DESIGN_SYSTEM.md. Flat colours, no gradients or heavy shadows.
class Brand {
  static const white = Color(0xFFFFFFFF);
  static const indigo = Color(0xFF312B62); // primary CTA and headers
  static const softIndigo = Color(0xFF6254A4); // secondary
  static const lavender = Color(0xFFF3F1FA); // learning cards
  static const charcoal = Color(0xFF29273A); // body text
  static const grey = Color(0xFFE5E7EB); // borders
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.indigo,
    primary: Brand.indigo,
    secondary: Brand.softIndigo,
    surface: Brand.white,
    onSurface: Brand.charcoal,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Brand.white,
      foregroundColor: Brand.indigo,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Brand.lavender,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Brand.indigo,
        foregroundColor: Brand.white,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Brand.indigo,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: Brand.grey),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Brand.white,
      indicatorColor: Brand.lavender,
    ),
  );
}
