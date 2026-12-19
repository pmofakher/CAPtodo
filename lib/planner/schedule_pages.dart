import 'package:flutter/material.dart';

import '../calendar/calendar_models.dart';
import 'routine_dashboard.dart';
import 'planner_controller.dart';
import 'recurring_models.dart';
import 'schedule_dialog.dart';

class SchedulePage extends StatelessWidget {
  const SchedulePage({
    super.key,
    required this.controller,
    required this.medications,
    this.today,
  });

  final PlannerController controller;
  final bool medications;
  final DateTime? today;

  Future<void> _create(BuildContext context, {Routine? routine}) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => ScheduleDialog(
        medication: medications,
        jalali: controller.data.jalali,
        firstWeekday: controller.data.firstWeekday,
        use24HourFormat: controller.data.use24HourFormat,
        today: today,
        routine: routine,
      ),
    );
    if (result is Medication) {
      await controller.update(
        controller.data.copyWith(
          medications: [...controller.data.medications, result],
        ),
      );
    } else if (result is Routine) {
      await controller.update(
        controller.data.copyWith(
          routines: [
            for (final item in controller.data.routines)
              if (item.id == result.id)
                result.copyWith(completed: item.completed, active: item.active)
              else
                item,
            if (routine == null) result,
          ],
        ),
      );
    }
  }

  Future<void> _remove(BuildContext context, String id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('حذف $name؟'),
          content: const Text(
            'برنامه، سابقه انجام و یادآوری‌های این مورد حذف می‌شوند.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    await controller.update(
      controller.data.copyWith(
        medications: controller.data.medications
            .where((m) => !medications || m.id != id)
            .toList(),
        routines: controller.data.routines
            .where((r) => medications || r.id != id)
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Directionality(
      textDirection: TextDirection.rtl,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 24,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medications ? 'یادآوری داروها' : 'کارهای روتین',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        medications
                            ? 'برنامه مصرف، موجودی و پیشرفت دوره'
                            : 'ثبت انجام، هدف‌ها و مقایسهٔ ماهانه',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: () => _create(context),
                    icon: const Icon(Icons.add),
                    label: Text(medications ? 'افزودن دارو' : 'افزودن روتین'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: medications
                  ? _medications(context)
                  : RoutineDashboard(
                      controller: controller,
                      today: today,
                      onEdit: (routine) => _create(context, routine: routine),
                      onRemove: (routine) =>
                          _remove(context, routine.id, routine.name),
                    ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _empty(BuildContext context, String text, IconData icon) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 56, color: Theme.of(context).colorScheme.secondary),
        const SizedBox(height: 16),
        Text(text),
      ],
    ),
  );

  Widget _medications(BuildContext context) {
    if (controller.data.medications.isEmpty) {
      return _empty(
        context,
        'اولین دوره داروی خود را اضافه کنید.',
        Icons.medication_outlined,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      itemCount: controller.data.medications.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final medicine = controller.data.medications[index];
        return Card(
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .primaryContainer,
                      child: Icon(
                        Icons.medication_rounded,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        medicine.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'حذف دوره',
                      onPressed: () =>
                          _remove(context, medicine.id, medicine.name),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '${medicine.consumed} مصرف‌شده از ${medicine.total}  ·  ${medicine.remaining} قرص باقی‌مانده',
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: medicine.progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  color: Theme.of(context).colorScheme.primary,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                ),
                const SizedBox(height: 12),
                Text(
                  'هر ${medicine.everyDays} روز  ·  ${medicine.times.map((time) => clockLabel(time, use24HourFormat: controller.data.use24HourFormat)).join('، ')}',
                ),
                Text(
                  'شروع: ${fullDateLabel(medicine.start, controller.data.jalali)}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () => _doses(context, medicine.id),
                      icon: const Icon(Icons.checklist),
                      label: const Text('نوبت‌ها و ثبت مصرف'),
                    ),
                    FilterChip(
                      label: Text(medicine.active ? 'دوره فعال' : 'متوقف'),
                      selected: medicine.active,
                      onSelected: (value) => controller.update(
                        controller.data.copyWith(
                          medications: controller.data.medications
                              .map(
                                (m) => m.id == medicine.id
                                    ? m.copyWith(active: value)
                                    : m,
                              )
                              .toList(),
                        ),
                      ),
                    ),
                    FilterChip(
                      label: const Text('یادآوری'),
                      selected: medicine.reminder,
                      onSelected: (value) => controller.update(
                        controller.data.copyWith(
                          medications: controller.data.medications
                              .map(
                                (m) => m.id == medicine.id
                                    ? m.copyWith(reminder: value)
                                    : m,
                              )
                              .toList(),
                        ),
                      ),
                    ),
                    if (medicine.remaining == 0)
                      const Chip(
                        label: Text('دوره تمام شد'),
                        avatar: Icon(Icons.check_circle, size: 16),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _doses(BuildContext context, String id) => showDialog<void>(
    context: context,
    builder: (context) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final medicine = controller.data.medications.firstWhere(
          (m) => m.id == id,
        );
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text('نوبت‌های ${medicine.name}'),
            content: SizedBox(
              width: 480,
              height: 420,
              child: ListView.builder(
                itemCount: medicine.total,
                itemBuilder: (context, index) {
                  final due = medicine.dueAt(index);
                  return CheckboxListTile(
                    value: medicine.taken.contains(index),
                    title: Text(
                      '${index + 1}. ${fullDateLabel(due, controller.data.jalali)}',
                    ),
                    subtitle: Text(
                      '${clockLabel(due.hour * 60 + due.minute, use24HourFormat: controller.data.use24HourFormat)}  ·  یک قرص',
                    ),
                    onChanged: (_) => controller.toggle(
                      CalendarTask(
                        id: 'med:$id:$index',
                        date: dateOnly(due),
                        title: medicine.name,
                        kind: EntryKind.medication,
                        sourceId: id,
                        occurrenceIndex: index,
                      ),
                    ),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('بستن'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
