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
  PublicAdvice({http.Client? client, this.cache = true})
    : _client = client ?? http.Client();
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
    _client.close();
    super.dispose();
  }
}
