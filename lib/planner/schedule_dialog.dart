import 'package:flutter/material.dart';

import '../calendar/calendar_models.dart';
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
    this.use24HourFormat = false,
  });

  final bool medication;
  final bool jalali;
  final bool use24HourFormat;
  final DateTime? today;

  @override
  State<ScheduleDialog> createState() => _ScheduleDialogState();
}

class _ScheduleDialogState extends State<ScheduleDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _count = TextEditingController(text: '30');
  final _interval = TextEditingController(text: '1');
  final _duration = TextEditingController(text: '30');
  late DateTime _start = dateOnly(widget.today ?? DateTime.now());
  final _times = <int>[9 * 60];
  final _weekdays = <int>{1, 2, 3, 4, 5, 6, 7};
  String _icon = 'exercise';
  bool _reminder = true;
  String? _scheduleError;

  @override
  void dispose() {
    _name.dispose();
    _count.dispose();
    _interval.dispose();
    _duration.dispose();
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
    if (_times.isEmpty || (!widget.medication && _weekdays.isEmpty)) {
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
          id: id,
          name: _name.text.trim(),
          start: _start,
          minutes: _times.single,
          durationMinutes: positiveNumber(_duration.text, 1440)!,
          weekdays: Set.of(_weekdays),
          icon: _icon,
          reminder: _reminder,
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
      title: Text(widget.medication ? 'دوره داروی جدید' : 'روتین جدید'),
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
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text('شروع: ${fullDateLabel(_start, widget.jalali)}'),
                  onPressed: () async {
                    final value = await showDatePicker(
                      context: context,
                      initialDate: _start,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                      helpText: 'تاریخ شروع (میلادی)',
                    );
                    if (value != null && mounted) {
                      setState(() => _start = value);
                    }
                  },
                ),
                Text(
                  fullDateLabel(_start, !widget.jalali),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.medication ? 'ساعت‌های مصرف' : 'ساعت انجام و یادآوری',
                ),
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
                        onDeleted: widget.medication
                            ? () => setState(() => _times.remove(time))
                            : null,
                      ),
                    ),
                    if (widget.medication)
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 16),
                        label: const Text('افزودن ساعت'),
                        onPressed: _time,
                      ),
                  ],
                ),
                if (_scheduleError != null)
                  Text(
                    _scheduleError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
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
