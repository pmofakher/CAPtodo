import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'calendar_models.dart';
import 'time_format.dart';
import 'calendar_storage.dart';
import 'task_dialog.dart';
import '../planner/planner_progress.dart';
import 'task_result_tile.dart';
import 'task_copy.dart';
import '../planner/occurrences.dart';
import '../planner/planner_controller.dart';
import '../planner/planner_icons.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.storage,
    this.today,
    this.onSync,
    this.syncBusy = false,
  });

  final CalendarStorage storage;
  final DateTime? today;
  final VoidCallback? onSync;
  final bool syncBusy;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen>
    with SingleTickerProviderStateMixin {
  static const _center = 5200;
  CalendarData _data = const CalendarData();
  late final AnimationController _transition;
  int _direction = 1;
  DateTime get _today => dateOnly(widget.today ?? DateTime.now());
  late DateTime _anchor;
  int _page = _center;
  bool _loading = true;
  bool _moving = false;
  bool _wheelLocked = false;
  String? _loadError;
  String? _saveError;
  Timer? _wheelTimer;
  final _selectedTaskIds = <String>{};
  TaskCopyBundle? _dragBundle;
  DateTime? _hoverDate;
  Set<String> _previewDates = {};
  bool _dragCancelled = false;
  bool _dragIsCopy = false;
  int _copySequence = 0;
  bool _searchOpen = false;
  String _query = '';

  bool get _altPressed => HardwareKeyboard.instance.isAltPressed;
  bool get _ctrlPressed => HardwareKeyboard.instance.isControlPressed;
  bool get _canDrop =>
      _dragBundle != null &&
      (!_dragIsCopy || _altPressed) &&
      !_dragCancelled &&
      !_moving;

  DateTime get _firstDate => shiftDays(_anchor, (_page - _center) * 7);

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onGlobalPointer);
    _transition = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    if (widget.storage case final PlannerController controller) {
      controller.addListener(_syncData);
    }
    _load();
  }

  void _syncData() {
    if (!mounted) return;
    if (widget.storage case final PlannerController controller) {
      setState(() {
        _data = controller.data;
        _selectedTaskIds.retainAll(_data.tasks.map((task) => task.id));
      });
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final result = await widget.storage.load();
      if (!mounted) return;
      setState(() {
        _data = result;
        _anchor = startOfWeek(_today, _data.firstWeekday);
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError =
              'خواندن اطلاعات تقویم ممکن نشد. اطلاعات قبلی حفظ شده‌اند.';
        });
      }
    }
  }

  Future<void> _persist() async {
    try {
      await widget.storage.save(_data);
      if (mounted) setState(() => _saveError = null);
    } catch (_) {
      if (mounted) setState(() => _saveError = 'ذخیره نشد؛ دوباره تلاش کنید.');
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onGlobalPointer);
    if (widget.storage case final PlannerController controller) {
      controller.removeListener(_syncData);
    }
    _wheelTimer?.cancel();
    _transition.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (!mounted) return false;
    const modifiers = [
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.altRight,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.controlRight,
    ];
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        event is KeyDownEvent) {
      setState(() {
        if (_dragBundle != null) {
          _dragCancelled = true;
        } else {
          _selectedTaskIds.clear();
        }
        _refreshPreview();
      });
    } else if (modifiers.contains(event.logicalKey)) {
      setState(_refreshPreview);
    }
    return false;
  }

  void _onGlobalPointer(PointerEvent event) {
    // The source tile may leave the viewport while scrolling during a drag.
    // Its Draggable can then be disposed, so clean up from the pointer as well.
    if (_dragBundle != null &&
        (event is PointerUpEvent || event is PointerCancelEvent)) {
      scheduleMicrotask(_finishDrag);
    }
  }

  void _refreshPreview() {
    _previewDates = _canDrop && _hoverDate != null && _dragBundle != null
        ? _dragBundle!.previewDates(_hoverDate!)
        : {};
  }

  void _finishDrag() {
    if (!mounted || _dragBundle == null) return;
    setState(() {
      _dragBundle = null;
      _hoverDate = null;
      _previewDates = {};
      _dragCancelled = false;
    });
  }

  void _hoverCopy(DateTime date) {
    if (dateKey(date) == (_hoverDate == null ? null : dateKey(_hoverDate!))) {
      return;
    }
    setState(() {
      _hoverDate = date;
      _refreshPreview();
    });
  }

  void _selectTask(CalendarTask task) {
    if (task.kind != EntryKind.task) return;
    setState(() {
      if (!_selectedTaskIds.remove(task.id)) _selectedTaskIds.add(task.id);
    });
  }

  void _taskTap(CalendarTask task) {
    if (_ctrlPressed) {
      _selectTask(task);
      return;
    }
    if (_altPressed) return;
    setState(_selectedTaskIds.clear);
    if (task.kind == EntryKind.task) {
      _editTask(task);
    } else {
      _showDay(task.date);
    }
  }

  void _taskCheck(CalendarTask task) {
    if (_ctrlPressed) {
      _selectTask(task);
      return;
    }
    if (!_altPressed) _toggle(task);
  }

  void _dayTap(DateTime date) {
    if (_ctrlPressed || _altPressed || _dragBundle != null) return;
    setState(_selectedTaskIds.clear);
    _addTask(date);
  }

  TaskCopyBundle _bundleFor(CalendarTask task) => TaskCopyBundle(
    anchorId: task.id,
    tasks: _selectedTaskIds.contains(task.id)
        ? _data.tasks.where((item) => _selectedTaskIds.contains(item.id))
        : [task],
  );

  void _acceptCopy(TaskCopyBundle bundle, DateTime date) {
    if (!_canDrop) return;
    List<CalendarTask> result;
    if (_dragIsCopy) {
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final copies = duplicateTasks(
        bundle,
        date,
        createId: () => 'copy:$stamp:${_copySequence++}',
        existingIds: _data.tasks.map((item) => item.id),
      );
      result = [..._data.tasks, ...copies];
    } else {
      result = moveTasks(_data.tasks, bundle, date);
    }
    setState(() => _data = _data.copyWith(tasks: result));
    _persist();
  }

  Future<void> _move(int delta) async {
    if (_moving || _loading) return;
    final target = (_page + delta).clamp(0, _center * 2);
    if (target == _page) return;
    if (delta.abs() > 1) {
      setState(() => _page = target);
      return;
    }
    setState(() {
      _moving = true;
      _direction = delta.sign;
    });
    try {
      await _transition.forward(from: 0).orCancel;
      if (!mounted) return;
      setState(() {
        _page = target;
        _moving = false;
        _transition.reset();
      });
    } on TickerCanceled {
      /* Screen was disposed during navigation. */
    }
  }

  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      // One week per wheel gesture, including high-frequency trackpad packets.
      final locked = _wheelLocked;
      _wheelLocked = true;
      _wheelTimer?.cancel();
      _wheelTimer = Timer(
        const Duration(milliseconds: 180),
        () => _wheelLocked = false,
      );
      if (!locked) _move(event.scrollDelta.dy > 0 ? 1 : -1);
    });
  }

  void _reconfigure(CalendarData data) {
    final current = _firstDate;
    setState(() {
      _data = data;
      _anchor = startOfWeek(current, data.firstWeekday);
      _page = _center;
    });
    _persist();
  }

  Future<void> _addTask(DateTime date) async {
    final task = await showDialog<CalendarTask>(
      context: context,
      builder: (_) => TaskDialog(
        date: date,
        jalali: _data.jalali,
        firstWeekday: _data.firstWeekday,
        use24HourFormat: _data.use24HourFormat,
        taskLists: _data.taskLists,
      ),
    );
    if (task == null || !mounted) return;
    setState(
      () => _data = _data.copyWith(
        tasks: [..._data.tasks, task],
        firstWeekday: _data.firstWeekday,
        jalali: _data.jalali,
        visibleWeeks: _data.visibleWeeks,
      ),
    );
    await _persist();
  }

  void _toggle(CalendarTask task) {
    setState(() => _data = toggleEntry(_data, task, today: _today));
    _persist();
  }

  Future<void> _editTask(CalendarTask task) async {
    final result = await showDialog<CalendarTask>(
      context: context,
      builder: (_) => TaskDialog(
        date: task.date,
        jalali: _data.jalali,
        firstWeekday: _data.firstWeekday,
        use24HourFormat: _data.use24HourFormat,
        task: task,
        taskLists: _data.taskLists,
      ),
    );
    if (result == null || !mounted) return;
    setState(
      () => _data = _data.copyWith(
        tasks: _data.tasks
            .map((item) => item.id == result.id ? result : item)
            .toList(),
      ),
    );
    await _persist();
  }

  Future<void> _setTaskStatus(CalendarTask task, TaskStatus status) async {
    final changed = task.withStatus(status);
    setState(
      () => _data = _data.copyWith(
        tasks: _data.tasks
            .map((item) => item.id == task.id ? changed : item)
            .toList(),
      ),
    );
    await _persist();
  }

  List<PopupMenuEntry<Object>> _taskActions() => [
    for (final status in TaskStatus.values)
      PopupMenuItem<Object>(
        value: status,
        child: Row(
          children: [
            Icon(statusIcon(status), size: 18),
            const SizedBox(width: 8),
            Text(taskStatusLabels[status]!),
          ],
        ),
      ),
    const PopupMenuDivider(),
    PopupMenuItem<Object>(
      value: 'delete',
      child: Row(
        children: [
          Icon(
            Icons.delete_outline,
            color: Theme.of(context).colorScheme.error,
            size: 18,
          ),
          const SizedBox(width: 8),
          const Text('حذف تسک'),
        ],
      ),
    ),
  ];
  Future<void> _taskAction(CalendarTask task, Object action) async {
    if (action is TaskStatus) {
      await _setTaskStatus(task, action);
      return;
    }
    if (action == 'delete') {
      setState(() {
        _selectedTaskIds.remove(task.id);
        _data = _data.copyWith(
          tasks: _data.tasks.where((item) => item.id != task.id).toList(),
        );
      });
      await _persist();
    }
  }

  Future<void> _statusMenu(CalendarTask task, Offset position) async {
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final action = await showMenu<Object>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(position.dx, position.dy, 1, 1),
        Offset.zero & overlay.size,
      ),
      items: _taskActions(),
    );
    if (action != null && mounted) await _taskAction(task, action);
  }

  Future<void> _settings() async {
    var firstWeekday = _data.firstWeekday;
    var jalali = _data.jalali;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('تنظیمات تقویم'),
            content: SizedBox(
              width: 340,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<bool>(
                    initialValue: jalali,
                    decoration: const InputDecoration(labelText: 'تقویم اصلی'),
                    items: const [
                      DropdownMenuItem(value: true, child: Text('شمسی')),
                      DropdownMenuItem(value: false, child: Text('میلادی')),
                    ],
                    onChanged: (value) => update(() => jalali = value!),
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<int>(
                    key: const Key('first-weekday'),
                    initialValue: firstWeekday,
                    decoration: const InputDecoration(
                      labelText: 'روز اول هفته',
                    ),
                    items: [6, 7, 1, 2, 3, 4, 5]
                        .map(
                          (day) => DropdownMenuItem(
                            value: day,
                            child: Text(weekdayLabel(day, jalali)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => update(() => firstWeekday = value!),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'تاریخ دوم همیشه کنار تاریخ اصلی نمایش داده می‌شود.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('انصراف'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('ذخیره تنظیمات'),
              ),
            ],
          ),
        ),
      ),
    );
    if (result == true && mounted) {
      _reconfigure(
        _data.copyWith(
          tasks: _data.tasks,
          firstWeekday: firstWeekday,
          jalali: jalali,
          visibleWeeks: _data.visibleWeeks,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_loadError != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!),
              const SizedBox(height: 16),
              FilledButton(onPressed: _load, child: const Text('تلاش دوباره')),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).colorScheme.secondary,
                    width: 3,
                  ),
                ),
              ),
              child: _toolbar(),
            ),
            if (_searchOpen) _searchPanel(),
            _selectionBar(),
            if (_saveError != null)
              MaterialBanner(
                content: Text(_saveError!),
                actions: [
                  TextButton(
                    onPressed: _persist,
                    child: const Text('ذخیره مجدد'),
                  ),
                ],
              ),
            SizedBox(
              height: 34,
              child: Row(
                children: List.generate(7, (index) {
                  final weekday = (_data.firstWeekday - 1 + index) % 7 + 1;
                  return Expanded(
                    child: Center(
                      child: Text(
                        weekdayLabel(weekday, _data.jalali),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => Listener(
                  key: const Key('calendar-grid'),
                  onPointerSignal: _onSignal,
                  child: GestureDetector(
                    supportedDevices: const {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.stylus,
                      PointerDeviceKind.invertedStylus,
                    },
                    onVerticalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity.abs() > 80) _move(velocity < 0 ? 1 : -1);
                    },
                    child: ClipRect(
                      child: AnimatedBuilder(
                        animation: _transition,
                        builder: (context, _) {
                          final weekHeight =
                              constraints.maxHeight / _data.visibleWeeks;
                          final offset =
                              Curves.easeInOutCubic.transform(
                                _transition.value,
                              ) *
                              _direction;
                          return Stack(
                            clipBehavior: Clip.hardEdge,
                            children: [
                              for (
                                var week = -1;
                                week <= _data.visibleWeeks;
                                week++
                              )
                                Positioned(
                                  key: ValueKey(
                                    dateKey(shiftDays(_firstDate, week * 7)),
                                  ),
                                  top: (week - offset) * weekHeight,
                                  left: 0,
                                  right: 0,
                                  height: weekHeight,
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: List.generate(
                                      7,
                                      (day) => Expanded(
                                        child: _dayCell(
                                          shiftDays(_firstDate, week * 7 + day),
                                          weekHeight,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchPanel() {
    final results = searchTasks(_data.tasks, _query);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: TextField(
              key: const Key('task-search-input'),
              autofocus: true,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'عنوان، یادداشت یا زیرتسک را جست‌وجو کن',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          if (normalizePlannerText(_query).isNotEmpty)
            if (results.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('تسکی پیدا نشد.'),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .22,
                ),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shrinkWrap: true,
                  itemCount: results.length,
                  itemBuilder: (_, index) => TaskResultTile(
                    task: results[index],
                    jalali: _data.jalali,
                    onTap: () => _editTask(results[index]),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _selectionBar() => SizedBox(
    height: 34,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _dragCancelled
                  ? 'کپی لغو شد؛ دکمه موس را رها کنید.'
                  : _dragBundle != null
                  ? '${_dragBundle!.tasks.length} تسک برای کپی${_hoverDate == null ? '' : ' · مقصد: ${fullDateLabel(_hoverDate!, _data.jalali)}'} · Alt را نگه دارید'
                  : _selectedTaskIds.isNotEmpty
                  ? '${_selectedTaskIds.length} تسک انتخاب شده · Alt + درگ برای کپی · Esc برای لغو انتخاب'
                  : 'Ctrl + کلیک: انتخاب چندتایی · Alt + درگ: کپی تسک در روز مقصد',
              textDirection: TextDirection.rtl,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (_selectedTaskIds.isNotEmpty && _dragBundle == null)
            IconButton(
              tooltip: 'لغو انتخاب',
              icon: const Icon(Icons.close, size: 17),
              onPressed: () => setState(_selectedTaskIds.clear),
            ),
        ],
      ),
    ),
  );

  Widget _toolbar() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 810;
        final heading = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'logos/cap-todo-emblem.png',
              width: 36,
              height: 36,
              semanticLabel: 'CAP ToDo',
              filterQuality: FilterQuality.medium,
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    monthLabel(_firstDate, _data.jalali),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    monthLabel(_firstDate, !_data.jalali),
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (widget.onSync != null) ...[
              const SizedBox(width: 8),
              IconButton.outlined(
                key: const Key('quick-sync'),
                tooltip: 'همگام‌سازی',
                onPressed: widget.syncBusy ? null : widget.onSync,
                icon: widget.syncBusy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded, size: 20),
              ),
            ],
          ],
        );
        final controls = Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton.outlined(
              key: const Key('task-search'),
              tooltip: _searchOpen ? 'بستن جست‌وجو' : 'جست‌وجوی تسک‌ها',
              onPressed: () => setState(() {
                _searchOpen = !_searchOpen;
                if (!_searchOpen) _query = '';
              }),
              icon: Icon(_searchOpen ? Icons.close : Icons.search, size: 20),
            ),
            IconButton.outlined(
              key: const Key('dark-mode'),
              tooltip: _data.darkMode ? 'حالت روز' : 'حالت شب',
              onPressed: () {
                setState(
                  () => _data = _data.copyWith(darkMode: !_data.darkMode),
                );
                _persist();
              },
              icon: Icon(
                _data.darkMode
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                size: 20,
              ),
            ),
            IconButton.outlined(
              tooltip: 'تسک جدید',
              onPressed: () => _addTask(_today),
              icon: const Icon(Icons.add, size: 20),
            ),
            DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _data.visibleWeeks,
                borderRadius: BorderRadius.circular(12),
                items: [2, 3, 4, 5, 6]
                    .map(
                      (count) => DropdownMenuItem(
                        value: count,
                        child: Text(
                          '$count هفته',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _moving
                    ? null
                    : (value) => _reconfigure(
                        _data.copyWith(
                          tasks: _data.tasks,
                          firstWeekday: _data.firstWeekday,
                          jalali: _data.jalali,
                          visibleWeeks: value!,
                        ),
                      ),
              ),
            ),
            IconButton(
              tooltip: 'هفته قبل',
              onPressed: () => _move(-1),
              icon: const Icon(Icons.chevron_left, size: 20),
            ),
            OutlinedButton(
              onPressed: _moving
                  ? null
                  : () {
                      setState(() {
                        _data = _data.copyWith(visibleWeeks: 3);
                        _anchor = shiftDays(
                          startOfWeek(_today, _data.firstWeekday),
                          -7,
                        );
                        _page = _center;
                      });
                      _persist();
                    },
              child: const Text('امروز'),
            ),
            IconButton(
              tooltip: 'هفته بعد',
              onPressed: () => _move(1),
              icon: const Icon(Icons.chevron_right, size: 20),
            ),
            IconButton(
              tooltip: 'تنظیمات تقویم',
              onPressed: _moving ? null : _settings,
              icon: const Icon(Icons.tune_rounded, size: 20),
            ),
            PopupMenuButton<bool>(
              tooltip: 'نمایش تقویم',
              icon: const Icon(Icons.more_horiz),
              initialValue: _data.showRoutines,
              onSelected: (value) {
                setState(() => _data = _data.copyWith(showRoutines: value));
                _persist();
              },
              itemBuilder: (_) => [
                CheckedPopupMenuItem(
                  value: false,
                  checked: !_data.showRoutines,
                  child: const Text('فقط تسک‌ها و داروها'),
                ),
                CheckedPopupMenuItem(
                  value: true,
                  checked: _data.showRoutines,
                  child: const Text('تسک‌ها و روتین‌ها'),
                ),
              ],
            ),
          ],
        );
        return compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [heading, const SizedBox(height: 10), controls],
              )
            : Row(
                children: [
                  Expanded(child: heading),
                  controls,
                ],
              );
      },
    ),
  );

  Widget _dayCell(DateTime date, double height) {
    final today = dateKey(date) == dateKey(_today);
    final tasks = entriesOn(_data, date);
    final primary = _data.jalali ? Jalali.fromDateTime(date).day : date.day;
    final compact = height < 74;
    final headerHeight = primary == 1
        ? (compact ? 31.0 : 56.0)
        : (compact ? 21.0 : 40.0);
    final capacity = ((height - headerHeight) / 30).floor().clamp(0, 100);
    final overflow = tasks.length > capacity;
    final shown = tasks.take(
      overflow ? (capacity - 1).clamp(0, 100) : capacity,
    );
    return DragTarget<TaskCopyBundle>(
      key: ValueKey('drop-${dateKey(date)}'),
      onWillAcceptWithDetails: (_) => _canDrop,
      onMove: (_) => _hoverCopy(date),
      onLeave: (_) {
        if (_hoverDate != null && dateKey(_hoverDate!) == dateKey(date)) {
          setState(() {
            _hoverDate = null;
            _refreshPreview();
          });
        }
      },
      onAcceptWithDetails: (details) => _acceptCopy(details.data, date),
      builder: (context, candidates, rejected) => Material(
        color: _canDrop && _previewDates.contains(dateKey(date))
            ? Theme.of(context).colorScheme.primaryContainer
            : today
            ? Theme.of(context).colorScheme.secondaryContainer
            : date.weekday == DateTime.friday
            ? Theme.of(context).colorScheme.surfaceContainerHigh
            : Theme.of(context).colorScheme.surface,
        child: InkWell(
          key: ValueKey('day-${dateKey(date)}'),
          onTap: () => _dayTap(date),
          child: Container(
            foregroundDecoration:
                _canDrop && _previewDates.contains(dateKey(date))
                ? BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 2,
                    ),
                  )
                : null,
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                right: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (primary == 1)
                  SizedBox(
                    height: compact ? 10 : 16,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        _data.jalali
                            ? Jalali.fromDateTime(date).formatter.mN
                            : gregorianMonths[date.month - 1],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 8 : 10,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    4,
                    compact ? 0 : 6,
                    4,
                    compact ? 0 : 7,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: compact ? 20 : 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: today
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '$primary',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: today
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: today
                                ? Theme.of(context).colorScheme.onPrimary
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (overflow && height - headerHeight < 14)
                        IconButton(
                          key: ValueKey('overflow-${dateKey(date)}'),
                          tooltip: 'نمایش تسک‌های روز',
                          style: IconButton.styleFrom(
                            minimumSize: const Size(20, 20),
                            maximumSize: const Size(20, 20),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => _showDay(date),
                          icon: const Icon(Icons.more_horiz, size: 15),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 20,
                            height: 20,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ),
                ...shown.map((task) => _taskChip(task)),
                if (overflow && height - headerHeight - shown.length * 30 >= 14)
                  SizedBox(
                    height: (height - headerHeight - shown.length * 30).clamp(
                      14.0,
                      24.0,
                    ),
                    child: TextButton(
                      key: ValueKey('overflow-${dateKey(date)}'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      onPressed: () => _showDay(date),
                      child: Text(
                        '+${tasks.length - shown.length} بیشتر',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _taskChip(CalendarTask task) {
    final selected = _selectedTaskIds.contains(task.id);
    final tile = Semantics(
      key: ValueKey('task-${task.id}'),
      selected: selected,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border: selected
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                )
              : null,
        ),
        child: _taskChipBody(task),
      ),
    );
    if (task.kind != EntryKind.task) return tile;
    final bundle = _bundleFor(task);
    return MouseRegion(
      cursor: _altPressed ? SystemMouseCursors.copy : SystemMouseCursors.click,
      child: Draggable<TaskCopyBundle>(
        key: ValueKey('drag-${task.id}'),
        data: bundle,
        maxSimultaneousDrags: !_moving && _dragBundle == null ? 1 : 0,
        allowedButtonsFilter: (buttons) => buttons == kPrimaryMouseButton,
        feedback: Material(
          elevation: 8,
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 220,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_altPressed ? 'کپی' : 'انتقال'} ${bundle.tasks.length} تسک',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ...bundle.tasks
                      .take(2)
                      .map(
                        (item) => Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
        onDragStarted: () => setState(() {
          _dragIsCopy = _altPressed;
          _dragBundle = bundle;
          _dragCancelled = false;
          _selectedTaskIds
            ..clear()
            ..addAll(bundle.tasks.map((item) => item.id));
          _refreshPreview();
        }),
        onDragEnd: (_) => _finishDrag(),
        child: tile,
      ),
    );
  }

  Widget _taskChipBody(CalendarTask task) => LayoutBuilder(
    builder: (context, constraints) {
      final scheme = Theme.of(context).colorScheme;
      final archived =
          task.status == TaskStatus.done || task.status == TaskStatus.cancelled;
      final neutral = Color.alphaBlend(
        scheme.onSurface.withValues(alpha: archived ? .075 : .035),
        scheme.surface,
      );
      final color = archived || task.color == 0
          ? neutral
          : Theme.of(context).brightness == Brightness.dark
          ? Color.alphaBlend(
              taskColors[task.color].withValues(alpha: .28),
              scheme.surfaceContainer,
            )
          : taskColors[task.color];
      return Padding(
        padding: const EdgeInsets.fromLTRB(5, 1, 5, 3),
        child: Opacity(
          opacity: archived ? .6 : 1,
          child: Material(
            color: color,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
              side: task.color == 0 || archived
                  ? BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: .4),
                      width: .5,
                    )
                  : BorderSide.none,
            ),
            child: InkWell(
              onTap: () => _taskTap(task),
              onSecondaryTapDown: task.kind == EntryKind.task
                  ? (details) => _statusMenu(task, details.globalPosition)
                  : null,
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 26,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 22,
                        child:
                            task.kind == EntryKind.task &&
                                (task.status == TaskStatus.cancelled)
                            ? PopupMenuButton<Object>(
                                enabled: !_ctrlPressed && !_altPressed,
                                tooltip: 'وضعیت تسک',
                                padding: EdgeInsets.zero,
                                icon: Icon(statusIcon(task.status), size: 16),
                                onSelected: (action) =>
                                    _taskAction(task, action),
                                itemBuilder: (_) => _taskActions(),
                              )
                            : Checkbox(
                                value: task.completed,
                                onChanged: (_) => _taskCheck(task),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                side: BorderSide(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                      ),
                      const SizedBox(width: 4),
                      if (task.kind != EntryKind.task &&
                          constraints.maxWidth >= 75)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            plannerIcon(task.icon ?? 'exercise'),
                            size: 12,
                          ),
                        ),
                      Expanded(
                        child: Tooltip(
                          message: task.title,
                          child: Text(
                            task.title,
                            textDirection: TextDirection.rtl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: archived
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                              decoration: archived
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      if (task.subtasks.isNotEmpty &&
                          constraints.maxWidth >= 160)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Text(
                            '${task.subtasks.where((item) => item.completed).length}/${task.subtasks.length}',
                            style: TextStyle(
                              fontSize: 10,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      if (task.minutes != null && constraints.maxWidth >= 130)
                        Padding(
                          padding: const EdgeInsets.only(left: 5),
                          child: Text(
                            '${_timeLabel(task.minutes!)}${task.durationMinutes == null || constraints.maxWidth < 190 ? '' : ' · ${task.durationMinutes}m'}',
                            style: TextStyle(
                              fontSize: 10,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  String _timeLabel(int minutes) =>
      formatClock(minutes, use24HourFormat: _data.use24HourFormat);

  void _showDay(DateTime date) {
    showDialog<void>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(fullDateLabel(date, _data.jalali)),
          content: SizedBox(
            width: 460,
            height: 320,
            child: StatefulBuilder(
              builder: (context, update) => ListView(
                children: entriesOn(_data, date)
                    .map(
                      (task) => CheckboxListTile(
                        value: task.completed,
                        onChanged: (_) {
                          _toggle(task);
                          update(() {});
                        },
                        secondary: Icon(plannerIcon(task.icon ?? 'task')),
                        title: Text(
                          task.title,
                          style: TextStyle(
                            decoration: task.completed
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        subtitle: Text(
                          [
                            if (task.minutes != null) _timeLabel(task.minutes!),
                            if (task.notes.isNotEmpty) task.notes,
                            if (task.durationMinutes != null)
                              'مدت تخمینی: ${task.durationMinutes} دقیقه',
                          ].join('\n'),
                        ),
                        isThreeLine: false,
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('بستن'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                _addTask(date);
              },
              child: const Text('تسک جدید'),
            ),
          ],
        ),
      ),
    );
  }
}
