import 'dart:io';

import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/calendar/calendar_screen.dart';
import 'package:captodo/calendar/calendar_storage.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shamsi_date/shamsi_date.dart';

class MemoryStorage implements CalendarStorage {
  CalendarData data = const CalendarData();
  bool failSave = false;

  @override
  Future<CalendarData> load() async => data;

  @override
  Future<void> save(CalendarData value) async {
    if (failSave) throw const FileSystemException('Disk unavailable');
    data = CalendarData.fromJson(value.toJson());
  }
}

void main() {
  test('week boundaries work for all start days and year crossings', () {
    final date = DateTime(2026, 1, 1);
    expect(startOfWeek(date, DateTime.saturday), DateTime(2025, 12, 27));
    for (var weekday = 1; weekday <= 7; weekday++) {
      final start = startOfWeek(date, weekday);
      expect(start.weekday, weekday);
      expect(!start.isAfter(date), isTrue);
      expect(date.difference(start).inDays, lessThan(7));
    }
    expect(shiftDays(DateTime(2024, 2, 28), 1), DateTime(2024, 2, 29));
    expect(shiftDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
    expect(
      Jalali.fromDateTime(DateTime(2026, 3, 21)).toString(),
      startsWith('Jalali(1405, 1, 1'),
    );
  });

  test('file storage preserves tasks and settings across queued writes and reloads', () async {
    final directory = await Directory.systemTemp.createTemp('captodo-test-');
    addTearDown(() => directory.delete(recursive: true));
    final storage = FileCalendarStorage(directory: directory);
    expect((await storage.load()).firstWeekday, DateTime.saturday);
    final task = CalendarTask(
      id: '1',
      date: DateTime(2026, 12, 13),
      title: 'کار فارسی / English',
      notes: 'یادداشت',
      minutes: 630,
      color: 2,
    );
    final first = storage.save(CalendarData(tasks: [task]));
    final second = storage.save(
      CalendarData(
        tasks: [task.toggle()],
        firstWeekday: DateTime.monday,
        jalali: false,
        visibleWeeks: 4,
      ),
    );
    await Future.wait([first, second]);
    final loaded = await FileCalendarStorage(directory: directory).load();
    expect(loaded.firstWeekday, DateTime.monday);
    expect(loaded.jalali, isFalse);
    expect(loaded.visibleWeeks, 4);
    expect(loaded.tasks.single.completed, isTrue);
    expect(loaded.tasks.single.title, task.title);
    expect(loaded.tasks.single.minutes, 630);
    expect(loaded.tasks.single.notes, 'یادداشت');
    final file = File('${directory.path}/CAPtodo/calendar.json');
    await file.writeAsString('invalid json');
    await expectLater(storage.load(), throwsFormatException);
    expect(await file.readAsString(), 'invalid json');
  });

  Future<void> open(
    WidgetTester tester,
    MemoryStorage storage, {
    double width = 1440,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarScreen(storage: storage, today: DateTime(2026, 12, 13)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a burst of wheel events moves exactly one week with animation', (
    tester,
  ) async {
    await open(tester, MemoryStorage());
    final week = find.byKey(const ValueKey('day-2026-12-19'));
    final initial = tester.getTopLeft(week).dy;
    final center = tester.getCenter(find.byKey(const Key('calendar-grid')));
    for (var i = 0; i < 6; i++) {
      await tester.sendEventToBinding(
        PointerScrollEvent(position: center, scrollDelta: const Offset(0, 40)),
      );
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final during = tester.getTopLeft(week).dy;
    expect(during, lessThan(initial));
    expect(during, greaterThan(100));
    await tester.pumpAndSettle();
    final after = tester.getTopLeft(week).dy;
    expect(after, lessThan(during));
    expect(
      find.byKey(const ValueKey('day-2026-12-12')).hitTestable(),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('day-2026-12-19')).hitTestable(),
      findsOneWidget,
    );
    await tester.sendEventToBinding(
      PointerScrollEvent(position: center, scrollDelta: const Offset(0, -40)),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(week).dy, closeTo(initial, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'day click validates and saves a task on the exact selected date',
    (tester) async {
      final storage = MemoryStorage();
      await open(tester, storage);
      await tester.tap(find.byKey(const ValueKey('day-2026-12-14')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ایجاد تسک'));
      await tester.pumpAndSettle();
      expect(find.text('عنوان تسک را وارد کنید'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('task-title')),
        'تسک آزمایشی',
      );
      await tester.tap(find.text('ایجاد تسک'));
      await tester.pumpAndSettle();
      expect(storage.data.tasks.single.title, 'تسک آزمایشی');
      expect(dateKey(storage.data.tasks.single.date), '2026-12-14');
      expect(find.text('تسک آزمایشی'), findsOneWidget);
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(storage.data.tasks.single.completed, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'calendar and first weekday settings persist; narrow layout fits',
    (tester) async {
      final storage = MemoryStorage();
      await open(tester, storage, width: 430);
      await tester.tap(find.byTooltip('تنظیمات تقویم'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('first-weekday')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('دوشنبه').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('شمسی'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('میلادی').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('ذخیره تنظیمات'));
      await tester.pumpAndSettle();
      expect(storage.data.firstWeekday, DateTime.monday);
      expect(storage.data.jalali, isFalse);
      expect(find.text('December 2026'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed save remains visible and can be retried', (tester) async {
    final storage = MemoryStorage()..failSave = true;
    await open(tester, storage);
    await tester.tap(find.byKey(const ValueKey('day-2026-12-14')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('task-title')), 'Keep me');
    await tester.tap(find.text('ایجاد تسک'));
    await tester.pumpAndSettle();
    expect(find.text('ذخیره مجدد'), findsOneWidget);
    expect(find.text('Keep me'), findsOneWidget);
    storage.failSave = false;
    await tester.tap(find.text('ذخیره مجدد'));
    await tester.pumpAndSettle();
    expect(storage.data.tasks.single.title, 'Keep me');
    expect(find.text('ذخیره مجدد'), findsNothing);
  });
}
