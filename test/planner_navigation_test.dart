import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/planner/planner_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planner_test.dart' show TestDelivery, TestStorage;

void main() {
  test(
    'new profiles use the Achaemenid palette and saved palettes stay selected',
    () {
      expect(const CalendarData().toJson()['themeId'], 'achaemenid-blue-red');
      final saved = const CalendarData(themeIndex: 7).toJson();
      expect(CalendarData.fromJson(saved).themeIndex, 7);
    },
  );

  test('legacy deferred tasks return to pending with the same schedule', () {
    final date = DateTime(2026, 12, 19);
    final old = CalendarTask(id: 'a', title: 'Task', date: date).toJson()
      ..['status'] = 'deferred';
    final migrated = CalendarTask.fromJson(old);
    expect(migrated.status, TaskStatus.pending);
    expect(migrated.date, date);
    expect(TaskStatus.values, hasLength(3));
  });

  testWidgets(
    'collapsed desktop sidebar keeps navigation and account controls',
    (tester) async {
      tester.view.physicalSize = const Size(1230, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: PlannerShell(storage: TestStorage(), delivery: TestDelivery()),
        ),
      );
      await tester.pumpAndSettle();
      final calendars = find.byKey(const ValueKey('nav-0'));
      final lists = find.byKey(const ValueKey('nav-7'));
      final routines = find.byKey(const ValueKey('nav-2'));
      final scores = find.byKey(const ValueKey('nav-8'));
      expect(
        tester.getTopLeft(calendars).dy,
        lessThan(tester.getTopLeft(lists).dy),
      );
      expect(
        tester.getTopLeft(lists).dy,
        lessThan(tester.getTopLeft(routines).dy),
      );
      expect(
        tester.getTopLeft(routines).dy,
        lessThan(tester.getTopLeft(scores).dy),
      );
      expect(find.byKey(const ValueKey('nav-1')), findsNothing);
      expect(find.byKey(const ValueKey('nav-4')), findsOneWidget);
      expect(find.byKey(const Key('quick-sync')), findsOneWidget);
      await tester.tap(find.byKey(const Key('sidebar-toggle')));
      await tester.pumpAndSettle();
      expect(lists, findsOneWidget);
      expect(find.text('ورود به حساب'), findsNothing);
      expect(find.byKey(const ValueKey('nav-3')), findsOneWidget);
      await tester.tap(lists);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('list-medications')), findsOneWidget);
    },
    variant: TargetPlatformVariant({TargetPlatform.windows}),
  );

  testWidgets('Android navigation omits shortcuts', (tester) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: PlannerShell(storage: TestStorage(), delivery: TestDelivery()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('بیشتر'));
    await tester.pumpAndSettle();
    expect(find.text('میان‌برها'), findsNothing);
    expect(find.text('ورود به حساب'), findsOneWidget);
  }, variant: TargetPlatformVariant({TargetPlatform.android}));
}
