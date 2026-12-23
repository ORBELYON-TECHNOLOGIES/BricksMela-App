import 'package:bm_api/bm_api.dart';
import 'package:flutter/foundation.dart';

/// Features a staff member can be granted, and the actions on each
/// (section 3.4, ADMIN-03). Permission is always enforced by the server; the
/// app only hides what cannot succeed.
enum AdminFeature {
  dashboard,
  moderation,
  users,
  tickets,
  refunds,
  prices,
  promoCodes,
  settings,
  staff,
  audit,
  content,
}

enum AdminAction { view, create, edit, approve, delete }

enum ModerationDecision {
  approve,
  requestChanges,
  reject,
  askDocuments,
  suspend,
  banPublisher;

  /// Every decision except approval needs a reason code (MOD-03).
  bool get needsReason => this != approve;
}

enum UserSanction { suspend7Days, suspend30Days, suspendUntilResolved, ban, reinstate }

enum PermissionTemplate { moderator, support, finance, custom }

typedef Permissions = Map<AdminFeature, Set<AdminAction>>;

@immutable
class StaffUser {
  const StaffUser({
    required this.id,
    required this.name,
    required this.email,
    required this.isSuperAdmin,
    this.permissions = const {},
    this.disabled = false,
    this.mustChangePassword = false,
  });

  final String id;
  final String name;
  final String email;
  final bool isSuperAdmin;
  final Permissions permissions;
  final bool disabled;

  /// Signed in with a temporary password: it must be changed before anything
  /// else (the server refuses every other action until then).
  final bool mustChangePassword;

  /// Super Admins can do everything; Admins only what they were granted.
  bool can(AdminFeature feature, [AdminAction action = AdminAction.view]) =>
      isSuperAdmin || (permissions[feature]?.contains(action) ?? false);

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  /// The launch permission templates; a Super Admin can adjust any of them
  /// per person.
  static Permissions template(PermissionTemplate template) {
    const all = {AdminAction.view, AdminAction.create, AdminAction.edit, AdminAction.approve, AdminAction.delete};
    const read = {AdminAction.view};
    return switch (template) {
      PermissionTemplate.moderator => {
        AdminFeature.dashboard: read,
        AdminFeature.moderation: all,
        AdminFeature.users: all,
      },
      PermissionTemplate.support => {
        AdminFeature.dashboard: read,
        AdminFeature.tickets: all,
        AdminFeature.users: {AdminAction.view, AdminAction.edit},
      },
      PermissionTemplate.finance => {
        AdminFeature.dashboard: read,
        AdminFeature.refunds: all,
        AdminFeature.prices: read,
        AdminFeature.promoCodes: read,
      },
      PermissionTemplate.custom => {},
    };
  }
}

@immutable
class AdminDashboard {
  const AdminDashboard({
    required this.newUsersByRole,
    required this.listingsByStatus,
    required this.revenuePaiseByPlan,
    required this.topCities,
    required this.queueSize,
    required this.oldestQueueHours,
    required this.activeSubscriptions,
    required this.tagsToday,
    required this.refundsPending,
    required this.errorRatePercent,
  });

  final Map<String, int> newUsersByRole;
  final Map<String, int> listingsByStatus;
  final Map<String, int> revenuePaiseByPlan;
  final Map<String, int> topCities;
  final int queueSize;
  final int oldestQueueHours;
  final int activeSubscriptions;
  final int tagsToday;
  final int refundsPending;
  final double errorRatePercent;
}

@immutable
class QueueItem {
  const QueueItem({
    required this.id,
    required this.listingName,
    required this.category,
    required this.publisherName,
    required this.publisherRole,
    required this.city,
    required this.submittedAt,
    this.flags = const [],
  });

  // Queue items turn amber at 12 hours and red at 24 (section 6.6).
  static const int amberHours = 12;
  static const int redHours = 24;

  final String id;
  final String listingName;
  final PropertyCategory category;
  final String publisherName;
  final UserRole publisherRole;
  final String city;
  final DateTime submittedAt;
  final List<String> flags;

  int waitingHours(DateTime now) => now.difference(submittedAt).inHours;
}

@immutable
class ReasonCode {
  const ReasonCode({required this.code, required this.label, required this.decision, this.active = true});
  final String code;
  final String label;
  final ModerationDecision decision;

  /// Inactive codes are kept (decisions and the audit log refer to them) but
  /// are no longer offered to moderators.
  final bool active;

  ReasonCode copyWith({String? label, ModerationDecision? decision, bool? active}) => ReasonCode(
    code: code,
    label: label ?? this.label,
    decision: decision ?? this.decision,
    active: active ?? this.active,
  );

  /// Codes are short identifiers such as saleOrRera (letters and digits, at
  /// most 40), fixed once created.
  static bool validCode(String code) => RegExp(r'^[A-Za-z][A-Za-z0-9]{0,39}$').hasMatch(code);
}

/// A support ticket category as staff edit it (section 21).
@immutable
class TicketCategoryDraft {
  const TicketCategoryDraft({required this.code, required this.label, this.active = true});
  final String code;
  final String label;

  /// Inactive categories are kept (tickets refer to them) but no longer
  /// offered in the app. 'other' is always active: emailed tickets use it.
  final bool active;

  bool get isOther => code == 'other';

  static bool validCode(String code) => RegExp(r'^[a-z][A-Za-z0-9]{0,39}$').hasMatch(code);
}

/// One reported listing or review with its unresolved reports (REPORT-01).
@immutable
class ReportItem {
  const ReportItem({
    required this.target,
    required this.targetId,
    required this.listingId,
    required this.listingName,
    required this.itemStatus,
    required this.underReview,
    required this.reporters,
    required this.reasons,
    required this.firstAt,
    required this.lastAt,
    this.reviewText,
    this.notes = const [],
  });

  final ReportTarget target;
  final String targetId;
  final String listingId;
  final String listingName;
  final String? reviewText;

  /// The listing's or review's status now (suspended / hidden when the
  /// reports hid it automatically).
  final String itemStatus;

  /// Hidden automatically by reports from several users: a decision is due.
  final bool underReview;
  final int reporters;
  final Map<String, int> reasons;
  final List<String> notes;
  final DateTime firstAt;
  final DateTime lastAt;
}

/// Action taken (a listing is rejected, a review stays hidden) or dismissed
/// (no breach: the item is shown again). Reporters are told either way.
enum ReportDecision { actionTaken, dismissed }

/// Review visibility as moderators see it (REVIEW-02).
enum ReviewState { visible, flagged, hidden }

/// Which reviews to list: flagged review or reply (needs attention), or one state.
enum ReviewFilter { attention, hidden, visible }

@immutable
class StaffReview {
  const StaffReview({
    required this.id,
    required this.listingId,
    required this.listingName,
    required this.author,
    required this.stars,
    required this.text,
    required this.status,
    required this.createdAt,
    this.reply,
    this.replyStatus,
  });

  final String id;
  final String listingId;
  final String listingName;
  final String author;
  final int stars;
  final String text;
  final ReviewState status;
  final String? reply;
  final ReviewState? replyStatus;
  final DateTime createdAt;
}

/// A place where searches found nothing (SEARCH-17). No personal data.
@immutable
class ZeroResultPlace {
  const ZeroResultPlace({
    required this.placeId,
    required this.name,
    required this.kind,
    required this.city,
    required this.state,
    required this.searches,
    required this.zeroResults,
    required this.withFilters,
  });

  final String placeId;
  final String name;
  final String kind;
  final String city;
  final String state;
  final int searches;
  final int zeroResults;

  /// Zero results with filters applied: homes exist, not with those filters.
  final int withFilters;
}

/// A subject blocked for scraping (ACCESS-04). Devices and networks are
/// anonymous; accounts are named so staff can act.
@immutable
class AbuseFlag {
  const AbuseFlag({
    required this.kind,
    required this.endpoint,
    required this.blocks,
    required this.firstAt,
    required this.lastAt,
    this.userId,
    this.userName,
    this.email,
  });

  final String kind; // account, device, network
  final String? userId;
  final String? userName;
  final String? email;
  final String endpoint;
  final int blocks;
  final DateTime firstAt;
  final DateTime lastAt;
}

@immutable
class PhotoCheck {
  const PhotoCheck({required this.photo, this.flagReason});
  final ListingPhoto photo;

  /// Null when the automatic safety check found nothing.
  final String? flagReason;
}

/// Everything a moderator sees for one listing (J11). Read-only records;
/// there is no 'view as user'.
@immutable
class ModerationCase {
  const ModerationCase({
    required this.item,
    required this.content,
    required this.photos,
    required this.reasonCodes,
    required this.publisherLive,
    required this.publisherRejected,
    required this.publisherReports,
    this.duplicates = const [],
    this.documents = const [],
    this.declarationVersion,
    this.declarationName,
    this.declarationSignedAt,
    this.declarationHash,
  });

  final QueueItem item;
  final ListingContent content;
  final List<PhotoCheck> photos;
  final List<ReasonCode> reasonCodes;
  final int publisherLive;
  final int publisherRejected;
  final int publisherReports;
  final List<DuplicateCandidate> duplicates;
  final List<CaseDocument> documents;
  final int? declarationVersion;
  final String? declarationName;
  final DateTime? declarationSignedAt;
  final String? declarationHash;
}

/// Another listing that may be the same property (MOD-04). [reasons] are
/// address, location, photo and name.
@immutable
class DuplicateCandidate {
  const DuplicateCandidate({
    required this.id,
    required this.name,
    required this.status,
    required this.publisherRole,
    required this.samePublisher,
    required this.reasons,
    required this.confirmed,
  });

  final String id;
  final String name;
  final String status;
  final UserRole publisherRole;
  final bool samePublisher;
  final List<String> reasons;

  /// Already confirmed as the same property (BR-34).
  final bool confirmed;
}

/// A document the publisher sent for this review (PRIV-03). [url] is a
/// private link valid for 10 minutes.
@immutable
class CaseDocument {
  const CaseDocument({
    required this.id,
    required this.contentType,
    required this.bytes,
    required this.uploadedAt,
    required this.url,
  });

  final String id;
  final String contentType;
  final int bytes;
  final DateTime uploadedAt;
  final String url;

  bool get isImage => contentType.startsWith('image/');
}

enum PlaceRequestStatus { open, added, dismissed }

/// A nearby place typed by publishers, not yet in the BricksMela place list
/// (LIST-10). [listings] counts the listings that typed it.
@immutable
class PlaceRequest {
  const PlaceRequest({
    required this.id,
    required this.name,
    required this.pincode,
    required this.city,
    required this.category,
    required this.status,
    required this.listings,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String pincode;
  final String city;
  final String category;
  final PlaceRequestStatus status;
  final int listings;
  final DateTime updatedAt;
}

@immutable
class AdminUserRow {
  const AdminUserRow({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    required this.createdAt,
    this.listingCount = 0,
    this.suspendedUntil,
    this.reason,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final AccountStatus status;
  final DateTime createdAt;
  final int listingCount;
  final DateTime? suspendedUntil;
  final String? reason;
}

@immutable
class AdminTicket {
  const AdminTicket({required this.ticket, required this.userName});
  final SupportTicket ticket;
  final String userName;
}

@immutable
class RefundCase {
  const RefundCase({
    required this.id,
    required this.userName,
    required this.planCode,
    required this.amountPaise,
    required this.status,
    required this.requestedAt,
  });

  final String id;
  final String userName;
  final String planCode;
  final int amountPaise;

  /// due, approved, paid, rejected or failed.
  final String status;
  final DateTime requestedAt;

  /// Waiting for Finance. A failed refund is one the payment gateway
  /// accepted and then did not pay: approving it again makes it anew.
  bool get needsApproval => status == 'due' || status == 'failed';
}

@immutable
class PricedPlan {
  const PricedPlan({
    required this.plan,
    required this.playSynced,
    this.playProductId = '',
    this.razorpayPlanId = '',
    this.active = true,
  });
  final Plan plan;

  /// True when the matching Google Play product has the same price.
  final bool playSynced;

  /// The Google Play product sold for this plan ('' when not set up).
  final String playProductId;

  /// The Razorpay plan used for auto-renew ('' when not set up).
  final String razorpayPlanId;

  /// False until the plan has a price (Boost plans start inactive).
  final bool active;
}

/// A published legal document version (section 15).
@immutable
class LegalDoc {
  const LegalDoc({
    required this.type,
    required this.version,
    required this.title,
    required this.sections,
    required this.material,
    required this.publishedAt,
  });

  final LegalDocType type;
  final int version;
  final String title;
  final List<({String heading, String body})> sections;
  final bool material;
  final DateTime publishedAt;
}

/// A new legal document version to publish after legal review.
@immutable
class LegalDraft {
  const LegalDraft({required this.type, required this.title, required this.sections, required this.material});

  final LegalDocType type;
  final String title;
  final List<({String heading, String body})> sections;

  /// A material change asks every user to accept it again.
  final bool material;
}

enum AliasKind { oldName, short, landmark, misspelling }

/// A curated locality with its PIN codes, centre point and aliases
/// (section 21.4 A).
@immutable
class LocalityDraft {
  const LocalityDraft({
    this.id,
    required this.name,
    required this.city,
    required this.state,
    this.district = '',
    this.pincodes = const [],
    required this.lat,
    required this.lng,
    this.aliases = const [],
  });

  final String? id;
  final String name;
  final String city;
  final String state;
  final String district;
  final List<String> pincodes;
  final double lat;
  final double lng;
  final List<({String alias, AliasKind kind})> aliases;
}

/// Moderation word lists (sections 6.5 and 6.6).
enum WordListKind { blocked, abusive }

@immutable
class AdminPromo {
  const AdminPromo({
    required this.code,
    required this.kind,
    required this.value,
    required this.used,
    this.totalLimit,
    this.perUserLimit,
    this.firstPurchaseOnly = false,
    this.paused = false,
  });

  final String code;
  final PromoKind kind;
  final int value;
  final int used;
  final int? totalLimit;
  final int? perUserLimit;
  final bool firstPurchaseOnly;
  final bool paused;
}

enum SettingKind { toggle, number, choice, text }

/// One system setting. The list, labels, groups and limits come from the
/// server, so a new setting needs no app release (BR-31).
@immutable
class SystemSetting {
  const SystemSetting({
    required this.key,
    required this.group,
    required this.label,
    required this.kind,
    required this.value,
    this.description = '',
    this.min,
    this.max,
    this.options = const [],
  });

  final String key;
  final String group;
  final String label;
  final String description;
  final SettingKind kind;

  /// bool, int or String, by [kind].
  final Object value;
  final int? min;
  final int? max;
  final List<String> options;
}

@immutable
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.at,
    required this.staffName,
    required this.action,
    required this.target,
    this.reason = '',
    this.before = '',
    this.after = '',
  });

  final String id;
  final DateTime at;
  final String staffName;
  final String action;
  final String target;
  final String reason;
  final String before;
  final String after;
}

@immutable
class FaqDraft {
  const FaqDraft({
    this.id,
    required this.category,
    required this.question,
    required this.answer,
    this.published = false,
  });
  final String? id;
  final String category;
  final String question;
  final String answer;
  final bool published;
}

/// Result of the password step: the staff member must still pass TOTP.
@immutable
class TotpChallenge {
  const TotpChallenge(this.token);
  final String token;
}

/// The staff API (/admin/v1, separate token audience). Sensitive writes take
/// the Super Admin's fresh TOTP code (ADMIN-02) and a reason for the audit
/// log; the server refuses them without both.
abstract interface class AdminApi {
  Future<StaffUser?> restoreSession();
  Future<TotpChallenge> signIn(String email, String password);
  Future<StaffUser> verifyTotp(TotpChallenge challenge, String code);
  Future<void> signOut();
  Future<void> changePassword({required String current, required String next, required String totp});

  Future<AdminDashboard> dashboard();

  /// Monthly cost dashboard (COST-01) for the month of [month].
  Future<CostMonth> costs(DateTime month);

  /// Enters one month's cost of one item; a null amount clears it.
  Future<void> saveCost(DateTime month, String item, {required int? amountPaise, String note = ''});

  Future<List<QueueItem>> moderationQueue();
  Future<ModerationCase> moderationCase(String id);

  /// A ban ([ModerationDecision.banPublisher]) needs the authenticator code.
  Future<void> decide(String id, ModerationDecision decision, {String? reasonCode, String message = '', String? totp});
  Future<String> declarationPdfUrl(String id);

  /// Confirms that [id] and [of] are the same property (BR-34, MOD-04).
  Future<void> confirmDuplicate(String id, String of);

  /// Takes [id] out of its duplicate group.
  Future<void> separateDuplicate(String id);

  Future<List<AdminUserRow>> users(String query);
  Future<void> sanction(String userId, UserSanction sanction, {required String reason, String? totp});
  Future<void> resetSessions(String userId);
  Future<void> exportUserData(String userId);

  Future<List<AdminTicket>> tickets();
  Future<void> replyToTicket(String id, String message, {bool resolve = false});

  Future<List<RefundCase>> refunds();
  Future<void> approveRefund(String id, {String? totp});

  Future<List<PricedPlan>> prices();
  Future<void> setPrice(String planCode, {required int pricePaise, required int shownPaise, required String totp});
  Future<void> setPlanProviders(
    String planCode, {
    required String playProductId,
    required String razorpayPlanId,
    required String totp,
  });
  Future<void> markPlaySynced(String planCode, {required String totp});

  Future<List<AdminPromo>> promos();
  Future<void> savePromo(AdminPromo promo, {required String totp});

  /// Resuming a code (paused false) needs the authenticator code.
  Future<void> setPromoPaused(String code, {required bool paused, String? totp});

  Future<List<SystemSetting>> settings();
  Future<void> setSetting(String key, Object value, {required String totp});

  Future<List<StaffUser>> staff();
  Future<void> saveStaff(StaffUser staff, {required String totp});

  Future<List<AuditEntry>> audit(String query);

  Future<List<FaqDraft>> faq();
  Future<void> saveFaq(FaqDraft article);
  Future<void> deleteFaq(String id);

  Future<List<LegalDoc>> legalDocs();
  Future<void> publishLegal(LegalDraft draft, {required String totp});
  Future<List<String>> wordList(WordListKind kind);
  Future<void> saveWordList(WordListKind kind, List<String> phrases);

  /// Moderation reason codes, every one including inactive (section 6.6).
  Future<List<ReasonCode>> reasonCodes();

  /// Saves the whole list in this order; codes left out are kept unchanged.
  Future<void> saveReasonCodes(List<ReasonCode> codes);

  /// Reported listings and reviews, those hidden automatically first.
  Future<List<ReportItem>> reports();

  /// Resolves every unresolved report of one item; a listing needs a
  /// rejection reason code when action is taken.
  Future<void> decideReport(
    ReportTarget target,
    String id,
    ReportDecision decision, {
    String? reasonCode,
    String message = '',
  });

  Future<List<StaffReview>> staffReviews({ReviewFilter filter = ReviewFilter.attention, String query = ''});

  /// Shows or hides a review and/or its reply; the reason is audited.
  Future<void> setReviewVisibility(String id, {ReviewState? review, ReviewState? reply, required String reason});

  Future<List<ZeroResultPlace>> zeroResults(int days);
  Future<List<AbuseFlag>> abuseFlags();

  /// Support ticket categories, every one including inactive.
  Future<List<TicketCategoryDraft>> ticketCategories();

  /// Saves the whole list in this order; categories left out are kept.
  Future<void> saveTicketCategories(List<TicketCategoryDraft> categories);
  Future<List<LocalityDraft>> localities(String query);
  Future<void> saveLocality(LocalityDraft locality);

  /// Nearby places typed by publishers, waiting to be curated (LIST-10).
  Future<List<PlaceRequest>> placeRequests({PlaceRequestStatus status = PlaceRequestStatus.open});
  Future<void> decidePlaceRequest(String id, PlaceRequestStatus status);
}

Json _obj(Object? v) => v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};

/// One entered cost line.
@immutable
class CostLine {
  const CostLine({required this.item, this.amountPaise, this.note = ''});
  final String item;
  final int? amountPaise;
  final String note;
}

/// Successful payments through one provider in the month.
@immutable
class PaymentTotal {
  const PaymentTotal({required this.amountPaise, required this.count});
  final int amountPaise;
  final int count;
}

/// One month of costs and measured provider usage (COST-01).
@immutable
class CostMonth {
  const CostMonth({
    required this.items,
    required this.totalPaise,
    required this.previousTotalPaise,
    this.usage = const {},
    this.photos = 0,
    this.privateBytes = 0,
    this.publicBytes = 0,
    this.payments = const {},
  });

  final List<CostLine> items;
  final int totalPaise;
  final int previousTotalPaise;
  final Map<String, int> usage;
  final int photos;
  final int privateBytes;
  final int publicBytes;
  final Map<String, PaymentTotal> payments;
}

CostMonth costMonthFromJson(Json j) {
  final storage = _obj(j['storage']);
  return CostMonth(
    items: _list(
      j['items'],
      (x) => CostLine(
        item: x['item'] as String,
        amountPaise: intOrNull(x['amountPaise']),
        note: x['note'] as String? ?? '',
      ),
    ),
    totalPaise: intOrNull(j['totalPaise']) ?? 0,
    previousTotalPaise: intOrNull(j['previousTotalPaise']) ?? 0,
    usage: _counts(j['usage']),
    photos: intOrNull(storage['photos']) ?? 0,
    privateBytes: intOrNull(storage['privateBytes']) ?? 0,
    publicBytes: intOrNull(storage['publicBytes']) ?? 0,
    payments: _obj(j['payments']).map(
      (k, v) => MapEntry(
        k,
        PaymentTotal(amountPaise: intOrNull(_obj(v)['amountPaise']) ?? 0, count: intOrNull(_obj(v)['count']) ?? 0),
      ),
    ),
  );
}

List<T> _list<T>(Object? v, T Function(Json) f) => [for (final x in (v as List? ?? const [])) f(_obj(x))];
T _enum<T extends Enum>(List<T> values, Object? v, T fallback) => values.asNameMap()[v] ?? fallback;
Map<String, int> _counts(Object? v) => _obj(v).map((k, x) => MapEntry(k, (x as num).toInt()));
DateTime _time(Object? v) => DateTime.parse(v as String).toUtc();

Permissions _permissionsFromJson(Object? value) {
  final result = <AdminFeature, Set<AdminAction>>{};
  _obj(value).forEach((key, actions) {
    final feature = AdminFeature.values.asNameMap()[key];
    if (feature == null) return;
    // Unknown features or actions from a newer server are ignored, never granted.
    result[feature] = {for (final a in (actions as List? ?? const [])) ?AdminAction.values.asNameMap()[a]};
  });
  return result;
}

StaffUser staffFromJson(Json j) => StaffUser(
  id: j['id'] as String,
  name: j['name'] as String? ?? '',
  email: j['email'] as String? ?? '',
  isSuperAdmin: j['isSuperAdmin'] as bool? ?? false,
  disabled: j['disabled'] as bool? ?? false,
  mustChangePassword: j['mustChangePassword'] as bool? ?? false,
  permissions: _permissionsFromJson(j['permissions']),
);

Json staffToJson(StaffUser s) => {
  'id': ?(s.id.isEmpty ? null : s.id),
  'name': s.name,
  'email': s.email,
  'disabled': s.disabled,
  'permissions': {
    for (final e in s.permissions.entries)
      if (e.value.isNotEmpty) e.key.name: [for (final a in e.value) a.name],
  },
};

QueueItem _queueItem(Json j) => QueueItem(
  id: j['id'] as String,
  listingName: j['listingName'] as String? ?? '',
  category: _enum(PropertyCategory.values, j['category'], PropertyCategory.flat),
  publisherName: j['publisherName'] as String? ?? '',
  publisherRole: _enum(UserRole.values, j['publisherRole'], UserRole.owner),
  city: j['city'] as String? ?? '',
  submittedAt: _time(j['submittedAt']),
  flags: [for (final f in (j['flags'] as List? ?? const [])) '$f'],
);

SupportTicket _ticket(Json j) => SupportTicket(
  id: j['id'] as String,
  category: TicketCategory(
    code: j['category'] as String? ?? 'other',
    label: (j['categoryLabel'] as String?) ?? (j['category'] as String? ?? 'other'),
  ),
  status: _enum(TicketStatus.values, j['status'], TicketStatus.open),
  createdAt: _time(j['createdAt']),
  messages: _list(
    j['messages'],
    (m) => TicketMessage(
      text: m['text'] as String? ?? '',
      at: _time(m['at']),
      fromStaff: m['fromStaff'] as bool? ?? false,
    ),
  ),
);

class HttpAdminApi implements AdminApi {
  HttpAdminApi(this._c);
  final ApiClient _c;

  /// Sensitive writes carry the fresh TOTP code in the body.
  static Json _with(Json body, {String? totp, String? reason}) => {...body, 'totp': ?totp, 'reason': ?reason};

  @override
  Future<StaffUser?> restoreSession() async {
    if (!await _c.hasSession) return null;
    try {
      return staffFromJson(await _c.get('/me'));
    } on ApiException catch (e) {
      if (e.code == ApiErrorCode.unauthorized) return null;
      rethrow;
    }
  }

  @override
  Future<TotpChallenge> signIn(String email, String password) async {
    final json = await _c.post(
      '/auth/login',
      auth: false,
      body: {'email': email.trim().toLowerCase(), 'password': password},
    );
    return TotpChallenge(json['challenge'] as String);
  }

  @override
  Future<StaffUser> verifyTotp(TotpChallenge challenge, String code) async {
    final json = await _c.post('/auth/totp', auth: false, body: {'challenge': challenge.token, 'code': code});
    await _c.setTokens(ApiClient.tokensFromJson(json));
    return staffFromJson(_obj(json['staff']));
  }

  @override
  Future<void> changePassword({required String current, required String next, required String totp}) =>
      _c.post('/me/password', body: {'currentPassword': current, 'newPassword': next, 'totp': totp});

  @override
  Future<void> signOut() async {
    try {
      await _c.post('/auth/logout');
    } on ApiException {
      // Signing out always succeeds locally.
    } finally {
      await _c.clearTokens();
    }
  }

  @override
  Future<AdminDashboard> dashboard() async {
    final j = await _c.get('/dashboard');
    return AdminDashboard(
      newUsersByRole: _counts(j['newUsersByRole']),
      listingsByStatus: _counts(j['listingsByStatus']),
      revenuePaiseByPlan: _counts(j['revenuePaiseByPlan']),
      topCities: _counts(j['topCities']),
      queueSize: intOrNull(j['queueSize']) ?? 0,
      oldestQueueHours: intOrNull(j['oldestQueueHours']) ?? 0,
      activeSubscriptions: intOrNull(j['activeSubscriptions']) ?? 0,
      tagsToday: intOrNull(j['tagsToday']) ?? 0,
      refundsPending: intOrNull(j['refundsPending']) ?? 0,
      errorRatePercent: (j['errorRatePercent'] as num? ?? 0).toDouble(),
    );
  }

  @override
  Future<CostMonth> costs(DateTime month) async =>
      costMonthFromJson(await _c.get('/costs', query: {'month': _month(month)}));

  @override
  Future<void> saveCost(DateTime month, String item, {required int? amountPaise, String note = ''}) =>
      _c.put('/costs/${_month(month)}/$item', body: {'amountPaise': amountPaise, 'note': note});

  static String _month(DateTime m) => '${m.year}-${m.month.toString().padLeft(2, '0')}';

  @override
  Future<List<QueueItem>> moderationQueue() async => _list((await _c.get('/moderation/queue'))['items'], _queueItem);

  @override
  Future<ModerationCase> moderationCase(String id) async {
    final j = await _c.get('/moderation/queue/$id');
    final history = _obj(j['publisherHistory']);
    final declaration = _obj(j['declaration']);
    final content = contentFromJson(_obj(j['content']));
    final flagged = _obj(j['photoFlags']);
    return ModerationCase(
      item: _queueItem(_obj(j['item'])),
      content: content,
      photos: [for (final p in content.photos) PhotoCheck(photo: p, flagReason: flagged[p.id] as String?)],
      reasonCodes: _list(
        j['reasonCodes'],
        (r) => ReasonCode(
          code: r['code'] as String,
          label: r['label'] as String? ?? '',
          decision: _enum(ModerationDecision.values, r['decision'], ModerationDecision.requestChanges),
        ),
      ),
      publisherLive: intOrNull(history['live']) ?? 0,
      publisherRejected: intOrNull(history['rejected']) ?? 0,
      publisherReports: intOrNull(history['reports']) ?? 0,
      duplicates: _list(
        j['duplicates'],
        (d) => DuplicateCandidate(
          id: d['id'] as String,
          name: d['name'] as String? ?? '',
          status: d['status'] as String? ?? '',
          publisherRole: _enum(UserRole.values, d['publisherRole'], UserRole.owner),
          samePublisher: d['samePublisher'] == true,
          reasons: [for (final r in (d['reasons'] as List? ?? const [])) '$r'],
          confirmed: d['confirmed'] == true,
        ),
      ),
      documents: _list(
        j['documents'],
        (d) => CaseDocument(
          id: d['id'] as String,
          contentType: d['contentType'] as String? ?? '',
          bytes: intOrNull(d['bytes']) ?? 0,
          uploadedAt: _time(d['uploadedAt']),
          url: d['url'] as String? ?? '',
        ),
      ),
      declarationVersion: intOrNull(declaration['version']),
      declarationName: declaration['typedName'] as String?,
      declarationSignedAt: declaration['signedAt'] == null ? null : _time(declaration['signedAt']),
      declarationHash: declaration['sha256'] as String?,
    );
  }

  @override
  Future<void> decide(
    String id,
    ModerationDecision decision, {
    String? reasonCode,
    String message = '',
    String? totp,
  }) => _c.post(
    '/moderation/queue/$id/decision',
    idempotencyKey: newIdempotencyKey(),
    body: {'decision': decision.name, 'reasonCode': ?reasonCode, 'message': message, 'totp': ?totp},
  );

  @override
  Future<String> declarationPdfUrl(String id) async =>
      (await _c.post('/moderation/queue/$id/declaration-pdf'))['url'] as String;

  @override
  Future<List<AdminUserRow>> users(String query) async => _list(
    (await _c.get('/users', query: {'q': query}))['items'],
    (j) => AdminUserRow(
      id: j['id'] as String,
      name: j['name'] as String? ?? '',
      email: j['email'] as String? ?? '',
      role: _enum(UserRole.values, j['role'], UserRole.tenant),
      status: _enum(AccountStatus.values, j['status'], AccountStatus.active),
      createdAt: _time(j['createdAt']),
      listingCount: intOrNull(j['listingCount']) ?? 0,
      suspendedUntil: j['suspendedUntil'] == null ? null : _time(j['suspendedUntil']),
      reason: j['reason'] as String?,
    ),
  );

  @override
  Future<void> sanction(String userId, UserSanction sanction, {required String reason, String? totp}) => _c.post(
    '/users/$userId/sanction',
    idempotencyKey: newIdempotencyKey(),
    body: _with({'sanction': sanction.name}, totp: totp, reason: reason),
  );

  @override
  Future<void> resetSessions(String userId) => _c.post('/users/$userId/reset-sessions');

  @override
  Future<void> exportUserData(String userId) =>
      _c.post('/users/$userId/data-export', idempotencyKey: newIdempotencyKey());

  @override
  Future<List<AdminTicket>> tickets() async => _list(
    (await _c.get('/tickets'))['items'],
    (j) => AdminTicket(ticket: _ticket(_obj(j['ticket'])), userName: j['userName'] as String? ?? ''),
  );

  @override
  Future<void> replyToTicket(String id, String message, {bool resolve = false}) =>
      _c.post('/tickets/$id/messages', body: {'message': message, 'resolve': resolve});

  @override
  Future<List<RefundCase>> refunds() async => _list(
    (await _c.get('/refunds'))['items'],
    (j) => RefundCase(
      id: j['id'] as String,
      userName: j['userName'] as String? ?? '',
      planCode: j['planCode'] as String? ?? '',
      amountPaise: intOrNull(j['amountPaise']) ?? 0,
      status: j['status'] as String? ?? '',
      requestedAt: _time(j['requestedAt']),
    ),
  );

  @override
  Future<void> approveRefund(String id, {String? totp}) => _c.post(
    '/refunds/$id/approve',
    idempotencyKey: 'refund-$id',
    body: _with({}, totp: totp),
  );

  @override
  Future<List<PricedPlan>> prices() async => _list(
    (await _c.get('/prices'))['items'],
    (j) => PricedPlan(
      plan: Plan(
        code: j['code'] as String,
        audience: _enum(PlanAudience.values, j['audience'], PlanAudience.tenant),
        days: intOrNull(j['days']) ?? 0,
        shownPaise: intOrNull(j['shownPaise']) ?? 0,
        pricePaise: intOrNull(j['pricePaise']) ?? 0,
        priceVersion: intOrNull(j['priceVersion']) ?? 1,
      ),
      playSynced: j['playSynced'] as bool? ?? false,
      playProductId: j['playProductId'] as String? ?? '',
      razorpayPlanId: j['razorpayPlanId'] as String? ?? '',
      active: j['active'] as bool? ?? true,
    ),
  );

  @override
  Future<void> setPlanProviders(
    String planCode, {
    required String playProductId,
    required String razorpayPlanId,
    required String totp,
  }) => _c.post(
    '/prices/$planCode/providers',
    body: _with({'playProductId': playProductId.trim(), 'razorpayPlanId': razorpayPlanId.trim()}, totp: totp),
  );

  @override
  Future<void> markPlaySynced(String planCode, {required String totp}) =>
      _c.post('/prices/$planCode/play-synced', body: _with({}, totp: totp));

  @override
  Future<void> setPrice(String planCode, {required int pricePaise, required int shownPaise, required String totp}) =>
      _c.post(
        '/prices/$planCode',
        idempotencyKey: newIdempotencyKey(),
        body: _with({'pricePaise': pricePaise, 'shownPaise': shownPaise}, totp: totp),
      );

  @override
  Future<List<AdminPromo>> promos() async => _list(
    (await _c.get('/promo'))['items'],
    (j) => AdminPromo(
      code: j['code'] as String,
      kind: _enum(PromoKind.values, j['kind'], PromoKind.percentOff),
      value: intOrNull(j['value']) ?? 0,
      used: intOrNull(j['used']) ?? 0,
      totalLimit: intOrNull(j['totalLimit']),
      perUserLimit: intOrNull(j['perUserLimit']),
      firstPurchaseOnly: j['firstPurchaseOnly'] as bool? ?? false,
      paused: j['paused'] as bool? ?? false,
    ),
  );

  @override
  Future<void> savePromo(AdminPromo promo, {required String totp}) => _c.post(
    '/promo',
    idempotencyKey: newIdempotencyKey(),
    body: _with({
      'code': promo.code,
      'kind': promo.kind.name,
      'value': promo.value,
      'totalLimit': promo.totalLimit,
      'perUserLimit': promo.perUserLimit,
      'firstPurchaseOnly': promo.firstPurchaseOnly,
    }, totp: totp),
  );

  @override
  Future<void> setPromoPaused(String code, {required bool paused, String? totp}) =>
      _c.patch('/promo/$code', body: {'paused': paused, 'totp': ?totp});

  @override
  Future<List<SystemSetting>> settings() async => _list(
    (await _c.get('/settings'))['items'],
    (j) => SystemSetting(
      key: j['key'] as String,
      group: j['group'] as String? ?? '',
      label: j['label'] as String? ?? j['key'] as String,
      description: j['description'] as String? ?? '',
      kind: _enum(SettingKind.values, j['kind'], SettingKind.text),
      value: j['value'] as Object? ?? '',
      min: intOrNull(j['min']),
      max: intOrNull(j['max']),
      options: [for (final o in (j['options'] as List? ?? const [])) '$o'],
    ),
  );

  @override
  Future<void> setSetting(String key, Object value, {required String totp}) =>
      _c.patch('/settings/$key', body: _with({'value': value}, totp: totp));

  @override
  Future<List<StaffUser>> staff() async => _list((await _c.get('/staff'))['items'], staffFromJson);

  @override
  Future<void> saveStaff(StaffUser staff, {required String totp}) => _c.post(
    '/staff',
    idempotencyKey: newIdempotencyKey(),
    body: _with(staffToJson(staff), totp: totp),
  );

  @override
  Future<List<AuditEntry>> audit(String query) async => _list(
    (await _c.get('/audit', query: {'q': query}))['items'],
    (j) => AuditEntry(
      id: j['id'] as String,
      at: _time(j['at']),
      staffName: j['staffName'] as String? ?? '',
      action: j['action'] as String? ?? '',
      target: j['target'] as String? ?? '',
      reason: j['reason'] as String? ?? '',
      before: j['before'] as String? ?? '',
      after: j['after'] as String? ?? '',
    ),
  );

  @override
  Future<List<FaqDraft>> faq() async => _list(
    (await _c.get('/content/faq'))['items'],
    (j) => FaqDraft(
      id: j['id'] as String?,
      category: j['category'] as String? ?? '',
      question: j['question'] as String? ?? '',
      answer: j['answer'] as String? ?? '',
      published: j['published'] as bool? ?? false,
    ),
  );

  @override
  Future<void> saveFaq(FaqDraft a) => _c.post(
    '/content/faq',
    body: {'id': ?a.id, 'category': a.category, 'question': a.question, 'answer': a.answer, 'published': a.published},
  );

  @override
  Future<void> deleteFaq(String id) => _c.delete('/content/faq/$id');

  @override
  Future<List<LegalDoc>> legalDocs() async => _list(
    (await _c.get('/content/legal'))['items'],
    (j) => LegalDoc(
      type: _enum(LegalDocType.values, j['type'], LegalDocType.terms),
      version: intOrNull(j['version']) ?? 0,
      title: j['title'] as String? ?? '',
      sections: _list(j['sections'], (s) => (heading: s['heading'] as String? ?? '', body: s['body'] as String? ?? '')),
      material: j['material'] as bool? ?? false,
      publishedAt: _time(j['publishedAt']),
    ),
  );

  @override
  Future<void> publishLegal(LegalDraft draft, {required String totp}) => _c.post(
    '/content/legal',
    body: _with({
      'type': draft.type.name,
      'title': draft.title,
      'material': draft.material,
      'sections': [
        for (final s in draft.sections) {'heading': s.heading, 'body': s.body},
      ],
    }, totp: totp),
  );

  @override
  Future<List<String>> wordList(WordListKind kind) async => [
    for (final p in ((await _c.get('/content/word-lists/${kind.name}'))['phrases'] as List? ?? const [])) '$p',
  ];

  @override
  Future<void> saveWordList(WordListKind kind, List<String> phrases) =>
      _c.post('/content/word-lists/${kind.name}', body: {'phrases': phrases});

  @override
  Future<List<ReasonCode>> reasonCodes() async => _list(
    (await _c.get('/content/reason-codes'))['items'],
    (r) => ReasonCode(
      code: r['code'] as String,
      label: r['label'] as String? ?? '',
      decision: _enum(ModerationDecision.values, r['decision'], ModerationDecision.requestChanges),
      active: r['active'] as bool? ?? true,
    ),
  );

  @override
  Future<void> saveReasonCodes(List<ReasonCode> codes) => _c.post(
    '/content/reason-codes',
    body: {
      'items': [
        for (final c in codes) {'code': c.code, 'label': c.label, 'decision': c.decision.name, 'active': c.active},
      ],
    },
  );

  @override
  Future<List<ReportItem>> reports() async => _list(
    (await _c.get('/reports'))['items'],
    (j) => ReportItem(
      target: _enum(ReportTarget.values, j['target'], ReportTarget.listing),
      targetId: j['targetId'] as String,
      listingId: j['listingId'] as String? ?? '',
      listingName: j['listingName'] as String? ?? '',
      reviewText: j['reviewText'] as String?,
      itemStatus: j['itemStatus'] as String? ?? '',
      underReview: j['status'] == 'underReview',
      reporters: intOrNull(j['reporters']) ?? 0,
      reasons: {for (final e in _obj(j['reasons']).entries) e.key: intOrNull(e.value) ?? 0},
      notes: [for (final n in (j['notes'] as List? ?? const [])) '$n'],
      firstAt: _time(j['firstAt']),
      lastAt: _time(j['lastAt']),
    ),
  );

  @override
  Future<void> decideReport(
    ReportTarget target,
    String id,
    ReportDecision decision, {
    String? reasonCode,
    String message = '',
  }) => _c.post(
    '/reports/${target.name}/$id/decision',
    body: {'decision': decision.name, 'reasonCode': ?reasonCode, 'message': message},
  );

  @override
  Future<List<StaffReview>> staffReviews({ReviewFilter filter = ReviewFilter.attention, String query = ''}) async =>
      _list(
        (await _c.get('/reviews', query: {'status': filter.name, 'q': query}))['items'],
        (j) => StaffReview(
          id: j['id'] as String,
          listingId: j['listingId'] as String? ?? '',
          listingName: j['listingName'] as String? ?? '',
          author: j['author'] as String? ?? '',
          stars: intOrNull(j['stars']) ?? 0,
          text: j['text'] as String? ?? '',
          status: _enum(ReviewState.values, j['status'], ReviewState.visible),
          reply: j['reply'] as String?,
          replyStatus: j['replyStatus'] == null
              ? null
              : _enum(ReviewState.values, j['replyStatus'], ReviewState.visible),
          createdAt: _time(j['createdAt']),
        ),
      );

  @override
  Future<void> setReviewVisibility(String id, {ReviewState? review, ReviewState? reply, required String reason}) =>
      _c.post('/reviews/$id/visibility', body: {'review': ?review?.name, 'reply': ?reply?.name, 'reason': reason});

  @override
  Future<List<ZeroResultPlace>> zeroResults(int days) async => _list(
    (await _c.get('/search/zero-results', query: {'days': days}))['items'],
    (j) => ZeroResultPlace(
      placeId: j['placeId'] as String,
      name: j['name'] as String? ?? '',
      kind: j['kind'] as String? ?? '',
      city: j['city'] as String? ?? '',
      state: j['state'] as String? ?? '',
      searches: intOrNull(j['searches']) ?? 0,
      zeroResults: intOrNull(j['zeroResults']) ?? 0,
      withFilters: intOrNull(j['withFilters']) ?? 0,
    ),
  );

  @override
  Future<List<AbuseFlag>> abuseFlags() async => _list(
    (await _c.get('/security/flags'))['items'],
    (j) => AbuseFlag(
      kind: j['kind'] as String? ?? '',
      userId: j['userId'] as String?,
      userName: j['userName'] as String?,
      email: j['email'] as String?,
      endpoint: j['endpoint'] as String? ?? '',
      blocks: intOrNull(j['blocks']) ?? 0,
      firstAt: _time(j['firstAt']),
      lastAt: _time(j['lastAt']),
    ),
  );

  @override
  Future<List<TicketCategoryDraft>> ticketCategories() async => _list(
    (await _c.get('/content/ticket-categories'))['items'],
    (j) => TicketCategoryDraft(
      code: j['code'] as String,
      label: j['label'] as String? ?? '',
      active: j['active'] as bool? ?? true,
    ),
  );

  @override
  Future<void> saveTicketCategories(List<TicketCategoryDraft> categories) => _c.post(
    '/content/ticket-categories',
    body: {
      'items': [
        for (final c in categories) {'code': c.code, 'label': c.label, 'active': c.active},
      ],
    },
  );

  @override
  Future<void> confirmDuplicate(String id, String of) =>
      _c.post('/moderation/listings/$id/duplicate', body: {'of': of});

  @override
  Future<void> separateDuplicate(String id) => _c.post('/moderation/listings/$id/separate');

  @override
  Future<List<PlaceRequest>> placeRequests({PlaceRequestStatus status = PlaceRequestStatus.open}) async => _list(
    (await _c.get('/content/place-requests', query: {'status': status.name}))['items'],
    (j) => PlaceRequest(
      id: j['id'] as String,
      name: j['name'] as String? ?? '',
      pincode: j['pincode'] as String? ?? '',
      city: j['city'] as String? ?? '',
      category: j['category'] as String? ?? '',
      status: _enum(PlaceRequestStatus.values, j['status'], PlaceRequestStatus.open),
      listings: intOrNull(j['listings']) ?? 0,
      updatedAt: _time(j['updatedAt']),
    ),
  );

  @override
  Future<void> decidePlaceRequest(String id, PlaceRequestStatus status) =>
      _c.post('/content/place-requests/$id', body: {'status': status.name});

  @override
  Future<List<LocalityDraft>> localities(String query) async => _list(
    (await _c.get('/content/localities', query: {'q': query}))['items'],
    (j) => LocalityDraft(
      id: j['id'] as String?,
      name: j['name'] as String? ?? '',
      city: j['city'] as String? ?? '',
      state: j['state'] as String? ?? '',
      district: j['district'] as String? ?? '',
      pincodes: [for (final p in (j['pincodes'] as List? ?? const [])) '$p'],
      lat: (j['lat'] as num? ?? 0).toDouble(),
      lng: (j['lng'] as num? ?? 0).toDouble(),
      aliases: _list(
        j['aliases'],
        (a) => (alias: a['alias'] as String? ?? '', kind: _enum(AliasKind.values, a['kind'], AliasKind.short)),
      ),
    ),
  );

  @override
  Future<void> saveLocality(LocalityDraft l) => _c.post(
    '/content/localities',
    body: {
      'id': ?l.id,
      'name': l.name,
      'city': l.city,
      'state': l.state,
      'district': l.district,
      'pincodes': l.pincodes,
      'lat': l.lat,
      'lng': l.lng,
      'aliases': [
        for (final a in l.aliases) {'alias': a.alias, 'kind': a.kind.name},
      ],
    },
  );
}
