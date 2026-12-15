import 'package:flutter/material.dart';

import 'calendar_models.dart';
import 'task_date_picker.dart';

const taskColors = [
  Color(0xFFD8DCE3),
  Color(0xFF98AFFF),
  Color(0xFFFFD477),
  Color(0xFFF19AA4),
];
const taskPriorityLabels = ['معمولی', 'کمی مهم', 'مهم', 'خیلی مهم'];
const taskStatusLabels = <TaskStatus, String>{
  TaskStatus.pending: 'در انتظار',
  TaskStatus.done: 'انجام شد',
  TaskStatus.cancelled: 'انجام نشد',
  TaskStatus.deferred: 'زمان دیگر',
};
IconData statusIcon(TaskStatus status) => switch (status) {
  TaskStatus.pending => Icons.check_box_outline_blank,
  TaskStatus.done => Icons.check,
  TaskStatus.cancelled => Icons.close,
  TaskStatus.deferred => Icons.radio_button_unchecked,
};

class TaskDialog extends StatefulWidget {
  const TaskDialog({
    super.key,
    required this.date,
    required this.jalali,
    this.task,
    this.firstWeekday = 6,
  });
  final DateTime date;
  final bool jalali;
  final CalendarTask? task;
  final int firstWeekday;

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title ?? '');
  late final _notes = TextEditingController(text: widget.task?.notes ?? '');
  late DateTime _date = widget.task?.date ?? widget.date;
  late int? _minutes = widget.task?.minutes;
  late int? _reminder = widget.task == null ? 10 : widget.task!.reminderMinutes;
  late int _color = widget.task?.color ?? 0;
  late TaskStatus _status = widget.task?.status ?? TaskStatus.pending;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<bool> _pickDate() async {
    final result = await pickTaskSchedule(
      context,
      date: _date,
      jalali: widget.jalali,
      minutes: _minutes,
      firstWeekday: widget.firstWeekday,
    );
    if (result == null || !mounted) return false;
    setState(() {
      if (_minutes == null && _reminder == null) _reminder = 10;
      _date = result.date;
      _minutes = result.minutes;
    });
    return true;
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      CalendarTask(
        id: widget.task?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        date: _date,
        title: _title.text.trim(),
        notes: _notes.text.trim(),
        minutes: _minutes,
        color: _color,
        status: _status,
        reminderMinutes: _minutes == null ? null : _reminder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: Text(widget.task == null ? 'تسک جدید' : 'ویرایش تسک'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  weekdayNames[_date.weekday]!,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(fullDateLabel(_date, widget.jalali)),
                Text(
                  fullDateLabel(_date, !widget.jalali),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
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
                TextField(
                  controller: _notes,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'یادداشت (اختیاری)',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('task-calendar-button'),
                        icon: const Icon(Icons.calendar_month_rounded),
                        label: Text(
                          _minutes == null
                              ? 'انتخاب روز و ساعت'
                              : '${fullDateLabel(_date, widget.jalali)} · ${(_minutes! ~/ 60).toString().padLeft(2, '0')}:${(_minutes! % 60).toString().padLeft(2, '0')}',
                        ),
                        onPressed: _pickDate,
                      ),
                    ),
                    if (_minutes != null)
                      IconButton(
                        tooltip: 'حذف ساعت',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _minutes = null),
                      ),
                  ],
                ),
                if (_minutes != null) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    key: ValueKey('task-reminder-$_reminder'),
                    initialValue: _reminder ?? -1,
                    decoration: const InputDecoration(
                      labelText: 'یادآوری پیش از انجام',
                    ),
                    items: const [
                      DropdownMenuItem(value: -1, child: Text('بدون یادآوری')),
                      DropdownMenuItem(value: 0, child: Text('سر ساعت')),
                      DropdownMenuItem(value: 5, child: Text('۵ دقیقه قبل')),
                      DropdownMenuItem(value: 10, child: Text('۱۰ دقیقه قبل')),
                      DropdownMenuItem(value: 15, child: Text('۱۵ دقیقه قبل')),
                      DropdownMenuItem(value: 30, child: Text('۳۰ دقیقه قبل')),
                      DropdownMenuItem(value: 60, child: Text('یک ساعت قبل')),
                      DropdownMenuItem(value: 1440, child: Text('یک روز قبل')),
                    ],
                    onChanged: (value) =>
                        setState(() => _reminder = value == -1 ? null : value),
                  ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'اهمیت تسک',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: List.generate(
                    4,
                    (index) => ChoiceChip(
                      avatar: CircleAvatar(
                        radius: 7,
                        backgroundColor: taskColors[index],
                      ),
                      label: Text(taskPriorityLabels[index]),
                      selected: _color == index,
                      onSelected: (_) => setState(() => _color = index),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'وضعیت',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: TaskStatus.values
                      .map(
                        (status) => ChoiceChip(
                          avatar: Icon(statusIcon(status), size: 16),
                          label: Text(taskStatusLabels[status]!),
                          selected: _status == status,
                          onSelected: (_) async {
                            if (status == TaskStatus.deferred &&
                                !await _pickDate()) {
                              return;
                            }
                            if (mounted) setState(() => _status = status);
                          },
                        ),
                      )
                      .toList(),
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
        FilledButton(
          onPressed: _submit,
          child: Text(widget.task == null ? 'ایجاد تسک' : 'ذخیره تغییرات'),
        ),
      ],
    ),
  );
}
