import '../calendar/time_format.dart';

String dayId(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

int calendarDayDistance(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

String clockLabel(int minutes, {bool use24HourFormat = false}) =>
    formatClock(minutes, use24HourFormat: use24HourFormat);

class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.start,
    required this.total,
    required this.times,
    this.everyDays = 1,
    this.taken = const {},
    this.active = true,
    this.reminder = true,
  });

  final String id;
  final String name;
  final DateTime start;
  final int total;
  final List<int> times;
  final int everyDays;
  final Set<int> taken;
  final bool active;
  final bool reminder;

  int get consumed =>
      taken.where((index) => index >= 0 && index < total).length;
  int get remaining => total - consumed;
  double get progress => total == 0 ? 0 : consumed / total;
  DateTime dueAt(int index) {
    final minutes = times[index % times.length];
    return DateTime(
      start.year,
      start.month,
      start.day + (index ~/ times.length) * everyDays,
      minutes ~/ 60,
      minutes % 60,
    );
  }

  Medication copyWith({Set<int>? taken, bool? active, bool? reminder}) =>
      Medication(
        id: id,
        name: name,
        start: start,
        total: total,
        times: times,
        everyDays: everyDays,
        taken: taken ?? this.taken,
        active: active ?? this.active,
        reminder: reminder ?? this.reminder,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'start': dayId(start),
    'total': total,
    'times': times,
    'everyDays': everyDays,
    'taken': taken.toList()..sort(),
    'active': active,
    'reminder': reminder,
  };

  factory Medication.fromJson(Map<String, dynamic> json) {
    final times = (json['times'] as List).cast<int>().toSet().toList()..sort();
    final total = json['total'] as int;
    final interval = json['everyDays'] as int? ?? 1;
    if (times.isEmpty ||
        times.any((t) => t < 0 || t >= 1440) ||
        total < 1 ||
        interval < 1) {
      throw const FormatException('Invalid medication schedule');
    }
    return Medication(
      id: json['id'] as String,
      name: json['name'] as String,
      start: DateTime.parse(json['start'] as String),
      total: total,
      times: times,
      everyDays: interval,
      taken: (json['taken'] as List).cast<int>().toSet(),
      active: json['active'] as bool,
      reminder: json['reminder'] as bool,
    );
  }
}

class Routine {
  const Routine({
    required this.id,
    required this.name,
    required this.start,
    required this.minutes,
    required this.durationMinutes,
    required this.weekdays,
    this.weeklyGoal,
    this.monthlyGoal,
    this.icon = 'exercise',
    this.completed = const {},
    this.active = true,
    this.reminder = true,
  });

  final String id;
  final String name;
  final DateTime start;
  final int minutes;
  final int durationMinutes;
  final Set<int> weekdays;
  final int? weeklyGoal;
  final int? monthlyGoal;
  final String icon;
  final Set<String> completed;
  final bool active;
  final bool reminder;

  bool get flexible => weeklyGoal != null || monthlyGoal != null;
  bool canCheckOn(DateTime date) =>
      calendarDayDistance(start, date) >= 0 &&
      (flexible || weekdays.contains(date.weekday));
  bool occursOn(DateTime date) =>
      completed.contains(dayId(date)) || (!flexible && canCheckOn(date));
  DateTime dueOn(DateTime date) =>
      DateTime(date.year, date.month, date.day, minutes ~/ 60, minutes % 60);
  Routine copyWith({Set<String>? completed, bool? active, bool? reminder}) =>
      Routine(
        id: id,
        name: name,
        start: start,
        minutes: minutes,
        durationMinutes: durationMinutes,
        weekdays: weekdays,
        weeklyGoal: weeklyGoal,
        monthlyGoal: monthlyGoal,
        icon: icon,
        completed: completed ?? this.completed,
        active: active ?? this.active,
        reminder: reminder ?? this.reminder,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'start': dayId(start),
    'minutes': minutes,
    'durationMinutes': durationMinutes,
    'weekdays': weekdays.toList()..sort(),
    if (weeklyGoal != null) 'weeklyGoal': weeklyGoal,
    if (monthlyGoal != null) 'monthlyGoal': monthlyGoal,
    'icon': icon,
    'completed': completed.toList()..sort(),
    'active': active,
    'reminder': reminder,
  };

  factory Routine.fromJson(Map<String, dynamic> json) {
    final days = (json['weekdays'] as List).cast<int>().toSet();
    final minutes = json['minutes'] as int;
    final duration = json['durationMinutes'] as int;
    final weeklyGoal = json['weeklyGoal'] as int?;
    final monthlyGoal = json['monthlyGoal'] as int?;
    if ((days.isEmpty && weeklyGoal == null && monthlyGoal == null) ||
        (weeklyGoal != null && (weeklyGoal < 1 || weeklyGoal > 7)) ||
        (monthlyGoal != null && (monthlyGoal < 1 || monthlyGoal > 31)) ||
        (weeklyGoal != null && monthlyGoal != null) ||
        days.any((d) => d < 1 || d > 7) ||
        minutes < 0 ||
        minutes >= 1440 ||
        duration < 1) {
      throw const FormatException('Invalid routine schedule');
    }
    return Routine(
      id: json['id'] as String,
      name: json['name'] as String,
      start: DateTime.parse(json['start'] as String),
      minutes: minutes,
      durationMinutes: duration,
      weekdays: days,
      weeklyGoal: weeklyGoal,
      monthlyGoal: monthlyGoal,
      icon: json['icon'] as String,
      completed: (json['completed'] as List).cast<String>().toSet(),
      active: json['active'] as bool,
      reminder: json['reminder'] as bool,
    );
  }
}
