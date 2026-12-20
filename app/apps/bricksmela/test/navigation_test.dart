import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// Every way into the app that a link, a notification or a typed address can
/// produce, for each kind of user: wrong, unknown or malformed addresses must
/// land on a screen (a redirect, 'not found' or a clear message), never on an
/// exception.
final List<String> _badLinks = [
  '/nope',
  '/l',
  '/l/',
  '/l/bm-gone',
  '/l/%00%20..%2F',
  '/l/${'x' * 500}',
  '/plans/xyz',
  '/subscription/xyz',
  '/sign-up/admin',
  '/sign-up/',
  '/account/legal/xyz',
  '/account/tickets/unknown-ticket',
  '/compare',
  '/compare?ids=',
  '/compare?ids=,,,',
  '/compare?ids=bm-1,bm-2,bm-3,bm-4,bm-5',
  '/leads/unknown-lead',
  '/post/unknown-listing',
  '/results?unknown=1',
  '/home?from=//evil.example.com',
  '/home?from=https://evil.example.com',
  '//evil.example.com',
];

/// The screen on top, including one pushed over a tab.
String _at(GoRouter router) => router.state.uri.path;

/// The phone's back button (or gesture), as the system sends it.
Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

void main() {
  setUpAll(loadBrandFonts);

  group('Android back', () {
    testWidgets('on another tab returns to the first tab before it leaves the app', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: UserRole.tenant));
      router.go(BmRoutes.favourites);
      await settle(tester);
      await _back(tester);
      expect(_at(router), BmRoutes.home);
      expect(tester.takeException(), isNull);
    });

    testWidgets('closes a screen opened inside a tab first, then goes to the first tab', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: UserRole.owner));
      router.go(BmRoutes.account);
      await settle(tester);
      unawaited(router.push(BmRoutes.help));
      await settle(tester);
      expect(_at(router), BmRoutes.help);
      await _back(tester);
      expect(_at(router), BmRoutes.account);
      await _back(tester);
      expect(_at(router), BmRoutes.dashboard);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('saving a live listing opened from a link returns to My listings, not a crash', (tester) async {
    final backend = FakeBackend(role: UserRole.owner)..givePublisherPlan();
    backend.publisher.editStatus = ListingStatus.live;
    final router = await pumpApp(tester, backend, size: const Size(420, 900));
    // Opened directly (a notification or a typed link): nothing to go back to.
    router.go(BmRoutes.postEdit('bm-1'));
    await settle(tester);
    expect(router.canPop(), isFalse);
    final save = find.text('Save changes');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(_at(router), BmRoutes.myListings);
  });

  for (final role in <UserRole?>[null, UserRole.tenant, UserRole.owner, UserRole.broker]) {
    testWidgets('bad and unknown links never crash: ${role?.name ?? 'guest'}', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: role));
      for (final path in _badLinks) {
        await expectClean(tester, router, path, 'phone');
      }
    });
  }

  for (final role in <UserRole?>[null, UserRole.tenant]) {
    testWidgets('every legal document opens: ${role?.name ?? 'guest'}', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: role));
      for (final type in LegalDocType.values) {
        await expectClean(tester, router, '/account/legal/${type.name}', role?.name ?? 'guest');
      }
    });
  }

  testWidgets('a material change to the terms shows the accept screen, wherever the user was going (WEB-03)', (
    tester,
  ) async {
    final backend = FakeBackend();
    final base = testUser(UserRole.tenant);
    backend.auth.user = AppUser(
      id: base.id,
      role: base.role,
      email: base.email,
      fullName: base.fullName,
      createdAt: base.createdAt,
      whatsappNumber: base.whatsappNumber,
      whatsappVerified: true,
      pendingLegalVersion: 2,
    );
    final router = await pumpApp(tester, backend);
    for (final path in ['/home', '/l/bm-1', '/plans/tenant', '/account', '/nope']) {
      await expectClean(tester, router, path, 'phone');
      expect(router.routerDelegate.currentConfiguration.uri.path, '/legal-update', reason: path);
    }
    // The documents themselves stay readable before accepting.
    await expectClean(tester, router, '/account/legal/terms', 'phone');
    expect(router.routerDelegate.currentConfiguration.uri.path, '/account/legal/terms');
  });
}
