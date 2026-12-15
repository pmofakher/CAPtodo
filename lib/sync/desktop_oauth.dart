import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'cloud_snapshot.dart';

class DesktopOAuth {
  Completer<String>? _code;
  String _random() => base64Url
      .encode(List.generate(32, (_) => Random.secure().nextInt(256)))
      .replaceAll('=', '');

  void cancel() {
    final code = _code;
    if (code != null && !code.isCompleted) {
      code.completeError(const SyncFailure('ورود گوگل لغو شد.'));
    }
  }

  Future<auth.AccessCredentials> authorize(
    auth.ClientId id,
    List<String> scopes,
    http.Client client, {
    Future<bool> Function(Uri)? launch,
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final state = _random();
    final verifier = _random();
    final redirect = Uri.parse(
      'http://127.0.0.1:${server.port}/oauth2/callback',
    );
    final code = Completer<String>();
    _code = code;
    final pending = code.future.timeout(const Duration(minutes: 3));
    pending.ignore();
    final subscription = server.listen((request) async {
      if (request.method != 'GET' ||
          request.uri.path != redirect.path ||
          request.uri.queryParameters['state'] != state) {
        request.response.statusCode = 400;
        await request.response.close().catchError((_) {});
        return;
      }
      request.response.headers
        ..contentType = ContentType.html
        ..set('Cache-Control', 'no-store');
      request.response.write(
        '<!doctype html><meta charset="utf-8"><p>Return to CAP ToDo. You can close this tab.</p>',
      );
      await request.response.close().catchError((_) {});
      if (code.isCompleted) return;
      final value = request.uri.queryParameters['code'];
      if (request.uri.queryParameters.containsKey('error') ||
          value == null ||
          value.isEmpty) {
        code.completeError(const SyncFailure('مجوز ورود گوگل صادر نشد.'));
      } else {
        code.complete(value);
      }
    });
    try {
      final uri = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
        'client_id': id.identifier,
        'redirect_uri': redirect.toString(),
        'response_type': 'code',
        'scope': scopes.join(' '),
        'state': state,
        'access_type': 'offline',
        'prompt': 'consent select_account',
        'code_challenge': base64Url
            .encode(sha256.convert(ascii.encode(verifier)).bytes)
            .replaceAll('=', ''),
        'code_challenge_method': 'S256',
      });
      final opened =
          await (launch ??
              (uri) =>
                  launchUrl(uri, mode: LaunchMode.externalApplication))(uri);
      if (!opened) throw const SyncFailure('مرورگر برای ورود باز نشد.');
      final value = await pending;
      return await auth
          .obtainAccessCredentialsViaCodeExchange(
            client,
            id,
            value,
            redirectUrl: redirect.toString(),
            codeVerifier: verifier,
          )
          .timeout(const Duration(seconds: 40));
    } finally {
      _code = null;
      if (!code.isCompleted) {
        code.completeError(const SyncFailure('ورود پایان یافت.'));
      }
      await server.close(force: true);
      await subscription.cancel();
    }
  }
}
