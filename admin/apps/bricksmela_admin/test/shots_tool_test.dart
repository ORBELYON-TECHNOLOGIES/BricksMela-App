// Design-review tool, not a behaviour test. Renders every screen of the staff
// panel through its real router, fed by the recorded server answers in
// test/fixtures/admin_api.json, and writes PNG screenshots when the
// environment variable BM_SHOTS names an output folder:
//
//   BM_SHOTS=/path/to/out flutter test test/shots_tool_test.dart
//
// Without BM_SHOTS it registers one skipped test, so the normal suite is
// unaffected. Network images do not load under `flutter test`.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bm_api/bm_api.dart';
import 'package:bricksmela_admin/api.dart';
import 'package:bricksmela_admin/app.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final String? _out = Platform.environment['BM_SHOTS'];

final Map<String, dynamic> _fixtures =
    jsonDecode(File('test/fixtures/admin_api.json').readAsStringSync()) as Map<String, dynamic>;

final _id = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');

/// Serves the recorded answers, as test/api_contract_test.dart does.
class _Server implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    var path = o.uri.path.replaceFirst('/admin/v1', '');
    path = path.split('/').map((s) => _id.hasMatch(s) ? '{id}' : s).join('/');
    path = path.replaceFirst(RegExp(r'^/content/word-lists/\w+$'), '/content/word-lists/{kind}');
    final recorded = _fixtures['${o.method} $path'];
    const json = {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    };
    if (recorded == null) {
      if (o.method == 'GET') return ResponseBody.fromString('{"error":{"code":"NOT_FOUND"}}', 404, headers: json);
      return ResponseBody.fromString('', 204);
    }
    return ResponseBody.fromString(jsonEncode(recorded), 200, headers: json);
  }

  @override
  void close({bool force = false}) {}
}

class _Tokens implements TokenStore {
  AuthTokens? value = const AuthTokens(accessToken: 'a', refreshToken: 'r');
  @override
  Future<AuthTokens?> read() async => value;
  @override
  Future<void> write(AuthTokens tokens) async => value = tokens;
  @override
  Future<void> clear() async => value = null;
}

const Map<String, (Size, double)> _windows = {
  'phone420': (Size(420, 900), 2),
  'tablet768': (Size(768, 1024), 1.5),
  'desktop1366': (Size(1366, 800), 1),
};

const List<String> _routes = [
  AdminRoutes.dashboard,
  AdminRoutes.costs,
  AdminRoutes.searchGaps,
  AdminRoutes.traffic,
  AdminRoutes.moderation,
  '/moderation/00000000-0000-4000-8000-000000000001',
  '/moderation/00000000-0000-4000-8000-000000000001?tab=photos',
  AdminRoutes.users,
  AdminRoutes.tickets,
  AdminRoutes.refunds,
  AdminRoutes.prices,
  AdminRoutes.promoCodes,
  AdminRoutes.settings,
  AdminRoutes.staff,
  AdminRoutes.audit,
  AdminRoutes.content,
  '/no-such-screen',
];

Future<void> _loadFonts() async {
  final inter = FontLoader('packages/bm_design/Inter');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    inter.addFont(rootBundle.load('packages/bm_design/assets/fonts/Inter-$weight.ttf'));
  }
  await inter.load();
  await (FontLoader(
    'packages/bm_design/CormorantGaramond',
  )..addFont(rootBundle.load('packages/bm_design/assets/fonts/CormorantGaramond-VF.ttf'))).load();
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _shoot(WidgetTester tester, String name) async {
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  late final ByteData? bytes;
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(view.paintBounds);
    bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
  });
  File('$_out/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

String _slug(String route) => route.replaceAll(RegExp('[^a-zA-Z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');

void main() {
  if (_out == null) {
    test('screenshots are written only when BM_SHOTS is set', () {}, skip: 'BM_SHOTS not set');
    return;
  }
  setUpAll(_loadFonts);

  for (final MapEntry(key: window, value: (size, ratio)) in _windows.entries) {
    for (final brightness in [Brightness.light, if (window == 'phone420') Brightness.dark]) {
      testWidgets('$window ${brightness.name}', (tester) async {
        // Real shadows in the pictures; restored before the test's own checks.
        debugDisableShadows = false;
        tester.view.devicePixelRatio = ratio;
        tester.view.physicalSize = size * ratio;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        final tokens = _Tokens();
        final dio = Dio(BaseOptions(baseUrl: 'https://api.test/admin/v1', validateStatus: (_) => true))
          ..httpClientAdapter = _Server();
        final client = ApiClient(
          config: const ApiConfig(baseUrl: 'https://api.test/admin/v1', clientVersion: 'shots'),
          tokens: tokens,
          dio: dio,
        );
        final container = ProviderContainer(overrides: [adminApiProvider.overrideWithValue(HttpAdminApi(client))]);
        addTearDown(container.dispose);
        await tester.runAsync(() async {
          await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const AdminApp()));
          await Future<void>.delayed(const Duration(milliseconds: 200));
        });
        await _settle(tester);

        for (final route in _routes) {
          container.read(adminRouterProvider).go(route);
          // The recorded answers arrive through real futures.
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
          await _settle(tester);
          await _shoot(tester, '${window}_${brightness.name}/${_slug(route)}');
        }
        // Changing the password, then signed out: the sign-in screen.
        container.read(adminRouterProvider).go(AdminRoutes.password);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
        await _settle(tester);
        await _shoot(tester, '${window}_${brightness.name}/password');
        tokens.value = null;
        container.invalidate(adminApiProvider);
        await tester.pumpWidget(const SizedBox.shrink());
        await _settle(tester);
        final signedOut = ProviderContainer(
          overrides: [
            adminApiProvider.overrideWithValue(
              HttpAdminApi(
                ApiClient(
                  config: const ApiConfig(baseUrl: 'https://api.test/admin/v1', clientVersion: 'shots'),
                  tokens: tokens,
                  dio: dio,
                ),
              ),
            ),
          ],
        );
        addTearDown(signedOut.dispose);
        await tester.runAsync(() async {
          await tester.pumpWidget(UncontrolledProviderScope(container: signedOut, child: const AdminApp()));
          await Future<void>.delayed(const Duration(milliseconds: 200));
        });
        await _settle(tester);
        await _shoot(tester, '${window}_${brightness.name}/login');
        await tester.pumpWidget(const SizedBox.shrink());
        await _settle(tester);
        debugDisableShadows = true;
      });
    }
  }
}
