import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:bm_account/bm_account.dart';
import 'package:bm_api/bm_api.dart';
import 'package:bm_auth/bm_auth.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:bm_leads/bm_leads.dart';
import 'package:bm_listing/bm_listing.dart';
import 'package:bm_plans/bm_plans.dart';
import 'package:bm_post/bm_post.dart';
import 'package:bm_search/bm_search.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/gen/app_l10n.dart';
import 'push.dart';
import 'router.dart';

const int _imageCacheBytes = 48 << 20;
const int _imageCacheEntries = 160;

/// Where the phone keeps the address its push messages are sent to.
const String _pushAddressKey = 'push.address';

/// Starts the app with the given backend wiring. Production and
/// verification builds differ only in the overrides they pass.
Future<void> runBricksMela(List<Override> overrides) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Global error handling (SRS 28.2): an uncaught async error is reported
  // through the framework's handler instead of ending the app. Crash
  // reporting attaches to FlutterError.onError.
  PlatformDispatcher.instance.onError = (error, stack) {
    reportError(error, stack);
    return true;
  };
  BmPerformance.instance.start();
  // Decoded photos are the app's largest memory use. Flutter's default cap
  // (100 MB, 1,000 images) is sized for desktops; this keeps a browsing
  // session smooth on phones with 3 to 4 GB of memory.
  PaintingBinding.instance.imageCache
    ..maximumSizeBytes = _imageCacheBytes
    ..maximumSize = _imageCacheEntries;
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs), ...overrides],
      child: const BricksMelaApp(),
    ),
  );
}

class BricksMelaApp extends ConsumerStatefulWidget {
  const BricksMelaApp({super.key});

  @override
  ConsumerState<BricksMelaApp> createState() => _BricksMelaAppState();
}

class _BricksMelaAppState extends ConsumerState<BricksMelaApp> {
  bool _orientationSet = false;
  final GlobalKey<ScaffoldMessengerState> _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<void>? _sessionEnded;
  PushCoordinator? _push;
  ProviderSubscription<String?>? _signedInUser;

  @override
  void initState() {
    super.initState();
    final source = ref.read(pushSourceProvider);
    if (source != null) {
      final prefs = ref.read(sharedPreferencesProvider);
      final push = _push = PushCoordinator(
        source: source,
        register: (address) => ref.read(apiProvider).account.registerDevice(address),
        saved: prefs.getString(_pushAddressKey),
        save: (address) => unawaited(prefs.setString(_pushAddressKey, address)),
        onReceived: _showPush,
        onOpened: (message, {required launch}) => unawaited(_openPush(message, launch: launch)),
      )..start();
      _signedInUser = ref.listenManual(
        currentUserProvider.select((user) => user?.id),
        (_, id) => id == null ? push.signedOut() : unawaited(push.signedIn()),
        fireImmediately: true,
      );
    }
    // A session can end without the user signing out: a third device signed
    // in, or the account was suspended. Say so, rather than silently showing
    // the guest app (AUTH-05).
    _sessionEnded = ref.read(sessionExpiredProvider).listen((_) {
      final messenger = _messenger.currentState;
      if (messenger == null || !messenger.mounted) return;
      BmToast.showOn(messenger, messenger.context.core.errSessionExpired, tone: BmTone.warning);
    });
  }

  /// A message that arrived while the app is open: Android shows nothing
  /// for it, so the app does.
  void _showPush(PushMessage message) {
    final messenger = _messenger.currentState;
    final text = [message.title, message.body].where((part) => part.isNotEmpty).join('\n');
    if (messenger == null || !messenger.mounted || text.isEmpty) return;
    BmToast.showOn(messenger, text);
  }

  /// Opens the screen a tapped message is about. A tap that started the app
  /// makes that screen the first one, as a link does; a tap while the app
  /// was in the background opens it over the screen the user was on.
  Future<void> _openPush(PushMessage message, {required bool launch}) async {
    final AppUser? user;
    try {
      // The session is restored first, so the screen is chosen for the
      // person the message was sent to.
      user = await ref.read(sessionProvider.future);
    } on Exception {
      return;
    }
    if (!mounted || user == null) return;
    final location = pushLocation(message.data, user.role);
    if (location == null) return;
    final router = ref.read(routerProvider);
    if (launch || pushTabs.contains(location)) {
      router.go(location);
    } else {
      unawaited(router.push(location));
    }
  }

  @override
  void dispose() {
    _sessionEnded?.cancel();
    _signedInUser?.close();
    _push?.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_orientationSet) return;
    _orientationSet = true;
    // Phones are portrait (owner decision, Appendix A); tablets and larger
    // windows rotate freely and use the adaptive layouts.
    final view = View.of(context);
    final shortest = view.physicalSize.shortestSide / view.devicePixelRatio;
    if (shortest > 0 && shortest < BmBreakpoints.medium) {
      unawaited(SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final config = ref.watch(appConfigProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => context.core.appName,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      routerConfig: ref.watch(routerConfigProvider),
      theme: BmTheme.light(),
      darkTheme: BmTheme.dark(),
      themeMode: settings.themeMode,
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        AppL10n.delegate,
        CoreL10n.delegate,
        AuthL10n.delegate,
        ListingL10n.delegate,
        SearchL10n.delegate,
        PlansL10n.delegate,
        PostL10n.delegate,
        LeadsL10n.delegate,
        AccountL10n.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // Text scales with the user's setting up to 200% (SRS 26.3).
        final scaler = MediaQuery.textScalerOf(context).clamp(minScaleFactor: 0.9, maxScaleFactor: 2);
        final content = MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: child ?? const SizedBox.shrink(),
        );
        if (config.forceUpdate) return const _UpdateRequired();
        final banner = config.maintenanceMessage;
        if (banner == null || banner.isEmpty) return content;
        return Column(
          children: [
            Material(
              color: context.bm.warning,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: BmSpace.x4, vertical: BmSpace.x2),
                  child: Text(
                    banner,
                    textAlign: TextAlign.center,
                    style: BmType.label13.copyWith(color: Colors.white),
                  ),
                ),
              ),
            ),
            Expanded(
              child: MediaQuery.removePadding(context: context, removeTop: true, child: content),
            ),
          ],
        );
      },
    );
  }
}

/// Shown when the Super Admin forces an update (security fixes or breaking
/// changes only, section 25.1).
class _UpdateRequired extends StatelessWidget {
  const _UpdateRequired();

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    return Scaffold(
      body: SafeArea(
        child: BmEmptyState(art: BmEmptyArt.lock, title: l.updateTitle, message: l.updateBody),
      ),
    );
  }
}

/// Shown when a build was produced without its API address, so a
/// misconfigured build fails clearly instead of calling the wrong server.
class ConfigMissingApp extends StatelessWidget {
  const ConfigMissingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: BmTheme.light(),
      localizationsDelegates: const [
        AppL10n.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: Builder(
        builder: (context) {
          final l = AppL10n.of(context);
          return Scaffold(
            body: SafeArea(
              child: BmEmptyState(art: BmEmptyArt.error, title: l.configMissingTitle, message: l.configMissingBody),
            ),
          );
        },
      ),
    );
  }
}
