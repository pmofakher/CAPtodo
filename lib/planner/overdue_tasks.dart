import 'dart:async';

import '../calendar/calendar_models.dart';
import 'planner_controller.dart';

CalendarData deferOverdueTasks(CalendarData data, DateTime now) {
  var changed = false;
  final tasks = data.tasks.map((task) {
    if (task.unscheduled || task.isNote || task.keepPending) return task;
    final expired = task.minutes == null
        ? dateOnly(task.date).isBefore(dateOnly(now))
        : task.scheduledAt!.isBefore(now);
    if (task.status != TaskStatus.pending || !expired) return task;
    changed = true;
    return task.copyWith(status: TaskStatus.deferred);
  }).toList();
  return changed ? data.copyWith(tasks: tasks) : data;
}

/// Runs independently of notification permission, including while in the tray.
class OverdueTaskMonitor {
  OverdueTaskMonitor(this.controller, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;
  final PlannerController controller;
  final DateTime Function() clock;
  Timer? _timer;
  bool _busy = false;
  bool _disposed = false;

  Future<void> start() async {
    await tick();
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> tick() async {
    if (_disposed || _busy) return;
    final updated = deferOverdueTasks(controller.data, clock());
    if (identical(updated, controller.data)) return;
    _busy = true;
    try {
      await controller.update(updated);
    } finally {
      _busy = false;
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }
}
