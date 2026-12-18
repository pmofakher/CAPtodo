import 'package:shamsi_date/shamsi_date.dart';

import '../calendar/calendar_models.dart';
import 'recurring_models.dart';

class PlannerPeriod {
  const PlannerPeriod(this.start, this.end);

  final DateTime start;
  final DateTime end;

  bool includes(DateTime date) => !date.isBefore(start) && date.isBefore(end);

  factory PlannerPeriod.week(DateTime date, int firstWeekday) {
    final start = startOfWeek(date, firstWeekday);
    return PlannerPeriod(start, shiftDays(start, 7));
  }

  factory PlannerPeriod.month(DateTime date, bool jalali) {
    if (!jalali) {
      return PlannerPeriod(
        DateTime(date.year, date.month),
        DateTime(date.year, date.month + 1),
      );
    }
    final day = Jalali.fromDateTime(date);
    final start = Jalali(day.year, day.month);
    return PlannerPeriod(start.toDateTime(), start.addMonths(1).toDateTime());
  }

  factory PlannerPeriod.year(DateTime date, bool jalali) {
    if (!jalali) {
      return PlannerPeriod(DateTime(date.year), DateTime(date.year + 1));
    }
    final day = Jalali.fromDateTime(date);
    return PlannerPeriod(
      Jalali(day.year).toDateTime(),
      Jalali(day.year + 1).toDateTime(),
    );
  }
}

int scoreIn(CalendarData data, PlannerPeriod period) => data.tasks.fold(
  0,
  (sum, task) =>
      task.completed &&
          task.completedOn != null &&
          period.includes(task.completedOn!)
      ? sum + task.points
      : sum,
);

int routineCount(Routine routine, PlannerPeriod period) => routine.completed
    .map(DateTime.tryParse)
    .whereType<DateTime>()
    .where(period.includes)
    .length;

String normalizePlannerText(String value) => value
    .toLowerCase()
    .replaceAll('ي', 'ی')
    .replaceAll('ى', 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll(RegExp(r'[\s\u200c\u200d\u0640\u064b-\u065f]+'), '');

List<CalendarTask> searchTasks(Iterable<CalendarTask> tasks, String query) {
  final needle = normalizePlannerText(query);
  if (needle.isEmpty) return [];
  return tasks
      .where(
        (task) => [
          task.title,
          task.notes,
          ...task.subtasks.map((item) => item.title),
        ].any((value) => normalizePlannerText(value).contains(needle)),
      )
      .toList()
    ..sort((a, b) {
      final priority = b.color.compareTo(a.color);
      return priority == 0 ? b.date.compareTo(a.date) : priority;
    });
}
