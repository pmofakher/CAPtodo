import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../calendar/calendar_models.dart';
import 'occurrences.dart';
import 'planner_controller.dart';
import 'planner_icons.dart';
import 'planner_progress.dart';
import 'recurring_models.dart';

class RoutineDashboard extends StatefulWidget {
  const RoutineDashboard({
    super.key,
    required this.controller,
    required this.onEdit,
    required this.onRemove,
    this.today,
  });

  final PlannerController controller;
  final DateTime? today;
  final ValueChanged<Routine> onEdit;
  final ValueChanged<Routine> onRemove;

  @override
  State<RoutineDashboard> createState() => _RoutineDashboardState();
}

class _RoutineDashboardState extends State<RoutineDashboard> {
  DateTime? _date;

  DateTime get _today => dateOnly(widget.today ?? DateTime.now());

  void _select(DateTime date) => setState(() => _date = dateOnly(date));

  @override
  Widget build(BuildContext context) {
    final data = widget.controller.data;
    final date = _date ?? _today;
    if (data.routines.isEmpty) {
      return const Center(child: Text('اولین روتین خود را بسازید.'));
    }
    final week = PlannerPeriod.week(date, data.firstWeekday);
    final month = PlannerPeriod.month(date, data.jalali);
    final previous = PlannerPeriod.month(
      shiftDays(month.start, -1),
      data.jalali,
    );
    final groups = <String, List<Routine>>{
      'صبح': [],
      'بعدازظهر': [],
      'شب': [],
      'بدون ساعت ثابت': [],
      'سایر روتین‌ها': [],
    };
    for (final item in data.routines) {
      final group = !item.active || !item.canCheckOn(date)
          ? 'سایر روتین‌ها'
          : item.flexible
          ? 'بدون ساعت ثابت'
          : item.minutes < 12 * 60
          ? 'صبح'
          : item.minutes < 18 * 60
          ? 'بعدازظهر'
          : 'شب';
      groups[group]!.add(item);
    }
    final days = List.generate(7, (i) => shiftDays(week.start, i));
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 930
            ? 3
            : constraints.maxWidth >= 660
            ? 2
            : 1;
        final cardWidth =
            (constraints.maxWidth - 48 - (columns - 1) * 12) / columns;
        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton(
                  tooltip: 'هفتهٔ قبل',
                  onPressed: () => _select(shiftDays(date, -7)),
                  icon: const Icon(Icons.chevron_right),
                ),
                Text(fullDateLabel(date, data.jalali)),
                IconButton(
                  tooltip: 'هفتهٔ بعد',
                  onPressed: () => _select(shiftDays(date, 7)),
                  icon: const Icon(Icons.chevron_left),
                ),
                TextButton(
                  onPressed: () => _select(_today),
                  child: const Text('امروز'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [for (final day in days) _dayChip(data, day, date)],
              ),
            ),
            for (final group in groups.entries)
              if (group.value.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 18, bottom: 8),
                  child: Text(
                    group.key,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    for (final item in group.value)
                      SizedBox(
                        width: cardWidth,
                        child: _card(context, item, data, date, week, month),
                      ),
                  ],
                ),
              ],
            const SizedBox(height: 24),
            Text(
              'مقایسهٔ ماهانه',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              '${monthLabel(month.start, data.jalali)} و ${monthLabel(previous.start, data.jalali)}',
            ),
            const SizedBox(height: 8),
            for (final item in data.routines)
              _monthlyRow(item, month, previous),
          ],
        );
      },
    );
  }

  Widget _dayChip(CalendarData data, DateTime day, DateTime selected) {
    final scheduled = data.routines
        .where((item) => item.active && item.canCheckOn(day))
        .toList();
    final count = scheduled
        .where((item) => item.completed.contains(dayId(day)))
        .length;
    final dayNumber = data.jalali ? Jalali.fromDateTime(day).day : day.day;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 5),
      child: ChoiceChip(
        key: ValueKey('routine-day-${dayId(day)}'),
        showCheckmark: false,
        selected: day == selected,
        onSelected: (_) => _select(day),
        label: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(weekdayLabel(day.weekday, data.jalali)),
            Text('$dayNumber'),
            const SizedBox(height: 4),
            SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                value: scheduled.isEmpty ? 0 : count / scheduled.length,
                semanticsLabel: '$count از ${scheduled.length}',
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    Routine item,
    CalendarData data,
    DateTime date,
    PlannerPeriod week,
    PlannerPeriod month,
  ) {
    final colors = Theme.of(context).colorScheme;
    final completion = item.completed.contains(dayId(date));
    final period = item.monthlyGoal != null ? month : week;
    final target =
        item.weeklyGoal ??
        item.monthlyGoal ??
        List.generate(
          7,
          (i) => shiftDays(week.start, i),
        ).where(item.canCheckOn).length;
    final count = routineCount(item, period);
    final periodLabel = item.monthlyGoal != null ? 'ماه' : 'هفته';
    return Card(
      key: ValueKey('routine-card-${item.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.secondaryContainer,
                  foregroundColor: colors.onSecondaryContainer,
                  child: Icon(plannerIcon(item.icon)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Checkbox(
                  key: ValueKey('routine-check-${item.id}'),
                  value: completion,
                  semanticLabel: 'انجام ${item.name}',
                  onChanged:
                      completion ||
                          (item.active &&
                              item.canCheckOn(date) &&
                              !date.isAfter(_today))
                      ? (_) => widget.controller.update(
                          toggleRoutineOn(data, item.id, date, today: _today),
                        )
                      : null,
                ),
                PopupMenuButton<String>(
                  tooltip: 'گزینه‌های روتین',
                  onSelected: (action) {
                    switch (action) {
                      case 'edit':
                        widget.onEdit(item);
                      case 'active':
                        _replace(item.copyWith(active: !item.active));
                      case 'reminder':
                        _replace(item.copyWith(reminder: !item.reminder));
                      case 'remove':
                        widget.onRemove(item);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('ویرایش')),
                    PopupMenuItem(
                      value: 'active',
                      child: Text(item.active ? 'توقف' : 'فعال‌کردن'),
                    ),
                    if (!item.flexible)
                      PopupMenuItem(
                        value: 'reminder',
                        child: Text(
                          item.reminder
                              ? 'خاموش‌کردن یادآوری'
                              : 'روشن‌کردن یادآوری',
                        ),
                      ),
                    const PopupMenuItem(value: 'remove', child: Text('حذف')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (!item.flexible)
                  clockLabel(
                    item.minutes,
                    use24HourFormat: data.use24HourFormat,
                  ),
                '${item.durationMinutes} دقیقه',
                if (!item.active) 'متوقف',
              ].join(' · '),
            ),
            if (target > 0) ...[
              const SizedBox(height: 8),
              Text('$count از $target در این $periodLabel'),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: (count / target).clamp(0, 1).toDouble(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _replace(Routine updated) {
    final data = widget.controller.data;
    widget.controller.update(
      data.copyWith(
        routines: [
          for (final item in data.routines)
            if (item.id == updated.id) updated else item,
        ],
      ),
    );
  }

  Widget _monthlyRow(
    Routine item,
    PlannerPeriod month,
    PlannerPeriod previous,
  ) {
    final current = routineCount(item, month);
    final prior = routineCount(item, previous);
    final difference = current - prior;
    return ListTile(
      leading: Icon(plannerIcon(item.icon)),
      title: Text(item.name),
      subtitle: Text('ماه انتخاب‌شده: $current بار · ماه قبل: $prior بار'),
      trailing: Text(
        difference > 0 ? '+$difference' : '$difference',
        textDirection: TextDirection.ltr,
      ),
    );
  }
}
