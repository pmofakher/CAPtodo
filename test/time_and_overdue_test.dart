import 'package:flutter/material.dart';
import 'package:captodo/calendar/task_date_picker.dart';
import 'package:captodo/planner/planner_controller.dart';

import 'planner_test.dart' show TestStorage;

import 'package:captodo/planner/overdue_tasks.dart';
import 'package:captodo/calendar/time_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/appearance/app_theme.dart';

void main() {
  testWidgets(
    'overdue monitor catches expiry in the background and after a long pause',
    (tester) async {
      var now = DateTime(2026, 12, 16, 9);
      final storage = TestStorage(
        CalendarData(
          tasks: [CalendarTask(id: 'a', date: now, title: 'Due', minutes: 540)],
        ),
      );
      final controller = PlannerController(storage);
      await controller.load();
      final monitor = OverdueTaskMonitor(controller, clock: () => now);
      await monitor.start();
      expect(controller.data.tasks.single.status, TaskStatus.pending);
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(controller.data.tasks.single.status, TaskStatus.deferred);
      expect(storage.data.tasks.single.status, TaskStatus.deferred);
      await controller.update(
        CalendarData(
          tasks: [
            CalendarTask(id: 'b', date: now, title: 'Later', minutes: 600),
          ],
        ),
      );
      now = DateTime(2026, 12, 17);
      await monitor.tick();
      expect(storage.data.tasks.single.status, TaskStatus.deferred);
      monitor.dispose();
      controller.dispose();
    },
  );
  for (final (minutes, use24, period) in [
    (0, false, 'AM'),
    (720, false, 'PM'),
    (1385, true, ''),
  ]) {
    testWidgets('time picker preserves $minutes minutes in $use24 mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      TaskSchedule? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await pickTaskSchedule(
                  context,
                  date: DateTime(2026, 12, 16),
                  jalali: false,
                  minutes: minutes,
                  use24HourFormat: use24,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('picker-period')),
        use24 ? findsNothing : findsOneWidget,
      );
      if (!use24) {
        final field = tester.widget<DropdownButtonFormField<int>>(
          find.byKey(const Key('picker-hour')),
        );
        expect(field.initialValue, 12);
        final segments = tester.widget<SegmentedButton<bool>>(
          find.byKey(const Key('picker-period')),
        );
        expect(segments.selected.single, period == 'PM');
        await tester.tap(find.text(period == 'PM' ? 'AM' : 'PM'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('انتخاب زمان'));
      await tester.pumpAndSettle();
      expect(result!.minutes, use24 ? minutes : (minutes + 720) % 1440);
    });
  }

  test('only expired pending tasks are deferred and metadata is retained', () {
    final now = DateTime(2026, 12, 16, 12);
    CalendarTask task(
      String id,
      DateTime date, {
      int? minutes,
      TaskStatus status = TaskStatus.pending,
    }) => CalendarTask(
      id: id,
      date: date,
      title: id,
      minutes: minutes,
      status: status,
      subtasks: const [TaskSubtask(id: 's', title: 'step')],
    );
    final data = CalendarData(
      tasks: [
        task('past', now, minutes: 719),
        task('exact', now, minutes: 720),
        task('future', now, minutes: 721),
        task('all-day-today', now),
        task('yesterday', DateTime(2026, 12, 15)),
        task('done', now, minutes: 600, status: TaskStatus.done),
        task('cancelled', now, minutes: 600, status: TaskStatus.cancelled),
      ],
    );
    final updated = deferOverdueTasks(data, now);
    expect(
      updated.tasks
          .where((t) => t.status == TaskStatus.deferred)
          .map((t) => t.id),
      ['past', 'yesterday'],
    );
    expect(updated.tasks.first.subtasks.single.title, 'step');
    expect(identical(deferOverdueTasks(updated, now), updated), true);
    expect(
      deferOverdueTasks(
        data,
        now.add(const Duration(seconds: 1)),
      ).tasks[1].status,
      TaskStatus.deferred,
    );
  });
  test(
    'midnight and noon formats are unambiguous without changing stored time',
    () {
      expect(formatClock(0), '12:00 AM');
      expect(formatClock(720), '12:00 PM');
      expect(formatClock(23 * 60 + 5), '11:05 PM');
      expect(formatClock(23 * 60 + 5, use24HourFormat: true), '23:05');
      expect(
        CalendarData.fromJson(
          const CalendarData(use24HourFormat: true).toJson(),
        ).use24HourFormat,
        true,
      );
    },
  );
  test(
    'legacy data defaults to twelve-hour time and serializes preference',
    () {
      final restored = CalendarData.fromJson(const CalendarData().toJson());
      expect(restored.toJson()['use24HourFormat'], false);
    },
  );
  test('night colors follow the selected palette', () {
    expect(
      {
        for (var i = 0; i < capPalettes.length; i++)
          (
            capTheme(i, true).colorScheme.surface,
            capTheme(i, true).colorScheme.primary,
          ),
      }.length,
      capPalettes.length,
    );
  });
}
