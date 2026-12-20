import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bricksmela/router.dart';
import 'package:flutter_test/flutter_test.dart';

AppUser _user(UserRole role, {int? pendingLegal}) => AppUser(
  id: 'u1',
  role: role,
  email: 'a@b.co',
  fullName: 'Test User',
  createdAt: DateTime.utc(2026),
  pendingLegalVersion: pendingLegal,
);

String? _go(String location, {AppUser? user, String? from, bool loading = false, bool introSeen = true}) => redirectFor(
  location: Uri.parse(location).path,
  uri: location,
  from: from,
  sessionLoading: loading,
  user: user,
  introSeen: introSeen,
);

void main() {
  group('while the session is restoring', () {
    test('everything waits on the boot screen and remembers where it was going', () {
      expect(_go(BmRoutes.boot, loading: true), isNull);
      expect(_go('/l/bm-1', loading: true), '/?from=%2Fl%2Fbm-1');
    });
  });

  group('guests', () {
    test('first launch shows the intro; later launches open search', () {
      expect(_go(BmRoutes.boot, introSeen: false), BmRoutes.welcome);
      expect(_go(BmRoutes.boot), BmRoutes.home);
    });

    test('can search, open a shared listing and reach sign-in by link', () {
      for (final path in [BmRoutes.home, BmRoutes.results, '/l/bm-1', BmRoutes.signIn, '/account/legal/terms']) {
        expect(_go(path), isNull, reason: path);
      }
      expect(_go(BmRoutes.boot, from: '/l/bm-1'), '/l/bm-1');
      expect(_go(BmRoutes.boot, from: BmRoutes.signIn), BmRoutes.signIn);
    });

    test('are asked to sign in for anything private, then returned there', () {
      expect(_go(BmRoutes.postNew), '/sign-in?from=%2Fpost');
      expect(_go(BmRoutes.leads), '/sign-in?from=%2Fleads');
      expect(_go('/plans/tenant'), '/sign-in?from=%2Fplans%2Ftenant');
    });

    test('the whole address, query included, survives the session restore and the sign-in', () {
      const compare = '/compare?ids=bm-1,bm-2';
      final waiting = _go(compare, loading: true)!;
      expect(waiting, '/?from=%2Fcompare%3Fids%3Dbm-1%2Cbm-2');
      final from = Uri.parse(waiting).queryParameters['from'];
      expect(_go(BmRoutes.boot, from: from, user: _user(UserRole.tenant)), compare);
      final signIn = _go('/leads?status=fresh')!;
      expect(Uri.parse(signIn).path, BmRoutes.signIn);
      expect(Uri.parse(signIn).queryParameters['from'], '/leads?status=fresh');
      expect(_go(BmRoutes.signIn, user: _user(UserRole.owner), from: '/leads?status=fresh'), '/leads?status=fresh');
    });
  });

  group('after sign-in', () {
    test('each role lands on its own home (J1)', () {
      expect(_go(BmRoutes.signIn, user: _user(UserRole.tenant)), BmRoutes.home);
      expect(_go(BmRoutes.signIn, user: _user(UserRole.owner)), BmRoutes.dashboard);
      expect(_go('/sign-up/broker', user: _user(UserRole.broker)), BmRoutes.dashboard);
    });

    test('returns to the screen the user was heading for', () {
      expect(_go(BmRoutes.signIn, user: _user(UserRole.tenant), from: '/plans/tenant'), '/plans/tenant');
    });

    test('ignores a return path the role may not open, or one that is not in the app', () {
      expect(_go(BmRoutes.signIn, user: _user(UserRole.owner), from: BmRoutes.results), BmRoutes.dashboard);
      expect(_go(BmRoutes.signIn, user: _user(UserRole.tenant), from: BmRoutes.leads), BmRoutes.home);
      expect(_go(BmRoutes.signIn, user: _user(UserRole.tenant), from: 'https://evil.example/x'), BmRoutes.home);
      expect(_go(BmRoutes.signIn, user: _user(UserRole.tenant), from: '//evil.example/x'), BmRoutes.home);
      expect(_go(BmRoutes.signIn, user: _user(UserRole.tenant), from: BmRoutes.signIn), BmRoutes.home);
    });
  });

  group('role separation (BR-05)', () {
    test('owners and brokers have no search, favourites or tenant plans', () {
      final owner = _user(UserRole.owner);
      for (final path in [
        BmRoutes.home,
        BmRoutes.search,
        BmRoutes.results,
        BmRoutes.favourites,
        BmRoutes.tagged,
        '/plans/tenant',
      ]) {
        expect(_go(path, user: owner), BmRoutes.dashboard, reason: path);
      }
      // A shared link still opens, as the free preview.
      expect(_go('/l/bm-1', user: owner), isNull);
    });

    test('tenants have no publisher dashboard, but can post roommate listings', () {
      final tenant = _user(UserRole.tenant);
      for (final path in [BmRoutes.dashboard, BmRoutes.myListings, BmRoutes.leads, BmRoutes.analytics]) {
        expect(_go(path, user: tenant), BmRoutes.home, reason: path);
      }
      expect(_go(BmRoutes.postNew, user: tenant), isNull);
      expect(_go(BmRoutes.roommateListings, user: tenant), isNull);
    });

    test('tenants cannot open a lead or the publisher plans by link, nor return to them after sign-in', () {
      final tenant = _user(UserRole.tenant);
      for (final path in [
        BmRoutes.lead('lead-1'),
        BmRoutes.plans(PlanAudience.publisher),
        BmRoutes.subscription(PlanAudience.publisher),
      ]) {
        expect(_go(path, user: tenant), BmRoutes.home, reason: path);
        expect(
          _go(BmRoutes.signIn, user: tenant, from: path),
          BmRoutes.home,
          reason: path,
        );
      }
      // Their own plans still open.
      expect(_go(BmRoutes.plans(PlanAudience.tenant), user: tenant), isNull);
      expect(_go(BmRoutes.subscription(PlanAudience.tenant), user: tenant), isNull);
      // Owners and brokers keep their lead and plan screens.
      final owner = _user(UserRole.owner);
      expect(_go(BmRoutes.lead('lead-1'), user: owner), isNull);
      expect(_go(BmRoutes.plans(PlanAudience.publisher), user: owner), isNull);
    });

    test('a shared link is the public address, with the ID made safe', () {
      expect(BmRoutes.shareLink('bm-1'), 'https://bricksmela.com/l/bm-1');
      expect(BmRoutes.shareLink('a/b c'), 'https://bricksmela.com/l/a%2Fb%20c');
    });
  });

  test('a material change to the terms must be accepted before anything else (WEB-03)', () {
    final user = _user(UserRole.tenant, pendingLegal: 2);
    expect(_go(BmRoutes.home, user: user), BmRoutes.legalUpdate);
    expect(_go(BmRoutes.legalUpdate, user: user), isNull);
    expect(_go('/account/legal/terms', user: user), isNull);
    expect(_go(BmRoutes.legalUpdate, user: _user(UserRole.tenant)), BmRoutes.home);
  });

  group('a link that started the app (cold start)', () {
    test('a guest heading for a sign-in-only screen is asked to sign in, keeping the link', () {
      // The restore finished as a guest. This used to drop the link for Home.
      expect(_go(BmRoutes.boot, from: '/leads?status=fresh'), '/sign-in?from=%2Fleads%3Fstatus%3Dfresh');
    });

    test('the link survives restore, sign-in and role check, end to end', () {
      const link = '/leads?status=fresh';
      final waiting = _go(link, loading: true)!;
      final afterRestore = _go(BmRoutes.boot, from: Uri.parse(waiting).queryParameters['from'])!;
      final from = Uri.parse(afterRestore).queryParameters['from'];
      expect(Uri.parse(afterRestore).path, BmRoutes.signIn);
      expect(_go(BmRoutes.signIn, from: from, user: _user(UserRole.owner)), link);
      expect(_go(BmRoutes.signIn, from: from, user: _user(UserRole.broker)), link);
      // A tenant signing in from the same link may not open it.
      expect(_go(BmRoutes.signIn, from: from, user: _user(UserRole.tenant)), BmRoutes.home);
    });

    test('never loops: sign-in, boot and the terms screen are not destinations', () {
      expect(_go(BmRoutes.boot, from: BmRoutes.boot), BmRoutes.home);
      expect(_go(BmRoutes.boot, from: '/?from=/leads'), BmRoutes.home);
      expect(_go(BmRoutes.signIn, from: BmRoutes.legalUpdate, user: _user(UserRole.tenant)), BmRoutes.home);
      expect(_go(BmRoutes.signIn, from: '/sign-in?from=/sign-in', user: _user(UserRole.owner)), BmRoutes.dashboard);
      // A guest already at sign-in stays there (no redirect to itself).
      expect(_go('/sign-in?from=%2Fleads'), isNull);
    });
  });

  group('crafted return addresses (open redirect)', () {
    const hostile = [
      '//evil.example.com',
      'https://evil.example.com',
      'evil.example.com',
      r'/\evil.example.com',
      '/%2F/evil.example.com',
      'javascript:alert(1)',
      '%',
      '/%',
      '/unknown-screen',
      '',
    ];
    for (final role in [null, ...UserRole.values]) {
      test('never leave the app or land somewhere unknown: ${role?.name ?? 'guest'}', () {
        final user = role == null ? null : _user(role);
        final home = role == null ? BmRoutes.home : BmRoutes.homeFor(role);
        for (final from in hostile) {
          expect(
            _go(BmRoutes.boot, from: from, user: user),
            home,
            reason: from,
          );
          if (user != null) {
            expect(
              _go(BmRoutes.signIn, from: from, user: user),
              home,
              reason: from,
            );
          }
        }
      });
    }
  });

  group('authorization matrix', () {
    // Each address, as typed or linked, for guest / tenant / owner / broker:
    // null = opens, otherwise where the visitor is sent instead.
    const signIn = 'sign-in';
    const home = 'home';
    const String? open = null;
    final matrix = <String, List<String?>>{
      BmRoutes.welcome: [open, home, home, home],
      BmRoutes.role: [open, home, home, home],
      BmRoutes.signIn: [open, home, home, home],
      BmRoutes.forgotPassword: [open, home, home, home],
      BmRoutes.signUp(UserRole.owner): [open, home, home, home],
      BmRoutes.home: [open, open, home, home],
      BmRoutes.favourites: [open, open, home, home],
      BmRoutes.tagged: [open, open, home, home],
      BmRoutes.search: [open, open, home, home],
      BmRoutes.results: [open, open, home, home],
      BmRoutes.account: [open, open, open, open],
      BmRoutes.listing('bm-1'): [open, open, open, open],
      BmRoutes.listing('a%2Fb'): [open, open, open, open],
      BmRoutes.legal(LegalDocType.terms): [open, open, open, open],
      BmRoutes.compareOf(['bm-1']): [signIn, open, home, home],
      BmRoutes.savedSearches: [signIn, open, home, home],
      BmRoutes.roommateListings: [signIn, open, home, home],
      BmRoutes.plans(PlanAudience.tenant): [signIn, open, home, home],
      BmRoutes.subscription(PlanAudience.tenant): [signIn, open, home, home],
      BmRoutes.dashboard: [signIn, home, open, open],
      BmRoutes.myListings: [signIn, home, open, open],
      BmRoutes.leads: [signIn, home, open, open],
      BmRoutes.lead('lead-1'): [signIn, home, open, open],
      BmRoutes.lead('a b/c'): [signIn, home, open, open],
      BmRoutes.analytics: [signIn, home, open, open],
      BmRoutes.reviews: [signIn, home, open, open],
      BmRoutes.plans(PlanAudience.publisher): [signIn, home, open, open],
      BmRoutes.subscription(PlanAudience.publisher): [signIn, home, open, open],
      BmRoutes.invoices: [signIn, open, open, open],
      BmRoutes.postNew: [signIn, open, open, open],
      BmRoutes.postEdit('bm-1'): [signIn, open, open, open],
      BmRoutes.profile: [signIn, open, open, open],
      BmRoutes.notifications: [signIn, open, open, open],
      BmRoutes.help: [signIn, open, open, open],
      BmRoutes.tickets: [signIn, open, open, open],
      BmRoutes.ticket('t-1'): [signIn, open, open, open],
      BmRoutes.privacy: [signIn, open, open, open],
      BmRoutes.legalUpdate: [signIn, home, home, home],
      // Not screens of the app: shown as 'not found', never redirected.
      '/admin': [open, open, open, open],
      '/plans/everyone': [open, open, open, open],
      '/leads/1/2': [open, open, open, open],
    };
    const roles = [null, UserRole.tenant, UserRole.owner, UserRole.broker];

    for (final MapEntry(key: url, value: row) in matrix.entries) {
      test(url, () {
        for (var i = 0; i < roles.length; i++) {
          final role = roles[i];
          final got = _go(url, user: role == null ? null : _user(role));
          final want = switch (row[i]) {
            null => null,
            signIn => Uri(path: BmRoutes.signIn, queryParameters: {'from': url}).toString(),
            _ => BmRoutes.homeFor(role!),
          };
          expect(got, want, reason: '$url as ${role?.name ?? 'guest'}');
        }
      });
    }

    test('covers every address the app knows', () {
      final known = matrix.keys.map((u) => Uri.parse(u).path).where((p) => BmRoutes.accessOf(p) != null).toSet();
      expect(known.length, greaterThanOrEqualTo(37));
    });

    test('signing out (or a role change) re-applies it at once', () {
      // The redirect runs on every session change: the same address, a new
      // visitor, a new answer.
      expect(_go(BmRoutes.leads, user: _user(UserRole.owner)), isNull);
      expect(_go(BmRoutes.leads, user: _user(UserRole.tenant)), BmRoutes.home);
      expect(_go(BmRoutes.leads), '/sign-in?from=%2Fleads');
    });

    test('a path parameter cannot climb to another screen', () {
      // go_router decodes '%2F' inside one segment: still one ID, same rule.
      expect(BmRoutes.accessOf('/leads/..%2Fdashboard'), RouteAccess.publishers);
      expect(BmRoutes.accessOf('/l/..%2F..%2Fleads'), RouteAccess.everyone);
      expect(BmRoutes.accessOf('/leads/'), isNull);
    });
  });
}
