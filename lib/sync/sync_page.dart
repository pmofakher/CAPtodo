import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'sync_controller.dart';

class SyncPage extends StatelessWidget {
  const SyncPage({super.key, required this.controller});
  final SyncController controller;

  Future<void> connectAndSync(BuildContext context) async {
    if (controller.busy) return;
    if (controller.drive.account == null) await controller.connect();
    if (context.mounted && controller.drive.account != null) {
      await _sync(context);
    }
  }

  Future<void> _sync(BuildContext context) => controller.synchronize(
    resolve: (versions) async {
      if (!context.mounted) return null;
      var selected = versions.first;
      return showDialog<SyncResolution>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, update) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('کدام اطلاعات را نگه داریم؟'),
              content: SizedBox(
                width: 460,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'این دستگاه و گوگل‌درایو اطلاعات متفاوت دارند. ادغام خودکار انجام نمی‌شود؛ یکی را انتخاب کن. نسخه‌های ابری قبلی حفظ می‌شوند.',
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selected.id,
                      decoration: const InputDecoration(
                        labelText: 'نسخه گوگل‌درایو',
                      ),
                      items: versions
                          .map(
                            (version) => DropdownMenuItem(
                              value: version.id,
                              child: Text(
                                version.createdAt
                                    .toLocal()
                                    .toString()
                                    .split('.')
                                    .first,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (id) => update(
                        () => selected = versions.firstWhere((v) => v.id == id),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('لغو'),
                ),
                OutlinedButton(
                  onPressed: () =>
                      Navigator.pop(context, const SyncResolution.keepLocal()),
                  child: const Text('اطلاعات این دستگاه'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    SyncResolution.useRemote(selected),
                  ),
                  child: const Text('دریافت از گوگل‌درایو'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'سینک با گوگل‌درایو',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          const Text(
            'تسک‌ها، داروها، روتین‌ها و تنظیماتت را روی دستگاه‌های خودت همراه داشته باش.',
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.cloud_sync_outlined,
                    size: 44,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    controller.drive.account ?? 'هنوز وارد حساب گوگل نشده‌اید',
                    textDirection: controller.drive.account == null
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                  ),
                  const SizedBox(height: 12),
                  Text(controller.message),
                  if (controller.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        controller.error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  if (controller.busy)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: LinearProgressIndicator(),
                    ),
                  const SizedBox(height: 16),
                  if (controller.busy &&
                      controller.drive.account == null &&
                      controller.drive.canCancelConnect)
                    TextButton(
                      onPressed: controller.drive.cancelConnect,
                      child: const Text('لغو ورود'),
                    ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      if (controller.drive.account == null)
                        FilledButton.icon(
                          onPressed:
                              !controller.drive.configured || controller.busy
                              ? null
                              : () async {
                                  await controller.connect();
                                  if (context.mounted &&
                                      controller.drive.account != null) {
                                    await _sync(context);
                                  }
                                },
                          icon: const Icon(Icons.login),
                          label: const Text('ورود با گوگل'),
                        )
                      else ...[
                        FilledButton.icon(
                          onPressed: controller.busy
                              ? null
                              : () => _sync(context),
                          icon: const Icon(Icons.sync),
                          label: const Text('سینک اطلاعات'),
                        ),
                        OutlinedButton(
                          onPressed: controller.busy
                              ? null
                              : controller.disconnect,
                          child: const Text('خروج از حساب'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (controller.drive.account == null)
            Card(
              child: ExpansionTile(
                leading: const Icon(Icons.help_outline_rounded),
                title: const Text('خطای Access blocked یا 403 هنگام ورود؟'),
                childrenPadding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'در نسخه آزمایشی، سازنده باید جیمیل شما را در فهرست کاربران آزمایشی گوگل اضافه کند. سپس «لغو ورود» را بزن و دوباره وارد شو.',
                  ),
                  TextButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://github.com/pmofakher/CAPtodo/blob/main/docs/GOOGLE_DRIVE_SETUP.md#رفع-خطای-access-blocked--403',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('راهنمای سازنده'),
                  ),
                ],
              ),
            ),
          if (!controller.drive.configured)
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ورود گوگل برای این نسخه هنوز پیکربندی نشده است.',
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(
                          'https://github.com/pmofakher/CAPtodo/blob/main/docs/GOOGLE_DRIVE_SETUP.md',
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('راهنمای راه‌اندازی'),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'هش SHA-256 برای بررسی صحت اطلاعات است؛ رمزگذاری محتوا نیست. فایل‌ها در فضای اختصاصی برنامه در درایو قرار می‌گیرند.',
          ),
          const SizedBox(height: 10),
          const Text(
            'قبل از دریافت نسخه ابری، از اطلاعات محلی پشتیبان گرفته می‌شود. بدون اینترنت، کار با برنامه و ذخیره محلی ادامه دارد.',
          ),
        ],
      ),
    ),
  );
}
