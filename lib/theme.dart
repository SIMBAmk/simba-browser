import 'package:flutter/material.dart';

/// ألوان SIMBA — ذهبي الأسد على خلفية داكنة دافئة.
class SimbaColors {
  static const gold = Color(0xFFF5A623);
  static const goldDark = Color(0xFFD18A12);
  static const background = Color(0xFF14110D);
  static const surface = Color(0xFF201B14);
  static const surfaceLight = Color(0xFF2C261D);
  static const ink = Color(0xFFF5EFE3);
  static const muted = Color(0xFFA89F8D);
  static const line = Color(0xFF3A3226);
}

ThemeData simbaTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: SimbaColors.background,
    colorScheme: const ColorScheme.dark(
      primary: SimbaColors.gold,
      secondary: SimbaColors.gold,
      surface: SimbaColors.surface,
      onSurface: SimbaColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: SimbaColors.surface,
      foregroundColor: SimbaColors.ink,
      elevation: 0,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: SimbaColors.surfaceLight,
      selectedColor: SimbaColors.gold.withValues(alpha: 0.25),
      labelStyle: const TextStyle(color: SimbaColors.ink),
      side: const BorderSide(color: SimbaColors.line),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SimbaColors.surfaceLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: SimbaColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: SimbaColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: SimbaColors.gold),
      ),
      hintStyle: const TextStyle(color: SimbaColors.muted),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: SimbaColors.surface,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: SimbaColors.surface,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: SimbaColors.surfaceLight,
      contentTextStyle: TextStyle(color: SimbaColors.ink),
    ),
  );
}
