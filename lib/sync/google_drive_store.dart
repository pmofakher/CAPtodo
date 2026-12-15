import 'dart:convert';

import 'package:http/http.dart' as http;

import 'cloud_snapshot.dart';
import 'google_auth_session.dart';

class GoogleDriveStore implements CloudDrive {
  GoogleDriveStore({GoogleAuthSession? session})
    : session = session ?? GoogleAuthSession();
  final GoogleAuthSession session;
  @override
  bool get canCancelConnect => !session.mobile;
  @override
  void cancelConnect() => session.cancel();
  @override
  bool get configured => session.configured;
  @override
  String? get account => session.email;
  http.Client get _client =>
      session.client ?? (throw const SyncFailure('ابتدا با گوگل وارد شوید.'));
  @override
  Future<void> connect() => session.connect();
  @override
  Future<void> disconnect() => session.disconnect();

  void _check(int status) {
    if (status < 200 || status >= 300) {
      throw SyncFailure(
        status == 401 || status == 403
            ? 'دسترسی گوگل‌درایو تأیید نشد؛ حساب و مجوزها را بررسی کنید.'
            : 'ارتباط با گوگل‌درایو انجام نشد (کد $status).',
      );
    }
  }

  @override
  Future<List<CloudVersion>> versions() async {
    final result = <CloudVersion>[];
    String? page;
    do {
      final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
        'spaces': 'appDataFolder',
        'pageSize': '100',
        'q': "trashed = false and appProperties has { key='captodo' and value='snapshot-v1' }",
        'fields': 'nextPageToken,files(id,createdTime,appProperties)',
        'pageToken': ?page,
      });
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 40));
      _check(response.statusCode);
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      for (final file in json['files'] as List) {
        final properties = (file['appProperties'] as Map)
            .cast<String, String>();
        result.add(
          CloudVersion(
            id: file['id'] as String,
            hash: properties['sha256']!,
            createdAt: DateTime.parse(file['createdTime'] as String),
            parents: properties.entries
                .where((entry) => entry.key.startsWith('parent'))
                .map((entry) => entry.value)
                .toList(),
          ),
        );
      }
      page = json['nextPageToken'] as String?;
    } while (page != null);
    return result;
  }

  @override
  Future<CloudSnapshot> download(CloudVersion version) async {
    final response = await _client
        .send(
          http.Request(
            'GET',
            Uri.https(
              'www.googleapis.com',
              '/drive/v3/files/${Uri.encodeComponent(version.id)}',
              {'alt': 'media'},
            ),
          ),
        )
        .timeout(const Duration(seconds: 40));
    _check(response.statusCode);
    final bytes = <int>[];
    await for (final chunk in response.stream.timeout(
      const Duration(seconds: 40),
    )) {
      bytes.addAll(chunk);
      if (bytes.length > 16 * 1024 * 1024) {
        throw const SyncFailure('حجم نسخه پشتیبان بیش از حد مجاز است.');
      }
    }
    final snapshot = CloudSnapshot.decode(utf8.decode(bytes));
    if ((snapshot.sourceHash ?? snapshot.hash) != version.hash) {
      throw const FormatException('Cloud metadata hash mismatch');
    }
    return snapshot;
  }

  @override
  Future<void> upload(CloudSnapshot snapshot, List<String> parentIds) async {
    if (parentIds.length > 20) {
      throw const SyncFailure(
        'نسخه‌های هم‌زمان زیادی وجود دارد؛ ابتدا نسخه‌ها را بررسی کنید.',
      );
    }
    final boundary = 'captodo_${DateTime.now().microsecondsSinceEpoch}';
    final metadata = {
      'name': 'captodo-${snapshot.hash}.json',
      'parents': ['appDataFolder'],
      'mimeType': 'application/json',
      'appProperties': {
        'captodo': 'snapshot-v1',
        'sha256': snapshot.hash,
        for (var i = 0; i < parentIds.length; i++) 'parent$i': parentIds[i],
      },
    };
    final body =
        '--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n${jsonEncode(metadata)}\r\n'
        '--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n${snapshot.encode()}\r\n--$boundary--\r\n';
    final response = await _client
        .post(
          Uri.https('www.googleapis.com', '/upload/drive/v3/files', {
            'uploadType': 'multipart',
            'fields': 'id',
          }),
          headers: {'Content-Type': 'multipart/related; boundary=$boundary'},
          body: utf8.encode(body),
        )
        .timeout(const Duration(seconds: 60));
    _check(response.statusCode);
  }
}
