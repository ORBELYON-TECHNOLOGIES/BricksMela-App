// Flutter's accessibility guidelines, run on every main screen through the
// real router, in light and dark at a 360 dp phone:
//  - every tappable control has a name a screen reader can speak;
//  - touch targets are at least 48 x 48 dp (Android's guideline, stricter
//    than the 24 dp of WCAG 2.2 AA).
//
// Text contrast is not checked from pixels here. Flutter's
// `textContrastGuideline` reads a 1x raster: it reports thin 13 px text by
// its anti-aliased edge colour and text on a gradient by two shades of the
// gradient, so it fails pairs that measure 7:1 and more. Contrast is held
// by `packages/bm_design/test/contrast_test.dart`, which computes every
// token pair the components draw.
import 'package:bm_api/bm_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

const Map<String, List<String>> _routes = {
  'guest': ['/welcome', '/role', '/sign-in', '/sign-up/tenant', '/forgot-password', '/home', '/results', '/l/bm-1'],
  'tenant': [
    '/home',
    '/results',
    '/l/bm-1',
    '/favourites',
    '/tagged',
    '/saved-searches',
    '/plans/tenant',
    '/subscription/tenant',
    '/invoices',
    '/account',
    '/account/profile',
    '/account/notifications',
    '/account/help',
    '/account/tickets',
    '/account/privacy',
  ],
  'tenantsub': ['/l/bm-2'],
  'owner': [
    '/dashboard',
    '/listings',
    '/leads',
    '/leads/lead-1',
    '/analytics',
    '/reviews',
    '/post',
    '/plans/publisher',
    '/account',
  ],
};

/// Findings that are known and not yet fixed, as (guideline, route). None at
/// present: the home area pill and the saved-search card were fixed in
/// `packages/bm_search`.
const Set<(String, String)> _open = {};

void main() {
  setUpAll(loadBrandFonts);

  for (final brightness in Brightness.values) {
    for (final MapEntry(key: who, value: routes) in _routes.entries) {
      testWidgets('${brightness.name}: $who screens meet the accessibility guidelines', (tester) async {
        final handle = tester.ensureSemantics();
        final role = switch (who) {
          'guest' => null,
          'owner' => UserRole.owner,
          _ => UserRole.tenant,
        };
        final backend = FakeBackend(role: role);
        if (who == 'tenantsub') backend.subscribe();
        final router = await pumpApp(tester, backend, size: const Size(360, 780), brightness: brightness);
        // Sharper than the harness's 1x, so thin text is not judged by its
        // anti-aliased edge pixels.
        tester.view
          ..devicePixelRatio = 3
          ..physicalSize = const Size(360, 780) * 3;
        for (final route in routes) {
          router.go(route);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: route);
          for (final (name, guideline) in [
            ('label', labeledTapTargetGuideline),
            ('target', androidTapTargetGuideline),
          ]) {
            final result = await guideline.evaluate(tester);
            if (_open.contains((name, route))) {
              // Still open: say so in the log. Once fixed, the entry in
              // [_open] must go, so the screen is held from then on.
              expect(result.passed, isFalse, reason: '$route [$name] is fixed: remove it from _open');
              debugPrint('KNOWN OPEN $route [$name]: ${result.reason}');
            } else {
              expect(result.passed, isTrue, reason: '${brightness.name} $who $route [$name]: ${result.reason}');
            }
          }
        }
        // The image cache's own 10 s clean-up timer (flutter_cache_manager).
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 11));
        handle.dispose();
      });
    }
  }
}
