import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'calendar_models.dart';
import 'calendar_storage.dart';
import 'task_dialog.dart';
import 'task_copy.dart';
import 'task_date_picker.dart';
import '../planner/occurrences.dart';
import '../planner/planner_controller.dart';
import '../planner/planner_icons.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.storage, this.today});

  final CalendarStorage storage;
  final DateTime? today;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen>
    with SingleTickerProviderStateMixin {
  static const _center = 5200;
  CalendarData _data = const CalendarData();
  late final AnimationController _transition;
  int _direction = 1;
  late final DateTime _today = dateOnly(widget.today ?? DateTime.now());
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
  int _copySequence = 0;

  bool get _altPressed => HardwareKeyboard.instance.isAltPressed;
  bool get _ctrlPressed => HardwareKeyboard.instance.isControlPressed;
  bool get _canDrop => _altPressed && !_dragCancelled && !_moving;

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
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final copies = duplicateTasks(
      bundle,
      date,
      createId: () => 'copy:$stamp:${_copySequence++}',
      existingIds: _data.tasks.map((task) => task.id),
    );
    setState(() {
      _data = _data.copyWith(tasks: [..._data.tasks, ...copies]);
    });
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
    setState(() => _data = toggleEntry(_data, task));
    _persist();
  }

  Future<void> _editTask(CalendarTask task) async {
    final result = await showDialog<CalendarTask>(
      context: context,
      builder: (_) => TaskDialog(
        date: task.date,
        jalali: _data.jalali,
        firstWeekday: _data.firstWeekday,
        task: task,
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
    var changed = task.copyWith(status: status);
    if (status == TaskStatus.deferred) {
      final schedule = await pickTaskSchedule(
        context,
        date: task.date,
        minutes: task.minutes,
        jalali: _data.jalali,
        firstWeekday: _data.firstWeekday,
      );
      if (schedule == null || !mounted) return;
      changed = changed.copyWith(
        date: schedule.date,
        minutes: schedule.minutes,
      );
    }
    setState(
      () => _data = _data.copyWith(
        tasks: _data.tasks
            .map((item) => item.id == task.id ? changed : item)
            .toList(),
      ),
    );
    await _persist();
  }

  Future<void> _statusMenu(CalendarTask task, Offset position) async {
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final status = await showMenu<TaskStatus>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(position.dx, position.dy, 1, 1),
        Offset.zero & overlay.size,
      ),
      items: TaskStatus.values
          .map(
            (status) => PopupMenuItem(
              value: status,
              child: Row(
                children: [
                  Icon(statusIcon(status), size: 18),
                  const SizedBox(width: 8),
                  Text(taskStatusLabels[status]!),
                ],
              ),
            ),
          )
          .toList(),
    );
    if (status != null && mounted) await _setTaskStatus(task, status);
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
                            child: Text(weekdayNames[day]!),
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
                        weekdayNames[weekday]!,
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
        final compact = constraints.maxWidth < 760;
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
          ],
        );
        final controls = Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton.outlined(
              tooltip: 'تسک جدید',
              onPressed: () => _addTask(_today),
              icon: const Icon(Icons.add, size: 20),
            ),
            DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _data.visibleWeeks,
                borderRadius: BorderRadius.circular(12),
                items: [1, 2, 3, 4]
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
              onPressed: () {
                final target = startOfWeek(_today, _data.firstWeekday);
                final difference =
                    DateTime.utc(target.year, target.month, target.day)
                        .difference(
                          DateTime.utc(
                            _firstDate.year,
                            _firstDate.month,
                            _firstDate.day,
                          ),
                        )
                        .inDays;
                _move(difference ~/ 7);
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
    final capacity = ((height - 46) / 25).floor().clamp(0, 100);
    final overflow = tasks.length > capacity;
    final shown = tasks.take(
      overflow ? (capacity - 1).clamp(0, 100) : capacity,
    );
    final primary = _data.jalali ? Jalali.fromDateTime(date).day : date.day;
    final secondary = _data.jalali
        ? '${date.month}/${date.day}'
        : '${Jalali.fromDateTime(date).month}/${Jalali.fromDateTime(date).day}';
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 7),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 26,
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
                      IconButton(
                        key: ValueKey('add-task-${dateKey(date)}'),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(20, 24),
                          maximumSize: const Size(20, 24),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        tooltip: 'افزودن تسک',
                        onPressed: () => _dayTap(date),
                        icon: const Icon(Icons.add, size: 15),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 20,
                          height: 24,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      Flexible(
                        child: Text(
                          secondary,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ...shown.map((task) => _taskChip(task)),
                if (overflow)
                  SizedBox(
                    height: 24,
                    child: TextButton(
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
        maxSimultaneousDrags: _altPressed && !_moving && _dragBundle == null
            ? 1
            : 0,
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
                        'کپی ${bundle.tasks.length} تسک',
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
    builder: (context, constraints) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 3),
      child: Opacity(
        opacity: task.completed ? 0.45 : 1,
        child: Material(
          color: Theme.of(context).brightness == Brightness.dark
              ? Color.alphaBlend(
                  taskColors[task.color].withValues(alpha: .28),
                  Theme.of(context).colorScheme.surfaceContainer,
                )
              : taskColors[task.color],
          borderRadius: BorderRadius.circular(4),
          child: InkWell(
            onTap: () => _taskTap(task),
            onSecondaryTapDown: task.kind == EntryKind.task
                ? (details) => _statusMenu(task, details.globalPosition)
                : null,
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 22,
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child:
                        task.kind == EntryKind.task &&
                            (task.status == TaskStatus.cancelled ||
                                task.status == TaskStatus.deferred)
                        ? PopupMenuButton<TaskStatus>(
                            enabled: !_ctrlPressed && !_altPressed,
                            tooltip: 'وضعیت تسک',
                            padding: EdgeInsets.zero,
                            icon: Icon(statusIcon(task.status), size: 17),
                            onSelected: (status) =>
                                _setTaskStatus(task, status),
                            itemBuilder: (_) => TaskStatus.values
                                .map(
                                  (status) => PopupMenuItem(
                                    value: status,
                                    child: Text(taskStatusLabels[status]!),
                                  ),
                                )
                                .toList(),
                          )
                        : Checkbox(
                            value: task.completed,
                            onChanged: (_) => _taskCheck(task),
                            visualDensity: VisualDensity.compact,
                            side: BorderSide(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                  ),
                  if (task.kind != EntryKind.task && constraints.maxWidth >= 56)
                    Padding(
                      padding: const EdgeInsets.only(right: 3),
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
                          color: Theme.of(context).colorScheme.onSurface,
                          decoration: task.completed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                  ),
                  if (task.minutes != null && constraints.maxWidth >= 105)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        '${_timeLabel(task.minutes!)}${task.durationMinutes == null || constraints.maxWidth < 170 ? '' : ' · ${task.durationMinutes}m'}',
                        style: TextStyle(
                          fontSize: 10,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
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

  String _timeLabel(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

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
