import 'package:flutter/foundation.dart';

import '../calendar/calendar_models.dart';
import '../calendar/calendar_storage.dart';
import 'occurrences.dart';

class PlannerController extends ChangeNotifier implements CalendarStorage {
  PlannerController(this.storage);

  final CalendarStorage storage;
  CalendarData data = const CalendarData();
  String? saveError;
  Future<CalendarData>? _loading;
  Future<void> _lastWrite = Future.value();
  bool _disposed = false;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  Future<CalendarData> load() async {
    await (_loading ??= _read());
    // Screens can be recreated on window resize; return the latest snapshot,
    // rather than the result captured by the first disk read.
    return data;
  }

  Future<CalendarData> _read() async {
    try {
      data = await storage.load();
      _changed();
      return data;
    } catch (_) {
      _loading = null;
      rethrow;
    }
  }

  @override
  Future<void> save(CalendarData value) async {
    data = value;
    _changed();
    final operation = storage.save(value);
    _lastWrite = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    try {
      await operation;
      saveError = null;
    } catch (_) {
      saveError = 'ذخیره اطلاعات انجام نشد. برای تلاش مجدد کلیک کنید.';
      rethrow;
    } finally {
      _changed();
    }
  }

  // UI commands report save failures through saveError without dropping changes.
  Future<void> update(CalendarData value) async {
    try {
      await save(value);
    } catch (_) {
      /* Visible in the application banner. */
    }
  }

  Future<void> toggle(CalendarTask entry) => update(toggleEntry(data, entry));
  Future<void> flush() => _lastWrite;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
