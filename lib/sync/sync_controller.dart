import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';

import 'dart:convert';

import '../appearance/palette_ids.dart';
import '../calendar/calendar_storage.dart';
import '../planner/planner_controller.dart';
import 'cloud_snapshot.dart';

abstract class SyncPreferences {
  Future<String?> read(String account);
  Future<void> write(String account, String hash);
}

class SecureSyncPreferences implements SyncPreferences {
  const SecureSyncPreferences();
  static const _vault = FlutterSecureStorage();
  String _key(String account) =>
      'captodo.sync.${sha256.convert(utf8.encode(account.toLowerCase()))}';
  @override
  Future<String?> read(String account) => _vault.read(key: _key(account));
  @override
  Future<void> write(String account, String hash) =>
      _vault.write(key: _key(account), value: hash);
}

class SyncResolution {
  const SyncResolution.keepLocal() : remote = null;
  const SyncResolution.useRemote(this.remote);
  final CloudVersion? remote;
}

class SyncController extends ChangeNotifier {
  SyncController(this.planner, this.drive, {SyncPreferences? preferences})
    : preferences = preferences ?? const SecureSyncPreferences();
  final PlannerController planner;
  final CloudDrive drive;
  final SyncPreferences preferences;
  bool busy = false;
  String? error;
  String message = 'برای انتقال اطلاعات، با حساب گوگل وارد شوید.';
  bool _disposed = false;
  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> connect() async => _run(() async {
    await drive.connect();
    message = 'حساب متصل است؛ برای انتقال اطلاعات «سینک» را بزنید.';
  });
  Future<void> disconnect() async => _run(() async {
    await drive.disconnect();
    message = 'از حساب خارج شدید؛ اطلاعات محلی حفظ شد.';
  });

  Future<void> synchronize({
    required Future<SyncResolution?> Function(List<CloudVersion>) resolve,
  }) async => _run(() async {
    if (drive.account == null) {
      throw const SyncFailure('ابتدا با گوگل وارد شوید.');
    }
    await planner.flush();
    if (planner.saveError != null) {
      throw const SyncFailure('ابتدا خطای ذخیره محلی را رفع کنید.');
    }
    final initial = planner.data;
    final local = CloudSnapshot(initial);
    final versions = await drive.versions();
    final heads = cloudHeads(versions);
    if (versions.isNotEmpty && heads.isEmpty) {
      throw const SyncFailure('ساختار نسخه‌های ابری معتبر نیست.');
    }
    final base = await preferences.read(drive.account!);
    final hasContent =
        initial.tasks.isNotEmpty ||
        initial.taskLists.isNotEmpty ||
        initial.medications.isNotEmpty ||
        initial.routines.isNotEmpty ||
        initial.advice.isNotEmpty ||
        initial.firstWeekday != 6 ||
        !initial.jalali ||
        initial.visibleWeeks != 3 ||
        !initial.showRoutines ||
        initial.themeIndex != defaultThemeIndex ||
        initial.darkMode ||
        initial.use24HourFormat;
    CloudVersion? download;
    var upload = false;
    final fork = heads.map((head) => head.hash).toSet().length > 1;
    if (heads.isEmpty) {
      upload = true;
    } else if (!fork && heads.first.hash == local.hash) {
      await preferences.write(drive.account!, local.hash);
      message = 'اطلاعات همگام است.';
      return;
    } else if (!fork && (!hasContent || local.hash == base)) {
      download = heads.first;
    } else if (!fork && heads.first.hash == base) {
      upload = true;
    } else {
      final choice = await resolve(heads);
      if (choice == null) {
        message = 'سینک لغو شد؛ اطلاعات تغییر نکرد.';
        return;
      }
      download = choice.remote;
      upload = download == null;
    }
    if (upload) {
      await drive.upload(local, heads.map((head) => head.id).toList());
      await preferences.write(drive.account!, local.hash);
      message = contentHash(planner.data) == local.hash
          ? 'اطلاعات در گوگل‌درایو ذخیره شد.'
          : 'نسخه ارسال شد؛ تغییرات تازه را دوباره سینک کنید.';
    } else if (download != null) {
      final snapshot = await drive.download(download);
      if ((snapshot.sourceHash ?? snapshot.hash) != download.hash) {
        throw const FormatException('Cloud hash mismatch');
      }
      if (contentHash(planner.data) != local.hash) {
        throw const SyncFailure(
          'حین سینک، اطلاعات محلی تغییر کرد؛ دوباره تلاش کنید.',
        );
      }
      final storage = planner.storage;
      if (storage is! CalendarBackupStorage) {
        throw const SyncFailure(
          'پشتیبان‌گیری محلی در دسترس نیست؛ دریافت انجام نشد.',
        );
      }
      await (storage as CalendarBackupStorage).backup(initial);
      if (contentHash(planner.data) != local.hash) {
        throw const SyncFailure('اطلاعات محلی تغییر کرد؛ دوباره سینک کنید.');
      }
      await planner.save(
        snapshot.data.copyWith(
          deliveredReminders: planner.data.deliveredReminders,
        ),
      );
      if (fork) {
        // An explicit choice resolves every concurrent head, retaining all
        // old files while making the chosen content the shared next version.
        await drive.upload(
          CloudSnapshot(snapshot.data),
          heads.map((head) => head.id).toList(),
        );
      }
      await preferences.write(
        drive.account!,
        fork ? snapshot.hash : snapshot.sourceHash ?? snapshot.hash,
      );
      message = 'اطلاعات دریافت شد؛ نسخه محلی قبلی پشتیبان‌گیری شد.';
    }
  });

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    busy = true;
    error = null;
    _changed();
    try {
      await action();
    } on SyncFailure catch (failure) {
      error = failure.message;
    } on FormatException {
      error = 'نسخه ابری معتبر نیست یا هش آن مطابقت ندارد؛ دریافت متوقف شد.';
    } catch (_) {
      error = 'عملیات انجام نشد؛ اتصال اینترنت و ورود گوگل را بررسی کنید.';
    } finally {
      busy = false;
      _changed();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
