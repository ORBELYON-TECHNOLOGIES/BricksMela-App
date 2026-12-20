import 'dart:convert';

import 'package:bm_api/bm_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

/// Session tokens in the device's secure storage (Android Keystore-backed).
/// Never in preferences, logs or analytics (AUTH-05).
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage, this.key = 'bm.session'})
    : _storage = storage ?? const FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));

  final FlutterSecureStorage _storage;
  final String key;
  AuthTokens? _cache;
  bool _loaded = false;

  @override
  Future<AuthTokens?> read() async {
    if (_loaded) return _cache;
    _loaded = true;
    try {
      final raw = await _storage.read(key: key);
      if (raw != null) _cache = ApiClient.tokensFromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
    } on Exception {
      // Unreadable or corrupted storage is treated as signed out.
      _cache = null;
    }
    return _cache;
  }

  @override
  Future<void> write(AuthTokens tokens) async {
    _cache = tokens;
    _loaded = true;
    await _storage.write(
      key: key,
      value: jsonEncode({'accessToken': tokens.accessToken, 'refreshToken': tokens.refreshToken}),
    );
  }

  @override
  Future<void> clear() async {
    _cache = null;
    _loaded = true;
    await _storage.delete(key: key);
  }
}

/// Android FLAG_SECURE (AUTH-11): screenshots and recordings of the
/// revealed-number, leads and checkout screens are black, and the content
/// is hidden in the app switcher. Set on entry and cleared on exit.
abstract final class SecureScreen {
  static const MethodChannel _channel = MethodChannel('com.bricksmela/secure_screen');
  static int _holders = 0;

  static Future<void> _apply(bool enabled) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>(enabled ? 'enable' : 'disable');
    } on PlatformException {
      // Server access control stays the primary protection.
    } on MissingPluginException {
      // Not running inside the Android host (tests).
    }
  }

  static void acquire() {
    if (_holders++ == 0) _apply(true);
  }

  static void release() {
    if (_holders > 0 && --_holders == 0) _apply(false);
  }
}

/// Wraps a screen that shows numbers or payment details.
class SecureScreenScope extends StatefulWidget {
  const SecureScreenScope({super.key, required this.child});

  final Widget child;

  @override
  State<SecureScreenScope> createState() => _SecureScreenScopeState();
}

class _SecureScreenScopeState extends State<SecureScreenScope> {
  @override
  void initState() {
    super.initState();
    SecureScreen.acquire();
  }

  @override
  void dispose() {
    SecureScreen.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Contact is by phone call and WhatsApp only; there is no in-app chat (BR-20).
class ContactLauncher {
  const ContactLauncher();

  static const String _countryCode = '91';

  /// Opens the dialler. Returns false when the device cannot place calls.
  Future<bool> call(String number) => _open(Uri(scheme: 'tel', path: '+$_countryCode$number'));

  /// Opens WhatsApp with a pre-filled message naming the listing; falls back
  /// to the browser when WhatsApp is not installed (ACCESS-03).
  Future<bool> whatsApp(String number, {String message = ''}) =>
      _open(Uri.https('wa.me', '/$_countryCode$number', message.isEmpty ? null : {'text': message}));

  Future<bool> email(String address) => _open(Uri(scheme: 'mailto', path: address));

  /// Opens an HTTPS link (a document or page) in the browser.
  Future<bool> open(Uri uri) => uri.scheme == 'https' ? _open(uri) : Future.value(false);

  Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  }
}

final contactLauncherProvider = Provider<ContactLauncher>((ref) => const ContactLauncher());

/// Returns a Google ID token for sign-in, or null if the user cancelled.
/// The token is verified by the server (audience, issuer, expiry).
typedef GoogleIdTokenProvider = Future<String?> Function();

/// Null until Google sign-in is configured for the build; the Google button
/// is then hidden rather than shown broken.
final googleIdTokenProvider = Provider<GoogleIdTokenProvider?>((ref) => null);
