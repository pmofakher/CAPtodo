import 'package:flutter/material.dart';

import 'calendar_models.dart';
import 'time_format.dart';
import 'task_date_picker.dart';

const taskColors = [
  Color(0xFFD8DCE3),
  Color(0xFF98AFFF),
  Color(0xFFFFD477),
  Color(0xFFF19AA4),
];
const taskPriorityLabels = ['اختیاری', 'عادی', 'مهم', 'حیاتی'];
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

String statusLabelFor(CalendarTask task, TaskStatus status, {DateTime? now}) {
  if (status == TaskStatus.cancelled) {
    final deadline =
        task.scheduledAt ??
        DateTime(task.date.year, task.date.month, task.date.day, 23, 59, 59);
    if (deadline.isAfter(now ?? DateTime.now())) return 'انجام نمی‌دم';
  }
  return taskStatusLabels[status]!;
}

class _SubtaskDraft {
  _SubtaskDraft(TaskSubtask value)
    : id = value.id,
      text = TextEditingController(text: value.title),
      completed = value.completed;
  final String id;
  final TextEditingController text;
  bool completed;
  void dispose() => text.dispose();
}

class TaskDialog extends StatefulWidget {
  const TaskDialog({
    super.key,
    required this.date,
    required this.jalali,
    this.task,
    this.firstWeekday = 6,
    this.use24HourFormat = false,
    this.taskLists = const [],
    this.initialListId,
  });
  final DateTime date;
  final bool jalali;
  final CalendarTask? task;
  final List<TaskList> taskLists;
  final String? initialListId;
  final int firstWeekday;
  final bool use24HourFormat;

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title ?? '');
  late final _notes = TextEditingController(text: widget.task?.notes ?? '');
  late final _points = TextEditingController(
    text: (widget.task?.points ?? 0) > 0 ? widget.task!.points.toString() : '',
  );
  late String _listId = widget.task?.listId ?? widget.initialListId ?? '';

  int? get _pointValue {
    var text = _points.text.trim();
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < 10; i++) {
      text = text.replaceAll(persian[i], '$i').replaceAll(arabic[i], '$i');
    }
    return text.isEmpty ? 0 : int.tryParse(text);
  }

  late DateTime _date = widget.task?.date ?? widget.date;
  late bool _unscheduled = widget.task?.unscheduled ?? false;
  bool _dateChanged = false;
  bool get _isNote => widget.task?.isNote ?? false;
  late int? _minutes = widget.task?.minutes;
  late int? _reminder = widget.task == null ? 10 : widget.task!.reminderMinutes;
  late int _color = widget.task?.color ?? 0;
  late TaskStatus _status = widget.task?.status ?? TaskStatus.pending;
  late final List<_SubtaskDraft> _subtasks = [
    for (final value in widget.task?.subtasks ?? const <TaskSubtask>[])
      _SubtaskDraft(value),
    if (widget.task?.subtasks.isEmpty ?? true) _newSubtask(),
  ];
  int _subSequence = 0;
  _SubtaskDraft _newSubtask() => _SubtaskDraft(
    TaskSubtask(
      id: 'sub:${DateTime.now().microsecondsSinceEpoch}:${_subSequence++}',
      title: '',
    ),
  );
  void _addSubtask(int index) =>
      setState(() => _subtasks.insert(index + 1, _newSubtask()));

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _points.dispose();
    for (final row in _subtasks) {
      row.dispose();
    }
    super.dispose();
  }

  Future<bool> _pickDate() async {
    final result = await pickTaskSchedule(
      context,
      date: _unscheduled ? dateOnly(DateTime.now()) : _date,
      jalali: widget.jalali,
      minutes: _minutes,
      firstWeekday: widget.firstWeekday,
      use24HourFormat: widget.use24HourFormat,
    );
    if (result == null || !mounted) return false;
    setState(() {
      if (_minutes == null && _reminder == null) _reminder = 10;
      _date = result.date;
      _unscheduled = false;
      _dateChanged = true;
      _minutes = result.minutes;
    });
    return true;
  }

  void _submit() {
    final points = _pointValue;
    if (!_form.currentState!.validate() ||
        points == null ||
        points < 0 ||
        points > 9999) {
      return;
    }
    Navigator.pop(
      context,
      CalendarTask(
        id: widget.task?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        date: _date,
        title: _title.text.trim(),
        notes: _notes.text.trim(),
        unscheduled: _unscheduled,
        isNote: _isNote,
        keepPending: !_dateChanged && (widget.task?.keepPending ?? false),
        listSection: widget.task?.listId == _listId
            ? widget.task?.listSection
            : null,
        listId: widget.taskLists.any((list) => list.id == _listId)
            ? _listId
            : null,
        points: points,
        completedOn: _status != TaskStatus.done
            ? null
            : widget.task?.completed == true
            ? widget.task!.completedOn
            : dateOnly(DateTime.now()),
        subtasks: [
          for (final row in _subtasks)
            if (row.text.text.trim().isNotEmpty)
              TaskSubtask(
                id: row.id,
                title: row.text.text.trim(),
                completed: row.completed,
              ),
        ],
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
                if (_unscheduled) Text(_isNote ? 'یادداشت' : 'بدون تاریخ'),
                if (!_unscheduled) ...[
                  Text(
                    weekdayLabel(_date.weekday, widget.jalali),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(fullDateLabel(_date, widget.jalali)),
                  Text(
                    fullDateLabel(_date, !widget.jalali),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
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
                if (widget.taskLists.isNotEmpty)
                  DropdownButtonFormField<String>(
                    key: const Key('task-list'),
                    initialValue:
                        widget.taskLists.any((list) => list.id == _listId)
                        ? _listId
                        : '',
                    decoration: const InputDecoration(labelText: 'لیست'),
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('بدون لیست'),
                      ),
                      for (final list in widget.taskLists)
                        DropdownMenuItem(
                          value: list.id,
                          child: Text(list.name),
                        ),
                    ],
                    onChanged: (value) => setState(() => _listId = value ?? ''),
                  ),
                ExpansionTile(
                  key: const Key('task-points-section'),
                  maintainState: true,
                  tilePadding: EdgeInsets.zero,
                  initiallyExpanded: (widget.task?.points ?? 0) > 0,
                  title: const Text('امتیاز تسک'),
                  children: [
                    TextFormField(
                      key: const Key('task-points'),
                      controller: _points,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'امتیاز (اختیاری)',
                      ),
                      validator: (_) {
                        final value = _pointValue;
                        return value == null || value < 0 || value > 9999
                            ? 'عدد بین ۰ تا ۹۹۹۹ وارد کنید'
                            : null;
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'زیرتسک‌ها',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < _subtasks.length; i++)
                  Padding(
                    key: ValueKey(_subtasks[i].id),
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _subtasks[i].completed,
                          onChanged: (value) =>
                              setState(() => _subtasks[i].completed = value!),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            key: ValueKey('subtask-title-$i'),
                            controller: _subtasks[i].text,
                            maxLength: 200,
                            decoration: const InputDecoration(
                              hintText: 'یک قدم کوچک…',
                              counterText: '',
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          key: ValueKey('add-subtask-$i'),
                          tooltip: 'افزودن زیرتسک',
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: _subtasks.length >= 100
                              ? null
                              : () => _addSubtask(i),
                        ),
                        if (_subtasks.length > 1)
                          IconButton(
                            tooltip: 'حذف زیرتسک',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () =>
                                setState(() => _subtasks.removeAt(i).dispose()),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                if (!_isNote)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('task-calendar-button'),
                          icon: const Icon(Icons.calendar_month_rounded),
                          label: Text(
                            _minutes == null
                                ? 'انتخاب روز و ساعت'
                                : '${fullDateLabel(_date, widget.jalali)} · ${formatClock(_minutes!, use24HourFormat: widget.use24HourFormat)}',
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
                    items: [
                      const DropdownMenuItem(
                        value: -1,
                        child: Text('بدون یادآوری'),
                      ),
                      const DropdownMenuItem(value: 0, child: Text('سر ساعت')),
                      const DropdownMenuItem(
                        value: 5,
                        child: Text('۵ دقیقه قبل'),
                      ),
                      const DropdownMenuItem(
                        value: 10,
                        child: Text('۱۰ دقیقه قبل'),
                      ),
                      const DropdownMenuItem(
                        value: 15,
                        child: Text('۱۵ دقیقه قبل'),
                      ),
                      const DropdownMenuItem(
                        value: 30,
                        child: Text('۳۰ دقیقه قبل'),
                      ),
                      const DropdownMenuItem(
                        value: 60,
                        child: Text('یک ساعت قبل'),
                      ),
                      const DropdownMenuItem(
                        value: 1440,
                        child: Text('یک روز قبل'),
                      ),
                      if (_reminder != null &&
                          !const {
                            0,
                            5,
                            10,
                            15,
                            30,
                            60,
                            1440,
                          }.contains(_reminder))
                        DropdownMenuItem(
                          value: _reminder,
                          child: Text('$_reminder دقیقه قبل'),
                        ),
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
