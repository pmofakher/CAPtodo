import 'package:flutter/material.dart';

import 'calendar/calendar_screen.dart';
import 'calendar/calendar_storage.dart';

class CAPtodoApp extends StatelessWidget {
  const CAPtodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CAPtodo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: CalendarScreen(storage: FileCalendarStorage()),
    );
  }
}
