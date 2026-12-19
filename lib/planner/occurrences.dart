import '../calendar/calendar_models.dart';
import 'recurring_models.dart';

List<CalendarTask> entriesOn(
  CalendarData data,
  DateTime date, {
  bool? showRoutines,
}) {
  final result = data.tasks
      .where(
        (task) =>
            !task.unscheduled &&
            !task.isNote &&
            task.date.year == date.year &&
            task.date.month == date.month &&
            task.date.day == date.day,
      )
      .toList();
  for (final medicine in data.medications) {
    final distance = calendarDayDistance(medicine.start, date);
    if (distance < 0 || distance % medicine.everyDays != 0) continue;
    final first = (distance ~/ medicine.everyDays) * medicine.times.length;
    for (var slot = 0; slot < medicine.times.length; slot++) {
      final index = first + slot;
      if (index >= medicine.total) break;
      final completed = medicine.taken.contains(index);
      if (!medicine.active && !completed) continue;
      result.add(
        CalendarTask(
          id: 'med:${medicine.id}:$index',
          date: dateOnly(date),
          title: medicine.name,
          minutes: medicine.times[slot],
          color: 3,
          completed: completed,
          kind: EntryKind.medication,
          sourceId: medicine.id,
          occurrenceIndex: index,
          icon: 'medication',
        ),
      );
    }
  }
  if (showRoutines ?? data.showRoutines) {
    for (final routine in data.routines) {
      if (!routine.occursOn(date)) continue;
      final completed = routine.completed.contains(dayId(date));
      if (!routine.active && !completed) continue;
      result.add(
        CalendarTask(
          id: 'routine:${routine.id}:${dayId(date)}',
          date: dateOnly(date),
          title: routine.name,
          minutes: routine.flexible ? null : routine.minutes,
          durationMinutes: routine.durationMinutes,
          color: 1,
          completed: completed,
          kind: EntryKind.routine,
          sourceId: routine.id,
          icon: routine.icon,
        ),
      );
    }
  }
  result.sort((a, b) => (a.minutes ?? -1).compareTo(b.minutes ?? -1));
  return result;
}

CalendarData toggleRoutineOn(
  CalendarData data,
  String id,
  DateTime date, {
  DateTime? today,
}) {
  final key = dayId(date);
  final allowNewCheck = !dateOnly(date)
      .isAfter(dateOnly(today ?? DateTime.now()));
  return data.copyWith(
    routines: data.routines.map((routine) {
      if (routine.id != id) return routine;
      final completed = {...routine.completed};
      if (!completed.remove(key)) {
        if (!allowNewCheck || !routine.active || !routine.canCheckOn(date)) {
          return routine;
        }
        completed.add(key);
      }
      return routine.copyWith(completed: completed);
    }).toList(),
  );
}

CalendarData toggleEntry(
  CalendarData data,
  CalendarTask entry, {
  DateTime? today,
}) {
  switch (entry.kind) {
    case EntryKind.task:
      return data.copyWith(
        tasks: data.tasks
            .map((task) => task.id == entry.id ? task.toggle() : task)
            .toList(),
      );
    case EntryKind.medication:
      return data.copyWith(
        medications: data.medications.map((medicine) {
          if (medicine.id != entry.sourceId) return medicine;
          final index = entry.occurrenceIndex!;
          if (index < 0 || index >= medicine.total) return medicine;
          final taken = {...medicine.taken};
          if (!taken.remove(index)) taken.add(index);
          return medicine.copyWith(taken: taken);
        }).toList(),
      );
    case EntryKind.routine:
      return toggleRoutineOn(data, entry.sourceId!, entry.date, today: today);
  }
}
