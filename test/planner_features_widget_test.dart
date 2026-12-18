import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/calendar/calendar_screen.dart';
import 'package:captodo/calendar/task_dialog.dart';
import 'package:captodo/calendar/task_result_tile.dart';
import 'package:captodo/planner/planner_controller.dart';
import 'package:captodo/planner/routine_dashboard.dart';
import 'package:captodo/planner/recurring_models.dart';
import 'package:captodo/planner/task_lists_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'calendar_test.dart' show MemoryStorage;

void main() {
  testWidgets('inline search opens a matching task with its priority', (
    tester,
  ) async {
    final date = DateTime(2026, 12, 19);
    final storage = MemoryStorage()
      ..data = CalendarData(
        tasks: [
          CalendarTask(id: '1', date: date, title: 'یادگیری گیت', color: 3),
          CalendarTask(id: '2', date: date, title: 'خرید', color: 0),
        ],
      );
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarScreen(storage: storage, today: date),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('task-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('task-search-input')), 'گيت');
    await tester.pumpAndSettle();
    final tile = find.byType(TaskResultTile);
    expect(tester.widget<TaskResultTile>(tile).task.color, 3);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byType(TaskDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom list and task share the calendar snapshot', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final controller = PlannerController(storage);
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TaskListsPage(controller: controller)),
      ),
    );
    await tester.tap(find.byKey(const Key('create-task-list')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('task-list-name')), 'پروژه');
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('افزودن تسک'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('task-title')), 'طرح جدید');
    await tester.tap(find.text('ایجاد تسک'));
    await tester.pumpAndSettle();
    expect(storage.data.tasks.single.listId, storage.data.taskLists.single.id);
    expect(find.byType(TaskResultTile), findsOneWidget);
  });

  testWidgets('check-in updates routine goal and monthly comparison', (
    tester,
  ) async {
    final date = DateTime(2026, 12, 19);
    final storage = MemoryStorage()
      ..data = CalendarData(
        jalali: false,
        routines: [
          Routine(
            id: 'read',
            name: 'کتاب',
            start: DateTime(2026, 11),
            minutes: 0,
            durationMinutes: 20,
            weekdays: {},
            weeklyGoal: 5,
            completed: const {'2026-11-25'},
          ),
        ],
      );
    final controller = PlannerController(storage);
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: controller,
            builder: (_, _) => RoutineDashboard(
              controller: controller,
              today: date,
              onEdit: (_) {},
              onRemove: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('routine-check-read')));
    await tester.pumpAndSettle();
    expect(find.text('1 از 5 در این هفته'), findsOneWidget);
    expect(find.text('ماه انتخاب‌شده: 1 بار · ماه قبل: 1 بار'), findsOneWidget);
  });
}
