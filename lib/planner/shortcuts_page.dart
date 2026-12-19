import 'package:flutter/material.dart';

import '../calendar/task_dialog.dart';

class ShortcutsPage extends StatelessWidget {
  const ShortcutsPage({super.key});
  static const shortcuts = [
    ('Ctrl + کلیک', 'انتخاب یا برداشتن انتخاب چند تسک'),
    ('درگ', 'انتقال تسک یا گروه انتخاب‌شده به روز دیگر'),
    ('Alt + درگ', 'کپی تسک یا گروه انتخاب‌شده روی روز مقصد'),
    ('Esc', 'لغو درگ یا پاک‌کردن انتخاب'),
    ('اسکرول موس', 'رفتن به هفته قبل یا بعد'),
    ('کلیک روی روز', 'ساخت تسک در همان روز'),
    ('کلیک روی تسک', 'ویرایش تسک و زیرتسک‌ها، اهمیت و زمان'),
    ('کلیک راست روی تسک', 'تغییر وضعیت یا حذف تسک'),
    ('✓  /  ×  /  □', 'انجام شده / انجام نشده / در انتظار انجام'),
    ('دکمه تقویم تسک', 'انتخاب روان روز و ساعت با تاریخ شمسی و میلادی'),
  ];
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final legend = Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'رنگ‌های اهمیت',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final (index, color) in taskColors.indexed)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(radius: 9, backgroundColor: color),
                    title: Text(taskPriorityLabels[index]),
                  ),
              ],
            ),
          ),
        );
        final guide = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('میان‌برها', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            for (final (label, description) in shortcuts)
              Card(
                elevation: 0,
                child: ListTile(
                  title: Text(label),
                  subtitle: Text(description),
                ),
              ),
          ],
        );
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (constraints.maxWidth >= 620)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: guide),
                  const SizedBox(width: 14),
                  SizedBox(width: 190, child: legend),
                ],
              )
            else ...[
              guide,
              const SizedBox(height: 12),
              legend,
            ],
          ],
        );
      },
    ),
  );
}
