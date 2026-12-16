import 'package:captodo/appearance/app_theme.dart';
import 'package:captodo/appearance/palette_ids.dart';
import 'package:captodo/calendar/calendar_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:captodo/planner/planner_shell.dart';
import 'package:captodo/planner/public_advice.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'planner_test.dart' show TestStorage, TestDelivery;

double contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
}

void main() {
  test('legacy theme selections keep the same identity when the emblem theme is removed', () {
    final json = const CalendarData().toJson()..remove('themeId');
    for (final entry in {
      0: 'navy-orange',
      1: 'navy-orange',
      2: 'achaemenid-blue-red',
      3: 'jade-cream',
    }.entries) {
      final restored = CalendarData.fromJson({
        ...json,
        'themeIndex': entry.key,
      });
      expect(availableThemeIds[restored.themeIndex], entry.value);
    }
  });
  test('stable palette identity wins over a stale numeric index and survives unrelated edits', () {
    final json = {
      ...const CalendarData().toJson(),
      'themeId': 'dark-knight',
      'themeIndex': 0,
    };
    final selected = CalendarData.fromJson(json);
    expect(availableThemeIds[selected.themeIndex], 'dark-knight');
    final roundtrip = CalendarData.fromJson(
      selected.copyWith(visibleWeeks: 6).toJson(),
    );
    expect(roundtrip.themeIndex, selected.themeIndex);
    expect(roundtrip.toJson()['themeId'], 'dark-knight');
    expect(capPalettes.map((p) => p.id), availableThemeIds);
  });
  test('bright green and yellow buttons use readable foreground and the knight remains dark', () {
    for (var i = 0; i < capPalettes.length; i++) {
      for (final night in [false, true]) {
        final s = capTheme(i, night).colorScheme;
        if (!night) {
          final style = capTheme(i, false).filledButtonTheme.style!;
          final background = style.backgroundColor!.resolve({})!;
          final foreground = style.foregroundColor!.resolve({})!;
          expect(background, capPalettes[i].primary);
          expect(contrast(background, foreground), greaterThanOrEqualTo(4.5));
        }

        for (final background in [
          s.surface,
          s.surfaceContainerLow,
          s.surfaceContainer,
          s.surfaceContainerHigh,
          s.secondaryContainer,
          s.primaryContainer,
        ]) {
          expect(
            contrast(s.primary, background),
            greaterThanOrEqualTo(4.5),
            reason: 'primary foreground $i night=$night',
          );
          expect(
            contrast(s.secondary, background),
            greaterThanOrEqualTo(4.5),
            reason: 'secondary foreground $i night=$night',
          );
        }

        expect(
          contrast(s.primary, s.onPrimary),
          greaterThanOrEqualTo(4.5),
          reason: 'primary $i night=$night',
        );
        expect(
          contrast(s.secondary, s.onSecondary),
          greaterThanOrEqualTo(4.5),
          reason: 'secondary $i night=$night',
        );
        expect(
          contrast(s.surface, s.onSurface),
          greaterThanOrEqualTo(4.5),
          reason: 'surface $i night=$night',
        );
        expect(
          contrast(s.tertiary, s.onTertiary),
          greaterThanOrEqualTo(4.5),
          reason: 'sidebar $i night=$night',
        );
      }
    }
    final knight = capTheme(
      availableThemeIds.indexOf('dark-knight'),
      false,
    ).colorScheme;
    expect(knight.brightness, Brightness.dark);
    expect(knight.surface.computeLuminance(), lessThan(.02));
    expect(knight.onPrimary, Colors.black);
  });
  testWidgets(
    'new named presets are selectable and the removed preset is absent',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final storage = TestStorage();
      final feed = PublicAdvice(
        cache: false,
        client: MockClient(
          (_) async => http.Response('{"version":1,"messages":[]}', 200),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: capTheme(0, false),
          home: PlannerShell(
            storage: storage,
            delivery: TestDelivery(),
            publicAdvice: feed,
            today: DateTime(2026, 12, 16),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-6')));
      await tester.pumpAndSettle();
      expect(find.text('نشان'), findsNothing);
      expect(find.text('اسپایدی'), findsOneWidget);
      final knight = find.byKey(
        ValueKey('theme-${availableThemeIds.indexOf('dark-knight')}'),
      );
      await tester.ensureVisible(knight);
      await tester.tap(knight);
      await tester.pumpAndSettle();
      expect(storage.data.toJson()['themeId'], 'dark-knight');
      expect(Theme.of(tester.element(knight)).brightness, Brightness.dark);
      final spidey = find.byKey(
        ValueKey('theme-${availableThemeIds.indexOf('spidey')}'),
      );
      await tester.ensureVisible(spidey);
      await tester.tap(spidey);
      await tester.pumpAndSettle();
      expect(storage.data.toJson()['themeId'], 'spidey');
      expect(Theme.of(tester.element(spidey)).brightness, Brightness.light);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      feed.dispose();
    },
  );
}
