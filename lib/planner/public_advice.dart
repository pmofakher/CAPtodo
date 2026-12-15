import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

List<String> decodePublicAdvice(String source) {
  final json = jsonDecode(source) as Map<String, dynamic>;
  if (json['version'] != 1 || json['messages'] is! List) {
    throw const FormatException('Invalid advice feed');
  }
  final messages = (json['messages'] as List).cast<String>();
  if (messages.length > 1000 ||
      messages.any((text) => text.trim().isEmpty || text.length > 600)) {
    throw const FormatException('Invalid advice text');
  }
  return messages.map((text) => text.trim()).toList();
}

class PublicAdvice extends ChangeNotifier {
  PublicAdvice({
    http.Client? client,
    this.cache = true,
    DateTime Function()? clock,
  }) : _client = client ?? http.Client(),
       _clock = clock ?? DateTime.now;
  final DateTime Function() _clock;
  Timer? _dailyTimer;
  DateTime? _selectedDay;
  String? _currentMessage;
  String? get currentMessage => _currentMessage;

  // Tehran civil time is UTC+03:30. Rotation starts on 2026-12-15 at 04:00.
  // Use UTC arithmetic so the device's timezone and DST cannot shift the day.
  static const _tehranOffset = Duration(hours: 3, minutes: 30);
  void updateDailyMessage() {
    if (_disposed) return;
    final now = _clock().toUtc();
    final shifted = now.add(_tehranOffset).subtract(const Duration(hours: 4));
    final day = DateTime.utc(shifted.year, shifted.month, shifted.day);
    final old = _currentMessage;
    if (_selectedDay != day || _currentMessage == null) {
      _selectedDay = day;
      final index = day.difference(DateTime.utc(2026, 12, 15)).inDays;
      _currentMessage = messages.isEmpty
          ? null
          : messages[index % messages.length];
    }
    _dailyTimer?.cancel();
    final next = day
        .add(const Duration(days: 1, hours: 4))
        .subtract(_tehranOffset);
    _dailyTimer = Timer(next.difference(now), updateDailyMessage);
    if (old != _currentMessage) _changed();
  }

  final http.Client _client;
  final bool cache;
  static const feedUrl = String.fromEnvironment(
    'ADVICE_FEED_URL',
    defaultValue: 'https://raw.githubusercontent.com/pmofakher/CAPtodo/main/assets/public_advice.json',
  );
  List<String> messages = [];
  String? error;
  bool busy = false;
  bool _disposed = false;
  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<File> _cacheFile() async {
    final root = await getApplicationSupportDirectory();
    final folder = Directory('${root.path}/CAPtodo');
    await folder.create(recursive: true);
    return File('${folder.path}/public-advice.json');
  }

  Future<void> load() async {
    try {
      messages = decodePublicAdvice(
        await rootBundle.loadString('assets/public_advice.json'),
      );
    } catch (_) {
      /* Keep the empty fallback. */
    }
    if (cache) {
      try {
        final file = await _cacheFile();
        if (await file.exists()) {
          messages = decodePublicAdvice(await file.readAsString());
        }
      } catch (_) {
        /* Bundled content remains available. */
      }
    }
    updateDailyMessage();
    _changed();
    await refresh();
  }

  Future<void> refresh() async {
    if (busy || _disposed) return;
    busy = true;
    error = null;
    _changed();
    try {
      final uri = Uri.parse(feedUrl);
      if (uri.scheme != 'https') throw const FormatException('HTTPS required');
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200 ||
          response.bodyBytes.length > 1024 * 1024) {
        throw const FormatException('Feed unavailable');
      }
      final source = utf8.decode(response.bodyBytes);
      final result = decodePublicAdvice(source);
      if (_disposed) return;
      messages = result;
      updateDailyMessage();
      if (cache) {
        final file = await _cacheFile();
        final temporary = File('${file.path}.tmp');
        await temporary.writeAsString(source, flush: true);
        await temporary.rename(file.path);
      }
    } catch (_) {
      error =
          'دریافت متن‌های تازه ممکن نشد؛ آخرین نسخه موجود نمایش داده می‌شود.';
    } finally {
      busy = false;
      _changed();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _dailyTimer?.cancel();
    _client.close();
    super.dispose();
  }
}
