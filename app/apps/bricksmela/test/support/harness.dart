import 'dart:io';

import 'package:bm_account/bm_account.dart';
import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_plans/bm_plans.dart';
import 'package:bricksmela/app.dart';
import 'package:bricksmela/router.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';

const Size phone = Size(360, 640);
const Size phoneLandscape = Size(640, 360);
const Size tablet = Size(768, 1024);
const Size desktop = Size(1366, 800);

/// Loads the bundled brand fonts so text is measured as it is on a device.
/// Without this the test font is far wider and would report false overflows.
Future<void> loadBrandFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final inter = FontLoader('packages/bm_design/Inter');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    inter.addFont(rootBundle.load('packages/bm_design/assets/fonts/Inter-$weight.ttf'));
  }
  await inter.load();
  final serif = FontLoader('packages/bm_design/CormorantGaramond')
    ..addFont(rootBundle.load('packages/bm_design/assets/fonts/CormorantGaramond-VF.ttf'));
  await serif.load();
}

class TestGateway implements PaymentGateway {
  @override
  List<PaymentChannel> get channels => const [PaymentChannel.googlePlay, PaymentChannel.online];
  @override
  List<String> get onlineGateways => const ['cashfree', 'razorpay'];
  @override
  Future<PaymentOutcome> pay(Order order, AppUser buyer) async => const PaymentCancelled();
  @override
  Future<void> acknowledge(Order order) async {}
}

/// Lets queued work, short animations and debounced requests finish.
Future<void> settle(WidgetTester tester, [int frames = 8]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// Starts the real app (real router, real screens) over [backend].
Future<GoRouter> pumpApp(
  WidgetTester tester,
  FakeBackend backend, {
  Size size = phone,
  double textScale = 1,
  Brightness brightness = Brightness.light,
  bool motion = false,
  List<Override> overrides = const [],
  bool areaChosen = true,
  String? launchLink,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..platformBrightnessTestValue = brightness
    // Decorative motion is off unless a test asks for it, so pumps are
    // deterministic.
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: !motion);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  // A link that starts the app arrives as the platform's first route.
  if (launchLink != null) tester.platformDispatcher.defaultRouteNameTestValue = launchLink;
  // Plugins are not registered in widget tests. The photo disk cache asks for
  // a temporary folder; answer with a fresh one so it behaves as on a phone.
  final temp = Directory.systemTemp.createTempSync('bm_test_');
  addTearDown(() => temp.deleteSync(recursive: true));
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => temp.path,
  );

  // A returning user has chosen a search area (West Bengal); a first launch
  // (areaChosen: false) must choose one before searching.
  SharedPreferences.setMockInitialValues({
    'settings.introSeen': true,
    if (areaChosen)
      'search.area': '{"id":"state:west-bengal","name":"West Bengal","kind":"state","city":"","state":"West Bengal"}',
  });
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      apiProvider.overrideWithValue(backend.api),
      sessionExpiredProvider.overrideWithValue(backend.sessionEnded.stream),
      paymentGatewayProvider.overrideWithValue(TestGateway()),
      appVersionProvider.overrideWithValue('1.0.0+1'),
      contactLauncherProvider.overrideWithValue(backend.launcher),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  addTearDown(backend.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const BricksMelaApp()));
  await settle(tester);
  return container.read(routerProvider);
}

/// Opens [path] and fails with the route and window in the message if the
/// screen threw or overflowed.
Future<void> expectClean(WidgetTester tester, GoRouter router, String path, String window) async {
  router.go(path);
  await settle(tester);
  final error = tester.takeException();
  // The full report names the widget and the source line that overflowed.
  final report = error is FlutterError ? error.toStringDeep() : '';
  expect(error, isNull, reason: '$path at $window $report');
}
