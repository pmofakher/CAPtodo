import 'dart:io';

import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/calendar/calendar_storage.dart';
import 'package:captodo/planner/planner_controller.dart';
import 'package:captodo/imports/ticktick_import.dart';
import 'package:captodo/planner/occurrences.dart';
import 'package:captodo/planner/overdue_tasks.dart';
import 'package:flutter_test/flutter_test.dart';

const header =
    'List Name,Title,Kind,Content,Start Date,Due Date,'
    'Is All Day,Priority,Status,Completed Time,Created Time,Timezone,taskId,parentId';

void main() {
  test('maps TickTick lists, notes, dates, status and nested checklists', () {
    final backup = TickTickBackup.parse(
      '\uFEFFDate: export\r\nVersion:1\r\n$header\r\n'
      'Work,"Review, draft",TEXT,"Line one\r\nLine ""two""",'
      '2026-12-17T20:30:00+0000,2026-12-18T20:30:00+0000,true,5,0,,'
      '2026-12-17T08:30:00+0000,Asia/Tehran,p,\r\n'
      'Work,Child,TEXT,,,,,0,2,2026-12-18T21:30:00+0000,,Asia/Tehran,c,p\r\n'
      'Work,Grandchild,TEXT,,,,,0,0,,,,g,c\r\n'
      'Work,Reference,NOTE,"Text, unchanged",,,,0,0,,,,n,\r\n',
    );
    final date = DateTime(2026, 12, 19);
    final result = backup.merge(const CalendarData(), now: date);
    expect(result.added, 4);
    expect(result.data.taskLists.single.name, 'Work');
    final task = result.data.tasks.first;
    expect(task.title, 'Review, draft');
    expect(task.date, date);
    expect(task.minutes, isNull);
    expect(task.color, 3);
    expect(task.notes, contains('Line "two"'));
    expect(task.subtasks.map((item) => item.title), [
      'Child',
      'Child › Grandchild',
    ]);
    expect(task.subtasks.first.completed, isTrue);
    final note = result.data.tasks.last;
    expect(note.isNote, isTrue);
    expect(note.unscheduled, isTrue);
    expect(entriesOn(result.data, note.date), isNot(contains(note)));
    final roundTrip = CalendarData.fromJson(result.data.toJson());
    expect(backup.merge(roundTrip, now: date).added, 0);
  });

  test(
    'completion dates follow the source timezone and old pending stays pending',
    () {
      final data = TickTickBackup.parse(
        '$header\n'
        'Work,Dues,TEXT,,,2026-12-17T22:00:00+0000,false,3,2,'
        '2026-12-18T22:00:00+0000,,Asia/Tehran,done,\n'
        'Work,Pending,TEXT,,,2026-12-17T22:00:00+0000,false,1,0,,,Asia/Tehran,pending,\n',
      ).merge(const CalendarData(), now: DateTime(2026, 12, 19, 12)).data;
      expect(data.tasks.first.completedOn, DateTime(2026, 12, 19));
      expect(data.tasks.first.date, DateTime(2026, 12, 18));
      expect(data.tasks.first.minutes, 90);
      expect(
        deferOverdueTasks(data, DateTime(2027)).tasks.last.status,
        TaskStatus.pending,
      );
    },
  );

  test(
    'backs up existing local data and persists the merged snapshot',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'captodo-import-test',
      );
      addTearDown(() => directory.delete(recursive: true));
      final storage = FileCalendarStorage(directory: directory);
      final controller = PlannerController(storage);
      addTearDown(controller.dispose);
      final original = CalendarData(
        tasks: [
          CalendarTask(
            id: 'old',
            date: DateTime(2026, 12, 19),
            title: 'Existing task',
          ),
        ],
      );
      await storage.save(original);
      await controller.load();
      final rows = TickTickBackup.parse(
        '$header\nWork,Imported,TEXT,,,,,0,0,,,,new,\n',
      );
      expect(await controller.importBackup(rows), 1);
      expect(await controller.importBackup(rows), 0);
      expect((await storage.load()).tasks.map((task) => task.id), [
        'old',
        'ticktick:new',
      ]);
      final copies = await Directory('${directory.path}/CAPtodo/backups')
          .list()
          .toList();
      expect(copies, hasLength(1));
      expect(
        await (copies.single as File).readAsString(),
        contains('Existing task'),
      );
    },
  );

  test('reimport keeps list renames and adds only new tasks and subtasks', () {
    const parent = 'Work,Parent,TEXT,,,,,0,0,,,,parent,';
    const oldChild = 'Work,Old child,TEXT,,,,,0,0,,,,old,parent';
    const newChild = 'Work,New child,TEXT,,,,,0,0,,,,new,parent';
    const newRoot = 'Work,New root,TEXT,,,,,0,0,,,,root,';
    final first = TickTickBackup.parse('$header\n$parent\n$oldChild')
        .merge(const CalendarData())
        .data;
    final original = first.taskLists.single;
    final renamed = first.copyWith(
      taskLists: [TaskList(id: original.id, name: 'Renamed')],
    );
    final result = TickTickBackup.parse(
      '$header\n$parent\n$oldChild\n$newChild\n$newRoot',
    ).merge(renamed);
    expect(result.added, 2);
    expect(result.duplicates, 2);
    expect(result.data.taskLists.single.name, 'Renamed');
    expect(result.data.tasks.first.subtasks.map((task) => task.title), [
      'Old child',
      'New child',
    ]);
  });

  test('rejects broken CSV before any rows are imported', () {
    expect(
      () => TickTickBackup.parse('$header\n"unclosed'),
      throwsFormatException,
    );
    expect(
      () => TickTickBackup.parse('Title,Whatever\nA,B'),
      throwsFormatException,
    );
  });
}
