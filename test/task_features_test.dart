import 'dart:convert';

import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/calendar/calendar_screen.dart';
import 'package:captodo/calendar/task_date_picker.dart';
import 'package:captodo/calendar/task_dialog.dart';
import 'package:captodo/planner/advice_page.dart';
import 'package:captodo/planner/planner_controller.dart';
import 'package:captodo/planner/public_advice.dart';
import 'package:captodo/planner/shortcuts_page.dart';
import 'package:captodo/reminders/reminder_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'planner_test.dart' show TestStorage, TestDelivery;

void main() {
  test('schema 2 priorities migrate by meaning and all three task outcomes persist', () {
    final old = {
      'schema': 2,
      'firstWeekday': 6,
      'jalali': true,
      'visibleWeeks': 3,
      'tasks': [
        for (var color = 0; color < 4; color++)
          {
            'id': '$color',
            'date': '2026-12-13',
            'title': 'Task',
            'color': color,
            'completed': color == 0,
          },
      ],
    };
    final migrated = CalendarData.fromJson(old);
    expect(migrated.tasks.map((task) => task.color), [2, 1, 3, 0]);
    expect(migrated.tasks.first.status, TaskStatus.done);
    for (final status in TaskStatus.values) {
      final task = migrated.tasks.first.copyWith(
        status: status,
        reminderMinutes: 10,
        minutes: 600,
      );
      final restored = CalendarTask.fromJson(task.toJson());
      expect(restored.status, status);
      expect(restored.completed, status == TaskStatus.done);
      expect(restored.reminderMinutes, 10);
    }
    expect(taskPriorityLabels, ['اختیاری', 'عادی', 'مهم', 'حیاتی']);
  });

  test('task lead reminders cross midnight, skip done/cancelled, and rearm after rescheduling', () async {
    var now = DateTime(2026, 12, 13, 23, 54);
    final task = CalendarTask(
      id: 'lead',
      date: DateTime(2026, 12, 14),
      title: 'Tomorrow',
      minutes: 5,
      reminderMinutes: 10,
    );
    final controller = PlannerController(
      TestStorage(
        CalendarData(
          tasks: [
            task,
            task.copyWith(title: 'Done', status: TaskStatus.done),
            task.copyWith(title: 'Cancelled', status: TaskStatus.cancelled),
          ],
        ),
      ),
    );
    await controller.load();
    final delivery = TestDelivery();
    final engine = ReminderEngine(controller, delivery, clock: () => now);
    await engine.start(runTimer: false);
    expect(delivery.messages, isEmpty);
    now = DateTime(2026, 12, 13, 23, 55);
    await engine.tick();
    expect(delivery.messages.length, 1);
    expect(delivery.messages.single.$1, 'یادآوری تسک');
    expect(delivery.messages.single.$2, contains('Tomorrow'));
    expect(delivery.messages.single.$2, isNot(contains('Cancelled')));
    await engine.tick();
    expect(delivery.messages.length, 1);
    final rescheduled = task.copyWith(
      date: DateTime(2026, 12, 14),
      minutes: 20,
      status: TaskStatus.pending,
    );
    await controller.update(controller.data.copyWith(tasks: [rescheduled]));
    now = DateTime(2026, 12, 14, 0, 10);
    await engine.tick();
    expect(delivery.messages.length, 2);
    expect(controller.data.deliveredReminders.length, 2);
    engine.dispose();
    controller.dispose();
  });

  test('public advice validates the author feed and preserves cached in-memory content on a failed refresh', () async {
    var fail = false;
    final feed = PublicAdvice(
      cache: false,
      client: MockClient(
        (_) async => http.Response(
          fail
              ? 'invalid'
              : jsonEncode({
                  'version': 1,
                  'messages': ['متن نویسنده', 'متن دوم'],
                }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    await feed.refresh();
    expect(feed.messages, ['متن نویسنده', 'متن دوم']);
    fail = true;
    await feed.refresh();
    expect(feed.messages.length, 2);
    expect(feed.error, isNotNull);
    expect(
      () => decodePublicAdvice('{"version":1,"messages":[""]}'),
      throwsFormatException,
    );
    feed.dispose();
  });

  test(
    'a newly created upcoming task whose lead boundary passed still warns once',
    () async {
      final now = DateTime(2026, 12, 13, 9, 58);
      final controller = PlannerController(TestStorage());
      await controller.load();
      final delivery = TestDelivery();
      final engine = ReminderEngine(controller, delivery, clock: () => now);
      await engine.start(runTimer: false);
      await controller.update(
        CalendarData(
          tasks: [
            CalendarTask(
              id: 'new',
              date: DateTime(2026, 12, 13),
              title: 'Soon',
              minutes: 600,
              reminderMinutes: 10,
            ),
          ],
        ),
      );
      await engine.tick();
      await engine.tick();
      expect(delivery.messages.length, 1);
      expect(delivery.messages.single.$2, contains('Soon'));
      engine.dispose();
      controller.dispose();
    },
  );

  Future<void> size(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    'clicking a task edits it with priority, status and a dual-calendar date/time picker',
    (tester) async {
      await size(tester);
      final store = TestStorage(
        CalendarData(
          tasks: [
            CalendarTask(
              id: 'a',
              date: DateTime(2026, 12, 13),
              title: 'Original',
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CalendarScreen(storage: store, today: DateTime(2026, 12, 13)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('task-a')));
      await tester.pumpAndSettle();
      expect(find.text('ویرایش تسک'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('task-title')), 'Updated');
      await tester.tap(find.byKey(const ValueKey('task-priority-3')));
      await tester.tap(find.byKey(const Key('task-calendar-button')));
      await tester.pumpAndSettle();
      expect(find.byType(TaskDatePicker), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('picker-2026-12-15')));
      await tester.tap(find.byKey(const Key('picker-hour')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('انتخاب زمان'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ذخیره تغییرات'));
      await tester.pumpAndSettle();
      expect(store.data.tasks.single.title, 'Updated');
      expect(store.data.tasks.single.id, 'a');
      expect(store.data.tasks.single.color, 3);
      expect(dateKey(store.data.tasks.single.date), '2026-12-15');
      expect(store.data.tasks.single.minutes, 600);
      expect(store.data.tasks.single.reminderMinutes, 10);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'task status chooser restores pending and the calendar icon reschedules',
    (tester) async {
      await size(tester);
      final store = TestStorage(
        CalendarData(
          tasks: [
            CalendarTask(id: 'a', date: DateTime(2026, 12, 13), title: 'Plan'),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CalendarScreen(storage: store, today: DateTime(2026, 12, 13)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('task-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('انجام نشده'));
      await tester.tap(find.text('ذخیره تغییرات'));
      await tester.pumpAndSettle();
      expect(store.data.tasks.single.status, TaskStatus.cancelled);
      await tester.tap(find.byKey(const ValueKey('task-a')));
      await tester.pumpAndSettle();
      expect(find.text('زمان دیگر'), findsNothing);
      await tester.tap(find.text('در انتظار انجام'));
      await tester.tap(find.byKey(const Key('task-calendar-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('picker-2026-12-16')));
      await tester.tap(find.text('انتخاب زمان'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ذخیره تغییرات'));
      await tester.pumpAndSettle();
      expect(store.data.tasks.single.status, TaskStatus.pending);
      expect(dateKey(store.data.tasks.single.date), '2026-12-16');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'author drafts stay private and normal users see only today\'s published entry',
    (tester) async {
      await size(tester);
      final planner = PlannerController(TestStorage());
      await planner.load();
      final feed = PublicAdvice(
        cache: false,
        clock: () => DateTime.utc(2026, 12, 15, 1),
        client: MockClient(
          (_) async => http.Response(
            '{"version":1,"messages":["Published author text","Tomorrow text"]}',
            200,
          ),
        ),
      );
      await feed.refresh();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdvicePage(controller: planner, feed: feed, authorMode: true),
          ),
        ),
      );
      await tester.tap(find.text('افزودن پیش‌نویس'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('advice-text')),
        'Private author draft',
      );
      await tester.tap(find.text('ذخیره پند'));
      await tester.pumpAndSettle();
      expect(planner.data.advice.single, 'Private author draft');
      await tester.tap(find.text('خروجی برای انتشار'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectableText), findsOneWidget);
      await tester.tap(find.text('بستن'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdvicePage(controller: planner, feed: feed),
          ),
        ),
      );
      expect(find.text('Published author text'), findsOneWidget);
      expect(find.text('Private author draft'), findsNothing);
      expect(find.text('Tomorrow text'), findsNothing);
      expect(find.text('افزودن پیش‌نویس'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      feed.dispose();
      planner.dispose();
    },
  );

  testWidgets('shortcut help displays the implemented keyboard actions', (
    tester,
  ) async {
    await size(tester);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ShortcutsPage())),
    );
    expect(find.text('Ctrl + کلیک'), findsOneWidget);
    expect(find.text('Alt + درگ'), findsOneWidget);
    expect(find.text('Esc'), findsOneWidget);
  });
}
