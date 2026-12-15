import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'planner_controller.dart';
import 'public_advice.dart';

class AdvicePage extends StatelessWidget {
  const AdvicePage({
    super.key,
    required this.controller,
    required this.feed,
    this.authorMode = const bool.fromEnvironment('ENABLE_ADVICE_EDITOR'),
  });
  final PlannerController controller;
  final PublicAdvice feed;
  final bool authorMode;

  Future<void> _edit(BuildContext context, [String? original]) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _AdviceEditor(original: original),
    );
    if (result == null) return;
    final values = [...controller.data.advice];
    final index = original == null ? -1 : values.indexOf(original);
    if (index >= 0) {
      values[index] = result;
    } else {
      values.add(result);
    }
    await controller.update(controller.data.copyWith(advice: values));
  }

  void _export(BuildContext context) {
    final source = const JsonEncoder.withIndent('  ')
        .convert({'version': 1, 'messages': controller.data.advice});
    showDialog<void>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('آماده انتشار برای همه کاربران'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'خروجی را در فایل انتشار ریپازیتوری قرار بده. انتشار به دسترسی ویرایش نیاز دارد؛ کاربران عادی فقط نسخه منتشرشده را می‌بینند.',
                  ),
                  const SizedBox(height: 12),
                  SelectableText(source, textDirection: TextDirection.ltr),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('بستن'),
            ),
            OutlinedButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: source)),
              child: const Text('کپی خروجی'),
            ),
            FilledButton(
              onPressed: () => launchUrl(
                Uri.parse(
                  'https://github.com/pmofakher/CAPtodo/edit/main/assets/public_advice.json',
                ),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text('باز کردن فایل انتشار'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([controller, feed]),
    builder: (context, _) {
      final today = feed.currentMessage;
      final values = authorMode ? controller.data.advice : [?today];
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'پند روز',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text('هر روز یک پند؛ ساعت ۴ صبح به وقت تهران تازه می‌شود.'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: feed.busy ? null : feed.refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('دریافت متن‌های تازه'),
                  ),
                  if (authorMode) ...[
                    FilledButton.icon(
                      onPressed: () => _edit(context),
                      icon: const Icon(Icons.add),
                      label: const Text('افزودن پیش‌نویس'),
                    ),
                    OutlinedButton(
                      onPressed: values.isEmpty ? null : () => _export(context),
                      child: const Text('خروجی برای انتشار'),
                    ),
                  ],
                ],
              ),
              if (feed.error != null)
                Text(feed.error!, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 12),
              if (authorMode)
                const Text(
                  'پیش‌نویس‌های نویسنده؛ تا انتشار، فقط روی حساب شما هستند.',
                ),
              Expanded(
                child: values.isEmpty
                    ? const Center(
                        child: Text('هنوز پندی برای نمایش وجود ندارد.'),
                      )
                    : ListView.builder(
                        itemCount: values.length,
                        itemBuilder: (context, index) {
                          final value = values[index];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(14),
                              title: Text(value),
                              trailing: !authorMode
                                  ? null
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'ویرایش پند',
                                          onPressed: () =>
                                              _edit(context, value),
                                          icon: const Icon(Icons.edit_outlined),
                                        ),
                                        IconButton(
                                          tooltip: 'حذف پند',
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                          onPressed: () {
                                            final draft = [
                                              ...controller.data.advice,
                                            ]..removeAt(index);
                                            controller.update(
                                              controller.data.copyWith(
                                                advice: draft,
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _AdviceEditor extends StatefulWidget {
  const _AdviceEditor({this.original});
  final String? original;
  @override
  State<_AdviceEditor> createState() => _AdviceEditorState();
}

class _AdviceEditorState extends State<_AdviceEditor> {
  late final text = TextEditingController(text: widget.original);
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: Text(widget.original == null ? 'پند تازه' : 'ویرایش پند'),
      content: SizedBox(
        width: 440,
        child: TextField(
          key: const Key('advice-text'),
          controller: text,
          autofocus: true,
          minLines: 4,
          maxLines: 8,
          maxLength: 600,
          decoration: const InputDecoration(hintText: 'با زبان خودت بنویس…'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('انصراف'),
        ),
        FilledButton(
          onPressed: () {
            if (text.text.trim().isNotEmpty) {
              Navigator.pop(context, text.text.trim());
            }
          },
          child: const Text('ذخیره پند'),
        ),
      ],
    ),
  );
}

class AdviceCard extends StatelessWidget {
  const AdviceCard({
    super.key,
    required this.text,
    required this.onOpen,
    required this.onRefresh,
    this.refreshing = false,
  });
  final String? text;
  final VoidCallback onOpen;
  final VoidCallback onRefresh;
  final bool refreshing;
  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  Icons.format_quote_rounded,
                  color: Theme.of(context).colorScheme.secondary,
                  size: 23,
                ),
                SizedBox(
                  width: 28,
                  height: 28,
                  child: refreshing
                      ? Padding(
                          padding: const EdgeInsets.all(6),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                        )
                      : IconButton(
                          key: const Key('refresh-advice'),
                          tooltip: 'دریافت متن‌های تازه',
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          onPressed: onRefresh,
                        ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: InkWell(
                onTap: onOpen,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    text ?? 'پند امروز اینجا همراهت است.',
                    textDirection: TextDirection.rtl,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.65,
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'پند روز',
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
                ),
                const Tooltip(
                  message: 'هر روز ساعت ۴ صبح به وقت تهران',
                  child: Icon(Icons.schedule_rounded, size: 18),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
