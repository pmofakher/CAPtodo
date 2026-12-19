import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'planner/planner_shell.dart';
import 'appearance/app_theme.dart';
import 'appearance/palette_ids.dart';

class CAPtodoApp extends StatelessWidget {
  const CAPtodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CAP ToDo',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('fa'), Locale('en')],
      theme: capTheme(defaultThemeIndex, false),
      home: const PlannerShell(),
    );
  }
}
