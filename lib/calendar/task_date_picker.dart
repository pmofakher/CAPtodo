import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'calendar_models.dart';

class TaskSchedule {
  const TaskSchedule(this.date, this.minutes);
  final DateTime date;
  final int minutes;
}

Future<TaskSchedule?> pickTaskSchedule(
  BuildContext context, {
  required DateTime date,
  required bool jalali,
  int? minutes,
  int firstWeekday = 6,
  bool use24HourFormat = false,
  bool showTime = true,
  String title = 'روز و ساعت انجام تسک',
}) => showDialog<TaskSchedule>(
  context: context,
  builder: (_) => TaskDatePicker(
    date: date,
    minutes: minutes ?? 9 * 60,
    jalali: jalali,
    firstWeekday: firstWeekday,
    use24HourFormat: use24HourFormat,
    showTime: showTime,
    title: title,
  ),
);

class TaskDatePicker extends StatefulWidget {
  const TaskDatePicker({
    super.key,
    required this.date,
    required this.minutes,
    required this.jalali,
    required this.firstWeekday,
    this.use24HourFormat = false,
    this.showTime = true,
    this.title = 'روز و ساعت انجام تسک',
  });
  final DateTime date;
  final int minutes;
  final bool jalali;
  final int firstWeekday;
  final bool use24HourFormat;
  final bool showTime;
  final String title;

  @override
  State<TaskDatePicker> createState() => _TaskDatePickerState();
}

class _TaskDatePickerState extends State<TaskDatePicker> {
  late DateTime _selected = dateOnly(widget.date);
  late DateTime _month = _monthStart(widget.date);
  late int _hour = widget.minutes ~/ 60;
  late int _minute = widget.minutes % 60;

  DateTime _monthStart(DateTime date) {
    if (!widget.jalali) return DateTime(date.year, date.month);
    final j = Jalali.fromDateTime(date);
    return Jalali(j.year, j.month, 1).toDateTime();
  }

  DateTime _offsetMonth(int delta) {
    if (widget.jalali) {
      final j = Jalali.fromDateTime(_month);
      final index = j.year * 12 + j.month - 1 + delta;
      return Jalali(index ~/ 12, index % 12 + 1, 1).toDateTime();
    } else {
      return DateTime(_month.year, _month.month + delta);
    }
  }

  void _move(int delta) => setState(() => _month = _offsetMonth(delta));

  bool _sameMonth(DateTime date) =>
      dateKey(_monthStart(date)) == dateKey(_month);

  @override
  Widget build(BuildContext context) {
    final start = startOfWeek(_month, widget.firstWeekday);
    final otherStart = monthLabel(_month, !widget.jalali);
    final otherEnd = monthLabel(shiftDays(_offsetMonth(1), -1), !widget.jalali);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: 430,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'ماه قبل',
                      onPressed: () => _move(-1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            monthLabel(_month, widget.jalali),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            otherStart == otherEnd
                                ? otherStart
                                : '$otherStart – $otherEnd',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'ماه بعد',
                      onPressed: () => _move(1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Column(
                    children: [
                      Row(
                        children: List.generate(
                          7,
                          (i) => Expanded(
                            child: Center(
                              child: Text(
                                weekdayLabel(
                                  (widget.firstWeekday - 1 + i) % 7 + 1,
                                  widget.jalali,
                                ),
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                          ),
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: SizedBox(
                          key: ValueKey(dateKey(_month)),
                          height: 6 * 43,
                          child: GridView(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                  mainAxisExtent: 43,
                                ),
                            physics: const NeverScrollableScrollPhysics(),
                            children: List.generate(42, (i) {
                              final date = shiftDays(start, i);
                              final selected =
                                  dateKey(date) == dateKey(_selected);
                              final primary = widget.jalali
                                  ? Jalali.fromDateTime(date).day
                                  : date.day;
                              final secondary = widget.jalali
                                  ? date.day
                                  : Jalali.fromDateTime(date).day;
                              return InkWell(
                                key: ValueKey('picker-${dateKey(date)}'),
                                borderRadius: BorderRadius.circular(9),
                                onTap: () => setState(() => _selected = date),
                                child: Container(
                                  margin: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? Theme.of(context).colorScheme.primary
                                        : null,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$primary',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: selected
                                              ? Theme.of(context)
                                                    .colorScheme
                                                    .onPrimary
                                              : _sameMonth(date)
                                              ? Theme.of(context)
                                                    .colorScheme
                                                    .onSurface
                                              : Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant
                                                    .withValues(alpha: .4),
                                        ),
                                      ),
                                      Text(
                                        '$secondary',
                                        style: TextStyle(
                                          fontSize: 8,
                                          color: selected
                                              ? Theme.of(context)
                                                    .colorScheme
                                                    .onPrimary
                                                    .withValues(alpha: .75)
                                              : Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant
                                                    .withValues(alpha: .4),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(fullDateLabel(_selected, widget.jalali)),
                if (widget.showTime) ...[
                  const SizedBox(height: 12),
                  if (!widget.use24HourFormat) ...[
                    SegmentedButton<bool>(
                      key: const Key('picker-period'),
                      segments: const [
                        ButtonSegment(value: false, label: Text('AM')),
                        ButtonSegment(value: true, label: Text('PM')),
                      ],
                      selected: {_hour >= 12},
                      onSelectionChanged: (value) => setState(
                        () => _hour = _hour % 12 + (value.first ? 12 : 0),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          key: const Key('picker-hour'),
                          initialValue: widget.use24HourFormat
                              ? _hour
                              : (_hour % 12 == 0 ? 12 : _hour % 12),
                          decoration: const InputDecoration(labelText: 'ساعت'),
                          items: List.generate(
                            widget.use24HourFormat ? 24 : 12,
                            (i) => DropdownMenuItem(
                              value: widget.use24HourFormat ? i : i + 1,
                              child: Text(
                                (widget.use24HourFormat ? i : i + 1)
                                    .toString()
                                    .padLeft(2, '0'),
                              ),
                            ),
                          ),
                          onChanged: (value) => setState(
                            () => _hour = widget.use24HourFormat
                                ? value!
                                : value! % 12 + (_hour >= 12 ? 12 : 0),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          key: const Key('picker-minute'),
                          initialValue: _minute,
                          decoration: const InputDecoration(labelText: 'دقیقه'),
                          items: List.generate(
                            60,
                            (i) => DropdownMenuItem(
                              value: i,
                              child: Text(i.toString().padLeft(2, '0')),
                            ),
                          ),
                          onChanged: (value) =>
                              setState(() => _minute = value!),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              TaskSchedule(_selected, _hour * 60 + _minute),
            ),
            child: Text(widget.showTime ? 'انتخاب زمان' : 'انتخاب تاریخ'),
          ),
        ],
      ),
    );
  }
}
