import 'dart:async';

import 'package:flutter/foundation.dart';

import '../calendar/calendar_models.dart';
import '../planner/occurrences.dart';
import '../planner/planner_controller.dart';
import '../planner/recurring_models.dart';
import 'desktop_bridge.dart';

class ReminderEngine extends ChangeNotifier {
  ReminderEngine(this.controller, this.delivery, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;

  final PlannerController controller;
  final ReminderDelivery delivery;
  final DateTime Function() clock;
  Timer? _timer;
  DateTime? _lastTick;
  bool _busy = false;
  bool ready = false;
  bool _disposed = false;
  String? error;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> start({bool runTimer = true}) async {
    try {
      await delivery.initialize();
      if (_disposed) return;
      ready = true;
      error = null;
      _lastTick = clock().subtract(const Duration(minutes: 1));
      _timer?.cancel();
      if (runTimer) {
        _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
      }

      _changed();
      await tick();
    } catch (_) {
      ready = false;
      error = delivery.supported
          ? 'یادآوری سیستم فعال نشد. دوباره تلاش کنید.'
          : 'اعلان و اجرای پس‌زمینه فعلاً برای ویندوز و مک آماده شده‌اند.';
      _changed();
    }
  }

  void unavailable() {
    ready = false;
    error = 'آیکون کنار ساعت در دسترس نیست؛ یادآوری‌ها متوقف شده‌اند.';
    _changed();
  }

  Future<void> test() async {
    try {
      if (!ready) await start();
      if (!ready) return;
      await delivery.show(
        'CAP ToDo',
        'یادآوری آزمایشی؛ صدای اعلان از تنظیمات سیستم پیروی می‌کند.',
      );
      error = null;
    } catch (_) {
      error = 'ارسال اعلان آزمایشی انجام نشد.';
    }
    _changed();
  }

  Future<void> tick() async {
    if (_busy || !ready || _disposed) return;
    _busy = true;
    final now = clock();
    final oldest = now.subtract(const Duration(minutes: 5));
    var from = _lastTick ?? now.subtract(const Duration(minutes: 1));
    if (from.isBefore(oldest) || from.isAfter(now)) from = oldest;
    _lastTick = now;
    try {
      final due = <CalendarTask>[];
      for (
        var date = dateOnly(from);
        !date.isAfter(dateOnly(now));
        date = shiftDays(date, 1)
      ) {
        for (final entry in entriesOn(
          controller.data,
          date,
          showRoutines: true,
        )) {
          if (entry.kind == EntryKind.task ||
              entry.completed ||
              entry.minutes == null) {
            continue;
          }
          final scheduled = DateTime(
            date.year,
            date.month,
            date.day,
            entry.minutes! ~/ 60,
            entry.minutes! % 60,
          );
          if (scheduled.isBefore(from) || scheduled.isAfter(now)) continue;
          final enabled = entry.kind == EntryKind.medication
              ? controller.data.medications.any(
                  (m) => m.id == entry.sourceId && m.active && m.reminder,
                )
              : controller.data.routines.any(
                  (r) => r.id == entry.sourceId && r.active && r.reminder,
                );
          if (enabled &&
              !controller.data.deliveredReminders.containsKey(entry.id)) {
            due.add(entry);
          }
        }
      }
      for (final task in controller.data.tasks) {
        final at = task.reminderAt;
        if (at == null ||
            task.status == TaskStatus.done ||
            task.status == TaskStatus.cancelled) {
          continue;
        }
        // A task added after its lead-time boundary still gets one warning
        // while its execution time is in the future.
        final stillUpcoming = task.scheduledAt!.isAfter(now);
        if ((!at.isBefore(from) || stillUpcoming) &&
            !at.isAfter(now) &&
            !controller.data.deliveredReminders.containsKey(task.reminderKey)) {
          due.add(task);
        }
      }
      // One native notification per tick: simultaneous doses cannot overwrite
      // each other's balloon in Windows' single notification-area slot.
      if (due.isNotEmpty) {
        final title = due.length == 1
            ? due.single.kind == EntryKind.task
                  ? 'یادآوری تسک'
                  : due.single.kind == EntryKind.medication
                  ? 'یادآوری دارو'
                  : 'یادآوری روتین'
            : '${due.length} یادآوری CAP ToDo';
        final body = due
            .take(3)
            .map(
              (entry) =>
                  '${entry.title} — ${entry.kind == EntryKind.task ? '${fullDateLabel(entry.date, controller.data.jalali)} · ' : ''}${clockLabel(entry.minutes!, use24HourFormat: controller.data.use24HourFormat)}${entry.durationMinutes == null ? '' : ' (${entry.durationMinutes} دقیقه)'}',
            )
            .join('\n');
        await delivery.show(
          title,
          due.length > 3
              ? '$body\nو ${due.length - 3} مورد دیگر؛ برنامه را باز کنید.'
              : body,
        );
        final receipts =
            Map<String, String>.from(controller.data.deliveredReminders)
              ..removeWhere(
                (_, timestamp) =>
                    DateTime.parse(timestamp)
                        .isBefore(now.subtract(const Duration(days: 14))),
              );
        for (final entry in due) {
          receipts[entry.kind == EntryKind.task
              ? entry.reminderKey
              : entry.id] = now
              .toIso8601String();
        }
        await controller.save(
          controller.data.copyWith(deliveredReminders: receipts),
        );
        error = null;
        _changed();
      }
    } catch (_) {
      // Retry the same due window after transient delivery errors.
      _lastTick = from;
      error = 'ارسال یا ثبت یادآوری انجام نشد؛ برنامه دوباره تلاش می‌کند.';
      _changed();
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
