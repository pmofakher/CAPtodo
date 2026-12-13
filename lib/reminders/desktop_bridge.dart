import 'dart:io';

import 'package:flutter/services.dart';

abstract class ReminderDelivery {
  bool get supported;
  Future<void> initialize();
  Future<void> show(String title, String body);
}

class DesktopBridge implements ReminderDelivery {
  static const _channel = MethodChannel('captodo/desktop');
  bool _ready = false;
  Future<void> Function()? onExitRequested;
  void Function()? onTrayUnavailable;

  @override
  bool get supported => Platform.isWindows;

  @override
  Future<void> initialize() async {
    if (!supported) {
      throw UnsupportedError('Notifications currently target Windows');
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'exitRequested') await onExitRequested?.call();
      if (call.method == 'trayUnavailable') {
        _ready = false;
        onTrayUnavailable?.call();
      }
    });
    _ready = await _channel.invokeMethod<bool>('initialize') ?? false;
    if (!_ready) throw StateError('Windows notification area unavailable');
  }

  @override
  Future<void> show(String title, String body) async {
    if (!_ready) throw StateError('Reminders are not ready');
    final success = await _channel.invokeMethod<bool>('notify', {
      'title': title,
      'body': body,
    });
    if (success != true) throw StateError('Windows rejected the notification');
  }

  Future<void> showWindow() async {
    if (supported) await _channel.invokeMethod<void>('show');
  }

  Future<void> exit() async {
    if (supported) await _channel.invokeMethod<void>('exit');
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
  }
}
