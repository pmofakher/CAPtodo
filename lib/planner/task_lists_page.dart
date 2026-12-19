import 'package:flutter/material.dart';

import '../calendar/calendar_models.dart';
import '../calendar/task_dialog.dart';
import '../calendar/task_result_tile.dart';
import 'planner_controller.dart';
import 'planner_save_error_banner.dart';
import 'planner_progress.dart';
import 'schedule_pages.dart';

const _templates = <String, (String, IconData)>{
  'learning': ('یادگیری', Icons.lightbulb_outline),
  'work': ('کار', Icons.work_outline),
  'education': ('تحصیل', Icons.school_outlined),
  'shopping': ('خرید', Icons.shopping_cart_outlined),
  'watch': ('فیلم و سریال', Icons.movie_outlined),
  'leisure': ('تفریح و تجربه', Icons.explore_outlined),
  'social': ('شبکه‌های اجتماعی', Icons.forum_outlined),
  'music': ('نوازندگی', Icons.music_note_outlined),
  'income': ('درآمد', Icons.payments_outlined),
};

class TaskListsPage extends StatefulWidget {
  const TaskListsPage({super.key, required this.controller, this.today});

  final PlannerController controller;
  final DateTime? today;

  @override
  State<TaskListsPage> createState() => _TaskListsPageState();
}

class _TaskListsPageState extends State<TaskListsPage> {
  String? _selected;

  Future<void> _createList({TaskList? existing}) async {
    final list = await showDialog<TaskList>(
      context: context,
      builder: (_) => _ListEditor(
        existing: existing,
        lists: widget.controller.data.taskLists,
      ),
    );
    if (!mounted || list == null) return;
    final data = widget.controller.data;
    setState(() => _selected = list.id);
    await widget.controller.update(
      data.copyWith(
        taskLists: [
          for (final item in data.taskLists)
            if (item.id == list.id) list else item,
          if (existing == null) list,
        ],
      ),
    );
  }

  Future<void> _editTask(TaskList list, {CalendarTask? task}) async {
    final data = widget.controller.data;
    final changed = await showDialog<CalendarTask>(
      context: context,
      builder: (_) => TaskDialog(
        date: task?.date ?? dateOnly(widget.today ?? DateTime.now()),
        jalali: data.jalali,
        firstWeekday: data.firstWeekday,
        use24HourFormat: data.use24HourFormat,
        initialListId: list.id,
        taskLists: data.taskLists,
        task: task,
      ),
    );
    if (!mounted || changed == null) return;
    final latest = widget.controller.data;
    await widget.controller.update(
      latest.copyWith(
        tasks: [
          for (final item in latest.tasks)
            if (item.id == changed.id) changed else item,
          if (task == null) changed,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final data = widget.controller.data;
      final selected =
          data.taskLists.where((list) => list.id == _selected).firstOrNull ??
          data.taskLists.firstOrNull;
      final tasks =
          data.tasks
              .where((task) => selected != null && task.listId == selected.id)
              .toList()
            ..sort((a, b) => a.date.compareTo(b.date));
      return Directionality(
        textDirection: TextDirection.rtl,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'لیست‌ها',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                FilledButton.icon(
                  key: const Key('create-task-list'),
                  onPressed: () => _createList(),
                  icon: const Icon(Icons.add),
                  label: const Text('لیست جدید'),
                ),
                OutlinedButton.icon(
                  key: const Key('list-medications'),
                  onPressed: () {
                    final theme = Theme.of(context);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Theme(
                          data: theme,
                          child: Scaffold(
                            appBar: AppBar(title: const Text('داروها')),
                            body: Column(
                              children: [
                                ListenableBuilder(
                                  listenable: widget.controller,
                                  builder: (_, _) => PlannerSaveErrorBanner(
                                    controller: widget.controller,
                                  ),
                                ),
                                Expanded(
                                  child: SchedulePage(
                                    controller: widget.controller,
                                    medications: true,
                                    today: widget.today,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.medication_outlined),
                  label: const Text('داروها'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (selected == null)
              const Text('برای دسته‌بندی تسک‌ها، یک لیست بساز.')
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final list in data.taskLists)
                    ChoiceChip(
                      avatar: Icon(
                        _templates[list.template]?.$2 ?? Icons.list_alt,
                      ),
                      label: Text(list.name),
                      selected: list.id == selected.id,
                      onSelected: (_) => setState(() => _selected = list.id),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    selected.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    tooltip: 'تغییر نام یا دستهٔ لیست',
                    onPressed: () => _createList(existing: selected),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _editTask(selected),
                    icon: const Icon(Icons.add),
                    label: const Text('افزودن تسک'),
                  ),
                ],
              ),
              if (tasks.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('این لیست خالی است.'),
                ),
              for (final task in tasks)
                TaskResultTile(
                  key: ValueKey('list-task-${task.id}'),
                  task: task,
                  jalali: data.jalali,
                  onTap: () => _editTask(selected, task: task),
                  onToggle: () => widget.controller.toggle(task),
                ),
            ],
          ],
        ),
      );
    },
  );
}

class _ListEditor extends StatefulWidget {
  const _ListEditor({required this.lists, this.existing});

  final List<TaskList> lists;
  final TaskList? existing;

  @override
  State<_ListEditor> createState() => _ListEditorState();
}

class _ListEditorState extends State<_ListEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late String _template = _templates.containsKey(widget.existing?.template)
      ? widget.existing!.template!
      : '';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      TaskList(
        id:
            widget.existing?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        name: _name.text.trim(),
        template: _template.isEmpty ? null : _template,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: Text(widget.existing == null ? 'لیست جدید' : 'ویرایش لیست'),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _template,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'نوع لیست'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('دلخواه')),
                  for (final item in _templates.entries)
                    DropdownMenuItem(
                      value: item.key,
                      child: Text(item.value.$1),
                    ),
                ],
                onChanged: (value) => setState(() {
                  final previous = _templates[_template]?.$1;
                  _template = value ?? '';
                  if (_name.text.trim().isEmpty || _name.text == previous) {
                    _name.text = _templates[_template]?.$1 ?? '';
                  }
                }),
              ),
              TextFormField(
                key: const Key('task-list-name'),
                controller: _name,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'نام لیست'),
                onFieldSubmitted: (_) => _save(),
                validator: (value) {
                  final name = normalizePlannerText(value ?? '');
                  if (name.isEmpty) return 'نام لیست را وارد کن';
                  if (widget.lists.any(
                    (list) =>
                        list.id != widget.existing?.id &&
                        normalizePlannerText(list.name) == name,
                  )) {
                    return 'این نام قبلاً استفاده شده است';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('انصراف'),
        ),
        FilledButton(onPressed: _save, child: const Text('ذخیره')),
      ],
    ),
  );
}
