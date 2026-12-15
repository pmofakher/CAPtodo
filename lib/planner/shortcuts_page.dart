import 'package:flutter/material.dart';

class ShortcutsPage extends StatelessWidget {
  const ShortcutsPage({super.key});
  static const shortcuts = [
    ('Ctrl + کلیک', 'انتخاب یا برداشتن انتخاب چند تسک'),
    ('Alt + درگ', 'کپی تسک یا گروه انتخاب‌شده روی روز مقصد'),
    ('Esc', 'لغو درگ یا پاک‌کردن انتخاب'),
    ('اسکرول موس', 'رفتن به هفته قبل یا بعد'),
    ('کلیک روی روز', 'ساخت تسک در همان روز'),
    ('کلیک روی تسک', 'ویرایش عنوان، اهمیت، روز، ساعت و یادآوری'),
    ('کلیک راست روی تسک', 'انتخاب انجام شد، انجام نشد یا زمان دیگر'),
    ('✓  /  ×  /  ○', 'انجام شد / انجام نشد / تعیین زمان دیگر'),
    ('دکمه تقویم تسک', 'انتخاب روان روز و ساعت با تاریخ شمسی و میلادی'),
  ];
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'میان‌برها',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text('کارهای روزانه، با چند حرکت ساده.'),
        const SizedBox(height: 24),
        ...shortcuts.map(
          (entry) => Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 24,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 190,
                    child: Text(
                      entry.$1,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(entry.$2),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'برای کپی، Alt را تا رهاکردن موس نگه دار. فاصله روزها و ساعت‌های گروه حفظ می‌شوند.',
        ),
      ],
    ),
  );
}
