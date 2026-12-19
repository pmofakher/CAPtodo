import 'dart:io';
import 'dart:convert';

import 'package:captodo/calendar/calendar_storage.dart';
import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/calendar/calendar_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:captodo/appearance/app_theme.dart';

import 'package:captodo/planner/planner_shell.dart';
import 'package:captodo/planner/public_advice.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'planner_test.dart' show TestStorage, TestDelivery;
import 'calendar_test.dart' show MemoryStorage;

void main() {
  test('renamed Windows support folder reads legacy data without overriding a newer file', () async {
    final directory = await Directory.systemTemp.createTemp('captodo-rename-');
    addTearDown(() => directory.delete(recursive: true));
    final oldFile = File('${directory.path}/CAPtodo/CAPtodo/calendar.json');
    await oldFile.parent.create(recursive: true);
    await oldFile.writeAsString(
      jsonEncode(
        CalendarData(
          themeIndex: 0,
          tasks: [
            CalendarTask(
              id: 'old',
              date: DateTime(2026, 12, 15),
              title: 'Old task',
            ),
          ],
        ).toJson(),
      ),
    );
    final storage = FileCalendarStorage(
      directory: Directory('${directory.path}/CAP ToDo'),
    );
    final old = await storage.load();
    expect(old.tasks.single.id, 'old');
    await storage.save(old.copyWith(themeIndex: 2));
    expect((await storage.load()).themeIndex, 2);
    expect(await oldFile.exists(), true);
    expect(
      CalendarData.fromJson(jsonDecode(await oldFile.readAsString()))
          .themeIndex,
      0,
    );
  });

  testWidgets(
    'appearance controls immediately theme the calendar and dialogs and persist choices',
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
            today: DateTime(2026, 12, 15),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-6')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('theme-3')));
      await tester.pumpAndSettle();
      expect(storage.data.themeIndex, 3);
      await tester.tap(find.byKey(const ValueKey('nav-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dark-mode')));
      await tester.pumpAndSettle();
      expect(storage.data.darkMode, true);
      await tester.tap(find.byKey(const ValueKey('nav-6')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('theme-2')));
      await tester.pumpAndSettle();
      expect(storage.data.darkMode, true);
      expect(storage.data.themeIndex, 2);
      await tester.tap(find.byKey(const Key('time-format')));
      await tester.pumpAndSettle();
      expect(storage.data.use24HourFormat, true);
      await tester.tap(find.byKey(const ValueKey('nav-0')));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(CalendarScreen))).brightness,
        Brightness.dark,
      );
      await tester.tapAt(
        tester
                .getRect(find.byKey(const ValueKey('day-2026-12-17')))
                .bottomCenter -
            const Offset(0, 12),
      );
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(AlertDialog))).brightness,
        Brightness.dark,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      feed.dispose();
    },
  );

  test('theme preference survives disk roundtrip and unrelated task edits', () {
    final old = CalendarData.fromJson({
      'schema': 3,
      'tasks': [],
      'firstWeekday': 6,
      'jalali': true,
      'visibleWeeks': 3,
    });
    expect(old.themeIndex, 1);
    expect(old.darkMode, false);
    final chosen = old.copyWith(themeIndex: 3, darkMode: true);
    final restored = CalendarData.fromJson(
      chosen.copyWith(visibleWeeks: 2).toJson(),
    );
    expect(restored.themeIndex, 3);
    expect(restored.darkMode, true);
    expect(restored.visibleWeeks, 2);
    final invalid = CalendarData.fromJson({
      ...restored.toJson(),
      'themeIndex': 99,
      'themeId': 'unknown',
    });
    expect(invalid.themeIndex, 1);
  });
  test('four palettes differ and night mode uses readable dark surfaces', () {
    expect(
      {for (var i = 0; i < 4; i++) capTheme(i, false).colorScheme.primary}
          .length,
      4,
    );
    for (var i = 0; i < 4; i++) {
      final scheme = capTheme(i, false).colorScheme;
      expect(
        (scheme.onSurface.computeLuminance() + .05) /
            (scheme.surface.computeLuminance() + .05),
        lessThan(1 / 4.5),
      );
    }
    final dark = capTheme(3, true).colorScheme;
    expect(dark.brightness, Brightness.dark);
    expect(dark.surface.computeLuminance(), lessThan(.02));
    expect(
      (dark.onSurface.computeLuminance() + .05) /
          (dark.surface.computeLuminance() + .05),
      greaterThan(4.5),
    );
    expect(dark.primary, isNot(capTheme(0, true).colorScheme.primary));
  });
  testWidgets(
    'mouse clicks in empty day space create a task on that exact date',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final storage = MemoryStorage();
      await tester.pumpWidget(
        MaterialApp(
          home: CalendarScreen(storage: storage, today: DateTime(2026, 12, 15)),
        ),
      );
      await tester.pumpAndSettle();
      final day = find.byKey(const ValueKey('day-2026-12-16'));
      final rect = tester.getRect(day);
      await tester.tapAt(
        Offset(rect.center.dx, rect.bottom - 12),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.text('تسک جدید'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('task-title')),
        'Mouse-created task',
      );
      await tester.tap(find.text('ایجاد تسک'));
      await tester.pumpAndSettle();
      expect(dateKey(storage.data.tasks.single.date), '2026-12-16');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('day cells have no plus button and still open task creation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final storage = MemoryStorage();
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarScreen(storage: storage, today: DateTime(2026, 12, 15)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('add-task-2026-12-17')), findsNothing);
    await tester.tapAt(
      tester
              .getRect(find.byKey(const ValueKey('day-2026-12-17')))
              .bottomCenter -
          const Offset(0, 12),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(find.text('تسک جدید'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('task-title')), 'Thursday');
    await tester.tap(find.text('ایجاد تسک'));
    await tester.pumpAndSettle();
    expect(dateKey(storage.data.tasks.single.date), '2026-12-17');
  });
}
