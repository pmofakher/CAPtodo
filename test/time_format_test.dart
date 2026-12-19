import 'package:flutter/material.dart';
import 'package:captodo/calendar/task_date_picker.dart';

import 'package:captodo/calendar/time_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/appearance/app_theme.dart';

void main() {
  for (final (minutes, use24, period) in [
    (0, false, 'AM'),
    (720, false, 'PM'),
    (1385, true, ''),
  ]) {
    testWidgets('time picker preserves $minutes minutes in $use24 mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      TaskSchedule? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await pickTaskSchedule(
                  context,
                  date: DateTime(2026, 12, 16),
                  jalali: false,
                  minutes: minutes,
                  use24HourFormat: use24,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('picker-period')),
        use24 ? findsNothing : findsOneWidget,
      );
      if (!use24) {
        final field = tester.widget<DropdownButtonFormField<int>>(
          find.byKey(const Key('picker-hour')),
        );
        expect(field.initialValue, 12);
        final segments = tester.widget<SegmentedButton<bool>>(
          find.byKey(const Key('picker-period')),
        );
        expect(segments.selected.single, period == 'PM');
        await tester.tap(find.text(period == 'PM' ? 'AM' : 'PM'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('انتخاب زمان'));
      await tester.pumpAndSettle();
      expect(result!.minutes, use24 ? minutes : (minutes + 720) % 1440);
    });
  }

  test(
    'midnight and noon formats are unambiguous without changing stored time',
    () {
      expect(formatClock(0), '12:00 AM');
      expect(formatClock(720), '12:00 PM');
      expect(formatClock(23 * 60 + 5), '11:05 PM');
      expect(formatClock(23 * 60 + 5, use24HourFormat: true), '23:05');
      expect(
        CalendarData.fromJson(
          const CalendarData(use24HourFormat: true).toJson(),
        ).use24HourFormat,
        true,
      );
    },
  );
  test(
    'legacy data defaults to twelve-hour time and serializes preference',
    () {
      final restored = CalendarData.fromJson(const CalendarData().toJson());
      expect(restored.toJson()['use24HourFormat'], false);
    },
  );
  test('night colors follow the selected palette', () {
    expect(
      {
        for (var i = 0; i < capPalettes.length; i++)
          (
            capTheme(i, true).colorScheme.surface,
            capTheme(i, true).colorScheme.primary,
          ),
      }.length,
      capPalettes.length,
    );
  });
}
