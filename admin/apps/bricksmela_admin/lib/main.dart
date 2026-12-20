import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart' show SecureTokenStore;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'api.dart';
import 'app.dart';

/// The staff API, e.g. `https://api.bricksmela.com/admin/v1`, supplied with
/// `--dart-define=BM_ADMIN_API_BASE_URL=...`. It uses a separate token
/// audience from the public app (section 25.1), and the web panel is served
/// behind Cloudflare Access (ADMIN-01).
const String _apiBaseUrl = String.fromEnvironment('BM_ADMIN_API_BASE_URL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final uri = Uri.tryParse(_apiBaseUrl);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return runApp(const AdminConfigMissing());

  final info = await PackageInfo.fromPlatform();
  final client = ApiClient(
    config: ApiConfig(baseUrl: _apiBaseUrl, clientVersion: '${info.version}+${info.buildNumber}'),
    // Staff tokens are stored apart from any public-app session.
    tokens: SecureTokenStore(key: 'bm.staff.session'),
  );
  runApp(
    ProviderScope(
      overrides: [
        adminApiProvider.overrideWithValue(HttpAdminApi(client)),
        staffSessionExpiredProvider.overrideWithValue(client.sessionExpired),
      ],
      child: const AdminApp(),
    ),
  );
}
