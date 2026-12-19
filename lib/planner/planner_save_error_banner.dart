import 'package:flutter/material.dart';

import 'planner_controller.dart';

class PlannerSaveErrorBanner extends StatelessWidget {
  const PlannerSaveErrorBanner({super.key, required this.controller});

  final PlannerController controller;

  @override
  Widget build(BuildContext context) {
    final error = controller.saveError;
    if (error == null) return const SizedBox.shrink();
    return MaterialBanner(
      content: Text(error),
      actions: [
        TextButton(
          onPressed: () => controller.update(controller.data),
          child: const Text('ذخیره مجدد'),
        ),
      ],
    );
  }
}
