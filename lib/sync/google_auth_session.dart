import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:http/http.dart' as http;

import 'cloud_snapshot.dart';
import 'desktop_oauth.dart';

const driveScopes = [
  'https://www.googleapis.com/auth/drive.appdata',
  'https://www.googleapis.com/auth/userinfo.email',
];

class GoogleAuthSession {
  GoogleAuthSession({FlutterSecureStorage? vault})
    : vault = vault ?? const FlutterSecureStorage();
  final FlutterSecureStorage vault;
  static const desktopId = String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_ID');
  static const desktopSecret = String.fromEnvironment(
    'GOOGLE_DESKTOP_CLIENT_SECRET',
  );
  static const androidServerId = String.fromEnvironment(
    'GOOGLE_ANDROID_SERVER_CLIENT_ID',
  );
  static const iosId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
  static Future<void>? _mobileInitialization;
  http.Client? client;
  http.Client? _desktopBase;
  String? email;
  final _desktopFlow = DesktopOAuth();
  void cancel() => _desktopFlow.cancel();

  bool get mobile => Platform.isAndroid || Platform.isIOS;
  bool get configured => Platform.isAndroid
      ? androidServerId.isNotEmpty
      : Platform.isIOS
      ? iosId.isNotEmpty
      : desktopId.isNotEmpty;

  Future<void> connect() async {
    if (!configured) {
      throw const SyncFailure(
        'ورود گوگل برای این نسخه هنوز پیکربندی نشده است.',
      );
    }
    client?.close();
    _desktopBase?.close();
    client = null;
    email = null;
    if (mobile) {
      await (_mobileInitialization ??= GoogleSignIn.instance.initialize(
        clientId: Platform.isIOS ? iosId : null,
        serverClientId: Platform.isAndroid ? androidServerId : null,
      ));
      final user = await GoogleSignIn.instance.authenticate(
        scopeHint: driveScopes,
      );
      await user.authorizationClient.authorizeScopes(driveScopes);
      client = _MobileClient(user);
      email = user.email;
    } else {
      final id = auth.ClientId(
        desktopId,
        desktopSecret.isEmpty ? null : desktopSecret,
      );
      final saved = await vault.read(key: 'captodo.desktop.oauth');
      auth.AutoRefreshingAuthClient authenticated;
      if (saved != null &&
          (jsonDecode(saved) as Map)['clientId'] == desktopId) {
        final json = jsonDecode(saved) as Map<String, dynamic>;
        authenticated = auth.autoRefreshingClient(
          id,
          auth.AccessCredentials.fromJson(
            json['credentials'] as Map<String, dynamic>,
          ),
          _desktopBase = http.Client(),
        );
      } else {
        final base = http.Client();
        _desktopBase = base;
        try {
          final credentials = await _desktopFlow.authorize(
            id,
            driveScopes,
            base,
          );
          authenticated = auth.autoRefreshingClient(id, credentials, base);
        } catch (_) {
          base.close();
          rethrow;
        }
      }
      try {
        final response = await authenticated
            .get(Uri.parse('https://www.googleapis.com/oauth2/v2/userinfo'))
            .timeout(const Duration(seconds: 30));
        if (response.statusCode != 200) {
          throw const SyncFailure(
            'ورود گوگل معتبر نیست؛ خارج شوید و دوباره وارد شوید.',
          );
        }
        email = (jsonDecode(response.body) as Map)['email'] as String;
        await vault.write(
          key: 'captodo.desktop.oauth',
          value: jsonEncode({
            'clientId': desktopId,
            'credentials': authenticated.credentials.toJson(),
          }),
        );
        client = authenticated;
      } catch (_) {
        authenticated.close();
        _desktopBase?.close();
        await vault.delete(key: 'captodo.desktop.oauth');
        email = null;
        rethrow;
      }
    }
  }

  Future<void> disconnect() async {
    client?.close();
    _desktopBase?.close();
    client = null;
    email = null;
    if (mobile && _mobileInitialization != null) {
      await GoogleSignIn.instance.signOut();
    }
    await vault.delete(key: 'captodo.desktop.oauth');
  }

  void dispose() {
    cancel();
    client?.close();
    _desktopBase?.close();
  }
}

class _MobileClient extends http.BaseClient {
  _MobileClient(this.user);
  final GoogleSignInAccount user;
  final _base = http.Client();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final authorization = await user.authorizationClient.authorizationForScopes(
      driveScopes,
    );
    if (authorization == null) {
      throw const SyncFailure('دسترسی گوگل منقضی شده؛ دوباره وارد شوید.');
    }
    request.headers['Authorization'] = 'Bearer ${authorization.accessToken}';
    return _base.send(request);
  }

  @override
  void close() {
    _base.close();
    super.close();
  }
}
