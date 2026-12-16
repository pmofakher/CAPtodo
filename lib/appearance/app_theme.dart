import 'package:flutter/material.dart';

class CapPalette {
  const CapPalette({
    required this.id,
    required this.name,
    required this.primary,
    required this.gold,
    required this.navy,
    required this.canvas,
    this.dark = false,
    this.panel,
  });
  final String id;
  final String name;
  final Color primary;
  final Color gold;
  final Color navy;
  final Color canvas;
  final bool dark;
  final Color? panel;
}

const capPalettes = <CapPalette>[
  CapPalette(
    id: 'navy-orange',
    name: 'سرمه‌ای و نارنجی',
    primary: Color(0xFF23436B),
    gold: Color(0xFFB95412),
    navy: Color(0xFF14263D),
    canvas: Color(0xFFF5F7FB),
  ),
  CapPalette(
    id: 'achaemenid-blue-red',
    name: 'سرخ و آبی هخامنشی',
    primary: Color(0xFFB52F3A),
    gold: Color(0xFF24599B),
    navy: Color(0xFF174579),
    canvas: Color(0xFFFFFBFC),
  ),
  CapPalette(
    id: 'jade-cream',
    name: 'یشمی و کرم',
    primary: Color(0xFF176B58),
    gold: Color(0xFF89692F),
    navy: Color(0xFF123F36),
    canvas: Color(0xFFFAF5E9),
  ),
  CapPalette(
    id: 'navy-turquoise',
    name: 'سرمه‌ای و فیروزه‌ای',
    primary: Color(0xFF011627),
    gold: Color(0xFF2EC4B6),
    navy: Color(0xFF011627),
    canvas: Color(0xFFFDFFFC),
  ),
  CapPalette(
    id: 'crimson-charcoal',
    name: 'زرشکی و استخوانی',
    primary: Color(0xFF92140C),
    gold: Color(0xFF1E1E24),
    navy: Color(0xFF1E1E24),
    canvas: Color(0xFFFFF8F0),
  ),
  CapPalette(
    id: 'coral-charcoal',
    name: 'مرجانی و زغالی',
    primary: Color(0xFFE94F37),
    gold: Color(0xFF393E41),
    navy: Color(0xFF393E41),
    canvas: Color(0xFFF6F7EB),
  ),
  CapPalette(
    id: 'neon-green',
    name: 'سبز نئونی',
    primary: Color(0xFF00D632),
    gold: Color(0xFF000000),
    navy: Color(0xFF000000),
    canvas: Color(0xFFF8F9FA),
  ),
  CapPalette(
    id: 'spidey',
    name: 'اسپایدی',
    primary: Color(0xFF12318C),
    gold: Color(0xFFB02322),
    navy: Color(0xFF0A0A3C),
    canvas: Color(0xFFFEFDF9),
  ),
  CapPalette(
    id: 'dark-knight',
    name: 'شوالیه تاریکی',
    primary: Color(0xFFE6F10C),
    gold: Color(0xFF787A7A),
    navy: Color(0xFF09012B),
    canvas: Color(0xFF000000),
    panel: Color(0xFF03084E),
    dark: true,
  ),
];
Color _ink(Color background) {
  final luminance = background.computeLuminance();
  return (luminance + .05) / .05 >= 1.05 / (luminance + .05)
      ? Colors.black
      : Colors.white;
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
}

Color _foregroundTone(Color swatch, List<Color> backgrounds) {
  final target = _ink(backgrounds.first);
  for (var step = 0; step <= 20; step++) {
    final candidate = Color.lerp(swatch, target, step / 20)!;
    if (backgrounds.every(
      (background) => _contrast(candidate, background) >= 4.5,
    )) {
      return candidate;
    }
  }
  return target;
}

ThemeData capTheme(int index, bool dark) {
  final palette = capPalettes[index.clamp(0, capPalettes.length - 1)];
  final isDark = dark || palette.dark;
  final canvas = dark && !palette.dark
      ? Color.lerp(palette.navy, Colors.black, .72)!
      : palette.canvas;
  final secondarySurface = Color.lerp(
    palette.gold,
    canvas,
    isDark ? .92 : .86,
  )!;
  final base = ColorScheme.fromSeed(
    seedColor: palette.primary,
    brightness: isDark ? Brightness.dark : Brightness.light,
  );
  final low = isDark
      ? Color.lerp(palette.navy, canvas, .75)!
      : Color.lerp(canvas, Colors.white, .65)!;
  final middle = Color.lerp(palette.navy, canvas, isDark ? .65 : .95)!;
  final high = isDark
      ? palette.panel ?? Color.lerp(palette.navy, canvas, .35)!
      : Color.lerp(palette.navy, canvas, .91)!;
  final backgrounds = [
    canvas,
    low,
    middle,
    high,
    secondarySurface,
    base.primaryContainer,
  ];
  final primary = _foregroundTone(palette.primary, backgrounds);
  final secondary = _foregroundTone(palette.gold, backgrounds);
  final scheme = base.copyWith(
    primary: primary,
    onPrimary: _ink(primary),
    secondary: secondary,
    onSecondary: _ink(secondary),
    secondaryContainer: secondarySurface,
    onSecondaryContainer: _ink(secondarySurface),
    tertiary: palette.navy,
    onTertiary: _ink(palette.navy),
    surface: canvas,
    onSurface: _ink(canvas),
    surfaceContainerLow: low,
    surfaceContainer: middle,
    surfaceContainerHigh: high,
  );
  final fill = dark ? scheme.primary : palette.primary;
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Estedad',
    colorScheme: scheme,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: dark ? scheme.onPrimary : _ink(fill),
        disabledBackgroundColor: scheme.onSurface.withValues(alpha: .12),
        disabledForegroundColor: scheme.onSurface.withValues(alpha: .38),
      ),
    ),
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
