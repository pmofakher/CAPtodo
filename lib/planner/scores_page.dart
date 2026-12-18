import 'package:flutter/material.dart';

import '../calendar/calendar_models.dart';
import 'planner_controller.dart';
import 'planner_progress.dart';

class ScoresPage extends StatefulWidget {
  const ScoresPage({super.key, required this.controller, this.today});

  final PlannerController controller;
  final DateTime? today;

  @override
  State<ScoresPage> createState() => _ScoresPageState();
}

class _ScoresPageState extends State<ScoresPage> {
  DateTime? _selectedDate;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final data = widget.controller.data;
      final date = _selectedDate ?? widget.today ?? DateTime.now();
      final periods = [
        (
          'هفتگی',
          Icons.view_week_outlined,
          PlannerPeriod.week(date, data.firstWeekday),
        ),
        (
          'ماهانه',
          Icons.calendar_month_outlined,
          PlannerPeriod.month(date, data.jalali),
        ),
        (
          'سالانه',
          Icons.emoji_events_outlined,
          PlannerPeriod.year(date, data.jalali),
        ),
      ];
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
                  'امتیازها',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event_outlined),
                  label: Text(fullDateLabel(date, data.jalali)),
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime(1900),
                      lastDate: DateTime(2200),
                      helpText: 'انتخاب تاریخ گزارش (میلادی)',
                    );
                    if (mounted && selected != null) {
                      setState(() => _selectedDate = selected);
                    }
                  },
                ),
                if (_selectedDate != null)
                  TextButton(
                    onPressed: () => setState(() => _selectedDate = null),
                    child: const Text('امروز'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            for (final (label, icon, period) in periods)
              Card(
                child: ListTile(
                  leading: Icon(icon),
                  title: Text('امتیاز $label: ${scoreIn(data, period)}'),
                  subtitle: Text(
                    '${fullDateLabel(period.start, data.jalali)} تا '
                    '${fullDateLabel(shiftDays(period.end, -1), data.jalali)}',
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
