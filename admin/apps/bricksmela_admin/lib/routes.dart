/// Every route of the staff panel in one place: screens navigate by these
/// names, never by typed paths, and the guard reads the same table.
abstract final class AdminRoutes {
  static const String boot = '/';
  static const String login = '/login';
  static const String password = '/password';
  static const String noAccess = '/no-access';

  static const String dashboard = '/dashboard';
  static const String costsSegment = 'costs';
  static const String costs = '$dashboard/$costsSegment';
  static const String searchGapsSegment = 'search-gaps';
  static const String searchGaps = '$dashboard/$searchGapsSegment';
  static const String trafficSegment = 'traffic';
  static const String traffic = '$dashboard/$trafficSegment';
  static const String moderation = '/moderation';

  /// One moderation case, under [moderation]; the router declares
  /// [caseSegment] and reads its `id`.
  static const String caseSegment = ':id';
  static String moderationCase(String id) => '$moderation/${Uri.encodeComponent(id)}';
  static const String users = '/users';
  static const String tickets = '/tickets';
  static const String refunds = '/refunds';
  static const String prices = '/prices';
  static const String promoCodes = '/promo-codes';
  static const String settings = '/settings';
  static const String staff = '/staff';
  static const String audit = '/audit';
  static const String content = '/content';

  /// Open-source licences: open to every signed-in staff member, outside the
  /// sections. One package's notices are under it; the router declares
  /// [licenceSegment] and reads its `package`.
  static const String licences = '/licences';
  static const String licenceSegment = ':package';
  static String licence(String package) => '$licences/${Uri.encodeComponent(package)}';

  /// Whether [location] is [section] itself or a screen inside it. Matched by
  /// whole path segments: '/prices' never matches '/prices-old'.
  static bool within(String location, String section) => location == section || location.startsWith('$section/');
}
