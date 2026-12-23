import 'package:bm_api/bm_api.dart';

/// Who may open a screen of the public app. This is the client side of the
/// authorization matrix: it decides what the app shows, while the server
/// still checks every request.
enum RouteAccess {
  /// Account entry (intro, sign-in, sign-up): guests only. A signed-in user
  /// is sent on to their home.
  entry,

  /// Anyone, signed in or not (a shared listing, Account, legal documents).
  everyone,

  /// Guests and tenants: the search side. Owners and brokers have no search
  /// (BR-05).
  searchers,

  /// Any signed-in user.
  members,

  /// Signed-in tenants only.
  tenants,

  /// Signed-in owners and brokers only.
  publishers;

  /// Whether a guest may open the screen without signing in.
  bool get guests => this == entry || this == everyone || this == searchers;

  /// Whether a signed-in user with [role] may open the screen.
  bool allows(UserRole role) => switch (this) {
    entry => false,
    everyone || members => true,
    searchers || tenants => role == UserRole.tenant,
    publishers => role != UserRole.tenant,
  };
}

/// Every route of the public app in one place: path, route pattern, URL
/// builder and who may open it. Feature packages navigate to each other
/// through these names without importing each other, and the router and its
/// guards read the same table, so a path is written exactly once.
abstract final class BmRoutes {
  static const String boot = '/';
  static const String welcome = '/welcome';
  static const String role = '/role';
  static const String signIn = '/sign-in';
  static const String forgotPassword = '/forgot-password';
  static const String legalUpdate = '/legal-update';
  static const String _signUp = '/sign-up';
  static const String signUpPath = '$_signUp/:role';
  static String signUp(UserRole role) => '$_signUp/${role.name}';

  // Tenant tabs.
  static const String home = '/home';
  static const String favourites = '/favourites';
  static const String tagged = '/tagged';

  // Owner / broker tabs.
  static const String dashboard = '/dashboard';
  static const String myListings = '/listings';
  static const String leads = '/leads';

  // Shared tab.
  static const String account = '/account';

  static const String search = '/search';
  static const String results = '/results';
  static const String compare = '/compare';
  static String compareOf(Iterable<String> ids) =>
      Uri(path: compare, queryParameters: {'ids': ids.join(',')}).toString();
  static const String savedSearches = '/saved-searches';
  static const String _listing = '/l';
  static const String listingPath = '$_listing/:id';
  static String listing(String id) => '$_listing/${Uri.encodeComponent(id)}';

  /// The website that serves shared listings and verifies Android App Links.
  static const String webHost = 'bricksmela.com';

  /// The public link to a listing, as shared: opens the app where installed
  /// (Android App Links) and the share page otherwise (WEB-02).
  static String shareLink(String id) => 'https://$webHost${listing(id)}';

  static const String _plans = '/plans';
  static const String plansPath = '$_plans/:audience';
  static String plans(PlanAudience audience) => '$_plans/${audience.name}';
  static const String _subscription = '/subscription';
  static const String subscriptionPath = '$_subscription/:audience';
  static String subscription(PlanAudience audience) => '$_subscription/${audience.name}';
  static const String invoices = '/invoices';

  static const String postNew = '/post';
  static const String postEditPath = '$postNew/:id';
  static String postEdit(String id) => '$postNew/${Uri.encodeComponent(id)}';
  static const String leadPath = '$leads/:id';
  static String lead(String id) => '$leads/${Uri.encodeComponent(id)}';
  static const String analytics = '/analytics';
  static const String reviews = '/reviews';
  static const String roommateListings = '/my-roommate-listings';

  static const String profile = '$account/profile';
  static const String notifications = '$account/notifications';
  static const String help = '$account/help';
  static const String tickets = '$account/tickets';
  static const String ticketPath = '$tickets/:id';
  static String ticket(String id) => '$tickets/${Uri.encodeComponent(id)}';
  static const String _legal = '$account/legal';
  static const String legalPath = '$_legal/:type';
  static String legal(LegalDocType type) => '$_legal/${type.name}';
  static const String privacy = '$account/privacy';
  static const String licences = '$account/licences';
  static const String licencePath = '$licences/:package';
  static String licence(String package) => '$licences/${Uri.encodeComponent(package)}';

  /// The first screen for a signed-in role (J1): tenants search, owners and
  /// brokers manage.
  static String homeFor(UserRole role) => role == UserRole.tenant ? home : dashboard;

  /// The authorization matrix: every screen and who may open it. Plans and
  /// subscriptions are listed per audience; a parameterised pattern covers
  /// every value of its parameter.
  static final Map<String, RouteAccess> _access = {
    boot: RouteAccess.entry,
    welcome: RouteAccess.entry,
    role: RouteAccess.entry,
    signIn: RouteAccess.entry,
    forgotPassword: RouteAccess.entry,
    signUpPath: RouteAccess.entry,
    legalUpdate: RouteAccess.members,
    home: RouteAccess.searchers,
    // Guests see a sign-in prompt on these tabs rather than an error.
    favourites: RouteAccess.searchers,
    tagged: RouteAccess.searchers,
    search: RouteAccess.searchers,
    results: RouteAccess.searchers,
    account: RouteAccess.everyone,
    listingPath: RouteAccess.everyone,
    legalPath: RouteAccess.everyone,
    licences: RouteAccess.everyone,
    licencePath: RouteAccess.everyone,
    compare: RouteAccess.tenants,
    savedSearches: RouteAccess.tenants,
    roommateListings: RouteAccess.tenants,
    plans(PlanAudience.tenant): RouteAccess.tenants,
    subscription(PlanAudience.tenant): RouteAccess.tenants,
    dashboard: RouteAccess.publishers,
    myListings: RouteAccess.publishers,
    leads: RouteAccess.publishers,
    leadPath: RouteAccess.publishers,
    analytics: RouteAccess.publishers,
    reviews: RouteAccess.publishers,
    plans(PlanAudience.publisher): RouteAccess.publishers,
    subscription(PlanAudience.publisher): RouteAccess.publishers,
    invoices: RouteAccess.members,
    postNew: RouteAccess.members,
    postEditPath: RouteAccess.members,
    profile: RouteAccess.members,
    notifications: RouteAccess.members,
    help: RouteAccess.members,
    tickets: RouteAccess.members,
    ticketPath: RouteAccess.members,
    privacy: RouteAccess.members,
  };

  /// Who may open [path] (a path without its query), or null when it is not
  /// a screen of the app. Matched by whole segments, so '/leadsX' is not
  /// '/leads' and '/l/' has no listing ID.
  static RouteAccess? accessOf(String path) {
    final exact = _access[path];
    if (exact != null) return exact;
    for (final MapEntry(key: pattern, value: access) in _access.entries) {
      if (pattern.contains('/:') && matches(pattern, path)) return access;
    }
    return null;
  }

  /// Whether [path] is a screen of the route [pattern] (for example
  /// [legalPath]), segment by segment; a parameter matches any non-empty one.
  static bool matches(String pattern, String path) => _matches(pattern.split('/'), path.split('/'));

  static bool _matches(List<String> pattern, List<String> path) {
    if (pattern.length != path.length) return false;
    for (var i = 0; i < pattern.length; i++) {
      final wanted = pattern[i];
      if (wanted.startsWith(':') ? path[i].isEmpty : wanted != path[i]) return false;
    }
    return true;
  }
}
