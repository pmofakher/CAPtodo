import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'calendar_models.dart';

abstract class CalendarStorage {
  Future<CalendarData> load();
  Future<void> save(CalendarData data);
}

abstract interface class CalendarBackupStorage {
  Future<void> backup(CalendarData data);
}

class FileCalendarStorage implements CalendarStorage, CalendarBackupStorage {
  FileCalendarStorage({this.directory});

  final Directory? directory;
  Future<void> _pending = Future.value();

  Future<File> _file() async {
    final root = directory ?? await getApplicationSupportDirectory();
    final folder = Directory('${root.path}/CAPtodo');
    await folder.create(recursive: true);
    return File('${folder.path}/calendar.json');
  }

  @override
  Future<void> backup(CalendarData data) async {
    final file = await _file();
    final folder = Directory('${file.parent.path}/backups');
    await folder.create(recursive: true);
    await File(
      '${folder.path}/calendar-${DateTime.now().microsecondsSinceEpoch}.json',
    ).writeAsString(jsonEncode(data.toJson()), flush: true);
  }

  @override
  Future<CalendarData> load() async {
    var file = await _file();
    if (!await file.exists()) {
      // path_provider_windows uses ProductName for its support directory.
      // Read the pre-rename location only when the current file is absent.
      final root = file.parent.parent;
      if (root.uri.pathSegments.where((part) => part.isNotEmpty).last ==
          'CAP ToDo') {
        final legacy = File(
          '${root.parent.path}/CAPtodo/CAPtodo/calendar.json',
        );
        if (await legacy.exists()) file = legacy;
      }
      if (!await file.exists()) return const CalendarData();
    }
    return CalendarData.fromJson(
      jsonDecode(await file.readAsString()) as Map<String, dynamic>,
    );
  }

  @override
  Future<void> save(CalendarData data) {
    // Capture the snapshot now and serialize writes so older saves cannot win.
    final contents = jsonEncode(data.toJson());
    final operation = _pending.then((_) async {
      final file = await _file();
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(contents, flush: true);
      await temporary.rename(file.path);
    });
    _pending = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }
}
