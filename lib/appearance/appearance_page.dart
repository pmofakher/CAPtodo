import 'package:flutter/material.dart';

import '../planner/planner_controller.dart';
import 'app_theme.dart';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key, required this.controller});
  final PlannerController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('تنظیمات', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text('رنگی که به روزت می‌آید را انتخاب کن.'),
          const SizedBox(height: 20),
          SwitchListTile.adaptive(
            key: const Key('dark-mode'),
            title: const Text('حالت شب'),
            subtitle: Text(
              capPalettes[controller.data.themeIndex].dark
                  ? 'پالت انتخابی تو خودش زمینه تیره دارد.'
                  : 'سرخ، طلایی و سرمه‌ای روی زمینه تیره',
            ),
            secondary: const Icon(Icons.dark_mode_outlined),
            value: controller.data.darkMode,
            onChanged: (value) =>
                controller.update(controller.data.copyWith(darkMode: value)),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: List.generate(capPalettes.length, (index) {
              final palette = capPalettes[index];
              final selected = controller.data.themeIndex == index;
              return SizedBox(
                width: 252,
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: selected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outlineVariant,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('theme-$index'),
                    onTap: () => controller.update(
                      controller.data.copyWith(
                        themeIndex: index,
                        darkMode: false,
                      ),
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 88,
                          child: Row(
                            children: [
                              Expanded(
                                child: ColoredBox(
                                  color: palette.navy,
                                  child: const SizedBox.expand(),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: ColoredBox(
                                  color: palette.canvas,
                                  child: Center(
                                    child: Icon(
                                      Icons.calendar_month_rounded,
                                      color: palette.primary,
                                      size: 38,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: ColoredBox(
                                  color: palette.gold,
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 6,
                          child: Row(
                            children: [
                              for (final color in <Color>{
                                palette.primary,
                                palette.gold,
                                palette.navy,
                                palette.canvas,
                                ?palette.panel,
                              })
                                Expanded(
                                  child: ColoredBox(
                                    color: color,
                                    child: const SizedBox.expand(),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        ListTile(
                          title: Text(palette.name),
                          trailing: Icon(
                            selected && !controller.data.darkMode
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          const Text(
            'انتخابت ذخیره می‌شود؛ با خاموش‌کردن حالت شب، به تم انتخابی برمی‌گردی.',
          ),
        ],
      ),
    ),
  );
}
