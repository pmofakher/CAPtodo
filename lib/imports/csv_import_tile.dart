import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../planner/planner_controller.dart';
import 'ticktick_import.dart';

class CsvImportTile extends StatefulWidget {
  const CsvImportTile({super.key, required this.controller});

  final PlannerController controller;

  @override
  State<CsvImportTile> createState() => _CsvImportTileState();
}

class _CsvImportTileState extends State<CsvImportTile> {
  bool _busy = false;

  void _report(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'CSV',
            extensions: ['csv'],
            mimeTypes: ['text/csv'],
            uniformTypeIdentifiers: ['public.comma-separated-values-text'],
          ),
        ],
      );
      if (file == null || !mounted) return;
      if (await file.length() > TickTickBackup.maximumBytes) {
        _report('حجم CSV باید کمتر از ۲۰ مگابایت باشد.');
        return;
      }
      final backup = TickTickBackup.parse(await file.readAsString());
      if (!mounted) return;
      final controller = widget.controller;
      final preview = backup.merge(controller.data);
      if (preview.added == 0) {
        _report(
          preview.duplicates == 0
              ? 'این CSV ردیف قابل ورود ندارد.'
              : 'همهٔ ردیف‌های فایل از قبل وارد شده‌اند.',
        );
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('پیش‌نمایش ورود CSV'),
            scrollable: true,
            content: Text(
              [
                '${preview.added} ردیف جدید در ${preview.newLists} لیست جدید و لیست‌های موجود',
                '${preview.subtasks} زیرتسک، ${preview.notes} یادداشت، ${preview.unscheduled} تسک بدون تاریخ',
                '${preview.duplicates} ردیف تکراری',
                'اطلاعات در همین دستگاه ذخیره می‌شود.',
              ].join('\n'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('انصراف'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('وارد کردن'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || confirmed != true) return;
      final count = await controller.importBackup(backup);
      _report(
        count == 0
            ? 'دادهٔ جدیدی برای ورود باقی نمانده است.'
            : '$count ردیف وارد شد.',
      );
    } on FormatException {
      _report('ساختار CSV معتبر نیست یا با قالب بکاپ TickTick سازگار نیست.');
    } catch (_) {
      _report(
        'ورود CSV کامل نشد. وضعیت ذخیره‌سازی را بررسی کن و دوباره تلاش کن.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListTile(
    key: const Key('import-csv'),
    leading: const Icon(Icons.upload_file_outlined),
    title: const Text('وارد کردن CSV'),
    subtitle: const Text('انتقال بکاپ TickTick به اطلاعات همین دستگاه'),
    trailing: _busy
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.chevron_left),
    enabled: !_busy,
    onTap: _busy ? null : _import,
  );
}
