import 'package:shamsi_date/shamsi_date.dart';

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

class CalendarTask {
  const CalendarTask({
    required this.id,
    required this.date,
    required this.title,
    this.notes = '',
    this.minutes,
    this.color = 0,
    this.completed = false,
  });

  final String id;
  final DateTime date;
  final String title;
  final String notes;
  final int? minutes;
  final int color;
  final bool completed;

  CalendarTask toggle() => CalendarTask(
    id: id,
    date: date,
    title: title,
    notes: notes,
    minutes: minutes,
    color: color,
    completed: !completed,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'date': dateKey(date),
    'title': title,
    'notes': notes,
    'minutes': minutes,
    'color': color,
    'completed': completed,
  };

  factory CalendarTask.fromJson(Map<String, dynamic> json) => CalendarTask(
    id: json['id'] as String,
    date: DateTime.parse(json['date'] as String),
    title: json['title'] as String,
    notes: json['notes'] as String? ?? '',
    minutes: json['minutes'] as int?,
    color: (json['color'] as int? ?? 0).clamp(0, 3),
    completed: json['completed'] as bool? ?? false,
  );
}

class CalendarData {
  const CalendarData({
    this.tasks = const [],
    this.firstWeekday = DateTime.saturday,
    this.jalali = true,
    this.visibleWeeks = 3,
  });

  final List<CalendarTask> tasks;
  final int firstWeekday;
  final bool jalali;
  final int visibleWeeks;

  Map<String, Object?> toJson() => {
    'schema': 1,
    'tasks': tasks.map((task) => task.toJson()).toList(),
    'firstWeekday': firstWeekday,
    'jalali': jalali,
    'visibleWeeks': visibleWeeks,
  };

  factory CalendarData.fromJson(Map<String, dynamic> json) {
    if (json['schema'] != 1) {
      throw const FormatException('Unsupported calendar data format');
    }
    return CalendarData(
      tasks: (json['tasks'] as List)
          .map((value) => CalendarTask.fromJson(value as Map<String, dynamic>))
          .toList(),
      firstWeekday: (json['firstWeekday'] as int).clamp(1, 7),
      jalali: json['jalali'] as bool,
      visibleWeeks: (json['visibleWeeks'] as int).clamp(1, 4),
    );
  }
}
