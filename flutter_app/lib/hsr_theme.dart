// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'package:material_ui/material_ui.dart';

enum HsrThemePreset { classic, matrix, amber, ice, crimson }

class HsrPalette {
  const HsrPalette({
    required this.background,
    required this.foreground,
    required this.accent,
    required this.border,
  });

  final Color background;
  final Color foreground;
  final Color accent;
  final Color border;
}

extension HsrThemePresetInfo on HsrThemePreset {
  String get label {
    switch (this) {
      case HsrThemePreset.classic:
        return '经典';
      case HsrThemePreset.matrix:
        return '矩阵';
      case HsrThemePreset.amber:
        return '琥珀';
      case HsrThemePreset.ice:
        return '深海';
      case HsrThemePreset.crimson:
        return '赤红';
    }
  }

  HsrPalette get palette {
    switch (this) {
      case HsrThemePreset.classic:
        return const HsrPalette(
          background: Color(0xFF000000),
          foreground: Color(0xFFFFFFFF),
          accent: Color(0xFFBDBDBD),
          border: Color(0x33FFFFFF),
        );
      case HsrThemePreset.matrix:
        return const HsrPalette(
          background: Color(0xFF020B05),
          foreground: Color(0xFF39FF14),
          accent: Color(0xFFB7FFB0),
          border: Color(0xFF1F6B2A),
        );
      case HsrThemePreset.amber:
        return const HsrPalette(
          background: Color(0xFF120B00),
          foreground: Color(0xFFFFB000),
          accent: Color(0xFFFFD27A),
          border: Color(0xFF5C4300),
        );
      case HsrThemePreset.ice:
        return const HsrPalette(
          background: Color(0xFF06131F),
          foreground: Color(0xFF8FE8FF),
          accent: Color(0xFFD1F6FF),
          border: Color(0xFF1D4D66),
        );
      case HsrThemePreset.crimson:
        return const HsrPalette(
          background: Color(0xFF150404),
          foreground: Color(0xFFFF6B6B),
          accent: Color(0xFFFFB3B3),
          border: Color(0xFF5A2020),
        );
    }
  }
}

ThemeData buildHsrTheme(HsrThemePreset preset) {
  final palette = preset.palette;
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: palette.foreground,
        brightness: Brightness.dark,
      ).copyWith(
        surface: palette.background,
        onSurface: palette.foreground,
        primary: palette.foreground,
        onPrimary: palette.background,
        secondary: palette.accent,
        onSecondary: palette.background,
        outline: palette.border,
      );

  return base.copyWith(
    scaffoldBackgroundColor: palette.background,
    canvasColor: palette.background,
    cardColor: palette.background,
    dividerColor: palette.border,
    colorScheme: scheme,
    iconTheme: IconThemeData(color: palette.foreground),
    textTheme: base.textTheme.apply(
      bodyColor: palette.foreground,
      displayColor: palette.foreground,
    ),
    inputDecorationTheme: InputDecorationTheme(
      labelStyle: TextStyle(color: palette.foreground.withValues(alpha: 0.75)),
      suffixStyle: TextStyle(color: palette.foreground.withValues(alpha: 0.75)),
      border: OutlineInputBorder(borderSide: BorderSide(color: palette.border)),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: palette.foreground),
      ),
    ),
  );
}
