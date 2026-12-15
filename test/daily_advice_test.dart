import 'dart:convert';

import 'package:captodo/planner/public_advice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'daily quote changes at 04:00 Tehran, survives restart and wraps in order',
    () async {
      var now = DateTime.utc(2026, 12, 15, 0, 29, 59);
      var texts = ['first', 'second', 'third'];
      PublicAdvice create() => PublicAdvice(
        cache: false,
        clock: () => now,
        client: MockClient(
          (_) async =>
              http.Response(jsonEncode({'version': 1, 'messages': texts}), 200),
        ),
      );
      final feed = create();
      addTearDown(feed.dispose);
      await feed.refresh();
      expect(feed.currentMessage, 'third');
      now = DateTime.utc(2026, 12, 15, 0, 30);
      feed.updateDailyMessage();
      expect(feed.currentMessage, 'first');
      now = DateTime.utc(2026, 12, 16, 0, 29, 59);
      feed.updateDailyMessage();
      expect(feed.currentMessage, 'first');
      final restarted = create();
      addTearDown(restarted.dispose);
      await restarted.refresh();
      expect(restarted.currentMessage, 'first');
      texts = ['changed', 'second', 'third'];
      await feed.refresh();
      expect(feed.currentMessage, 'first');
      now = DateTime.utc(2026, 12, 16, 0, 30);
      feed.updateDailyMessage();
      expect(feed.currentMessage, 'second');
      now = DateTime.utc(2026, 12, 18, 0, 30);
      feed.updateDailyMessage();
      expect(feed.currentMessage, 'changed');
    },
  );

  testWidgets('open app advances at the boundary without a click', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 12, 16, 0, 29, 59);
    final feed = PublicAdvice(
      cache: false,
      clock: () => now,
      client: MockClient(
        (_) async =>
            http.Response('{"version":1,"messages":["first","second"]}', 200),
      ),
    );
    await feed.refresh();
    expect(feed.currentMessage, 'first');
    var changes = 0;
    feed.addListener(() => changes++);
    now = DateTime.utc(2026, 12, 16, 0, 30);
    await tester.pump(const Duration(seconds: 1));
    expect(feed.currentMessage, 'second');
    expect(changes, 1);
    feed.dispose();
  });
}
