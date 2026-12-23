import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// Every screen is opened through the real router at phone, landscape,
/// tablet and desktop sizes, at 200% text and in dark mode. A layout
/// overflow or an exception on any of them fails the test.
const Map<String, Size> _windows = {
  'phone 360x640': phone,
  'phone landscape 640x360': phoneLandscape,
  'tablet 768x1024': tablet,
  'desktop 1366x800': desktop,
};

const List<String> _guestRoutes = [
  '/welcome',
  '/role',
  '/sign-in',
  '/sign-up/tenant',
  '/forgot-password',
  '/home',
  '/results',
  '/l/bm-1',
  '/account',
];

const List<String> _tenantRoutes = [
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
];

const List<String> _ownerRoutes = [
  '/dashboard',
  '/listings',
  '/leads',
  '/leads/lead-1',
  '/leads/lead-2',
  '/analytics',
  '/reviews',
  '/post',
  '/post/bm-3',
  '/plans/publisher',
  '/subscription/publisher',
  '/l/bm-1',
  '/account',
];

void main() {
  setUpAll(loadBrandFonts);

  for (final window in _windows.entries) {
    testWidgets('guest screens lay out cleanly on ${window.key}', (tester) async {
      final router = await pumpApp(tester, FakeBackend(), size: window.value);
      for (final path in _guestRoutes) {
        await expectClean(tester, router, path, window.key);
      }
    });

    testWidgets('tenant screens (free and subscribed) lay out cleanly on ${window.key}', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant);
      final router = await pumpApp(tester, backend, size: window.value);
      for (final path in _tenantRoutes) {
        await expectClean(tester, router, path, window.key);
      }
      // The same listing once a plan unlocks it.
      backend.subscribe();
      router.go('/home');
      await settle(tester);
      await expectClean(tester, router, '/l/bm-2', '${window.key}, unlocked');
    });

    testWidgets('owner screens lay out cleanly on ${window.key}', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: UserRole.owner), size: window.value);
      for (final path in _ownerRoutes) {
        await expectClean(tester, router, path, window.key);
      }
    });
  }

  testWidgets('text scaled to 200% does not break the main screens (SRS 26.3)', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant)..subscribe();
    final router = await pumpApp(tester, backend, size: const Size(360, 740), textScale: 2);
    for (final path in [
      '/home',
      '/results',
      '/l/bm-1',
      '/plans/tenant',
      '/favourites',
      '/tagged',
      '/account',
      '/account/help',
    ]) {
      await expectClean(tester, router, path, '200% text');
    }
  });

  testWidgets('owner screens at 200% text', (tester) async {
    final router = await pumpApp(tester, FakeBackend(role: UserRole.owner), size: const Size(360, 740), textScale: 2);
    for (final path in ['/dashboard', '/listings', '/leads', '/leads/lead-1', '/post', '/analytics']) {
      await expectClean(tester, router, path, '200% text');
    }
  });

  testWidgets('dark theme renders the main screens', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant)..subscribe();
    final router = await pumpApp(tester, backend, brightness: Brightness.dark);
    for (final path in ['/home', '/results', '/l/bm-1', '/plans/tenant', '/account']) {
      await expectClean(tester, router, path, 'dark');
    }
    expect(Theme.of(tester.element(find.byType(Scaffold).first)).brightness, Brightness.dark);
  });

  testWidgets('a listing that is still loading shows its outline and keeps Back', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant, listings: _SlowListings());
    final router = await pumpApp(tester, backend);
    router.go('/results');
    await settle(tester);
    unawaited(router.push('/l/bm-1'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    // The photo block of the outline spans the window; it used to be 0 wide.
    expect(tester.getSize(find.byType(BmSkeleton).first).width, phone.width);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(router.state.uri.path, '/results');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 11));
  });
}

/// A server that never answers for a listing.
class _SlowListings extends FakeListings {
  @override
  Future<ListingView> listing(String id) => Completer<ListingView>().future;
}
