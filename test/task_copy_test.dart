import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/calendar/calendar_screen.dart';
import 'package:captodo/calendar/task_copy.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planner_test.dart' show TestStorage;

void main() {
  CalendarTask task(String id, int day, {bool completed = false}) =>
      CalendarTask(
        id: id,
        date: DateTime(2026, 12, day),
        title: 'Task $id',
        notes: 'Notes $id',
        minutes: id == 'a' ? 600 : 900,
        color: id == 'a' ? 1 : 2,
        completed: completed,
      );

  test('group copies follow the grabbed anchor, preserve day offsets and metadata, and start unchecked', () {
    final a = CalendarTask(
      id: 'a',
      date: DateTime(2026, 12, 31),
      title: 'A',
      notes: 'یادداشت',
      minutes: 600,
      color: 2,
      completed: true,
    );
    final b = CalendarTask(
      id: 'b',
      date: DateTime(2027, 1, 2),
      title: 'B',
      minutes: 900,
    );
    final bundle = TaskCopyBundle(anchorId: 'b', tasks: [a, b]);
    var sequence = 0;
    final copies = duplicateTasks(
      bundle,
      DateTime(2026, 12, 30),
      createId: () => 'copy-${sequence++}',
      existingIds: ['a', 'b'],
    );
    expect(copies.map((copy) => dateKey(copy.date)), [
      '2026-12-28',
      '2026-12-30',
    ]);
    expect(copies.first.notes, 'یادداشت');
    expect(copies.first.color, 2);
    expect(copies.first.minutes, 600);
    expect(copies.last.minutes, 900);
    expect(
      copies.every((copy) => !copy.completed && copy.kind == EntryKind.task),
      isTrue,
    );
    expect(a.completed, isTrue);
    expect(dateKey(a.date), '2026-12-31');
    expect(bundle.previewDates(DateTime(2026, 12, 30)), {
      '2026-12-28',
      '2026-12-30',
    });
    final sameDay = duplicateTasks(
      bundle,
      b.date,
      createId: () => 'again-${sequence++}',
      existingIds: ['a', 'b', ...copies.map((copy) => copy.id)],
    );
    expect(sameDay.map((copy) => dateKey(copy.date)), [
      '2026-12-31',
      '2027-01-02',
    ]);
    expect(
      sameDay
          .map((copy) => copy.id)
          .toSet()
          .intersection(copies.map((copy) => copy.id).toSet()),
      isEmpty,
    );
  });

  test('invalid groups, recurring entries and ID collisions cannot create corrupt copies', () {
    expect(() => TaskCopyBundle(anchorId: 'a', tasks: []), throwsArgumentError);
    expect(
      () => TaskCopyBundle(anchorId: 'missing', tasks: [task('a', 13)]),
      throwsArgumentError,
    );
    expect(
      () =>
          TaskCopyBundle(anchorId: 'a', tasks: [task('a', 13), task('a', 14)]),
      throwsArgumentError,
    );
    expect(
      () => TaskCopyBundle(
        anchorId: 'm',
        tasks: [
          CalendarTask(
            id: 'm',
            date: DateTime(2026),
            title: 'Medicine',
            kind: EntryKind.medication,
          ),
        ],
      ),
      throwsArgumentError,
    );
    final bundle = TaskCopyBundle(anchorId: 'a', tasks: [task('a', 13)]);
    expect(
      () => duplicateTasks(
        bundle,
        DateTime(2026, 12, 15),
        createId: () => 'a',
        existingIds: ['a'],
      ),
      throwsStateError,
    );
  });

  Future<void> open(WidgetTester tester, TestStorage storage) async {
    tester.view.physicalSize = const Size(1440, 900);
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

  Finder tile(String id) => find.byKey(ValueKey('task-$id'));
  Finder day(int day) =>
      find.byKey(ValueKey('drop-2026-12-${day.toString().padLeft(2, '0')}'));
  bool selected(WidgetTester tester, String id) =>
      tester.widget<Semantics>(tile(id)).properties.selected ?? false;

  Future<TestGesture> startDrag(WidgetTester tester, String id) async {
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.down(tester.getCenter(tile(id)));
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    return gesture;
  }

  testWidgets(
    'Ctrl clicks toggle multiple selections without opening a dialog or completing tasks',
    (tester) async {
      final storage = TestStorage(
        CalendarData(tasks: [task('a', 13), task('b', 14)]),
      );
      await open(tester, storage);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.tap(tile('a'));
      await tester.pump();
      await tester.tap(tile('b'));
      await tester.pump();
      expect(selected(tester, 'a'), isTrue);
      expect(selected(tester, 'b'), isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      expect(storage.data.tasks.every((task) => !task.completed), isTrue);
      await tester.tap(tile('a'));
      await tester.pump();
      expect(selected(tester, 'a'), isFalse);
      expect(selected(tester, 'b'), isTrue);
      await tester.tap(
        find.descendant(of: tile('a'), matching: find.byType(Checkbox)),
      );
      await tester.pump();
      expect(selected(tester, 'a'), isTrue);
      expect(storage.data.tasks.every((task) => !task.completed), isTrue);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(selected(tester, 'b'), isFalse);
    },
  );

  testWidgets(
    'Alt mouse drag creates one persisted copy and retains the original',
    (tester) async {
      final storage = TestStorage(
        CalendarData(tasks: [task('a', 13, completed: true)]),
      );
      await open(tester, storage);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
      final gesture = await startDrag(tester, 'a');
      await gesture.moveTo(tester.getCenter(day(16)));
      await tester.pump();
      expect(find.textContaining('مقصد:'), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
      expect(storage.data.tasks.length, 2);
      final copy = storage.data.tasks.last;
      expect(copy.id, isNot('a'));
      expect(dateKey(copy.date), '2026-12-16');
      expect(copy.minutes, 600);
      expect(copy.notes, 'Notes a');
      expect(copy.completed, isFalse);
      expect(storage.data.tasks.first.completed, isTrue);
      expect(dateKey(storage.data.tasks.first.date), '2026-12-13');
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'selected group can be dragged from either member after releasing Ctrl',
    (tester) async {
      final storage = TestStorage(
        CalendarData(tasks: [task('a', 13), task('b', 15)]),
      );
      await open(tester, storage);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlRight);
      await tester.tap(tile('a'));
      await tester.tap(tile('b'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlRight);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altRight);
      await tester.pump();
      final gesture = await startDrag(tester, 'b');
      await gesture.moveTo(tester.getCenter(day(14)));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altRight);
      await tester.pump();
      expect(storage.data.tasks.length, 4);
      final copies = storage.data.tasks.skip(2).toList();
      expect(copies.map((copy) => dateKey(copy.date)), [
        '2026-12-12',
        '2026-12-14',
      ]);
      expect(copies.map((copy) => copy.minutes), [600, 900]);
      expect(storage.data.tasks.map((copy) => copy.id).toSet().length, 4);
      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets('drag without Alt moves the same task to the destination day', (
    tester,
  ) async {
    final storage = TestStorage(CalendarData(tasks: [task('a', 13)]));
    await open(tester, storage);
    final gesture = await startDrag(tester, 'a');
    await gesture.moveTo(tester.getCenter(day(16)));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(storage.data.tasks.length, 1);
    expect(dateKey(storage.data.tasks.single.date), '2026-12-16');
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets(
    'releasing Alt before drop cancels the copy; a later drag still works',
    (tester) async {
      final storage = TestStorage(CalendarData(tasks: [task('a', 13)]));
      await open(tester, storage);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
      final first = await startDrag(tester, 'a');
      await first.moveTo(tester.getCenter(day(16)));
      await tester.pump();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
      await first.up();
      await tester.pumpAndSettle();
      expect(storage.data.tasks.length, 1);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
      final second = await startDrag(tester, 'a');
      await second.moveTo(tester.getCenter(day(17)));
      await second.up();
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      expect(storage.data.tasks.length, 2);
      expect(dateKey(storage.data.tasks.last.date), '2026-12-17');
    },
  );

  testWidgets(
    'Escape and dropping outside the grid cancel without creating tasks',
    (tester) async {
      final storage = TestStorage(CalendarData(tasks: [task('a', 13)]));
      await open(tester, storage);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
      final escaped = await startDrag(tester, 'a');
      await escaped.moveTo(tester.getCenter(day(16)));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await escaped.up();
      await tester.pumpAndSettle();
      expect(storage.data.tasks.length, 1);
      final outside = await startDrag(tester, 'a');
      await outside.moveTo(const Offset(100, 25));
      await outside.up();
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      expect(storage.data.tasks.length, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'drag remains usable when scrolling removes the source week from the viewport',
    (tester) async {
      final storage = TestStorage(CalendarData(tasks: [task('a', 12)]));
      await open(tester, storage);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
      final gesture = await startDrag(tester, 'a');
      final center = tester.getCenter(find.byKey(const Key('calendar-grid')));
      for (var i = 0; i < 2; i++) {
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: center,
            scrollDelta: const Offset(0, 40),
          ),
        );
        await tester.pumpAndSettle();
      }
      expect(tile('a'), findsNothing);
      await gesture.moveTo(tester.getCenter(day(28)));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(storage.data.tasks.length, 2);
      expect(dateKey(storage.data.tasks.last.date), '2026-12-28');
      final next = await startDrag(tester, storage.data.tasks.last.id);
      await next.moveTo(tester.getCenter(day(29)));
      await next.up();
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      expect(storage.data.tasks.length, 3);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed duplicate save keeps copies visible and supports retry', (
    tester,
  ) async {
    final storage = TestStorage(CalendarData(tasks: [task('a', 13)]))
      ..fail = true;
    await open(tester, storage);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.pump();
    final gesture = await startDrag(tester, 'a');
    await gesture.moveTo(tester.getCenter(day(16)));
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    expect(storage.data.tasks.length, 1);
    expect(find.text('Task a'), findsNWidgets(2));
    expect(find.text('ذخیره مجدد'), findsOneWidget);
    storage.fail = false;
    await tester.tap(find.text('ذخیره مجدد'));
    await tester.pumpAndSettle();
    expect(storage.data.tasks.length, 2);
  });
}
