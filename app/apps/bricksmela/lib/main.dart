import 'dart:math';

import 'package:bm_account/bm_account.dart';
import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_plans/bm_plans.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'firebase.dart';
import 'payments.dart';
import 'push.dart';
import 'response_cache.dart';

/// The Firebase project (App Check and push) comes from
/// android/app/google-services.json, downloaded from the Firebase console.
///
/// Build configuration, supplied with `--dart-define` (never hard-coded):
///
/// * `BM_API_BASE_URL`: the API, e.g. `https://api.bricksmela.com/v1`.
/// * `BM_GOOGLE_SERVER_CLIENT_ID`: OAuth web client ID that the server
///   verifies Google ID tokens against. Google sign-in is hidden without it.
const String _apiBaseUrl = String.fromEnvironment('BM_API_BASE_URL');
const String _googleServerClientId = String.fromEnvironment('BM_GOOGLE_SERVER_CLIENT_ID');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final uri = Uri.tryParse(_apiBaseUrl);
  // Only HTTPS is accepted: tokens and personal data never travel in clear.
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return runApp(const ConfigMissingApp());
  if (!await startFirebase()) return runApp(const ConfigMissingApp());

  final info = await PackageInfo.fromPlatform();
  final version = '${info.version}+${info.buildNumber}';
  final client = ApiClient(
    config: ApiConfig(baseUrl: _apiBaseUrl, clientVersion: version, installId: await _installId()),
    tokens: SecureTokenStore(),
    appCheck: appCheckToken,
    cache: FileResponseCache(getApplicationCacheDirectory),
  );

  await runBricksMela([
    apiProvider.overrideWithValue(createHttpApi(client)),
    sessionExpiredProvider.overrideWithValue(client.sessionExpired),
    paymentGatewayProvider.overrideWithValue(StorePaymentGateway()),
    pushSourceProvider.overrideWithValue(const FirebasePush()),
    appVersionProvider.overrideWithValue(version),
    if (_googleServerClientId.isNotEmpty) googleIdTokenProvider.overrideWithValue(_googleIdToken),
  ]);
}

/// Asks Google for an ID token. The server checks its audience, issuer and
/// expiry; the app never trusts it by itself (AUTH-03).
Future<String?> _googleIdToken() async {
  final google = GoogleSignIn(serverClientId: _googleServerClientId, scopes: const ['email']);
  final account = await google.signIn();
  if (account == null) return null;
  final auth = await account.authentication;
  // Each sign-in asks afresh, so a different Google account can be chosen.
  await google.signOut();
  return auth.idToken;
}

/// The app's random install ID: made once, kept on the phone, never a
/// hardware or advertising identifier (section 24). A storage failure gives a
/// fresh ID for this launch rather than none.
Future<String> _installId() async {
  const key = 'bm.installId';
  String fresh() {
    final random = Random.secure();
    return [for (var i = 0; i < 16; i++) random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
  }

  try {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(key);
    if (stored != null && RegExp(r'^[0-9a-f]{32}$').hasMatch(stored)) return stored;
    final id = fresh();
    await prefs.setString(key, id);
    return id;
  } catch (_) {
    return fresh();
  }
}
