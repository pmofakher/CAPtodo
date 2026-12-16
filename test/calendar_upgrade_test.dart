import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/calendar/calendar_screen.dart';
import 'package:captodo/calendar/task_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:captodo/calendar/task_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planner_test.dart' show TestStorage, TestDelivery;
import 'sync_test.dart' show FakeDrive, MemorySyncPreferences;

import 'package:captodo/planner/planner_shell.dart';
import 'package:captodo/planner/public_advice.dart';
import 'package:captodo/planner/advice_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class ConnectingDrive extends FakeDrive {
  int connects = 0;
  @override
  Future<void> connect() async {
    connects++;
    account = 'tester@example.com';
  }
}

void main() {
  test('subtasks roundtrip, survive moving, and copies have independent unchecked children', () {
    final task = CalendarTask(
      id: 'parent',
      date: DateTime(2026, 12, 15),
      title: 'Parent',
      subtasks: [
        const TaskSubtask(id: 'child', title: 'Step one', completed: true),
      ],
    );
    final restored = CalendarTask.fromJson(task.toJson());
    expect(restored.subtasks.single.completed, true);
    final bundle = TaskCopyBundle(anchorId: task.id, tasks: [task]);
    final moved = moveTasks([task], bundle, DateTime(2026, 12, 17));
    expect(moved.single.id, 'parent');
    expect(dateKey(moved.single.date), '2026-12-17');
    expect(moved.single.subtasks.single.id, 'child');
    expect(moved.single.subtasks.single.completed, true);
    final copies = duplicateTasks(
      bundle,
      DateTime(2026, 12, 18),
      createId: () => 'new-parent',
      existingIds: ['parent'],
    );
    expect(copies.single.subtasks.single.title, 'Step one');
    expect(copies.single.subtasks.single.id, isNot('child'));
    expect(copies.single.subtasks.single.completed, false);
  });
  test(
    'week range accepts 2 through 6 and migrates older one-week settings',
    () {
      final json = const CalendarData().toJson();
      for (final count in [2, 3, 4, 5, 6]) {
        expect(
          CalendarData.fromJson({...json, 'visibleWeeks': count}).visibleWeeks,
          count,
        );
      }
      expect(
        CalendarData.fromJson({...json, 'visibleWeeks': 1}).visibleWeeks,
        2,
      );
      expect(
        CalendarData.fromJson({...json, 'visibleWeeks': 99}).visibleWeeks,
        6,
      );
    },
  );
  testWidgets(
    'task editor starts with one subtask and adds multiple saved rows',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final task = CalendarTask(
        id: 'a',
        date: DateTime(2026, 12, 15),
        title: 'Parent',
      );
      final storage = TestStorage(CalendarData(tasks: [task]));
      await tester.pumpWidget(
        MaterialApp(
          home: CalendarScreen(storage: storage, today: DateTime(2026, 12, 15)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Parent'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('subtask-title-0')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('subtask-title-0')),
        'First step',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('add-subtask-0')));
      await tester.tap(find.byKey(const ValueKey('add-subtask-0')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('subtask-title-1')),
        'Second step',
      );
      await tester.tap(find.text('ذخیره تغییرات'));
      await tester.pumpAndSettle();
      expect(storage.data.tasks.single.subtasks.map((s) => s.title), [
        'First step',
        'Second step',
      ]);
      await tester.tap(find.text('Parent'));
      await tester.pumpAndSettle();
      expect(find.text('Second step'), findsOneWidget);
    },
  );
  Future<void> open(
    WidgetTester tester,
    TestStorage storage,
    DateTime today, {
    Size size = const Size(1440, 1000),
    MaterialTapTargetSize tapTargetSize = MaterialTapTargetSize.shrinkWrap,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(materialTapTargetSize: tapTargetSize),
        home: CalendarScreen(storage: storage, today: today),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Today resets six-week view and centers the current week', (
    tester,
  ) async {
    final storage = TestStorage(const CalendarData(visibleWeeks: 6));
    await open(tester, storage, DateTime(2026, 12, 15));
    await tester.tap(find.text('امروز'));
    await tester.pumpAndSettle();
    expect(storage.data.visibleWeeks, 3);
    final before = tester.getRect(find.byKey(const ValueKey('day-2026-12-05')));
    final current = tester.getRect(
      find.byKey(const ValueKey('day-2026-12-12')),
    );
    final after = tester.getRect(find.byKey(const ValueKey('day-2026-12-19')));
    expect(current.top - before.top, closeTo(after.top - current.top, 1));
    expect(
      find.byKey(const ValueKey('day-2026-12-05')).hitTestable(),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('day-2026-12-19')).hitTestable(),
      findsOneWidget,
    );
  });
  testWidgets(
    'six-week Gregorian view shows English weekdays and month starts without secondary numbers',
    (tester) async {
      final storage = TestStorage(
        const CalendarData(visibleWeeks: 6, jalali: false),
      );
      await open(
        tester,
        storage,
        DateTime(2026, 12, 28),
        size: const Size(800, 600),
      );
      expect(find.text('Saturday'), findsOneWidget);
      expect(find.text('چهارشنبه'), findsNothing);
      final day = find.byKey(const ValueKey('day-2027-01-01'));
      expect(
        find.descendant(of: day, matching: find.text('January')),
        findsOneWidget,
      );
      expect(find.text('1/1'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'future cancellation has its own label, stays crossed out with X and can be deleted',
    (tester) async {
      final date = DateTime(2035, 1, 1);
      final storage = TestStorage(
        CalendarData(
          tasks: [
            CalendarTask(
              id: 'future',
              date: date,
              title: 'Future task',
              color: 3,
            ),
          ],
        ),
      );
      await open(tester, storage, date);
      final tile = find.byKey(const ValueKey('task-future'));
      await tester.tap(
        tile,
        buttons: kSecondaryMouseButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.text('انجام نمی‌دم'), findsOneWidget);
      expect(find.text('حذف تسک'), findsOneWidget);
      await tester.tap(find.text('انجام نمی‌دم'));
      await tester.pumpAndSettle();
      expect(storage.data.tasks.single.status, TaskStatus.cancelled);
      final label = tester
          .widgetList<Text>(
            find.descendant(of: tile, matching: find.byType(Text)),
          )
          .firstWhere((value) => value.data == 'Future task');
      expect(label.style!.decoration, TextDecoration.lineThrough);
      expect(
        find.descendant(of: tile, matching: find.byIcon(Icons.close)),
        findsOneWidget,
      );
      await tester.tap(
        tile,
        buttons: kSecondaryMouseButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('حذف تسک'));
      await tester.pumpAndSettle();
      expect(storage.data.tasks, isEmpty);
    },
  );
  test('past and future cancellation labels follow the scheduled time', () {
    final now = DateTime(2026, 12, 15, 12);
    final task = CalendarTask(
      id: 'timed',
      date: DateTime(2026, 12, 15),
      title: 'Task',
      minutes: 13 * 60,
    );
    expect(
      statusLabelFor(task, TaskStatus.cancelled, now: now),
      'انجام نمی‌دم',
    );
    expect(
      statusLabelFor(
        task.copyWith(minutes: 11 * 60),
        TaskStatus.cancelled,
        now: now,
      ),
      'انجام نشد',
    );
  });
  testWidgets(
    'sidebar anchors settings at the bottom, reloads the daily feed and quick-sync logs in then uploads',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var requests = 0;
      final feed = PublicAdvice(
        cache: false,
        client: MockClient((_) async {
          requests++;
          return http.Response('{"version":1,"messages":["Daily quote"]}', 200);
        }),
      );
      final drive = ConnectingDrive()..account = null;
      await tester.pumpWidget(
        MaterialApp(
          home: PlannerShell(
            storage: TestStorage(),
            delivery: TestDelivery(),
            publicAdvice: feed,
            drive: drive,
            syncPreferences: MemorySyncPreferences(),
            today: DateTime(2026, 12, 15),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('nav-5')), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('nav-6'))).dy,
        greaterThan(tester.getBottomLeft(find.byType(AdviceCard)).dy),
      );
      final selected = feed.currentMessage;
      final before = requests;
      await tester.tap(find.byKey(const Key('refresh-advice')));
      await tester.pumpAndSettle();
      expect(requests, before + 1);
      expect(feed.currentMessage, selected);
      await tester.tap(find.byKey(const Key('quick-sync')));
      await tester.pumpAndSettle();
      expect(drive.connects, 1);
      expect(drive.history.length, 1);
      await tester.pumpWidget(const SizedBox());
      feed.dispose();
    },
  );
  testWidgets(
    'populated month-start day remains accessible in a short six-week viewport',
    (tester) async {
      final storage = TestStorage(
        CalendarData(
          visibleWeeks: 6,
          jalali: false,
          tasks: [
            for (var i = 0; i < 5; i++)
              CalendarTask(
                id: 'small-$i',
                date: DateTime(2027, 1, 1),
                title: 'Month task $i',
              ),
          ],
        ),
      );
      await open(
        tester,
        storage,
        DateTime(2026, 12, 28),
        size: const Size(800, 540),
        tapTargetSize: MaterialTapTargetSize.padded,
      );
      final more = find.byKey(const ValueKey('overflow-2027-01-01'));
      expect(more.hitTestable(), findsOneWidget);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text('Month task 0'), findsOneWidget);
      expect(find.text('Month task 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
