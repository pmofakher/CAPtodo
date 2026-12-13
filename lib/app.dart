import 'package:flutter/material.dart';

import 'planner/planner_shell.dart';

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
      home: const PlannerShell(),
    );
  }
}
