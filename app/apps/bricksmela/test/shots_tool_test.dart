// Verification tool, not a regression test: renders every screen of the real
// app through the real router and writes PNG screenshots. It runs only when
// BM_SHOTS names an output folder:
//
//   BM_SHOTS=/path/to/out flutter test test/shots_tool_test.dart
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bm_api/bm_api.dart';
import 'package:bm_design/bm_design.dart';
import 'package:bm_plans/bm_plans.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

final String? _out = Platform.environment['BM_SHOTS'];

const Map<String, (Size, double)> _windows = {
  'phone360': (Size(360, 780), 2),
  'small320': (Size(320, 568), 2),
  'tablet768': (Size(768, 1024), 1.5),
  'desktop1366': (Size(1366, 800), 1),
  'landscape780': (Size(780, 360), 2),
};

const Map<String, List<String>> _routes = {
  'guest': [
    '/welcome',
    '/role',
    '/sign-in',
    '/sign-up/tenant',
    '/forgot-password',
    '/home',
    '/results',
    '/l/bm-1',
    '/account',
    '/no-such-screen',
  ],
  'tenant': [
    '/home',
    '/search',
    '/results',
    '/l/bm-1',
    '/favourites',
    '/tagged',
    '/compare?ids=bm-1,bm-2,bm-3',
    '/saved-searches',
    '/plans/tenant',
    '/subscription/tenant',
    '/invoices',
    '/my-roommate-listings',
    '/account',
    '/account/profile',
    '/account/notifications',
    '/account/help',
    '/account/tickets',
    '/account/tickets/BM-T1001',
    '/account/legal/terms',
    '/account/privacy',
  ],
  'tenantsub': ['/home', '/results', '/l/bm-2', '/favourites', '/subscription/tenant'],
  'owner': [
    '/dashboard',
    '/listings',
    '/leads',
    '/leads/lead-1',
    '/analytics',
    '/reviews',
    '/post',
    '/post/bm-3',
    '/plans/publisher',
    '/subscription/publisher',
    '/account',
  ],
};

Future<void> _loadIcons() async {
  final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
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
  final file = File('$_out/$name.png')..createSync(recursive: true);
  file.writeAsBytesSync(bytes!.buffer.asUint8List());
}

/// The screens that have an empty state of their own.
const List<String> _tenantLists = [
  '/results',
  '/favourites',
  '/tagged',
  '/saved-searches',
  '/invoices',
  '/account/tickets',
];
const List<String> _ownerLists = ['/listings', '/leads', '/reviews'];

/// An answer that never arrives: the screen stays in its loading state.
Future<T> _never<T>() => Completer<T>().future;

/// A server that has not answered yet.
FakeBackend _held(UserRole role) => FakeBackend(
  role: role,
  listings: _HeldListings(),
  publisher: _HeldPublisher(),
  billing: _HeldBilling(),
  account: _HeldAccount(),
);

/// An account with nothing in it, and a search that finds nothing.
FakeBackend _empty(UserRole role) => FakeBackend(
  role: role,
  listings: _EmptyListings()..resultCount = 0,
  publisher: _EmptyPublisher(),
  billing: _EmptyBilling(),
  account: _EmptyAccount(),
);

class _HeldListings extends FakeListings {
  @override
  Future<SearchPage> search(
    SearchQuery query, {
    String? cursor,
    GeoPoint? position,
    ReadFrom from = ReadFrom.network,
    Cancel? cancel,
  }) => from == ReadFrom.cache ? super.search(query, from: from) : _never();
  @override
  Future<ListingView> listing(String id) => _never();
  @override
  Future<List<ListingPreview>> favourites({ReadFrom from = ReadFrom.network}) =>
      from == ReadFrom.cache ? super.favourites(from: from) : _never();
  @override
  Future<List<TaggedListing>> tagged() => _never();
  @override
  Future<List<SavedSearch>> savedSearches() => _never();
}

class _HeldPublisher extends FakePublisher {
  @override
  Future<List<PublisherListing>> myListings({ReadFrom from = ReadFrom.network}) =>
      from == ReadFrom.cache ? super.myListings(from: from) : _never();
  @override
  Future<DashboardOverview> overview() => _never();
  @override
  Future<List<Lead>> leads() => _never();
  @override
  Future<List<Review>> reviews() => _never();
  @override
  Future<AnalyticsSeries> analytics({required int days, String? listingId}) => _never();
}

class _HeldBilling extends FakeBilling {
  @override
  Future<List<Invoice>> invoices() => _never();
}

class _HeldAccount extends FakeAccount {
  @override
  Future<List<SupportTicket>> tickets() => _never();
  @override
  Future<List<FaqArticle>> faq({String query = ''}) => _never();
}

class _EmptyListings extends FakeListings {
  @override
  Future<SearchPage> search(
    SearchQuery query, {
    String? cursor,
    GeoPoint? position,
    ReadFrom from = ReadFrom.network,
    Cancel? cancel,
  }) async => from == ReadFrom.cache ? throw const CacheMiss() : const SearchPage(items: [], total: 0);
  @override
  Future<List<ListingPreview>> favourites({ReadFrom from = ReadFrom.network}) async =>
      from == ReadFrom.cache ? throw const CacheMiss() : const [];
  @override
  Future<Set<String>> favouriteIds() async => const {};
  @override
  Future<List<TaggedListing>> tagged() async => const [];
  @override
  Future<List<SavedSearch>> savedSearches() async => const [];
}

class _EmptyPublisher extends FakePublisher {
  @override
  Future<List<PublisherListing>> myListings({ReadFrom from = ReadFrom.network}) async =>
      from == ReadFrom.cache ? throw const CacheMiss() : const [];
  @override
  Future<List<Lead>> leads() async => const [];
  @override
  Future<List<Review>> reviews() async => const [];
}

class _EmptyBilling extends FakeBilling {
  @override
  Future<List<Invoice>> invoices() async => const [];
}

class _EmptyAccount extends FakeAccount {
  @override
  Future<List<SupportTicket>> tickets() async => const [];
}

/// A payment gateway that answers with [result]; null never answers, which
/// holds the checkout on its "paying" screen.
class _Gateway extends TestGateway {
  _Gateway(this.result);

  final PaymentOutcome? result;

  @override
  Future<PaymentOutcome> pay(Order order, AppUser buyer) => switch (result) {
    final PaymentOutcome r => Future.value(r),
    null => Completer<PaymentOutcome>().future,
  };
}

/// Ends a pass: lets the image cache's own 10 s clean-up timer
/// (flutter_cache_manager) run out and restores the shadow debug flag.
Future<void> _finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 11));
  debugDisableShadows = true;
}

String _slug(String route) => route.replaceAll(RegExp('[^a-zA-Z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');

void main() {
  if (_out == null) {
    test('screenshots are written only when BM_SHOTS is set', () {}, skip: 'BM_SHOTS not set');
    return;
  }
  setUpAll(() async {
    await loadBrandFonts();
    await _loadIcons();
  });

  final only = Platform.environment['BM_SHOTS_ONLY'];
  for (final MapEntry(key: window, value: (size, ratio)) in _windows.entries) {
    for (final brightness in Brightness.values) {
      // Dark is captured at the phone size only, to keep the set reviewable.
      if (brightness == Brightness.dark && window != 'phone360') continue;
      for (final MapEntry(key: who, value: routes) in _routes.entries) {
        final group = '${window}_${brightness.name}';
        if (only != null && !group.contains(only)) continue;
        testWidgets('$group $who', (tester) async {
          // Tests draw shadows as solid shapes unless told otherwise.
          debugDisableShadows = false;
          final role = switch (who) {
            'guest' => null,
            'owner' => UserRole.owner,
            _ => UserRole.tenant,
          };
          final backend = FakeBackend(role: role);
          if (who == 'tenantsub') backend.subscribe();
          final router = await pumpApp(tester, backend, size: size, brightness: brightness);
          tester.view
            ..devicePixelRatio = ratio
            ..physicalSize = size * ratio;
          await settle(tester, 2);
          for (final route in routes) {
            router.go(route);
            await settle(tester);
            final error = tester.takeException();
            await _shoot(tester, '$group/${who}_${_slug(route)}');
            if (error != null) debugPrint('SHOT ERROR $group $who $route: $error');
          }
          await _finish(tester);
        });
      }
    }
  }

  // Sheets, large text and the offline state, at the phone size.
  for (final brightness in Brightness.values) {
    final group = 'states_${brightness.name}';
    if (only != null && !group.contains(only)) continue;
    const size = Size(360, 780);

    Future<GoRouter> open(WidgetTester tester, FakeBackend backend, {double textScale = 1}) async {
      debugDisableShadows = false;
      final router = await pumpApp(tester, backend, size: size, brightness: brightness, textScale: textScale);
      tester.view
        ..devicePixelRatio = 2
        ..physicalSize = size * 2;
      await settle(tester, 2);
      return router;
    }

    testWidgets('$group sheets', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant)..subscribe();
      final router = await open(tester, backend);
      Future<void> sheet(String route, Finder opener, String name) async {
        router.go(route);
        await settle(tester);
        if (opener.evaluate().isEmpty) {
          debugPrint('SHOT ERROR $group: nothing to tap for $name');
          return;
        }
        await tester.tap(opener.first);
        await settle(tester);
        await _shoot(tester, '$group/sheet_$name');
        await tester.binding.handlePopRoute();
        await settle(tester);
      }

      await sheet('/results', find.text('Filters'), 'filters');
      await sheet('/results', find.text('Best Match'), 'sort');
      await sheet('/home', find.textContaining('Searching in'), 'area');
      await sheet('/l/bm-2', find.text('I am interested'), 'tag');
      await sheet('/l/bm-2', find.text('Show number'), 'contact');
      await sheet('/account/help', find.text('Open a ticket'), 'ticket');
      await _finish(tester);
    });

    testWidgets('$group text at 200%', (tester) async {
      final router = await open(tester, FakeBackend(role: UserRole.tenant)..subscribe(), textScale: 2);
      for (final route in ['/home', '/results', '/l/bm-2', '/plans/tenant', '/account', '/tagged']) {
        router.go(route);
        await settle(tester);
        final error = tester.takeException();
        await _shoot(tester, '$group/text200_${_slug(route)}');
        if (error != null) debugPrint('SHOT ERROR $group text200 $route: $error');
      }
      await _finish(tester);
    });

    testWidgets('$group search box', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant);
      final router = await open(tester, backend);
      router.go('/search');
      await settle(tester);
      await _shoot(tester, '$group/search_empty_box');
      for (final (name, text) in [('places', 'salt'), ('filters', 'pg for girls in salt lake under 8k')]) {
        await tester.enterText(find.byType(TextField).first, text);
        await settle(tester);
        await _shoot(tester, '$group/search_$name');
      }
      await _finish(tester);
    });

    testWidgets('$group loading and empty', (tester) async {
      for (final (state, role, make, routes) in [
        ('loading', UserRole.tenant, _held, ['/l/bm-1', '/account/help', ..._tenantLists]),
        ('loading', UserRole.owner, _held, ['/dashboard', '/analytics', ..._ownerLists]),
        ('empty', UserRole.tenant, _empty, _tenantLists),
        ('empty', UserRole.owner, _empty, _ownerLists),
      ]) {
        final router = await open(tester, make(role));
        for (final route in routes) {
          router.go(route);
          await settle(tester);
          final error = tester.takeException();
          await _shoot(tester, '$group/${state}_${_slug(route)}');
          if (error != null) debugPrint('SHOT ERROR $group $state $route: $error');
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 11));
      }
      debugDisableShadows = true;
    });

    testWidgets('$group code entry', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant, verified: false);
      backend.billing.refuseNextOnline = const ApiException(ApiErrorCode.numberNotVerified);
      final router = await open(tester, backend);
      router.go('/plans/tenant');
      await settle(tester);
      await tester.ensureVisible(find.text('UPI, cards, net banking, wallets'));
      await tester.tap(find.text('UPI, cards, net banking, wallets'));
      await settle(tester);
      await tester.enterText(
        find.descendant(of: find.widgetWithText(BmTextField, 'Billing PIN code'), matching: find.byType(TextField)),
        '700091',
      );
      await tester.tap(find.text('Pay ₹59'));
      await settle(tester);
      await tester.enterText(
        find.descendant(of: find.widgetWithText(BmTextField, 'WhatsApp number'), matching: find.byType(TextField)),
        '9830012345',
      );
      await tester.tap(find.text('Send code on WhatsApp'));
      await settle(tester);
      final error = tester.takeException();
      await _shoot(tester, '$group/sheet_code_entry');
      if (error != null) debugPrint('SHOT ERROR $group code entry: $error');
      await tester.pumpWidget(const SizedBox.shrink());
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(seconds: 11));
      }
      debugDisableShadows = true;
    });

    testWidgets('$group checkout', (tester) async {
      Future<void> outcome(String name, PaymentOutcome? result, {PaymentState? confirmAs, bool verified = true}) async {
        final backend = FakeBackend(role: UserRole.tenant, verified: verified);
        backend.billing.confirmAs = confirmAs;
        if (!verified) backend.billing.refuseNextOnline = const ApiException(ApiErrorCode.numberNotVerified);
        debugDisableShadows = false;
        final router = await pumpApp(
          tester,
          backend,
          size: size,
          brightness: brightness,
          overrides: [paymentGatewayProvider.overrideWithValue(_Gateway(result))],
        );
        tester.view
          ..devicePixelRatio = 2
          ..physicalSize = size * 2;
        router.go('/plans/tenant');
        await settle(tester);
        if (!verified) {
          await tester.ensureVisible(find.text('UPI, cards, net banking, wallets'));
          await tester.tap(find.text('UPI, cards, net banking, wallets'));
          await settle(tester);
          await tester.enterText(
            find.descendant(of: find.widgetWithText(BmTextField, 'Billing PIN code'), matching: find.byType(TextField)),
            '700091',
          );
        }
        await tester.tap(find.text('Pay ₹59'));
        await settle(tester);
        final error = tester.takeException();
        await _shoot(tester, '$group/checkout_$name');
        if (error != null) debugPrint('SHOT ERROR $group checkout $name: $error');
        // Lets the confirmation poll and the image cache's timer run out.
        await tester.pumpWidget(const SizedBox.shrink());
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(seconds: 11));
        }
      }

      await outcome('cancelled', const PaymentCancelled());
      await outcome('failed', const PaymentFailed());
      await outcome('paying', null);
      await outcome('success', const PaymentCompleted(PaymentProof.online()), confirmAs: PaymentState.success);
      await outcome('verify_number', const PaymentCancelled(), verified: false);
      debugDisableShadows = true;
    });

    testWidgets('$group offline', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant);
      final router = await open(tester, backend);
      // The fake only models the search service being unreachable.
      backend.listings.offline = true;
      for (final route in ['/results']) {
        router.go(route);
        await settle(tester);
        final error = tester.takeException();
        await _shoot(tester, '$group/offline_${_slug(route)}');
        if (error != null) debugPrint('SHOT ERROR $group offline $route: $error');
      }
      await _finish(tester);
    });
  }
}
