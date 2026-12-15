import 'package:flutter/material.dart';

const capPalettes =
    <({String name, Color primary, Color gold, Color navy, Color canvas})>[
      (
        name: 'نشان',
        primary: Color(0xFF9F342C),
        gold: Color(0xFF946514),
        navy: Color(0xFF192A43),
        canvas: Color(0xFFFBF7F0),
      ),
      (
        name: 'سرمه‌ای و نارنجی',
        primary: Color(0xFF23436B),
        gold: Color(0xFFB95412),
        navy: Color(0xFF14263D),
        canvas: Color(0xFFF5F7FB),
      ),
      (
        name: 'سرخ و آبی هخامنشی',
        primary: Color(0xFFB52F3A),
        gold: Color(0xFF24599B),
        navy: Color(0xFF174579),
        canvas: Color(0xFFFFFBFC),
      ),
      (
        name: 'یشمی و کرم',
        primary: Color(0xFF176B58),
        gold: Color(0xFF89692F),
        navy: Color(0xFF123F36),
        canvas: Color(0xFFFAF5E9),
      ),
    ];

ThemeData capTheme(int index, bool dark) {
  final palette = capPalettes[dark ? 0 : index.clamp(0, 3)];
  final scheme =
      ColorScheme.fromSeed(
        seedColor: palette.primary,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? const Color(0xFFF2A397) : palette.primary,
        onPrimary: dark ? const Color(0xFF461511) : Colors.white,
        secondary: dark ? const Color(0xFFEAC16B) : palette.gold,
        onSecondary: dark ? const Color(0xFF302208) : Colors.white,
        secondaryContainer: dark
            ? const Color(0xFF3B301C)
            : Color.lerp(palette.gold, palette.canvas, .86),
        onSecondaryContainer: dark
            ? const Color(0xFFFFE4AC)
            : const Color(0xFF352B19),
        tertiary: dark ? const Color(0xFF111C2C) : palette.navy,
        onTertiary: const Color(0xFFFFE5B0),
        surface: dark ? const Color(0xFF101216) : palette.canvas,
        onSurface: dark ? const Color(0xFFF0EAE2) : const Color(0xFF202936),
        surfaceContainerLow: dark ? const Color(0xFF191D24) : Colors.white,
        surfaceContainer: dark
            ? const Color(0xFF222733)
            : Color.lerp(palette.navy, palette.canvas, .95),
        surfaceContainerHigh: dark
            ? const Color(0xFF2C3240)
            : Color.lerp(palette.navy, palette.canvas, .91),
      );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Estedad',
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    cardTheme: CardThemeData(color: scheme.surfaceContainerLow, elevation: 0),
    dialogTheme: DialogThemeData(backgroundColor: scheme.surfaceContainerLow),
    dividerColor: scheme.outlineVariant,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
