import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../calendar/calendar_models.dart';

Object? canonicalValue(Object? value) {
  if (value is Map) {
    final keys = value.keys.cast<String>().toList()..sort();
    return {for (final key in keys) key: canonicalValue(value[key])};
  }
  if (value is List) return value.map(canonicalValue).toList();
  return value;
}

String contentHash(CalendarData data) => sha256
    .convert(
      utf8.encode(
        jsonEncode(
          canonicalValue(data.copyWith(deliveredReminders: {}).toJson()),
        ),
      ),
    )
    .toString();

class CloudSnapshot {
  const CloudSnapshot(this.data, {this.sourceHash});
  final CalendarData data;
  final String? sourceHash;
  String get hash => contentHash(data);
  String encode() => jsonEncode({
    'format': 'captodo-snapshot',
    'version': 1,
    'sha256': hash,
    'data': data.copyWith(deliveredReminders: {}).toJson(),
  });

  factory CloudSnapshot.decode(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    if (json['format'] != 'captodo-snapshot' || json['version'] != 1) {
      throw const FormatException('Unsupported cloud snapshot');
    }
    final payload = json['data'] as Map<String, dynamic>;
    final actual = sha256
        .convert(utf8.encode(jsonEncode(canonicalValue(payload))))
        .toString();
    if (actual != json['sha256']) {
      throw const FormatException('Snapshot checksum mismatch');
    }
    return CloudSnapshot(CalendarData.fromJson(payload), sourceHash: actual);
  }
}

class CloudVersion {
  const CloudVersion({
    required this.id,
    required this.hash,
    required this.createdAt,
    this.parents = const [],
  });
  final String id;
  final String hash;
  final DateTime createdAt;
  final List<String> parents;
}

List<CloudVersion> cloudHeads(List<CloudVersion> versions) {
  final parents = versions.expand((version) => version.parents).toSet();
  final ordered = [...versions]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return ordered.where((version) => !parents.contains(version.id)).toList();
}

abstract class CloudDrive {
  bool get canCancelConnect => false;
  void cancelConnect() {}
  bool get configured;
  String? get account;
  Future<void> connect();
  Future<void> disconnect();
  Future<List<CloudVersion>> versions();
  Future<CloudSnapshot> download(CloudVersion version);
  Future<void> upload(CloudSnapshot snapshot, List<String> parentIds);
}

class SyncFailure implements Exception {
  const SyncFailure(this.message);
  final String message;
}
