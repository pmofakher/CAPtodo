import 'dart:io';

import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/calendar/calendar_screen.dart';
import 'package:captodo/calendar/calendar_storage.dart';
import 'package:captodo/planner/occurrences.dart';
import 'package:captodo/planner/planner_controller.dart';
import 'package:captodo/planner/planner_shell.dart';
import 'package:captodo/planner/recurring_models.dart';
import 'package:captodo/planner/schedule_dialog.dart';
import 'package:captodo/planner/public_advice.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:captodo/reminders/desktop_bridge.dart';
import 'package:captodo/reminders/reminder_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class TestStorage implements CalendarStorage {
  TestStorage([this.data = const CalendarData()]);
  CalendarData data;
  bool fail = false;
  @override
  Future<CalendarData> load() async => data;
  @override
  Future<void> save(CalendarData value) async {
    if (fail) throw const FileSystemException('No disk space');
    data = CalendarData.fromJson(value.toJson());
  }
}

class TestDelivery implements ReminderDelivery {
  final messages = <(String, String)>[];
  bool fail = false;
  @override
  bool get supported => true;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> show(String title, String body) async {
    if (fail) throw StateError('Notification failed');
    messages.add((title, body));
  }
}

void main() {
  final start = DateTime(2026, 12, 13);
  Medication medicine({int count = 5}) => Medication(
    id: 'm',
    name: 'داروی نمونه',
    start: start,
    total: count,
    times: [540, 1260],
    everyDays: 2,
  );
  Routine routine({Set<int> weekdays = const {1, 2, 3, 4, 5, 6, 7}}) => Routine(
    id: 'r',
    name: 'مطالعه روزانه',
    start: start,
    minutes: 540,
    durationMinutes: 45,
    weekdays: weekdays,
    icon: 'book',
  );

  test('finite medication schedule respects quantity, interval, and final partial day', () {
    var data = CalendarData(medications: [medicine()]);
    expect(entriesOn(data, shiftDays(start, -1)), isEmpty);
    expect(entriesOn(data, start).length, 2);
    expect(entriesOn(data, shiftDays(start, 1)), isEmpty);
    expect(entriesOn(data, shiftDays(start, 2)).length, 2);
    final last = entriesOn(data, shiftDays(start, 4));
    expect(last.length, 1);
    expect(last.single.minutes, 540);
    expect(entriesOn(data, shiftDays(start, 6)), isEmpty);
    expect(data.medications.single.remaining, 5);
    data = toggleEntry(data, last.single);
    expect(data.medications.single.remaining, 4);
    expect(data.medications.single.progress, closeTo(0.2, 0.0001));
    data = toggleEntry(data, last.single);
    expect(data.medications.single.remaining, 5);
    expect(medicine().dueAt(4), DateTime(2026, 12, 17, 9));
  });

  test('recreated screens load the latest in-memory snapshot', () async {
    final controller = PlannerController(TestStorage());
    await controller.load();
    await controller.update(
      controller.data.copyWith(
        medications: [medicine()],
        routines: [routine()],
      ),
    );
    final latest = await controller.load();
    expect(latest.medications.single.total, 5);
    expect(latest.routines.single.icon, 'book');
    controller.dispose();
  });

  test('new medication, routine, completion and receipt data survive an actual file reload', () async {
    final directory = await Directory.systemTemp.createTemp('captodo-planner-');
    addTearDown(() => directory.delete(recursive: true));
    final storage = FileCalendarStorage(directory: directory);
    var data = CalendarData(
      medications: [medicine()],
      routines: [routine()],
      deliveredReminders: {'test': start.toIso8601String()},
    );
    data = toggleEntry(data, entriesOn(data, start).first);
    await storage.save(data);
    final loaded = await FileCalendarStorage(directory: directory).load();
    expect(loaded.medications.single.consumed, 1);
    expect(loaded.routines.single.durationMinutes, 45);
    expect(loaded.deliveredReminders, data.deliveredReminders);
  });

  testWidgets('calendar with recurring items fits a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarScreen(
          storage: TestStorage(
            CalendarData(medications: [medicine()], routines: [routine()]),
          ),
          today: start,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test(
    'pausing preserves consumed history without generating pending doses',
    () {
      var data = CalendarData(medications: [medicine()]);
      data = toggleEntry(data, entriesOn(data, start).first);
      data = data.copyWith(
        medications: [data.medications.single.copyWith(active: false)],
      );
      expect(entriesOn(data, start).length, 1);
      expect(entriesOn(data, start).single.completed, isTrue);
      expect(entriesOn(data, shiftDays(start, 2)), isEmpty);
    },
  );

  test('routine weekdays, independent completion, icons, duration, and calendar filter', () {
    var data = CalendarData(
      medications: [medicine()],
      routines: [
        routine(weekdays: {1, 3}),
      ],
      tasks: [CalendarTask(id: 't', date: shiftDays(start, 1), title: 'Task')],
    );
    expect(
      entriesOn(data, start).where((e) => e.kind == EntryKind.routine),
      isEmpty,
    );
    final monday = shiftDays(start, 1);
    final entry = entriesOn(
      data,
      monday,
    ).singleWhere((e) => e.kind == EntryKind.routine);
    expect(entry.durationMinutes, 45);
    expect(entry.icon, 'book');
    data = toggleEntry(data, entry);
    expect(entriesOn(data, monday).last.completed, isTrue);
    expect(entriesOn(data, shiftDays(start, 3)).single.completed, isFalse);
    expect(
      entriesOn(data.copyWith(showRoutines: false), monday).single.kind,
      EntryKind.task,
    );
    expect(data.routines.single.completed, {dayId(monday)});
  });

  test('schema 1 migration and schema 2 roundtrip retain existing tasks and new records', () {
    final old = {
      'schema': 1,
      'tasks': [CalendarTask(id: 'old', date: start, title: 'Keep').toJson()],
      'firstWeekday': 6,
      'jalali': false,
      'visibleWeeks': 2,
    };
    final migrated = CalendarData.fromJson(old);
    expect(migrated.tasks.single.title, 'Keep');
    expect(migrated.medications, isEmpty);
    final data = migrated.copyWith(
      medications: [medicine()],
      routines: [routine()],
      deliveredReminders: {'m:0': start.toIso8601String()},
      showRoutines: false,
    );
    final roundtrip = CalendarData.fromJson(data.toJson());
    expect(roundtrip.tasks.single.title, 'Keep');
    expect(roundtrip.routines.single.durationMinutes, 45);
    expect(roundtrip.medications.single.total, 5);
    expect(roundtrip.showRoutines, isFalse);
    expect(roundtrip.deliveredReminders.length, 1);
    expect(positiveNumber('۳۰', 100), 30);
    expect(positiveNumber('٤٥', 100), 45);
    expect(positiveNumber('0', 100), isNull);
  });

  test('due reminders group simultaneous items, persist receipts, and survive restart without duplicates', () async {
    var now = DateTime(2026, 12, 13, 8, 59);
    final store = TestStorage(
      CalendarData(
        medications: [medicine()],
        routines: [routine()],
        showRoutines: false,
      ),
    );
    final controller = PlannerController(store);
    await controller.load();
    final delivery = TestDelivery();
    final engine = ReminderEngine(controller, delivery, clock: () => now);
    await engine.start(runTimer: false);
    expect(delivery.messages, isEmpty);
    now = DateTime(2026, 12, 13, 9);
    await engine.tick();
    expect(delivery.messages.length, 1);
    expect(delivery.messages.single.$2, contains('45'));
    expect(store.data.deliveredReminders.length, 2);
    now = DateTime(2026, 12, 13, 9, 0, 30);
    await engine.tick();
    expect(delivery.messages.length, 1);
    engine.dispose();
    final reloaded = PlannerController(store);
    await reloaded.load();
    final restarted = ReminderEngine(reloaded, delivery, clock: () => now);
    await restarted.start(runTimer: false);
    expect(delivery.messages.length, 1);
    restarted.dispose();
    reloaded.dispose();
    controller.dispose();
  });

  test('failed deliveries retry; consumed, paused, disabled, and exhausted entries do not notify', () async {
    var now = DateTime(2026, 12, 13, 8, 59);
    final controller = PlannerController(
      TestStorage(CalendarData(medications: [medicine()])),
    );
    await controller.load();
    final delivery = TestDelivery()..fail = true;
    final engine = ReminderEngine(controller, delivery, clock: () => now);
    await engine.start(runTimer: false);
    now = DateTime(2026, 12, 13, 9);
    await engine.tick();
    expect(engine.error, isNotNull);
    expect(controller.data.deliveredReminders, isEmpty);
    delivery.fail = false;
    now = now.add(const Duration(seconds: 2));
    await engine.tick();
    expect(delivery.messages.length, 1);
    final m = controller.data.medications.single;
    await controller.update(
      controller.data.copyWith(
        medications: [
          m.copyWith(taken: {0, 1, 2, 3, 4}),
        ],
      ),
    );
    now = DateTime(2026, 12, 13, 21);
    await engine.tick();
    expect(delivery.messages.length, 1);
    await controller.update(
      controller.data.copyWith(medications: [m.copyWith(reminder: false)]),
    );
    now = DateTime(2026, 12, 15, 9);
    await engine.tick();
    expect(delivery.messages.length, 1);
    await controller.update(
      controller.data.copyWith(medications: [m.copyWith(active: false)]),
    );
    now = DateTime(2026, 12, 15, 21);
    await engine.tick();
    expect(delivery.messages.length, 1);
    engine.dispose();
    controller.dispose();
  });

  test('midnight and resume catch-up send recent reminders without flooding old ones', () async {
    var now = DateTime(2026, 12, 13, 23, 59);
    final controller = PlannerController(
      TestStorage(
        CalendarData(
          routines: [
            Routine(
              id: 'midnight',
              name: 'Night',
              start: start,
              minutes: 0,
              durationMinutes: 10,
              weekdays: {1, 2, 3, 4, 5, 6, 7},
            ),
          ],
        ),
      ),
    );
    await controller.load();
    final delivery = TestDelivery();
    final engine = ReminderEngine(controller, delivery, clock: () => now);
    await engine.start(runTimer: false);
    now = DateTime(2026, 12, 14, 0, 1);
    await engine.tick();
    expect(delivery.messages.length, 1);
    now = DateTime(2026, 12, 16, 8);
    await engine.tick();
    expect(delivery.messages.length, 1);
    engine.dispose();
    controller.dispose();
  });

  testWidgets(
    'calendar task and setting changes preserve medication and routine records',
    (tester) async {
      final store = TestStorage(
        CalendarData(medications: [medicine()], routines: [routine()]),
      );
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: CalendarScreen(storage: store, today: start),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('نمایش تقویم'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckedPopupMenuItem<bool>).first);
      await tester.pumpAndSettle();
      expect(find.text('مطالعه روزانه'), findsNothing);
      expect(store.data.medications.single.total, 5);
      expect(store.data.routines.single.name, 'مطالعه روزانه');
      expect(store.data.showRoutines, isFalse);
      await tester.tap(find.byKey(const ValueKey('day-2026-12-14')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('task-title')),
        'Independent task',
      );
      await tester.tap(find.text('ایجاد تسک'));
      await tester.pumpAndSettle();
      expect(store.data.tasks.length, 1);
      expect(store.data.medications.single.total, 5);
      expect(store.data.routines.length, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sidebar supports creating medication, tracking consumption, and creating routines separately',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = TestStorage();
      final feed = PublicAdvice(
        cache: false,
        client: MockClient(
          (_) async => http.Response('{"version":1,"messages":[]}', 200),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: PlannerShell(
            publicAdvice: feed,
            storage: store,
            delivery: TestDelivery(),
            today: start,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-7')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('list-medications')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('افزودن دارو'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('schedule-name')),
        'داروی تست',
      );
      await tester.enterText(find.byKey(const Key('pill-count')), '۳');
      await tester.tap(find.text('ذخیره برنامه'));
      await tester.pumpAndSettle();
      expect(store.data.medications.single.total, 3);
      await tester.tap(find.text('نوبت‌ها و ثبت مصرف'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(store.data.medications.single.remaining, 2);
      await tester.tap(find.text('بستن'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('روتین‌ها'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('افزودن روتین'));
      await tester.pumpAndSettle();
      expect(find.text('ساخت روتین'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('schedule-date')));
      await tester.tap(find.byKey(const Key('schedule-date')));
      await tester.pumpAndSettle();
      expect(find.text('تاریخ و ساعت روتین'), findsOneWidget);
      await tester.tap(find.text('انصراف').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('schedule-name')),
        'Read daily',
      );
      await tester.enterText(find.byKey(const Key('routine-duration')), '45');
      await tester.tap(find.text('مطالعه'));
      await tester.tap(find.text('ذخیره برنامه'));
      await tester.pumpAndSettle();
      expect(store.data.routines.single.icon, 'book');
      expect(store.data.routines.single.durationMinutes, 45);
      expect(
        find.byKey(ValueKey('routine-card-${store.data.routines.single.id}')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      feed.dispose();
    },
  );
}
