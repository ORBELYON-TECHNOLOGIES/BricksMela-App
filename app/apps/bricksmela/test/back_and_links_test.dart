import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bricksmela/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// What the app tells Android, as Android would see it: each time the app
/// asked to leave (Back with nothing left to close), and whether Flutter
/// handles the next Back itself (what predictive back reads beforehand).
class _System {
  _System(WidgetTester tester) {
    // As on a phone: the app is running, so it keeps Android informed.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      switch (call.method) {
        case 'SystemNavigator.pop':
          exits++;
        case 'SystemNavigator.setFrameworkHandlesBack':
          appHandlesBack = call.arguments as bool;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  }

  int exits = 0;
  bool? appHandlesBack;
}

/// The screen on top, including one pushed over a tab.
String _at(GoRouter router) => router.state.uri.path;

/// The phone's back button (or gesture), as the system sends it.
Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

/// A link arriving while the app runs, as Android delivers it.
Future<void> _arrive(WidgetTester tester, String link) async {
  await _deliver(tester, link);
  await settle(tester);
}

/// The link message alone, without waiting for the app to react.
Future<void> _deliver(WidgetTester tester, String link) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.navigation.name,
    SystemChannels.navigation.codec.encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': link, 'state': null}),
    ),
    (_) {},
  );
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(BricksMelaApp)));

void _signIn(WidgetTester tester, FakeBackend backend, UserRole role) {
  final user = testUser(role);
  backend.auth.user = user;
  _container(tester).read(sessionProvider.notifier).setUser(user);
}

const List<UserRole?> _everyone = [null, UserRole.tenant, UserRole.owner, UserRole.broker];

String _name(UserRole? role) => role?.name ?? 'guest';

List<String> _tabs(UserRole? role) => role == null || role == UserRole.tenant
    ? const [BmRoutes.home, BmRoutes.favourites, BmRoutes.tagged, BmRoutes.account]
    : const [BmRoutes.dashboard, BmRoutes.myListings, BmRoutes.leads, BmRoutes.account];

void main() {
  setUpAll(loadBrandFonts);

  group('a link that starts the app', () {
    testWidgets('a guest opening a sign-in-only link signs in, then lands on it, query and all', (tester) async {
      final backend = FakeBackend()..auth.restoreGate = Completer<void>();
      final router = await pumpApp(tester, backend, launchLink: '/leads?status=fresh');
      // Still starting: the splash waits, remembering the link.
      expect(_at(router), BmRoutes.boot);
      expect(router.state.uri.queryParameters['from'], '/leads?status=fresh');
      backend.auth.restoreGate!.complete();
      await settle(tester);
      // A guest: sign in first, with the link kept (it used to be dropped for Home).
      expect(_at(router), BmRoutes.signIn);
      expect(router.state.uri.queryParameters['from'], '/leads?status=fresh');
      _signIn(tester, backend, UserRole.owner);
      await settle(tester);
      expect(router.state.uri.toString(), '/leads?status=fresh');
      expect(tester.takeException(), isNull);
    });

    // Android passes an App Link as the whole URL (Flutter 3.41.9 engine:
    // FlutterActivityAndFragmentDelegate takes Intent.getData().toString(),
    // at start and in onNewIntent), and the session is always still restoring
    // when it arrives at start.
    for (final role in _everyone) {
      testWidgets('a shared listing App Link that starts the app opens the listing: ${_name(role)}', (tester) async {
        final backend = FakeBackend(role: role)..auth.restoreGate = Completer<void>();
        final router = await pumpApp(tester, backend, launchLink: 'https://bricksmela.com/l/bm-1?ref=share');
        expect(_at(router), BmRoutes.boot);
        backend.auth.restoreGate!.complete();
        await settle(tester);
        expect(router.state.uri.toString(), '/l/bm-1?ref=share');
        await _back(tester);
        expect(_at(router), _tabs(role).first);
      });
    }

    testWidgets('an App Link arriving while the app runs opens the listing', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: UserRole.owner));
      await _arrive(tester, 'https://bricksmela.com/l/bm-1');
      expect(_at(router), '/l/bm-1');
    });

    testWidgets('a full URL to a private screen keeps only the in-app part through sign-in', (tester) async {
      final backend = FakeBackend()..auth.restoreGate = Completer<void>();
      final router = await pumpApp(tester, backend, launchLink: 'https://evil.example.com/leads?status=fresh');
      backend.auth.restoreGate!.complete();
      await settle(tester);
      expect(router.state.uri.queryParameters['from'], '/leads?status=fresh');
      _signIn(tester, backend, UserRole.broker);
      await settle(tester);
      expect(router.state.uri.toString(), '/leads?status=fresh');
    });

    testWidgets('a tenant is never sent to a publisher screen by a link', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: UserRole.tenant), launchLink: '/leads/lead-1');
      expect(_at(router), BmRoutes.home);
    });

    testWidgets('an owner is never sent to a tenant screen by a link', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: UserRole.owner), launchLink: '/compare?ids=bm-1');
      expect(_at(router), BmRoutes.dashboard);
    });

    testWidgets('a link the guest walks away from is forgotten, never reused by the next sign-in', (tester) async {
      final system = _System(tester);
      final backend = FakeBackend();
      final router = await pumpApp(tester, backend, launchLink: '/leads/lead-1');
      expect(_at(router), BmRoutes.signIn);
      // Back from sign-in: home, not out of the app.
      await _back(tester);
      expect(_at(router), BmRoutes.home);
      expect(system.exits, 0);
      _signIn(tester, backend, UserRole.owner);
      await settle(tester);
      expect(_at(router), BmRoutes.dashboard);
    });

    testWidgets('a link arriving while the app runs opens like one that starts it', (tester) async {
      final router = await pumpApp(tester, FakeBackend());
      await _arrive(tester, '/l/bm-1');
      expect(_at(router), '/l/bm-1');
      await _arrive(tester, '/post');
      expect(_at(router), BmRoutes.signIn);
      expect(router.state.uri.queryParameters['from'], '/post');
    });

    for (final role in _everyone) {
      testWidgets('hostile and malformed addresses land safely: ${_name(role)}', (tester) async {
        final router = await pumpApp(tester, FakeBackend(role: role));
        for (final link in [
          '/?from=//evil.example.com',
          '/?from=https://evil.example.com',
          '/sign-in?from=//evil.example.com',
          '/sign-in?from=/%5Cevil.example.com',
          '/sign-in?from=%2F%25',
          '/?from=/sign-in%3Ffrom%3D/sign-in',
          '/leads%2F..%2Fdashboard',
          // Not valid UTF-8 once decoded: used to throw inside go_router.
          '/l/%E0%A4%A',
          '/account/tickets/%E0%A4%A',
          '/sign-in?from=%E0%A4%A',
          '/compare?ids=%E0%A4%A',
        ]) {
          await _arrive(tester, link);
          expect(tester.takeException(), isNull, reason: link);
          // The address shown, including on the 'not found' page.
          final at = router.routerDelegate.currentConfiguration.uri;
          expect(at.host, isEmpty, reason: link);
          // Wherever it lands, the role may be there.
          final access = BmRoutes.accessOf(at.path);
          if (access != null && role != null && at.path != BmRoutes.boot) {
            expect(access.allows(role), isTrue, reason: '$link -> $at');
          }
        }
      });
    }

    for (final link in ['/l/%E0%A4%A', '/sign-in?from=%E0%A4%A']) {
      testWidgets('a malformed link that starts the app opens a screen, not an error: $link', (tester) async {
        final router = await pumpApp(tester, FakeBackend(), launchLink: link);
        expect(tester.takeException(), isNull);
        expect(BmRoutes.accessOf(router.routerDelegate.currentConfiguration.uri.path), isNotNull);
      });
    }

    testWidgets('a malformed link arriving while the app runs is dropped, and the app carries on', (tester) async {
      // Flutter itself drops it: an earlier binding observer's default
      // didPushRouteInformation decodes the whole address before the router
      // is asked, fails, and the platform channel answers Android with an
      // error. Nothing to fix in the app; this records that it stays put.
      final router = await pumpApp(tester, FakeBackend(role: UserRole.tenant));
      router.go(BmRoutes.account);
      await settle(tester);
      await _arrive(tester, '/l/%E0%A4%A');
      expect(tester.takeException(), isNull);
      expect(_at(router), BmRoutes.account);
    });
  });

  group('Android back', () {
    for (final role in _everyone) {
      testWidgets('a screen opened from a link goes home, then the app leaves: ${_name(role)}', (tester) async {
        final system = _System(tester);
        final publisher = role == UserRole.owner || role == UserRole.broker;
        final link = publisher ? BmRoutes.lead('lead-1') : BmRoutes.listing('bm-1');
        final router = await pumpApp(tester, FakeBackend(role: role), launchLink: link);
        expect(_at(router), link);
        expect(router.canPop(), isFalse, reason: 'nothing is under a screen opened from a link');
        // Predictive back must know beforehand that the app takes this Back.
        expect(system.appHandlesBack, isTrue);
        await _back(tester);
        expect(_at(router), _tabs(role).first);
        expect(system.exits, 0);
        expect(system.appHandlesBack, isFalse);
        await _back(tester);
        expect(system.exits, 1);
        expect(_at(router), _tabs(role).first);
        expect(tester.takeException(), isNull);
      });

      testWidgets('every tab returns to the first one, which leaves the app, with no second Home: ${_name(role)}', (
        tester,
      ) async {
        final system = _System(tester);
        final router = await pumpApp(tester, FakeBackend(role: role));
        final tabs = _tabs(role);
        for (final tab in tabs.skip(1)) {
          router.go(tab);
          await settle(tester);
          expect(system.appHandlesBack, isTrue, reason: tab);
          await _back(tester);
          expect(_at(router), tabs.first, reason: tab);
          expect(system.exits, 0, reason: tab);
        }
        await _back(tester);
        expect(system.exits, 1);
      });

      testWidgets('nested screen, tab, first tab, out: ${_name(role)}', (tester) async {
        final system = _System(tester);
        final router = await pumpApp(tester, FakeBackend(role: role));
        router.go(BmRoutes.account);
        await settle(tester);
        unawaited(router.push(BmRoutes.legal(LegalDocType.terms)));
        await settle(tester);
        unawaited(router.push(BmRoutes.legal(LegalDocType.privacy)));
        await settle(tester);
        for (final expected in [BmRoutes.legal(LegalDocType.terms), BmRoutes.account, _tabs(role).first]) {
          await _back(tester);
          expect(_at(router), expected);
        }
        expect(system.exits, 0);
        await _back(tester);
        expect(system.exits, 1);
      });
    }

    testWidgets('a dialog or sheet closes first, on the home screen too', (tester) async {
      final system = _System(tester);
      final router = await pumpApp(tester, FakeBackend(role: UserRole.tenant));
      final context = router.routerDelegate.navigatorKey.currentContext!;
      unawaited(
        showDialog<void>(
          context: context,
          builder: (_) => const AlertDialog(content: Text('Dialog')),
        ),
      );
      await settle(tester);
      expect(system.appHandlesBack, isTrue);
      await _back(tester);
      expect(find.text('Dialog'), findsNothing);
      unawaited(showModalBottomSheet<void>(context: context, builder: (_) => const Text('Sheet')));
      await settle(tester);
      await _back(tester);
      expect(find.text('Sheet'), findsNothing);
      expect(_at(router), BmRoutes.home);
      expect(system.exits, 0);
      await _back(tester);
      expect(system.exits, 1);
    });

    testWidgets('rapid presses and much tab switching never stack screens or crash', (tester) async {
      final system = _System(tester);
      final router = await pumpApp(tester, FakeBackend(role: UserRole.tenant));
      for (var i = 0; i < 40; i++) {
        router.go(_tabs(UserRole.tenant)[i % 4]);
        await tester.pump();
      }
      await settle(tester);
      router.go(BmRoutes.favourites);
      await settle(tester);
      unawaited(router.push(BmRoutes.savedSearches));
      await settle(tester);
      // Four presses as fast as Android delivers them: each is its own
      // platform message, so a frame can run between them. (Several Back
      // events handled before any frame at all are not something a person
      // can produce; go_router then lets the pop that is finishing win.)
      for (var i = 0; i < 4; i++) {
        unawaited(tester.binding.handlePopRoute());
        await tester.pump();
      }
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(_at(router), BmRoutes.home);
      expect(router.canPop(), isFalse);
      final before = system.exits;
      await _back(tester);
      expect(system.exits, before + 1);
    });

    testWidgets('plans opened from a link go home on Back, like their close button', (tester) async {
      final system = _System(tester);
      final router = await pumpApp(tester, FakeBackend(role: UserRole.tenant), launchLink: '/plans/tenant');
      expect(_at(router), '/plans/tenant');
      await _back(tester);
      expect(_at(router), BmRoutes.home);
      expect(system.exits, 0);
    });

    testWidgets('a draft opened from a link goes home on Back and keeps what was typed', (tester) async {
      final backend = FakeBackend(role: UserRole.owner)..givePublisherPlan();
      final router = await pumpApp(tester, backend, launchLink: BmRoutes.postEdit('bm-1'), size: const Size(420, 900));
      expect(_at(router), '/post/bm-1');
      await _back(tester);
      expect(_at(router), BmRoutes.dashboard);
      expect(tester.takeException(), isNull);
    });
  });

  group('sign-in boundaries', () {
    testWidgets('after signing out, private screens ask to sign in again', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant);
      final router = await pumpApp(tester, backend);
      router.go(BmRoutes.account);
      await settle(tester);
      await _container(tester).read(sessionProvider.notifier).signOut();
      await settle(tester);
      expect(_at(router), BmRoutes.account);
      for (final private in [
        BmRoutes.profile,
        BmRoutes.compareOf(['bm-1']),
        BmRoutes.invoices,
      ]) {
        router.go(private);
        await settle(tester);
        expect(_at(router), BmRoutes.signIn, reason: private);
      }
    });

    testWidgets('a role change leaves screens the new role may not open', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant);
      final router = await pumpApp(tester, backend);
      router.go(BmRoutes.compareOf(['bm-1', 'bm-2']));
      await settle(tester);
      expect(_at(router), BmRoutes.compare);
      _signIn(tester, backend, UserRole.owner);
      await settle(tester);
      expect(_at(router), BmRoutes.dashboard);
      expect(router.canPop(), isFalse);
    });
  });

  group('route table', () {
    testWidgets('every URL builder opens a screen the router declares, and is in the matrix', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: UserRole.tenant));
      final urls = [
        BmRoutes.boot, BmRoutes.welcome, BmRoutes.role, BmRoutes.signIn, BmRoutes.forgotPassword, //
        BmRoutes.legalUpdate, for (final r in UserRole.values) BmRoutes.signUp(r),
        BmRoutes.home, BmRoutes.favourites, BmRoutes.tagged, BmRoutes.dashboard, BmRoutes.myListings,
        BmRoutes.leads, BmRoutes.account, BmRoutes.search, BmRoutes.results, BmRoutes.compare,
        BmRoutes.compareOf(['bm-1', 'bm 2']), BmRoutes.savedSearches, BmRoutes.listing('bm-1'),
        BmRoutes.listing('a/b c'),
        for (final a in PlanAudience.values) ...[BmRoutes.plans(a), BmRoutes.subscription(a)],
        BmRoutes.invoices, BmRoutes.postNew, BmRoutes.postEdit('bm-1'), BmRoutes.lead('lead/1'),
        BmRoutes.analytics, BmRoutes.reviews, BmRoutes.roommateListings, BmRoutes.profile,
        BmRoutes.notifications, BmRoutes.help, BmRoutes.tickets, BmRoutes.ticket('t-1'),
        for (final t in LegalDocType.values) BmRoutes.legal(t), BmRoutes.privacy,
      ];
      for (final url in urls) {
        final uri = Uri.parse(url);
        expect(router.configuration.findMatch(uri).isError, isFalse, reason: url);
        expect(BmRoutes.accessOf(uri.path), isNotNull, reason: url);
      }
      // IDs with reserved characters arrive at the screen unchanged.
      expect(router.configuration.findMatch(Uri.parse(BmRoutes.lead('lead/1'))).pathParameters['id'], 'lead/1');
      expect(Uri.parse(BmRoutes.compareOf(['bm-1', 'bm 2'])).queryParameters['ids'], 'bm-1,bm 2');
    });

    testWidgets('every route the router declares has a row in the matrix', (tester) async {
      final router = await pumpApp(tester, FakeBackend());
      final paths = <String>[];
      void walk(List<RouteBase> routes, String parent) {
        for (final route in routes) {
          var at = parent;
          if (route is GoRoute) {
            at = route.path.startsWith('/') ? route.path : '${parent == '/' ? '' : parent}/${route.path}';
            paths.add(at);
          }
          walk(route.routes, at);
          if (route is StatefulShellRoute) {
            for (final branch in route.branches) {
              walk(branch.routes, at);
            }
          }
        }
      }

      walk(router.configuration.routes, '');
      expect(paths, hasLength(greaterThan(30)));
      for (final pattern in paths) {
        // Plans and subscriptions are listed per audience.
        final values = pattern.contains(':audience') ? PlanAudience.values.map((a) => a.name) : const ['x'];
        for (final value in values) {
          final path = pattern.replaceAll(RegExp(r':\w+'), value);
          expect(BmRoutes.accessOf(path), isNotNull, reason: '$pattern ($path)');
        }
      }
    });
  });

  group('session loss, app lifecycle and races', () {
    for (final role in UserRole.values) {
      testWidgets('a session that ends deep in a stack leaves nothing private underneath: ${role.name}', (
        tester,
      ) async {
        final system = _System(tester);
        final backend = FakeBackend(role: role);
        final router = await pumpApp(tester, backend);
        router.go(BmRoutes.account);
        await settle(tester);
        unawaited(router.push(BmRoutes.profile));
        await settle(tester);
        unawaited(router.push(BmRoutes.tickets));
        await settle(tester);
        // The server refuses the stored session (signed out elsewhere, expired).
        backend.auth.user = null;
        backend.sessionEnded.add(null);
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(_at(router), BmRoutes.signIn);
        expect(router.state.uri.queryParameters['from'], BmRoutes.tickets);
        // Nothing of the old stack is left to go back to.
        expect(router.canPop(), isFalse);
        expect(find.byType(BackButton), findsNothing);
        await _back(tester);
        expect(_at(router), BmRoutes.home);
        expect(system.exits, 0);
        await _back(tester);
        expect(system.exits, 1);
      });
    }

    testWidgets('signing up from pushed screens still returns to where the guest was heading', (tester) async {
      final backend = FakeBackend();
      final router = await pumpApp(tester, backend, launchLink: '/leads?status=fresh');
      expect(_at(router), BmRoutes.signIn);
      unawaited(router.push(BmRoutes.role));
      await settle(tester);
      unawaited(router.push(BmRoutes.signUp(UserRole.owner)));
      await settle(tester);
      _signIn(tester, backend, UserRole.owner);
      await settle(tester);
      expect(router.state.uri.toString(), '/leads?status=fresh');
      expect(router.canPop(), isFalse);
    });

    testWidgets('signing in over a public screen keeps it; a private one under a public one is dropped', (
      tester,
    ) async {
      final backend = FakeBackend();
      final router = await pumpApp(tester, backend);
      unawaited(router.push(BmRoutes.listing('bm-1')));
      await settle(tester);
      _signIn(tester, backend, UserRole.tenant);
      await settle(tester);
      // Still on the listing, with Home under it.
      expect(_at(router), BmRoutes.listing('bm-1'));
      expect(router.canPop(), isTrue);
      // Profile (private), then a public listing on top; the session ends.
      router.go(BmRoutes.account);
      await settle(tester);
      unawaited(router.push(BmRoutes.profile));
      await settle(tester);
      unawaited(router.push(BmRoutes.listing('bm-2')));
      await settle(tester);
      backend.auth.user = null;
      backend.sessionEnded.add(null);
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(_at(router), BmRoutes.listing('bm-2'));
      expect(router.canPop(), isFalse, reason: 'the profile must not be underneath');
      await _back(tester);
      expect(_at(router), BmRoutes.home);
    });

    testWidgets('a dialog open when the session ends is closed with the screen under it', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant);
      final router = await pumpApp(tester, backend);
      unawaited(router.push(BmRoutes.profile));
      await settle(tester);
      final context = router.routerDelegate.navigatorKey.currentContext!;
      unawaited(
        showDialog<void>(
          context: context,
          builder: (_) => const AlertDialog(content: Text('Private')),
        ),
      );
      await settle(tester);
      expect(find.text('Private'), findsOneWidget);
      backend.auth.user = null;
      backend.sessionEnded.add(null);
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Private'), findsNothing);
      expect(_at(router), BmRoutes.signIn);
    });

    testWidgets('leaving the app and coming back keeps the stack and Back working', (tester) async {
      final system = _System(tester);
      final router = await pumpApp(tester, FakeBackend(role: UserRole.owner));
      router.go(BmRoutes.leads);
      await settle(tester);
      unawaited(router.push(BmRoutes.lead('lead-1')));
      await settle(tester);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pump();
      }
      await settle(tester);
      expect(_at(router), BmRoutes.lead('lead-1'));
      for (final expected in [BmRoutes.leads, BmRoutes.dashboard]) {
        await _back(tester);
        expect(_at(router), expected);
      }
      expect(system.exits, 0);
      await _back(tester);
      expect(system.exits, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('several navigations in one frame end on the last one, once', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: UserRole.tenant));
      router
        ..go(BmRoutes.favourites)
        ..go(BmRoutes.account)
        ..go(BmRoutes.tagged);
      unawaited(router.push(BmRoutes.help));
      router.go(BmRoutes.account);
      unawaited(router.push(BmRoutes.profile));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(_at(router), BmRoutes.profile);
      router.pop();
      await settle(tester);
      expect(_at(router), BmRoutes.account);
      expect(router.canPop(), isFalse);
    });

    testWidgets('a link, a Back press and a sign-out arriving together do not crash', (tester) async {
      final backend = FakeBackend(role: UserRole.owner);
      final router = await pumpApp(tester, backend);
      unawaited(router.push(BmRoutes.lead('lead-1')));
      await tester.pump();
      unawaited(tester.binding.handlePopRoute());
      unawaited(_deliver(tester, 'https://bricksmela.com/l/bm-1'));
      backend.auth.user = null;
      backend.sessionEnded.add(null);
      await settle(tester);
      expect(tester.takeException(), isNull);
      // A guest now: only a public screen can be showing.
      expect(BmRoutes.accessOf(_at(router))!.guests, isTrue);
    });

    testWidgets('the router is released with its provider', (tester) async {
      final router = await pumpApp(tester, FakeBackend());
      final container = _container(tester);
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      // A disposed router refuses new listeners (it used to stay registered
      // with the platform for links).
      expect(() => router.routerDelegate.addListener(() {}), throwsFlutterError);
    });
  });
}
