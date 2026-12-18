import 'package:flutter/material.dart';

import 'calendar_models.dart';
import 'task_dialog.dart';

class TaskResultTile extends StatelessWidget {
  const TaskResultTile({
    super.key,
    required this.task,
    required this.jalali,
    required this.onTap,
    this.onToggle,
  });

  final CalendarTask task;
  final bool jalali;
  final VoidCallback onTap;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final priority = task.color.clamp(0, taskColors.length - 1);
    final color = taskColors[priority];
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color,
        foregroundColor: Colors.black87,
        child: Icon(statusIcon(task.status), size: 20),
      ),
      title: Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          taskPriorityLabels[priority],
          fullDateLabel(task.date, jalali),
          if (task.points > 0) '${task.points} امتیاز',
        ].join(' · '),
      ),
      trailing: onToggle == null
          ? null
          : Checkbox(
              value: task.completed,
              onChanged: (_) => onToggle!(),
              semanticLabel: 'انجام تسک',
            ),
      onTap: onTap,
    );
  }
}
