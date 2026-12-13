import 'package:flutter/material.dart';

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
      home: const Scaffold(
        body: SafeArea(child: Center(child: Text('CAPtodo'))),
      ),
    );
  }
}
