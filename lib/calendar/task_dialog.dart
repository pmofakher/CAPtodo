import 'package:flutter/material.dart';

import 'calendar_models.dart';

const taskColors = [
  Color(0xFFFFD477),
  Color(0xFF98AFFF),
  Color(0xFFF19AA4),
  Color(0xFFBFC3CA),
];

class TaskDialog extends StatefulWidget {
  const TaskDialog({super.key, required this.date, required this.jalali});

  final DateTime date;
  final bool jalali;

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _notes = TextEditingController();
  TimeOfDay? _time;
  int _color = 0;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      CalendarTask(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        date: widget.date,
        title: _title.text.trim(),
        notes: _notes.text.trim(),
        minutes: _time == null ? null : _time!.hour * 60 + _time!.minute,
        color: _color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: const Text('تسک جدید'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(fullDateLabel(widget.date, widget.jalali)),
                const SizedBox(height: 4),
                Text(
                  fullDateLabel(widget.date, !widget.jalali),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  key: const Key('task-title'),
                  controller: _title,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'عنوان تسک'),
                  maxLength: 200,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'عنوان تسک را وارد کنید'
                      : null,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notes,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'یادداشت (اختیاری)',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.schedule_rounded),
                        label: Text(_time?.format(context) ?? 'ساعت (اختیاری)'),
                        onPressed: () async {
                          final result = await showTimePicker(
                            context: context,
                            initialTime: _time ?? TimeOfDay.now(),
                          );
                          if (result != null && mounted) {
                            setState(() => _time = result);
                          }
                        },
                      ),
                    ),
                    if (_time != null)
                      IconButton(
                        tooltip: 'حذف ساعت',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _time = null),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('رنگ تسک'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: List.generate(
                    taskColors.length,
                    (index) => Semantics(
                      label: 'رنگ ${index + 1}',
                      selected: _color == index,
                      child: InkWell(
                        onTap: () => setState(() => _color = index),
                        borderRadius: BorderRadius.circular(24),
                        child: CircleAvatar(
                          radius: 19,
                          backgroundColor: taskColors[index],
                          child: _color == index
                              ? const Icon(
                                  Icons.check,
                                  color: Color(0xFF30364B),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('انصراف'),
        ),
        FilledButton(onPressed: _submit, child: const Text('ایجاد تسک')),
      ],
    ),
  );
}
