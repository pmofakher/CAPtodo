import 'package:shamsi_date/shamsi_date.dart';

import '../planner/recurring_models.dart';
import '../appearance/palette_ids.dart';

enum EntryKind { task, medication, routine }

enum TaskStatus { pending, done, cancelled, deferred }

int? readTaskNumber(Object? value, int maximum) {
  if (value == null) return null;
  if (value is! int || value < 0 || value > maximum) {
    throw const FormatException('Invalid task time');
  }
  return value;
}

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

// Calendar arithmetic deliberately avoids Duration(days: ...) across DST changes.
DateTime shiftDays(DateTime value, int days) =>
    DateTime(value.year, value.month, value.day + days);

DateTime startOfWeek(DateTime date, int firstWeekday) =>
    shiftDays(dateOnly(date), -((date.weekday - firstWeekday + 7) % 7));

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

const weekdayNames = <int, String>{
  1: 'دوشنبه',
  2: 'سه‌شنبه',
  3: 'چهارشنبه',
  4: 'پنجشنبه',
  5: 'جمعه',
  6: 'شنبه',
  7: 'یکشنبه',
};

const englishWeekdayNames = <int, String>{
  1: 'Monday',
  2: 'Tuesday',
  3: 'Wednesday',
  4: 'Thursday',
  5: 'Friday',
  6: 'Saturday',
  7: 'Sunday',
};
String weekdayLabel(int day, bool jalali) =>
    (jalali ? weekdayNames : englishWeekdayNames)[day]!;

class TaskSubtask {
  const TaskSubtask({
    required this.id,
    required this.title,
    this.completed = false,
  });
  final String id;
  final String title;
  final bool completed;
  TaskSubtask copyWith({String? id, String? title, bool? completed}) =>
      TaskSubtask(
        id: id ?? this.id,
        title: title ?? this.title,
        completed: completed ?? this.completed,
      );
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'completed': completed,
  };
  factory TaskSubtask.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final title = json['title'] as String;
    if (id.isEmpty || title.trim().isEmpty || title.length > 200) {
      throw const FormatException('Invalid subtask');
    }
    return TaskSubtask(
      id: id,
      title: title,
      completed: json['completed'] as bool? ?? false,
    );
  }
}

const gregorianMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String monthLabel(DateTime date, bool jalali) {
  if (jalali) {
    final value = Jalali.fromDateTime(date);
    return '${value.formatter.mN} ${value.year}';
  }
  return '${gregorianMonths[date.month - 1]} ${date.year}';
}

String fullDateLabel(DateTime date, bool jalali) {
  if (jalali) {
    final value = Jalali.fromDateTime(date);
    return '${value.day} ${value.formatter.mN} ${value.year}';
  }
  return '${date.day} ${gregorianMonths[date.month - 1]} ${date.year}';
}

class TaskList {
  const TaskList({required this.id, required this.name, this.template});

  final String id;
  final String name;
  final String? template;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (template != null) 'template': template,
  };

  factory TaskList.fromJson(Map<String, dynamic> json) => TaskList(
    id: json['id'] as String,
    name: json['name'] as String,
    template: json['template'] as String?,
  );
}

class CalendarTask {
  const CalendarTask({
    required this.id,
    required this.date,
    required this.title,
    this.notes = '',
    this.unscheduled = false,
    this.isNote = false,
    this.keepPending = false,
    this.listSection,
    this.listId,
    this.points = 0,
    this.completedOn,
    this.subtasks = const [],
    this.minutes,
    this.color = 0,
    bool completed = false,
    TaskStatus? status,
    this.reminderMinutes,
    this.kind = EntryKind.task,
    this.sourceId,
    this.occurrenceIndex,
    this.durationMinutes,
    this.icon,
  }) : status = status ?? (completed ? TaskStatus.done : TaskStatus.pending);

  final String id;
  final DateTime date;
  final String title;
  final String notes;
  final bool unscheduled;
  final bool isNote;
  final bool keepPending;
  final String? listSection;
  final String? listId;
  final int points;
  final DateTime? completedOn;
  final List<TaskSubtask> subtasks;
  final int? minutes;
  final int color;
  final TaskStatus status;
  bool get completed => status == TaskStatus.done;
  final int? reminderMinutes;
  final EntryKind kind;
  final String? sourceId;
  final int? occurrenceIndex;
  final int? durationMinutes;
  final String? icon;

  DateTime? get scheduledAt => unscheduled || isNote || minutes == null
      ? null
      : DateTime(
          date.year,
          date.month,
          date.day,
          minutes! ~/ 60,
          minutes! % 60,
        );
  DateTime? get reminderAt => scheduledAt == null || reminderMinutes == null
      ? null
      : scheduledAt!.subtract(Duration(minutes: reminderMinutes!));
  String get reminderKey =>
      'task:$id:${scheduledAt?.toIso8601String()}:$reminderMinutes';

  CalendarTask copyWith({
    DateTime? date,
    String? title,
    String? notes,
    List<TaskSubtask>? subtasks,
    int? minutes,
    bool clearTime = false,
    int? color,
    TaskStatus? status,
    DateTime? completedOn,
    int? reminderMinutes,
    bool clearReminder = false,
  }) => CalendarTask(
    id: id,
    date: date ?? this.date,
    title: title ?? this.title,
    notes: notes ?? this.notes,
    unscheduled: date == null && unscheduled,
    isNote: isNote,
    keepPending: date == null && keepPending,
    listSection: listSection,
    subtasks: subtasks ?? this.subtasks,
    minutes: clearTime ? null : minutes ?? this.minutes,
    color: color ?? this.color,
    status: status ?? this.status,
    listId: listId,
    points: points,
    completedOn: (status ?? this.status) == TaskStatus.done
        ? completedOn ?? this.completedOn
        : null,
    reminderMinutes: clearReminder || clearTime
        ? null
        : reminderMinutes ?? this.reminderMinutes,
    kind: kind,
    sourceId: sourceId,
    occurrenceIndex: occurrenceIndex,
    durationMinutes: durationMinutes,
    icon: icon,
  );

  CalendarTask withStatus(TaskStatus next, {DateTime? now}) => copyWith(
    status: next,
    completedOn: next == TaskStatus.done && !completed
        ? dateOnly(now ?? DateTime.now())
        : null,
  );

  CalendarTask toggle({DateTime? now}) =>
      withStatus(completed ? TaskStatus.pending : TaskStatus.done, now: now);

  Map<String, Object?> toJson() => {
    'id': id,
    'date': dateKey(date),
    'title': title,
    'notes': notes,
    if (unscheduled) 'unscheduled': true,
    if (isNote) 'isNote': true,
    if (keepPending) 'keepPending': true,
    if (listSection != null) 'listSection': listSection,
    if (listId != null) 'listId': listId,
    if (points > 0) 'points': points,
    if (completedOn != null) 'completedOn': dateKey(completedOn!),
    'subtasks': subtasks.map((item) => item.toJson()).toList(),
    'minutes': minutes,
    'color': color,
    'completed': completed,
    'status': status.name,
    'reminderMinutes': reminderMinutes,
  };

  factory CalendarTask.fromJson(
    Map<String, dynamic> json, {
    bool legacyColors = false,
  }) => CalendarTask(
    id: json['id'] as String,
    date: DateTime.parse(json['date'] as String),
    title: json['title'] as String,
    notes: json['notes'] as String? ?? '',
    unscheduled: json['unscheduled'] as bool? ?? false,
    isNote: json['isNote'] as bool? ?? false,
    keepPending: json['keepPending'] as bool? ?? false,
    listSection: json['listSection'] as String?,
    listId: json['listId'] as String?,
    points: readTaskNumber(json['points'], 9999) ?? 0,
    completedOn: json['completedOn'] is String
        ? DateTime.tryParse(json['completedOn'] as String)
        : null,
    subtasks: (json['subtasks'] as List? ?? [])
        .map((item) => TaskSubtask.fromJson(item as Map<String, dynamic>))
        .toList(),
    minutes: readTaskNumber(json['minutes'], 1439),
    color: legacyColors
        ? [2, 1, 3, 0][(json['color'] as int? ?? 0).clamp(0, 3)]
        : (json['color'] as int? ?? 0).clamp(0, 3),
    completed: json['completed'] as bool? ?? false,
    status: json['status'] == null
        ? null
        : TaskStatus.values.byName(json['status'] as String),
    reminderMinutes: readTaskNumber(json['reminderMinutes'], 10080),
  );
}

class CalendarData {
  const CalendarData({
    this.tasks = const [],
    this.taskLists = const [],
    this.firstWeekday = DateTime.saturday,
    this.jalali = true,
    this.visibleWeeks = 3,
    this.medications = const [],
    this.routines = const [],
    this.showRoutines = true,
    this.deliveredReminders = const {},
    this.advice = const [],
    this.themeIndex = 0,
    this.darkMode = false,
    this.use24HourFormat = false,
  });

  final List<CalendarTask> tasks;
  final List<TaskList> taskLists;
  final int firstWeekday;
  final bool jalali;
  final int visibleWeeks;
  final List<Medication> medications;
  final List<Routine> routines;
  final bool showRoutines;
  final Map<String, String> deliveredReminders;
  final List<String> advice;
  final int themeIndex;
  final bool darkMode;
  final bool use24HourFormat;

  CalendarData copyWith({
    List<CalendarTask>? tasks,
    List<TaskList>? taskLists,
    int? firstWeekday,
    bool? jalali,
    int? visibleWeeks,
    List<Medication>? medications,
    List<Routine>? routines,
    bool? showRoutines,
    Map<String, String>? deliveredReminders,
    List<String>? advice,
    int? themeIndex,
    bool? darkMode,
    bool? use24HourFormat,
  }) => CalendarData(
    tasks: tasks ?? this.tasks,
    taskLists: taskLists ?? this.taskLists,
    firstWeekday: firstWeekday ?? this.firstWeekday,
    jalali: jalali ?? this.jalali,
    visibleWeeks: visibleWeeks ?? this.visibleWeeks,
    medications: medications ?? this.medications,
    routines: routines ?? this.routines,
    showRoutines: showRoutines ?? this.showRoutines,
    deliveredReminders: deliveredReminders ?? this.deliveredReminders,
    advice: advice ?? this.advice,
    themeIndex: themeIndex ?? this.themeIndex,
    darkMode: darkMode ?? this.darkMode,
    use24HourFormat: use24HourFormat ?? this.use24HourFormat,
  );

  Map<String, Object?> toJson() => {
    'schema':
        tasks.any(
          (task) =>
              task.unscheduled ||
              task.isNote ||
              task.keepPending ||
              task.listSection != null,
        )
        ? 6
        : taskLists.isNotEmpty ||
              tasks.any(
                (task) =>
                    task.listId != null ||
                    task.points > 0 ||
                    task.completedOn != null,
              ) ||
              routines.any((routine) => routine.flexible)
        ? 5
        : 4,
    if (taskLists.isNotEmpty)
      'taskLists': taskLists.map((list) => list.toJson()).toList(),
    'tasks': tasks.map((task) => task.toJson()).toList(),
    'firstWeekday': firstWeekday,
    'jalali': jalali,
    'visibleWeeks': visibleWeeks,
    'medications': medications.map((value) => value.toJson()).toList(),
    'routines': routines.map((value) => value.toJson()).toList(),
    'showRoutines': showRoutines,
    'deliveredReminders': deliveredReminders,
    'advice': advice,
    'themeIndex': themeIndex,
    'themeId': themeIdentity(themeIndex),
    'darkMode': darkMode,
    'use24HourFormat': use24HourFormat,
  };

  factory CalendarData.fromJson(Map<String, dynamic> json) {
    if (![1, 2, 3, 4, 5, 6].contains(json['schema'])) {
      throw const FormatException('Unsupported calendar data format');
    }
    return CalendarData(
      taskLists: (json['taskLists'] as List? ?? [])
          .map((item) => TaskList.fromJson(item as Map<String, dynamic>))
          .toList(),
      tasks: (json['tasks'] as List)
          .map(
            (value) => CalendarTask.fromJson(
              value as Map<String, dynamic>,
              legacyColors: (json['schema'] as int) < 3,
            ),
          )
          .toList(),
      firstWeekday: (json['firstWeekday'] as int).clamp(1, 7),
      jalali: json['jalali'] as bool,
      visibleWeeks: (json['visibleWeeks'] as int).clamp(2, 6),
      medications: (json['medications'] as List? ?? [])
          .map((value) => Medication.fromJson(value as Map<String, dynamic>))
          .toList(),
      routines: (json['routines'] as List? ?? [])
          .map((value) => Routine.fromJson(value as Map<String, dynamic>))
          .toList(),
      showRoutines: json['showRoutines'] as bool? ?? true,
      deliveredReminders: (json['deliveredReminders'] as Map? ?? {})
          .cast<String, String>(),
      advice: (json['advice'] as List? ?? []).cast<String>(),
      themeIndex: restoreThemeIndex(json['themeId'], json['themeIndex']),
      darkMode: json['darkMode'] as bool? ?? false,
      use24HourFormat: json['use24HourFormat'] as bool? ?? false,
    );
  }
}
