import 'package:bm_api/bm_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// The smallest phones still in use (320 dp wide) and the most extreme data a
/// server could send, together and at 200% text. No screen may overflow or
/// throw.
const Size smallPhone = Size(320, 568);

const Map<UserRole?, List<String>> _routes = {
  null: ['/welcome', '/role', '/sign-in', '/sign-up/tenant', '/home', '/results', '/l/bm-1', '/account'],
  UserRole.tenant: [
    '/home',
    '/search',
    '/results',
    '/l/bm-1',
    '/favourites',
    '/tagged',
    '/compare?ids=bm-1,bm-2,bm-3',
    '/plans/tenant',
    '/subscription/tenant',
    '/invoices',
    '/account',
    '/account/profile',
    '/account/notifications',
    '/account/help',
  ],
  UserRole.owner: [
    '/dashboard',
    '/listings',
    '/leads',
    '/leads/lead-1',
    '/analytics',
    '/reviews',
    '/post',
    '/post/bm-3',
    '/plans/publisher',
    '/account',
  ],
};

void main() {
  setUpAll(loadBrandFonts);
  tearDown(() => extremeData = false);

  for (final MapEntry(key: role, value: routes) in _routes.entries) {
    final who = role?.name ?? 'guest';
    for (final (label, scale, extreme) in [
      ('320 dp phone', 1.0, false),
      ('320 dp phone, 200% text', 2.0, false),
      ('320 dp phone, extreme data', 1.0, true),
      ('360 dp phone, extreme data, 200% text', 2.0, true),
    ]) {
      testWidgets('$who: $label', (tester) async {
        extremeData = extreme;
        final backend = FakeBackend(role: role);
        if (role == UserRole.tenant) backend.subscribe();
        final size = label.startsWith('360') ? phone : smallPhone;
        final router = await pumpApp(tester, backend, size: size, textScale: scale);
        for (final route in routes) {
          await expectClean(tester, router, route, '$label ($who)');
        }
      });
    }
  }

  testWidgets('an unlocked listing with extreme data, with animations on', (tester) async {
    extremeData = true;
    final backend = FakeBackend(role: UserRole.tenant)..subscribe();
    final router = await pumpApp(tester, backend, size: smallPhone, motion: true);
    for (final route in ['/home', '/results', '/l/bm-1', '/favourites']) {
      router.go(route);
      await settle(tester, 12);
      expect(tester.takeException(), isNull, reason: route);
    }
  });
}
