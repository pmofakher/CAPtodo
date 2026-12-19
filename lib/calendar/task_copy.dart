import 'calendar_models.dart';

/// A frozen group and the task grabbed by the mouse, independent of selection
/// order. Copies keep their offsets from that anchor when dropped on a day.
class TaskCopyBundle {
  TaskCopyBundle({
    required this.anchorId,
    required Iterable<CalendarTask> tasks,
  }) : tasks = List.unmodifiable(tasks) {
    if (this.tasks.isEmpty ||
        this.tasks.any((task) => task.kind != EntryKind.task) ||
        this.tasks.where((task) => task.id == anchorId).length != 1 ||
        this.tasks.map((task) => task.id).toSet().length != this.tasks.length) {
      throw ArgumentError(
        'A copy group needs unique ordinary tasks and an anchor',
      );
    }
  }

  final String anchorId;
  final List<CalendarTask> tasks;

  CalendarTask get anchor => tasks.firstWhere((task) => task.id == anchorId);

  DateTime destinationFor(CalendarTask task, DateTime target) {
    final delta = DateTime.utc(target.year, target.month, target.day)
        .difference(
          DateTime.utc(anchor.date.year, anchor.date.month, anchor.date.day),
        )
        .inDays;
    return shiftDays(task.date, delta);
  }

  Set<String> previewDates(DateTime target) =>
      tasks.map((task) => dateKey(destinationFor(task, target))).toSet();
}

List<CalendarTask> duplicateTasks(
  TaskCopyBundle bundle,
  DateTime target, {
  required String Function() createId,
  required Iterable<String> existingIds,
}) {
  final used = existingIds.toSet();
  return bundle.tasks.map((source) {
    final id = createId();
    if (id.isEmpty || !used.add(id)) {
      throw StateError('A task copy must receive a fresh ID');
    }
    return CalendarTask(
      id: id,
      date: bundle.destinationFor(source, target),
      title: source.title,
      listId: source.listId,
      listSection: source.listSection,
      points: source.points,
      notes: source.notes,
      subtasks: [
        for (var index = 0; index < source.subtasks.length; index++)
          source.subtasks[index].copyWith(
            id: '$id:sub:$index',
            completed: false,
          ),
      ],
      minutes: source.minutes,
      color: source.color,
      reminderMinutes: source.reminderMinutes,
      // A new task starts unchecked even when the source was completed.
      completed: false,
    );
  }).toList();
}

List<CalendarTask> moveTasks(
  List<CalendarTask> tasks,
  TaskCopyBundle bundle,
  DateTime target,
) {
  final ids = bundle.tasks.map((item) => item.id).toSet();
  return tasks
      .map(
        (item) => ids.contains(item.id)
            ? item.copyWith(date: bundle.destinationFor(item, target))
            : item,
      )
      .toList();
}
