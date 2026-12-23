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
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'l10n/gen/app_l10n.dart';

/// Where a visitor is sent, given who they are. Kept as a pure function so
/// every guard has a unit test. Who may open which screen is the matrix in
/// [BmRoutes] ([RouteAccess]); the server checks every request again.
///
/// * While the session is restoring, everything waits on the boot screen and
///   remembers where it was going (a link that started the app included).
/// * Guests may search and see free previews; anything else asks them to
///   sign in and then returns them to where they were going.
/// * Each role sees only its own screens: owners and brokers have no search,
///   tenants have no publisher dashboard (BR-05).
/// * A material change to the terms must be accepted first (WEB-03).
/// * An address that is not a screen of the app is left to the router's
///   'not found' page.
///
/// [location] is the matched path; [uri] the full address with its query
/// (`/compare?ids=…`), which is where the user returns after signing in.
String? redirectFor({
  required String location,
  required String? from,
  required bool sessionLoading,
  required AppUser? user,
  required bool introSeen,
  String? uri,
}) {
  final target = uri ?? location;
  if (sessionLoading) return location == BmRoutes.boot ? null : _withFrom(BmRoutes.boot, target);

  final access = BmRoutes.accessOf(location);
  if (user == null) {
    if (location == BmRoutes.boot) return _returnTo(from, null) ?? (introSeen ? BmRoutes.home : BmRoutes.welcome);
    return access == null || access.guests ? null : _withFrom(BmRoutes.signIn, target);
  }

  if (user.pendingLegalVersion != null) {
    // The documents themselves stay readable before accepting.
    return location == BmRoutes.legalUpdate || BmRoutes.matches(BmRoutes.legalPath, location)
        ? null
        : BmRoutes.legalUpdate;
  }
  final home = BmRoutes.homeFor(user.role);
  if (access == RouteAccess.entry || location == BmRoutes.legalUpdate) return _returnTo(from, user.role) ?? home;
  return access == null || access.allows(user.role) ? null : home;
}

String _withFrom(String target, String from) =>
    from == BmRoutes.boot ? target : Uri(path: target, queryParameters: {'from': from}).toString();

/// Where to go back to after the session restore or a sign-in. Only in-app
/// screens are honoured, and only ones this visitor may open, so a crafted
/// link can never bounce anyone somewhere unexpected. A guest heading for a
/// screen that needs an account (a link that started the app) is asked to
/// sign in first, and returned there afterwards.
String? _returnTo(String? from, UserRole? role) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) return null;
  final path = Uri.tryParse(from)?.path;
  if (path == null || path == BmRoutes.boot || path == BmRoutes.legalUpdate) return null;
  final access = BmRoutes.accessOf(path);
  if (access == null) return null;
  if (role == null) return access.guests ? from : _withFrom(BmRoutes.signIn, from);
  return access.allows(role) ? from : null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);

  // The one access decision, for the page in the address and for screens
  // pushed over it. Android hands over an App Link whole
  // (https://bricksmela.com/l/…); only the in-app part is kept to return to.
  String? redirect(Uri uri, String location) {
    final session = ref.read(sessionProvider);
    return redirectFor(
      location: location,
      from: uri.queryParameters['from'],
      sessionLoading: session.isLoading && !session.hasValue,
      user: session.valueOrNull,
      introSeen: ref.read(settingsProvider).introSeen,
      uri: Uri(path: uri.path, query: uri.hasQuery ? uri.query : null).toString(),
    );
  }

  // Every screen over the tabs. Back on one with nothing under it goes home
  // (see _BackToHome); [ownBack] screens decide that themselves.
  GoRoute page(
    String path,
    Widget Function(GoRouterState state) build, {
    GoRouterRedirect? redirect,
    bool ownBack = false,
  }) => GoRoute(
    path: path,
    redirect: redirect,
    builder: (_, state) => ownBack ? build(state) : _BackToHome(child: build(state)),
  );
  // A path parameter that must name a value of [values], else back to start.
  GoRouterRedirect only(String param, List<Enum> values) =>
      (_, state) => values.asNameMap().containsKey(state.pathParameters[param]) ? null : BmRoutes.boot;
  StatefulShellBranch tab(String path, Widget screen) => StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (_, _) => screen)],
  );

  final router = GoRouter(
    initialLocation: BmRoutes.boot,
    refreshListenable: refresh,
    redirect: (context, state) => redirect(state.uri, state.matchedLocation),
    errorBuilder: (context, state) => const _BackToHome(child: _NotFound()),
    routes: [
      // The first screens are home themselves: Back leaves the app there.
      page(BmRoutes.boot, (_) => const LogoSplash(), ownBack: true),
      page(BmRoutes.welcome, (_) => const WelcomeScreen(), ownBack: true),
      page(BmRoutes.role, (_) => const RoleScreen()),
      page(BmRoutes.signIn, (_) => const SignInScreen()),
      page(BmRoutes.forgotPassword, (_) => const ForgotPasswordScreen()),
      page(BmRoutes.legalUpdate, (_) => const LegalUpdateScreen(), ownBack: true),
      page(
        BmRoutes.signUpPath,
        (s) => SignUpScreen(role: UserRole.values.byName(s.pathParameters['role']!)),
        // An unknown role in the URL goes back to the role choice.
        redirect: (_, s) => UserRole.values.asNameMap().containsKey(s.pathParameters['role']) ? null : BmRoutes.role,
      ),
      // One shell for both roles; the tab bar shows the four that apply.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _RoleShell(shell: shell),
        branches: [
          tab(BmRoutes.home, const HomeScreen()),
          tab(BmRoutes.favourites, const FavouritesScreen()),
          tab(BmRoutes.tagged, const TaggedScreen()),
          tab(BmRoutes.dashboard, const DashboardScreen()),
          tab(BmRoutes.myListings, const MyListingsScreen()),
          tab(BmRoutes.leads, const LeadsScreen()),
          tab(BmRoutes.account, const AccountScreen()),
        ],
      ),
      page(BmRoutes.search, (_) => const SearchScreen()),
      page(BmRoutes.results, (_) => const ResultsScreen()),
      page(BmRoutes.savedSearches, (_) => const SavedSearchesScreen()),
      page(
        BmRoutes.listingPath,
        (s) => ListingDetailScreen(id: s.pathParameters['id']!, heroTag: s.extra is String ? s.extra! as String : null),
      ),
      page(BmRoutes.compare, (s) => CompareScreen(ids: s.uri.queryParameters['ids'] ?? '')),
      page(
        BmRoutes.plansPath,
        (s) => PlansScreen(audience: PlanAudience.values.byName(s.pathParameters['audience']!)),
        redirect: only('audience', PlanAudience.values),
        // Back is blocked mid-payment, so the screen handles Back itself.
        ownBack: true,
      ),
      page(
        BmRoutes.subscriptionPath,
        (s) => SubscriptionScreen(audience: PlanAudience.values.byName(s.pathParameters['audience']!)),
        redirect: only('audience', PlanAudience.values),
      ),
      page(BmRoutes.invoices, (_) => const InvoicesScreen()),
      page(BmRoutes.postNew, (_) => const PostScreen()),
      page(BmRoutes.postEditPath, (s) => PostScreen(listingId: s.pathParameters['id'])),
      page(BmRoutes.roommateListings, (_) => const MyListingsScreen(roommate: true)),
      page(BmRoutes.leadPath, (s) => LeadDetailScreen(id: s.pathParameters['id']!)),
      page(BmRoutes.analytics, (_) => const AnalyticsScreen()),
      page(BmRoutes.reviews, (_) => const ReviewsScreen()),
      page(BmRoutes.profile, (_) => const ProfileScreen()),
      page(BmRoutes.notifications, (_) => const NotificationsScreen()),
      page(BmRoutes.help, (_) => const HelpScreen()),
      page(BmRoutes.tickets, (_) => const TicketsScreen()),
      page(BmRoutes.ticketPath, (s) => TicketScreen(id: s.pathParameters['id']!)),
      page(
        BmRoutes.legalPath,
        (s) => LegalScreen(type: LegalDocType.values.byName(s.pathParameters['type']!)),
        redirect: only('type', LegalDocType.values),
      ),
      page(BmRoutes.privacy, (_) => const PrivacyScreen()),
      page(
        BmRoutes.licences,
        (_) => LicencesScreen(onOpen: (context, package) => context.push(BmRoutes.licence(package))),
      ),
      page(BmRoutes.licencePath, (s) => LicenceScreen(package: s.pathParameters['package']!)),
    ],
  );
  // The router listens to the platform for links; release that with it.
  ref
    ..onDispose(router.dispose)
    // When the session changes (signed in or out, expired, role changed),
    // go_router re-checks only the page in the address; when that page moves,
    // everything pushed over it goes with it (signing up over the sign-in
    // page returns to where the user was heading). When it stays, the screens
    // pushed over it are checked here: if any is no longer allowed, the stack
    // is rebuilt from the top screen, which the redirect then sends to
    // sign-in (keeping the way back) or home. Nothing private is left open or
    // underneath.
    ..listen(sessionProvider, (_, _) {
      final current = router.routerDelegate.currentConfiguration;
      final pushed = _pushed(current.matches);
      final pageStays = current.isError || redirect(current.uri, current.uri.path) == null;
      if (pageStays && pushed.any((uri) => redirect(uri, uri.path) != null)) {
        router.go(pushed.last.toString());
      } else {
        refresh.value++;
      }
    });
  return router;
});

/// The addresses of the screens pushed over the current page, bottom first.
List<Uri> _pushed(List<RouteMatchBase> matches) => [
  for (final match in matches)
    if (match is ImperativeRouteMatch) match.matches.uri else if (match is ShellRouteMatch) ..._pushed(match.matches),
];

/// The router as the app mounts it. Addresses from links are made safe to
/// decode before go_router reads them: go_router 14.8.1 decodes path
/// parameters without catching malformed escapes, so an edited link such as
/// `/l/%E0%A4%A` would throw inside the router. Such a part is taken
/// literally instead, and the screen reports it as not found.
final routerConfigProvider = Provider<RouterConfig<RouteMatchList>>((ref) {
  final router = ref.watch(routerProvider);
  return RouterConfig(
    routeInformationProvider: router.routeInformationProvider,
    routeInformationParser: _DecodableParser(router.routeInformationParser),
    routerDelegate: router.routerDelegate,
    backButtonDispatcher: router.backButtonDispatcher,
  );
});

class _DecodableParser extends RouteInformationParser<RouteMatchList> {
  _DecodableParser(this._parser);

  final GoRouteInformationParser _parser;

  @override
  Future<RouteMatchList> parseRouteInformationWithDependencies(RouteInformation info, BuildContext context) => _parser
      .parseRouteInformationWithDependencies(RouteInformation(uri: decodable(info.uri), state: info.state), context);

  @override
  RouteInformation? restoreRouteInformation(RouteMatchList configuration) =>
      _parser.restoreRouteInformation(configuration);
}

/// [uri] with every path segment and query part that cannot be decoded
/// taken literally ('%' escaped). Addresses that decode are returned as is.
@visibleForTesting
Uri decodable(Uri uri) {
  String literal(String part, String Function(String) decode) {
    try {
      decode(part);
      return part;
    } on FormatException {
      return part.replaceAll('%', '%25');
    }
  }

  try {
    uri.pathSegments;
    uri.queryParametersAll;
    return uri;
  } on FormatException {
    return uri.replace(
      path: uri.path.split('/').map((s) => literal(s, Uri.decodeComponent)).join('/'),
      query: uri.hasQuery ? uri.query.split('&').map((p) => literal(p, Uri.decodeQueryComponent)).join('&') : null,
    );
  }
}

/// The role's bottom tabs (section 3.3): Tenant: Home, Favourites, Tagged,
/// Account. Owner / Broker: Dashboard, Listings, Leads, Account. A bottom bar
/// on phones, a side rail on tablets and landscape.
class _RoleShell extends ConsumerWidget {
  const _RoleShell({required this.shell});

  final StatefulNavigationShell shell;

  // Branch indices of the shell, in tab order, for each kind of user.
  static const List<int> _tenantBranches = [0, 1, 2, 6];
  static const List<int> _publisherBranches = [3, 4, 5, 6];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final role = ref.watch(currentUserProvider)?.role;
    final publisher = role != null && role != UserRole.tenant;
    final branches = publisher ? _publisherBranches : _tenantBranches;
    final newLeads = publisher ? ref.watch(newLeadCountProvider) : 0;
    final destinations = publisher
        ? [
            BmNavDestination(
              icon: Icons.space_dashboard_outlined,
              selectedIcon: Icons.space_dashboard_rounded,
              label: l.tabDashboard,
            ),
            BmNavDestination(
              icon: Icons.home_work_outlined,
              selectedIcon: Icons.home_work_rounded,
              label: l.tabListings,
            ),
            BmNavDestination(
              icon: Icons.groups_outlined,
              selectedIcon: Icons.groups_rounded,
              label: l.tabLeads,
              badgeCount: newLeads,
            ),
            BmNavDestination(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: l.tabAccount,
            ),
          ]
        : [
            BmNavDestination(icon: Icons.search_rounded, selectedIcon: Icons.saved_search_rounded, label: l.tabHome),
            BmNavDestination(
              icon: Icons.favorite_border_rounded,
              selectedIcon: Icons.favorite_rounded,
              label: l.tabFavourites,
            ),
            BmNavDestination(icon: Icons.sell_outlined, selectedIcon: Icons.sell_rounded, label: l.tabTagged),
            BmNavDestination(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: l.tabAccount,
            ),
          ];
    final current = branches.indexOf(shell.currentIndex);
    final onFirstTab = current <= 0;
    // Back on another tab returns to the first one (Home or Dashboard) before
    // it leaves the app, as on other Android apps.
    return PopScope(
      canPop: onFirstTab,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !onFirstTab) shell.goBranch(branches.first);
      },
      // Each tab has its own navigator, which tells Android it has nothing to
      // close. Off the first tab the shell does handle Back, so it corrects
      // that, as Navigator itself does: Android's predictive back reads this
      // before the gesture, and would otherwise leave the app.
      child: NotificationListener<NavigationNotification>(
        onNotification: (notification) {
          if (onFirstTab || notification.canHandlePop) return false;
          const NavigationNotification(canHandlePop: true).dispatch(context);
          return true;
        },
        child: BmAdaptiveNav(
          destinations: destinations,
          currentIndex: current < 0 ? 0 : current,
          // Tapping the current tab returns it to its first screen.
          onSelect: (i) => shell.goBranch(branches[i], initialLocation: branches[i] == shell.currentIndex),
          child: shell,
        ),
      ),
    );
  }
}

/// Back on a screen with nothing under it (opened from a link, or the first
/// screen after a redirect) goes to the role's home, where the next Back
/// leaves the app, as the screen's own back arrow does. With a screen under
/// it, Back simply returns there. Built on PopScope, so Android's predictive
/// back knows in advance that the app handles it.
class _BackToHome extends StatelessWidget {
  const _BackToHome({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: ModalRoute.canPopOf(context) ?? true,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) context.go(BmRoutes.boot);
    },
    child: child,
  );
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    return Scaffold(
      body: SafeArea(
        child: BmEmptyState(
          art: BmEmptyArt.search,
          title: l.notFoundTitle,
          message: l.notFoundBody,
          actionLabel: l.goHome,
          onAction: () => context.go(BmRoutes.boot),
        ),
      ),
    );
  }
}
