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
  final secondarySurface = Color.lerp(palette.gold, palette.canvas, .86)!;
  final base = ColorScheme.fromSeed(
    seedColor: palette.primary,
    brightness: palette.dark ? Brightness.dark : Brightness.light,
  );
  final low = palette.dark
      ? Color.lerp(palette.navy, palette.canvas, .75)!
      : Color.lerp(palette.canvas, Colors.white, .65)!;
  final middle = Color.lerp(
    palette.navy,
    palette.canvas,
    palette.dark ? .65 : .95,
  )!;
  final high = palette.dark
      ? palette.panel ?? Color.lerp(palette.navy, palette.canvas, .35)!
      : Color.lerp(palette.navy, palette.canvas, .91)!;
  final backgrounds = [
    palette.canvas,
    low,
    middle,
    high,
    secondarySurface,
    base.primaryContainer,
  ];
  final primary = _foregroundTone(palette.primary, backgrounds);
  final secondary = _foregroundTone(palette.gold, backgrounds);
  final scheme = dark
      ? _nightScheme()
      : base.copyWith(
          primary: primary,
          onPrimary: _ink(primary),
          secondary: secondary,
          onSecondary: _ink(secondary),
          secondaryContainer: secondarySurface,
          onSecondaryContainer: _ink(secondarySurface),
          tertiary: palette.navy,
          onTertiary: palette.dark ? palette.primary : _ink(palette.navy),
          surface: palette.canvas,
          onSurface: _ink(palette.canvas),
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

// Keep the separate night switch's established appearance, without exposing the
// removed emblem preset in the selectable catalog.
ColorScheme _nightScheme() =>
    ColorScheme.fromSeed(
      seedColor: const Color(0xFF9F342C),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFFF2A397),
      onPrimary: const Color(0xFF461511),
      secondary: const Color(0xFFEAC16B),
      onSecondary: const Color(0xFF302208),
      secondaryContainer: const Color(0xFF3B301C),
      onSecondaryContainer: const Color(0xFFFFE4AC),
      tertiary: const Color(0xFF111C2C),
      onTertiary: const Color(0xFFFFE5B0),
      surface: const Color(0xFF101216),
      onSurface: const Color(0xFFF0EAE2),
      surfaceContainerLow: const Color(0xFF191D24),
      surfaceContainer: const Color(0xFF222733),
      surfaceContainerHigh: const Color(0xFF2C3240),
    );
