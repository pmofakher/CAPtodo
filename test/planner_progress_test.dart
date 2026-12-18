import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/planner/occurrences.dart';
import 'package:captodo/planner/planner_progress.dart';
import 'package:captodo/planner/recurring_models.dart';
import 'package:captodo/sync/cloud_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('scores follow completion dates and undo removes points', () {
    final friday = DateTime(2026, 12, 18);
    final saturday = DateTime(2026, 12, 19);
    final task = CalendarTask(id: '1', date: friday, title: 'کار', points: 8);
    final completed = task.toggle(now: saturday);
    final data = CalendarData(tasks: [completed]);
    expect(scoreIn(data, PlannerPeriod.week(friday, 6)), 0);
    expect(scoreIn(data, PlannerPeriod.week(saturday, 6)), 8);
    expect(
      scoreIn(
        CalendarData(tasks: [completed.toggle()]),
        PlannerPeriod.month(saturday, false),
      ),
      0,
    );
    expect(completed.copyWith(date: friday).completedOn, saturday);
  });

  test('cloud round trip retains lists, points and flexible goals', () {
    final date = DateTime(2026, 12, 19);
    final data = CalendarData(
      taskLists: const [TaskList(id: 'work', name: 'کار', template: 'work')],
      tasks: [
        CalendarTask(
          id: '1',
          date: date,
          title: 'کار',
          listId: 'work',
          points: 5,
        ).toggle(now: date),
      ],
      routines: [
        Routine(
          id: 'read',
          name: 'مطالعه',
          start: date,
          minutes: 0,
          durationMinutes: 30,
          weekdays: {},
          weeklyGoal: 5,
        ),
      ],
    );
    final restored = CloudSnapshot.decode(CloudSnapshot(data).encode()).data;
    expect(restored.taskLists.single.name, 'کار');
    expect(restored.tasks.single.listId, 'work');
    expect(restored.tasks.single.points, 5);
    expect(restored.routines.single.weeklyGoal, 5);
    expect(
      CalendarData.fromJson(const CalendarData().toJson()).taskLists,
      isEmpty,
    );
  });

  test(
    'a flexible check-in counts once and belongs to the corresponding month',
    () {
      final date = DateTime(2026, 12, 19);
      final habit = Routine(
        id: 'read',
        name: 'مطالعه',
        start: DateTime(2026, 11),
        minutes: 0,
        durationMinutes: 20,
        weekdays: {},
        weeklyGoal: 5,
        completed: {'2026-11-25'},
      );
      final data = CalendarData(routines: [habit]);
      expect(entriesOn(data, date), isEmpty);
      final checked = toggleRoutineOn(data, 'read', date, today: date);
      expect(
        routineCount(checked.routines.single, PlannerPeriod.month(date, false)),
        1,
      );
      expect(
        routineCount(
          checked.routines.single,
          PlannerPeriod.month(DateTime(2026, 11), false),
        ),
        1,
      );
      expect(toggleRoutineOn(checked, 'read', date).routines.single.completed, {
        '2026-11-25',
      });
    },
  );

  test('routine edit keeps prior check-ins visible and reversible', () {
    final prior = DateTime(2026, 12, 14);
    final today = DateTime(2026, 12, 18);
    final routine = Routine(
      id: 'r',
      name: 'مطالعه',
      start: DateTime(2026, 12, 15),
      minutes: 0,
      durationMinutes: 20,
      weekdays: {DateTime.saturday},
      completed: {'2026-12-14'},
    );
    final data = CalendarData(routines: [routine]);
    final entry = entriesOn(data, prior).single;
    expect(entry.completed, isTrue);
    expect(
      toggleEntry(data, entry, today: today).routines.single.completed,
      isEmpty,
    );
    final future = DateTime(2026, 12, 19);
    expect(
      toggleEntry(
        data,
        entriesOn(data, future).single,
        today: today,
      ).routines.single.completed,
      routine.completed,
    );
  });

  test(
    'search supports Persian letter variants and keeps the original priority',
    () {
      final task = CalendarTask(
        id: '1',
        title: 'پیگیری کار',
        date: DateTime(2026),
        color: 3,
        subtasks: const [TaskSubtask(id: 'a', title: 'یادداشت')],
      );
      expect(searchTasks([task], 'پيگيری كار').single.color, 3);
      expect(searchTasks([task], 'يادداشت').single.id, '1');
      expect(searchTasks([task], 'دیگر'), isEmpty);
    },
  );
}
