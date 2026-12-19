import 'dart:convert';

import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../calendar/calendar_models.dart';

class TickTickImportResult {
  const TickTickImportResult({
    required this.data,
    required this.added,
    required this.duplicates,
    required this.newLists,
    required this.subtasks,
    required this.unscheduled,
    required this.notes,
  });

  final CalendarData data;
  final int added;
  final int duplicates;
  final int newLists;
  final int subtasks;
  final int unscheduled;
  final int notes;
}

class TickTickBackup {
  TickTickBackup._(this._rows);

  static const maximumBytes = 20 * 1024 * 1024;
  final Map<String, _TickTickRow> _rows;

  factory TickTickBackup.parse(String source) {
    final records = _csvRows(
      source.startsWith('\uFEFF') ? source.substring(1) : source,
    );
    final headerIndex = records.indexWhere((row) {
      final keys = row.map((field) => field.trim().toLowerCase()).toSet();
      return keys.containsAll(['list name', 'title', 'taskid']);
    });
    if (headerIndex < 0) {
      throw const FormatException('Missing TickTick backup headers');
    }
    final headers = records[headerIndex]
        .map((field) => field.trim().toLowerCase())
        .toList();
    if (headers.toSet().length != headers.length) {
      throw const FormatException('Repeated column names in CSV');
    }
    final rows = <String, _TickTickRow>{};
    for (final fields in records.skip(headerIndex + 1)) {
      if (fields.every((field) => field.trim().isEmpty)) continue;
      if (fields.length != headers.length) {
        throw const FormatException('Invalid number of fields in CSV row');
      }
      final row = _TickTickRow(Map.fromIterables(headers, fields));
      if (row.id.isEmpty || rows.containsKey(row.id)) {
        throw const FormatException(
          'Missing or duplicate TickTick task identifier',
        );
      }
      rows[row.id] = row;
    }
    return TickTickBackup._(rows);
  }

  TickTickImportResult merge(CalendarData existing, {DateTime? now}) {
    final clock = now ?? DateTime.now();
    final listByName = {
      for (final list in existing.taskLists) _key(list.name): list,
    };
    final lists = [...existing.taskLists];
    final tasks = [...existing.tasks];
    final taskIndexes = {
      for (final (index, task) in tasks.indexed) task.id: index,
    };
    final listById = {for (final list in lists) list.id: list};
    final importedSubtaskIds = {
      for (final task in tasks)
        for (final child in task.subtasks) child.id,
    };
    final groups = <String, List<(_TickTickRow, String)>>{};
    for (final row in _rows.values) {
      final path = <String>[];
      final seen = {row.id};
      var root = row;
      var parent = _rows[root.get('parentid')];
      while (parent != null) {
        if (!seen.add(parent.id)) {
          throw const FormatException('Circular TickTick subtask');
        }
        path.add(root.title);
        root = parent;
        parent = _rows[root.get('parentid')];
      }
      groups.putIfAbsent(root.id, () => []);
      if (root.id != row.id) {
        groups[root.id]!.add((row, path.reversed.join(' › ')));
      }
    }

    var duplicates = 0;
    var subtasks = 0;
    var unscheduled = 0;
    var notes = 0;
    for (final entry in groups.entries) {
      final root = _rows[entry.key]!;
      final id = 'ticktick:${root.id}';
      final currentIndex = taskIndexes[id];
      final details = <String>[];
      final children = <TaskSubtask>[];
      for (final (child, path) in entry.value) {
        final childId = 'ticktick:${child.id}';
        if (!importedSubtaskIds.add(childId)) {
          duplicates++;
          continue;
        }
        final title = path.length > 200 ? child.title : path;
        children.add(
          TaskSubtask(
            id: childId,
            title: title.length > 200 ? title.substring(0, 200) : title,
            completed: child.status == TaskStatus.done,
          ),
        );
        final extra = [
          ...child.details,
          if (child.due != null) 'موعد: ${_dateText(child.due!)}',
          if (child.completedOn != null)
            'تاریخ انجام: ${dateKey(child.completedOn!)}',
          if (child.status == TaskStatus.cancelled) 'لغوشده',
        ];
        if (extra.isNotEmpty || title != path || title.length > 200) {
          details.add([path, ...extra].join('\n'));
        }
      }
      subtasks += children.length;
      if (currentIndex != null) {
        duplicates++;
        if (children.isNotEmpty) {
          final current = tasks[currentIndex];
          tasks[currentIndex] = current.copyWith(
            subtasks: [...current.subtasks, ...children],
            notes: [
              current.notes,
              ...details,
            ].where((text) => text.isNotEmpty).join('\n\n'),
          );
        }
        continue;
      }
      final nameKey = _key(root.listName);
      final sourceListId =
          'ticktick-list:${base64Url.encode(utf8.encode(nameKey))}';
      final list =
          listById[sourceListId] ??
          listByName.putIfAbsent(nameKey, () {
            final value = TaskList(id: sourceListId, name: root.listName);
            listById[sourceListId] = value;
            lists.add(value);
            return value;
          });
      final schedule = root.due;
      final date = dateOnly(schedule ?? root.created ?? DateTime(1970));
      final hasTime = schedule != null && !root.allDay && !root.isNote;
      final expired =
          schedule != null &&
          (hasTime
              ? DateTime(
                  date.year,
                  date.month,
                  date.day,
                  schedule.hour,
                  schedule.minute,
                ).isBefore(clock)
              : date.isBefore(dateOnly(clock)));
      final section = root.get('column name');
      tasks.add(
        CalendarTask(
          id: id,
          date: date,
          title: root.title,
          notes: [
            ...root.details,
            ...details,
          ].where((text) => text.isNotEmpty).join('\n\n'),
          listId: list.id,
          listSection: section.isEmpty ? null : section,
          color: root.priority,
          status: root.status,
          completedOn: root.completedOn,
          subtasks: children,
          unscheduled: schedule == null || root.isNote,
          isNote: root.isNote,
          keepPending: expired && root.status == TaskStatus.pending,
          minutes: hasTime ? schedule.hour * 60 + schedule.minute : null,
          reminderMinutes: hasTime && !expired ? root.reminderMinutes : null,
        ),
      );
      if (schedule == null && !root.isNote) unscheduled++;
      if (root.isNote) notes++;
    }
    return TickTickImportResult(
      data: existing.copyWith(tasks: tasks, taskLists: lists),
      added: tasks.length - existing.tasks.length + subtasks,
      duplicates: duplicates,
      newLists: lists.length - existing.taskLists.length,
      subtasks: subtasks,
      unscheduled: unscheduled,
      notes: notes,
    );
  }
}

String _key(String value) => value.trim().toLowerCase();

class _TickTickRow {
  _TickTickRow(this.fields);

  final Map<String, String> fields;
  String get(String key) => fields[key]?.trim() ?? '';
  String get id => get('taskid');
  String get title => get('title').isEmpty ? 'بدون عنوان' : get('title');
  bool get isNote => get('kind').toUpperCase() == 'NOTE';
  bool get allDay => _key(get('is all day')) == 'true';
  String get listName {
    final list = get('list name');
    final folder = get('folder name');
    if (list.isEmpty) return 'TickTick';
    return folder.isEmpty ? list : '$folder / $list';
  }

  int get priority => switch (get('priority')) {
    '0' || '' => 0,
    '1' => 1,
    '3' => 2,
    '5' => 3,
    _ => throw const FormatException('Unsupported TickTick priority'),
  };

  TaskStatus get status => switch (get('status')) {
    '0' || '' => TaskStatus.pending,
    '2' => TaskStatus.done,
    '-1' => TaskStatus.cancelled,
    _ => throw const FormatException('Unsupported TickTick status'),
  };

  late final DateTime? start = _time('start date');
  late final DateTime? due = _time('due date') ?? start;
  late final DateTime? created = _time('created time');
  late final DateTime? completedOn =
      status == TaskStatus.done && _time('completed time') != null
      ? dateOnly(_time('completed time')!)
      : null;

  DateTime? _time(String column) {
    final value = get(column);
    if (value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) throw FormatException('Invalid $column');
    final zone = get('timezone');
    if (!parsed.isUtc || _key(get('is floating')) == 'true') {
      return DateTime.tryParse(
            value.replaceFirst(RegExp(r'(?:Z|[+-]\d{2}:?\d{2})$'), ''),
          ) ??
          parsed;
    }
    if (zone.isEmpty) return parsed.toLocal();
    return tz.TZDateTime.from(parsed, _locations.location(zone));
  }

  int? get reminderMinutes {
    final raw = get('reminder');
    final parts = RegExp(
      r'^-?P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$',
    ).firstMatch(raw);
    if (raw.isEmpty || parts == null) return null;
    final days = int.tryParse(parts[1] ?? '') ?? 0;
    final hours = int.tryParse(parts[2] ?? '') ?? 0;
    final minutes = int.tryParse(parts[3] ?? '') ?? 0;
    final seconds = int.tryParse(parts[4] ?? '') ?? 0;
    final lead = days * 1440 + hours * 60 + minutes + (seconds / 60).ceil();
    if (!raw.startsWith('-') && lead > 0) return null;
    return lead <= 10080 ? lead : null;
  }

  Iterable<String> get details sync* {
    if (get('content').isNotEmpty) yield fields['content']!;
    if (get('tags').isNotEmpty) yield 'برچسب‌ها: ${get('tags')}';
    if (start != null && due != start) yield 'شروع: ${_dateText(start!)}';
    if (get('repeat').isNotEmpty) yield 'تکرار در TickTick: ${get('repeat')}';
    if (get('reminder').isNotEmpty && (allDay || reminderMinutes == null)) {
      yield 'یادآوری در TickTick: ${get('reminder')}';
    }
  }
}

final _locations = _TickTickLocations();

class _TickTickLocations {
  _TickTickLocations() {
    tz_data.initializeTimeZones();
  }

  tz.Location location(String name) {
    try {
      return tz.getLocation(name);
    } on tz.LocationNotFoundException {
      throw const FormatException('Unknown timezone in TickTick CSV');
    }
  }
}

String _dateText(DateTime timestamp) =>
    '${dateKey(timestamp)} ${timestamp.hour.toString().padLeft(2, '0')}:'
    '${timestamp.minute.toString().padLeft(2, '0')}';

enum _FieldState { unquoted, quoted, closed }

List<List<String>> _csvRows(String source) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var state = _FieldState.unquoted;
  for (var index = 0; index < source.length; index++) {
    final char = source[index];
    if (state == _FieldState.quoted) {
      if (char != '"') {
        field.write(char);
      } else if (index + 1 < source.length && source[index + 1] == '"') {
        field.write('"');
        index++;
      } else {
        state = _FieldState.closed;
      }
      continue;
    }
    if (char == ',' || char == '\n' || char == '\r') {
      row.add(field.toString());
      field.clear();
      state = _FieldState.unquoted;
      if (char != ',') {
        rows.add(row);
        row = [];
        if (char == '\r' &&
            index + 1 < source.length &&
            source[index + 1] == '\n') {
          index++;
        }
      }
    } else if (state == _FieldState.closed) {
      throw const FormatException(
        'Unexpected characters after quoted CSV field',
      );
    } else if (char == '"' && field.isEmpty) {
      state = _FieldState.quoted;
    } else {
      field.write(char);
    }
  }
  if (state == _FieldState.quoted) {
    throw const FormatException('Unclosed quoted CSV field');
  }
  if (row.isNotEmpty || field.isNotEmpty || state == _FieldState.closed) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}
