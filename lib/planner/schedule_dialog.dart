import 'package:flutter/material.dart';

import '../calendar/calendar_models.dart';
import '../calendar/task_date_picker.dart';
import 'planner_icons.dart';
import 'recurring_models.dart';

int? positiveNumber(String text, int maximum) {
  var normalized = text.trim();
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  for (var i = 0; i < 10; i++) {
    normalized = normalized
        .replaceAll(persian[i], '$i')
        .replaceAll(arabic[i], '$i');
  }
  final value = int.tryParse(normalized);
  return value != null && value > 0 && value <= maximum ? value : null;
}

class ScheduleDialog extends StatefulWidget {
  const ScheduleDialog({
    super.key,
    required this.medication,
    required this.jalali,
    this.today,
    this.firstWeekday = 6,
    this.use24HourFormat = false,
    this.routine,
  });

  final bool medication;
  final bool jalali;
  final int firstWeekday;
  final bool use24HourFormat;
  final DateTime? today;
  final Routine? routine;

  @override
  State<ScheduleDialog> createState() => _ScheduleDialogState();
}

class _ScheduleDialogState extends State<ScheduleDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.routine?.name);
  final _count = TextEditingController(text: '30');
  final _interval = TextEditingController(text: '1');
  late final _duration = TextEditingController(
    text: (widget.routine?.durationMinutes ?? 30).toString(),
  );
  late final _goal = TextEditingController(
    text: (widget.routine?.weeklyGoal ?? widget.routine?.monthlyGoal ?? 5)
        .toString(),
  );
  late int _mode = widget.routine?.weeklyGoal != null
      ? 1
      : widget.routine?.monthlyGoal != null
      ? 2
      : 0;
  late DateTime _start =
      widget.routine?.start ?? dateOnly(widget.today ?? DateTime.now());
  late final _times = <int>[widget.routine?.minutes ?? 9 * 60];
  late final _weekdays = <int>{
    ...((widget.routine?.flexible ?? true)
        ? const {1, 2, 3, 4, 5, 6, 7}
        : widget.routine!.weekdays),
  };
  late String _icon = widget.routine?.icon ?? 'exercise';
  late bool _reminder = widget.routine?.reminder ?? true;
  String? _scheduleError;

  @override
  void dispose() {
    _name.dispose();
    _count.dispose();
    _interval.dispose();
    _duration.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _time({int? replacing}) async {
    final value = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (replacing ?? 9 * 60) ~/ 60,
        minute: (replacing ?? 0) % 60,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(alwaysUse24HourFormat: widget.use24HourFormat),
        child: Localizations.override(
          context: context,
          locale: const Locale('en'),
          child: child!,
        ),
      ),
    );
    if (value == null || !mounted) return;
    final minutes = value.hour * 60 + value.minute;
    setState(() {
      if (replacing != null) _times.remove(replacing);
      if (!_times.contains(minutes)) _times.add(minutes);
      _times.sort();
      _scheduleError = null;
    });
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_times.isEmpty ||
        (!widget.medication && _mode == 0 && _weekdays.isEmpty)) {
      setState(() => _scheduleError = 'حداقل یک ساعت و یک روز انتخاب کنید.');
      return;
    }
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    if (widget.medication) {
      Navigator.pop(
        context,
        Medication(
          id: id,
          name: _name.text.trim(),
          start: _start,
          total: positiveNumber(_count.text, 10000)!,
          times: List.of(_times),
          everyDays: positiveNumber(_interval.text, 30)!,
          reminder: _reminder,
        ),
      );
    } else {
      Navigator.pop(
        context,
        Routine(
          id: widget.routine?.id ?? id,
          name: _name.text.trim(),
          start: _start,
          minutes: _times.single,
          durationMinutes: positiveNumber(_duration.text, 1440)!,
          weekdays: _mode == 0 ? Set.of(_weekdays) : const {},
          weeklyGoal: _mode == 1 ? positiveNumber(_goal.text, 7) : null,
          monthlyGoal: _mode == 2 ? positiveNumber(_goal.text, 31) : null,
          completed: widget.routine?.completed ?? const {},
          active: widget.routine?.active ?? true,
          icon: _icon,
          reminder: _mode == 0 && _reminder,
        ),
      );
    }
  }

  Widget _number(
    TextEditingController controller,
    String label,
    int max,
    String fieldKey,
  ) => TextFormField(
    key: Key(fieldKey),
    controller: controller,
    keyboardType: TextInputType.number,
    decoration: InputDecoration(labelText: label),
    validator: (value) => positiveNumber(value ?? '', max) == null
        ? 'عدد بین ۱ تا $max وارد کنید'
        : null,
  );

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: Text(
        widget.medication
            ? 'دوره داروی جدید'
            : widget.routine == null
            ? 'ساخت روتین'
            : 'ویرایش روتین',
      ),
      content: SizedBox(
        width: 470,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('schedule-name'),
                  controller: _name,
                  autofocus: true,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: widget.medication ? 'نام دارو' : 'عنوان روتین',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'نام را وارد کنید'
                      : null,
                ),
                if (!widget.medication && widget.routine == null)
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final (label, icon) in const [
                        ('خواندن کتاب', 'book'),
                        ('رفتن سر کار', 'work'),
                        ('مدیتیشن', 'meditation'),
                        ('تمرین / باشگاه', 'gym'),
                      ])
                        ActionChip(
                          label: Text(label),
                          onPressed: () => setState(() {
                            _name.text = label;
                            _icon = icon;
                          }),
                        ),
                    ],
                  ),
                const SizedBox(height: 12),
                if (widget.medication) ...[
                  _number(
                    _count,
                    'تعداد قرص‌ها / نوبت‌ها',
                    10000,
                    'pill-count',
                  ),
                  const SizedBox(height: 12),
                  _number(_interval, 'تکرار هر چند روز؟', 30, 'dose-interval'),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'هر نوبت یک قرص؛ موجودی فقط با ثبت مصرف کم می‌شود.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ] else ...[
                  _number(
                    _duration,
                    'مدت تخمینی انجام (دقیقه)',
                    1440,
                    'routine-duration',
                  ),
                  const SizedBox(height: 16),
                  const Text('آیکون روتین'),
                  Wrap(
                    spacing: 6,
                    children: routineIcons.entries
                        .map(
                          (entry) => ChoiceChip(
                            avatar: Icon(entry.value.$1, size: 18),
                            label: Text(entry.value.$2),
                            selected: _icon == entry.key,
                            onSelected: (_) =>
                                setState(() => _icon = entry.key),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    key: const Key('routine-mode'),
                    initialValue: _mode,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'نوع برنامه'),
                    items: const [
                      DropdownMenuItem(
                        value: 0,
                        child: Text('روزهای مشخص هفته'),
                      ),
                      DropdownMenuItem(value: 1, child: Text('هدف هفتگی')),
                      DropdownMenuItem(value: 2, child: Text('هدف ماهانه')),
                    ],
                    onChanged: (value) => setState(() {
                      _mode = value ?? 0;
                      _scheduleError = null;
                    }),
                  ),
                  if (_mode != 0)
                    _number(
                      _goal,
                      'تعداد روزهای انجام',
                      _mode == 1 ? 7 : 31,
                      'routine-goal',
                    ),
                  if (_mode == 0) ...[
                    const Text('روزهای تکرار'),
                    Wrap(
                      spacing: 5,
                      children: [6, 7, 1, 2, 3, 4, 5]
                          .map(
                            (day) => FilterChip(
                              label: Text(weekdayNames[day]!),
                              selected: _weekdays.contains(day),
                              onSelected: (selected) => setState(() {
                                if (selected) {
                                  _weekdays.add(day);
                                } else {
                                  _weekdays.remove(day);
                                }
                              }),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IconButton.outlined(
                    key: const Key('schedule-date'),
                    tooltip: widget.medication
                        ? 'تاریخ شروع دارو'
                        : 'تاریخ و ساعت روتین',
                    icon: const Icon(Icons.calendar_month_rounded),
                    onPressed: () async {
                      final result = await pickTaskSchedule(
                        context,
                        date: _start,
                        minutes: _times.firstOrNull,
                        jalali: widget.jalali,
                        firstWeekday: widget.firstWeekday,
                        use24HourFormat: widget.use24HourFormat,
                        showTime: !widget.medication && _mode == 0,
                        title: widget.medication
                            ? 'تاریخ شروع دارو'
                            : _mode == 0
                            ? 'تاریخ و ساعت روتین'
                            : 'تاریخ شروع روتین',
                      );
                      if (result == null || !mounted) return;
                      setState(() {
                        _start = result.date;
                        if (!widget.medication && _mode == 0) {
                          _times[0] = result.minutes;
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(height: 16),
                if (widget.medication) ...[
                  const Text('ساعت‌های مصرف'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ..._times.map(
                        (time) => InputChip(
                          label: Text(
                            clockLabel(
                              time,
                              use24HourFormat: widget.use24HourFormat,
                            ),
                          ),
                          onPressed: () => _time(replacing: time),
                          onDeleted: () => setState(() => _times.remove(time)),
                        ),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 16),
                        label: const Text('افزودن ساعت'),
                        onPressed: _time,
                      ),
                    ],
                  ),
                ],
                if (_scheduleError != null)
                  Text(
                    _scheduleError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (widget.medication || _mode == 0)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('یادآوری با صدا'),
                    subtitle: const Text('اعلان سیستم در زمان انتخاب‌شده'),
                    value: _reminder,
                    onChanged: (value) => setState(() => _reminder = value),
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
        FilledButton(onPressed: _save, child: const Text('ذخیره برنامه')),
      ],
    ),
  );
}
