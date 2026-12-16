import 'dart:convert';
import 'dart:io';

import 'package:captodo/calendar/calendar_models.dart';
import 'package:captodo/calendar/calendar_storage.dart';
import 'package:captodo/planner/planner_controller.dart';
import 'package:captodo/sync/cloud_snapshot.dart';
import 'package:captodo/sync/desktop_oauth.dart';
import 'package:captodo/sync/google_auth_session.dart';
import 'package:captodo/sync/google_drive_store.dart';
import 'package:captodo/sync/sync_controller.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'planner_test.dart' show TestStorage;

class BackupTestStorage extends TestStorage implements CalendarBackupStorage {
  BackupTestStorage(super.data);
  final backups = <CalendarData>[];
  @override
  Future<void> backup(CalendarData data) async {
    backups.add(data);
  }
}

class MemorySyncPreferences implements SyncPreferences {
  String? hash;
  @override
  Future<String?> read(String account) async => hash;
  @override
  Future<void> write(String account, String value) async {
    hash = value;
  }
}

class FakeDrive extends CloudDrive {
  final snapshots = <String, CloudSnapshot>{};
  final history = <CloudVersion>[];
  Future<void> Function()? beforeDownload;
  @override
  bool get configured => true;
  @override
  String? account = 'test@example.com';
  @override
  Future<void> connect() async {}
  @override
  Future<void> disconnect() async {
    account = null;
  }

  @override
  Future<List<CloudVersion>> versions() async => List.of(history);
  @override
  Future<CloudSnapshot> download(CloudVersion version) async {
    await beforeDownload?.call();
    return snapshots[version.id]!;
  }

  @override
  Future<void> upload(CloudSnapshot snapshot, List<String> parents) async {
    final id = 'file-${history.length}';
    snapshots[id] = snapshot;
    history.add(
      CloudVersion(
        id: id,
        hash: snapshot.hash,
        createdAt: DateTime.utc(2026, 12, 13, 0, history.length),
        parents: parents,
      ),
    );
  }
}

void main() {
  test(
    'first sync asks before replacing local-only appearance choices',
    () async {
      for (final chosen in [
        const CalendarData(themeIndex: 3),
        const CalendarData(darkMode: true),
        const CalendarData(use24HourFormat: true),
      ]) {
        final drive = FakeDrive();
        await drive.upload(const CloudSnapshot(CalendarData()), []);
        final store = BackupTestStorage(chosen);
        final planner = PlannerController(store);
        await planner.load();
        final sync = SyncController(
          planner,
          drive,
          preferences: MemorySyncPreferences(),
        );
        var prompts = 0;
        await sync.synchronize(
          resolve: (_) async {
            prompts++;
            return null;
          },
        );
        expect(prompts, 1);
        expect(store.data.themeIndex, chosen.themeIndex);
        expect(store.data.darkMode, chosen.darkMode);
        expect(store.data.use24HourFormat, chosen.use24HourFormat);
        expect(store.backups, isEmpty);
        sync.dispose();
        planner.dispose();
      }
    },
  );

  CalendarData data(String title) => CalendarData(
    tasks: [
      CalendarTask(
        id: title,
        date: DateTime(2026, 12, 13),
        title: title,
        minutes: 600,
        reminderMinutes: 10,
      ),
    ],
    advice: ['draft'],
  );

  test('snapshot hash is stable, excludes device receipts, and rejects content tampering', () {
    final original = data('A');
    final snapshot = CloudSnapshot(original);
    expect(CloudSnapshot.decode(snapshot.encode()).hash, snapshot.hash);
    expect(
      contentHash(original.copyWith(deliveredReminders: {'x': '2026-12-13'})),
      snapshot.hash,
    );
    final changed = jsonDecode(snapshot.encode()) as Map<String, dynamic>;
    ((changed['data'] as Map)['tasks'] as List).first['title'] = 'Tampered';
    expect(
      () => CloudSnapshot.decode(jsonEncode(changed)),
      throwsFormatException,
    );
  });

  test('new device restores cloud after backing up local data', () async {
    final drive = FakeDrive();
    await drive.upload(CloudSnapshot(data('Remote')), []);
    final store = BackupTestStorage(const CalendarData());
    final planner = PlannerController(store);
    await planner.load();
    final sync = SyncController(
      planner,
      drive,
      preferences: MemorySyncPreferences(),
    );
    await sync.synchronize(
      resolve: (_) async =>
          throw StateError('Empty devices need no conflict dialog'),
    );
    expect(sync.error, isNull);
    expect(store.backups.length, 1);
    expect(store.data.tasks.single.title, 'Remote');
    expect(store.data.tasks.single.reminderMinutes, 10);
    sync.dispose();
    planner.dispose();
  });

  test(
    'legacy cloud checksums are verified before color/schema migration',
    () async {
      final payload = {
        'schema': 2,
        'firstWeekday': 6,
        'jalali': true,
        'visibleWeeks': 3,
        'tasks': [
          {
            'id': 'old',
            'date': '2026-12-13',
            'title': 'Legacy',
            'color': 0,
            'completed': false,
          },
        ],
      };
      final hash = sha256
          .convert(utf8.encode(jsonEncode(canonicalValue(payload))))
          .toString();
      final snapshot = CloudSnapshot.decode(
        jsonEncode({
          'format': 'captodo-snapshot',
          'version': 1,
          'sha256': hash,
          'data': payload,
        }),
      );
      expect(snapshot.sourceHash, hash);
      expect(snapshot.data.tasks.single.color, 2);
      final drive = FakeDrive();
      drive.history.add(
        CloudVersion(
          id: 'legacy',
          hash: hash,
          createdAt: DateTime.utc(2026, 12, 13),
        ),
      );
      drive.snapshots['legacy'] = snapshot;
      final planner = PlannerController(
        BackupTestStorage(const CalendarData()),
      );
      await planner.load();
      final sync = SyncController(
        planner,
        drive,
        preferences: MemorySyncPreferences(),
      );
      await sync.synchronize(resolve: (_) async => null);
      expect(planner.data.tasks.single.title, 'Legacy');
      await sync.synchronize(resolve: (_) async => null);
      expect(sync.error, isNull);
      expect(drive.history.length, 2);
      expect(drive.history.last.parents, ['legacy']);
      sync.dispose();
      planner.dispose();
    },
  );

  test(
    'file backup retains the original snapshot before replacing local data',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'captodo-sync-backup-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final storage = FileCalendarStorage(directory: directory);
      final original = data('Original');
      await storage.save(original);
      await storage.backup(original);
      await storage.save(data('Restored'));
      final files = await Directory('${directory.path}/CAPtodo/backups')
          .list()
          .toList();
      expect(files.length, 1);
      final backed = CalendarData.fromJson(
        jsonDecode(await (files.single as File).readAsString())
            as Map<String, dynamic>,
      );
      expect(backed.tasks.single.title, 'Original');
      expect((await storage.load()).tasks.single.title, 'Restored');
    },
  );

  test(
    'local-only changes append a snapshot; repeated sync makes no extra upload',
    () async {
      final drive = FakeDrive();
      final initial = data('Initial');
      await drive.upload(CloudSnapshot(initial), []);
      final prefs = MemorySyncPreferences()..hash = contentHash(initial);
      final planner = PlannerController(BackupTestStorage(data('Changed')));
      await planner.load();
      final sync = SyncController(planner, drive, preferences: prefs);
      await sync.synchronize(resolve: (_) async => null);
      expect(drive.history.length, 2);
      expect(drive.history.last.parents, ['file-0']);
      await sync.synchronize(resolve: (_) async => null);
      expect(drive.history.length, 2);
      expect(cloudHeads(drive.history).single.id, 'file-1');
      sync.dispose();
      planner.dispose();
    },
  );

  test('conflicts cancel safely or explicitly restore, preserving local delivery receipts', () async {
    final drive = FakeDrive();
    await drive.upload(CloudSnapshot(data('Remote')), []);
    final original = data('Local')
        .copyWith(deliveredReminders: {'local': '2026-12-13'});
    final store = BackupTestStorage(original);
    final planner = PlannerController(store);
    await planner.load();
    final sync = SyncController(
      planner,
      drive,
      preferences: MemorySyncPreferences(),
    );
    await sync.synchronize(resolve: (_) async => null);
    expect(store.data.tasks.single.title, 'Local');
    expect(store.backups, isEmpty);
    await sync.synchronize(
      resolve: (versions) async => SyncResolution.useRemote(versions.first),
    );
    expect(store.data.tasks.single.title, 'Remote');
    expect(store.backups.single.tasks.single.title, 'Local');
    expect(store.data.deliveredReminders, original.deliveredReminders);
    sync.dispose();
    planner.dispose();
  });

  test('concurrent cloud branches are preserved and resolved by an explicit new child snapshot', () async {
    final drive = FakeDrive();
    await drive.upload(CloudSnapshot(data('Base')), []);
    await drive.upload(CloudSnapshot(data('Branch A')), ['file-0']);
    await drive.upload(CloudSnapshot(data('Branch B')), ['file-0']);
    expect(cloudHeads(drive.history).length, 2);
    final planner = PlannerController(BackupTestStorage(data('Local')));
    await planner.load();
    final sync = SyncController(
      planner,
      drive,
      preferences: MemorySyncPreferences(),
    );
    await sync.synchronize(
      resolve: (versions) async {
        expect(versions.length, 2);
        return const SyncResolution.keepLocal();
      },
    );
    expect(drive.history.length, 4);
    expect(drive.history.last.parents.toSet(), {'file-1', 'file-2'});
    expect(cloudHeads(drive.history).single.id, 'file-3');
    // Reverting to an older content hash still makes a valid new head by file ID.
    await drive.upload(CloudSnapshot(data('Base')), ['file-3']);
    expect(cloudHeads(drive.history).single.id, 'file-4');
    await drive.upload(CloudSnapshot(data('Second A')), ['file-4']);
    await drive.upload(CloudSnapshot(data('Second B')), ['file-4']);
    await sync.synchronize(
      resolve: (versions) async => SyncResolution.useRemote(versions.first),
    );
    expect(sync.error, isNull);
    expect(planner.data.tasks.single.title, 'Second B');
    expect(cloudHeads(drive.history).single.id, 'file-7');
    sync.dispose();
    planner.dispose();
  });

  test('local edits during download block replacement without dropping either version', () async {
    final drive = FakeDrive();
    await drive.upload(CloudSnapshot(data('Remote')), []);
    final store = BackupTestStorage(const CalendarData());
    final planner = PlannerController(store);
    await planner.load();
    drive.beforeDownload = () => planner.update(data('New local edit'));
    final sync = SyncController(
      planner,
      drive,
      preferences: MemorySyncPreferences(),
    );
    await sync.synchronize(resolve: (_) async => null);
    expect(sync.error, isNotNull);
    expect(store.data.tasks.single.title, 'New local edit');
    expect(store.backups, isEmpty);
    sync.dispose();
    planner.dispose();
  });

  test('Drive REST uses appDataFolder and immutable multipart creation with checksummed content', () async {
    final snapshot = CloudSnapshot(data('Cloud'));
    final calls = <http.Request>[];
    final session = GoogleAuthSession();
    session.client = MockClient((request) async {
      calls.add(request);
      if (request.method == 'POST') {
        expect(request.url.path, '/upload/drive/v3/files');
        expect(
          request.headers['content-type'],
          startsWith('multipart/related'),
        );
        expect(request.body, contains('appDataFolder'));
        expect(request.body, contains(snapshot.hash));
        expect(request.body, contains('parent0'));
        return http.Response('{"id":"cloud"}', 200);
      }
      if (request.url.queryParameters['alt'] == 'media') {
        return http.Response(snapshot.encode(), 200);
      }
      expect(request.url.queryParameters['spaces'], 'appDataFolder');
      return http.Response(
        jsonEncode({
          'files': [
            {
              'id': 'cloud',
              'createdTime': '2026-12-13T00:00:00Z',
              'appProperties': {'sha256': snapshot.hash, 'parent0': 'previous'},
            },
          ],
        }),
        200,
      );
    });
    final drive = GoogleDriveStore(session: session);
    await drive.upload(snapshot, ['previous']);
    final versions = await drive.versions();
    expect(versions.single.parents, ['previous']);
    expect((await drive.download(versions.single)).hash, snapshot.hash);
    expect(calls.every((request) => request.method != 'PATCH'), isTrue);
    session.dispose();
  });

  test('desktop OAuth rejects a wrong state, uses loopback and S256 PKCE, and exchanges the verified code', () async {
    final flow = DesktopOAuth();
    String? challenge;
    final client = MockClient((request) async {
      final fields = Uri.splitQueryString(request.body);
      expect(fields['code'], 'valid-code');
      expect(fields['redirect_uri'], startsWith('http://127.0.0.1:'));
      final actual = base64Url
          .encode(sha256.convert(ascii.encode(fields['code_verifier']!)).bytes)
          .replaceAll('=', '');
      expect(actual, challenge);
      return http.Response(
        jsonEncode({
          'access_token': 'fake',
          'token_type': 'Bearer',
          'expires_in': 3600,
          'refresh_token': 'fake-refresh',
          'scope': driveScopes.join(' '),
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final credentials = await flow.authorize(
      auth.ClientId('test-id', 'test-secret'),
      driveScopes,
      client,
      launch: (uri) async {
        expect(uri.host, 'accounts.google.com');
        expect(uri.queryParameters['code_challenge_method'], 'S256');
        challenge = uri.queryParameters['code_challenge'];
        final redirect = Uri.parse(uri.queryParameters['redirect_uri']!);
        final browser = HttpClient();
        final wrong = await browser.getUrl(
          redirect.replace(queryParameters: {'state': 'wrong', 'code': 'bad'}),
        );
        final rejected = await wrong.close();
        expect(rejected.statusCode, 400);
        await rejected.drain<void>();
        final correct = await browser.getUrl(
          redirect.replace(
            queryParameters: {
              'state': uri.queryParameters['state']!,
              'code': 'valid-code',
            },
          ),
        );
        final accepted = await correct.close();
        expect(accepted.statusCode, 200);
        await accepted.drain<void>();
        browser.close(force: true);
        return true;
      },
    );
    expect(credentials.refreshToken, 'fake-refresh');
    client.close();
  });

  test('desktop OAuth cancellation releases the callback server', () async {
    final flow = DesktopOAuth();
    final client = MockClient(
      (_) async => throw StateError('No token exchange on cancel'),
    );
    await expectLater(
      flow.authorize(
        auth.ClientId('id'),
        driveScopes,
        client,
        launch: (_) async {
          flow.cancel();
          return true;
        },
      ),
      throwsA(isA<SyncFailure>()),
    );
    client.close();
  });
}
