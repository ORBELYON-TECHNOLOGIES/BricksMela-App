import 'package:meta/meta.dart';

import 'engagement.dart';
import 'enums.dart';
import 'listing.dart';

/// The free preview: the only listing information sent without an active
/// tenant plan (BR-10, ACCESS-01). This type has no other fields on purpose,
/// so the app can never receive hidden data to 'hide' on screen.
@immutable
class ListingPreview {
  const ListingPreview({
    required this.id,
    required this.name,
    required this.category,
    required this.publisherRole,
    required this.city,
    this.coverUrl,
    this.coverThumbUrl,
    this.coverBlurHash,
    this.rentPaise,
    this.rentIsFrom = false,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.lockedPhotoCount = 0,
    this.featured = false,
  });

  final String id;
  final String name;
  final PropertyCategory category;
  final UserRole publisherRole;
  final String city;
  final String? coverUrl;

  /// The cover at 400 px (about 15 KB) for cards and lists (MEDIA-05).
  final String? coverThumbUrl;
  final String? coverBlurHash;
  final int? rentPaise;

  /// 'From X / month' for PG and hostel.
  final bool rentIsFrom;
  final double ratingAvg;
  final int ratingCount;

  /// How many more photos a plan unlocks ('+N photos'); the photos
  /// themselves are never sent, not even blurred.
  final int lockedPhotoCount;

  /// Boosted listing in a labelled 'Featured' slot (code ready, section 4.7).
  final bool featured;
}

/// Publisher identity shown to subscribed tenants (BR-11): first name and
/// last initial only. There is no profile photo.
@immutable
class PublisherIdentity {
  const PublisherIdentity({
    required this.displayName,
    required this.role,
    required this.memberSince,
    required this.whatsappVerified,
    this.idVerified = false,
  });

  final String displayName;
  final UserRole role;
  final DateTime memberSince;
  final bool whatsappVerified;

  /// 'Verified ID': the publisher passed DigiLocker e-KYC (MOD-05).
  final bool idVerified;
}

/// Honest signals (section 26.6): every value comes from real data and is
/// null or false when its threshold is not met. Never invented.
@immutable
class HonestSignals {
  const HonestSignals({
    required this.publishedAt,
    required this.updatedAt,
    this.viewedToday,
    this.savedBy,
    this.belowTypicalRent = false,
    this.recentlyConfirmed,
  });

  final DateTime publishedAt;
  final DateTime updatedAt;

  /// Unique viewers today, present only at the Super Admin threshold (5).
  final int? viewedToday;

  /// Save count, present only at the threshold (3).
  final int? savedBy;
  final bool belowTypicalRent;

  /// true: 'Recently confirmed'; false: 'Not confirmed recently'; null: neither.
  final bool? recentlyConfirmed;
}

enum MoveInItem { deposit, advanceRent, firstMonthRent, brokerage, oneTimeCharges }

/// Total move-in cost (section 5.1, part 9). Unknown amounts are listed in
/// [notStated] and are never assumed to be zero.
@immutable
class MoveInCost {
  const MoveInCost({required this.items, required this.notStated});

  final Map<MoveInItem, int> items;
  final Set<MoveInItem> notStated;

  int get totalPaise => items.values.fold(0, (a, b) => a + b);
  bool get isComplete => notStated.isEmpty;
}

/// The full listing, sent only to tenants with an active plan and to the
/// listing's own publisher (BR-11, ACCESS-02).
@immutable
class ListingDetails {
  const ListingDetails({
    required this.preview,
    required this.content,
    required this.signals,
    required this.publisher,
    required this.moveInCost,
    required this.strengthPct,
    this.reviews = const [],
    this.alsoListedBy = const [],
    this.locationExact = false,
    this.distanceKm,
    this.myTag,
    this.myReview,
    this.viewerIsPublisher = false,
  });

  final ListingPreview preview;
  final ListingContent content;
  final HonestSignals signals;
  final PublisherIdentity publisher;
  final MoveInCost moveInCost;
  final int strengthPct;
  final List<Review> reviews;

  /// Confirmed duplicates of the same property (BR-34).
  final List<ListingPreview> alsoListedBy;

  /// 'Exact location' only with the publisher's GPS point (BR-29).
  final bool locationExact;
  final double? distanceKm;
  final TagInfo? myTag;
  final Review? myReview;

  /// True when the viewer published this listing: they see everything but
  /// cannot Tag, review or reveal their own number.
  final bool viewerIsPublisher;

  String get id => preview.id;

  /// Reviews need an active plan and a confirmed, not withdrawn Tag (BR-23).
  bool get canReview => !viewerIsPublisher && (myTag?.isActive ?? false);
}

/// What a viewer receives for a listing: the free preview, or everything.
sealed class ListingView {
  const ListingView();
  ListingPreview get preview;
}

final class LockedListing extends ListingView {
  const LockedListing(this.preview);
  @override
  final ListingPreview preview;
}

final class UnlockedListing extends ListingView {
  const UnlockedListing(this.details);
  final ListingDetails details;
  @override
  ListingPreview get preview => details.preview;
}

/// Counts only: a tenant's identity reaches the publisher solely through a
/// confirmed Tag (BR-30).
@immutable
class ListingStats {
  const ListingStats({this.views = 0, this.uniqueViewers = 0, this.favourites = 0, this.numberTaps = 0, this.tags = 0});

  final int views;
  final int uniqueViewers;
  final int favourites;
  final int numberTaps;
  final int tags;

  /// Conversion = Tags / unique viewers (section 3.3).
  double get conversion => uniqueViewers == 0 ? 0 : tags / uniqueViewers;
}

/// A publisher's own listing, as managed from the Listings tab.
@immutable
class PublisherListing {
  const PublisherListing({
    required this.id,
    required this.content,
    required this.status,
    required this.strengthPct,
    required this.createdAt,
    required this.updatedAt,
    this.statusNote,
    this.previousStatus,
    this.publishedAt,
    this.lastConfirmedAt,
    this.stats = const ListingStats(),
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.documentsRequested = false,
    this.documentsNote,
  });

  final String id;
  final ListingContent content;
  final ListingStatus status;
  final int strengthPct;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Moderator message (Changes Requested) or reason (Rejected, Suspended).
  final String? statusNote;
  final ListingStatus? previousStatus;
  final DateTime? publishedAt;
  final DateTime? lastConfirmedAt;
  final ListingStats stats;
  final double ratingAvg;
  final int ratingCount;

  /// A moderator asked for supporting documents and the review waits for
  /// them (PRIV-03): the app offers 'Send documents'.
  final bool documentsRequested;

  /// What the moderator asked for, while documents are requested.
  final String? documentsNote;

  PublisherListing copyWith({
    ListingContent? content,
    ListingStatus? status,
    int? strengthPct,
    DateTime? updatedAt,
    Opt<String>? statusNote,
    Opt<ListingStatus>? previousStatus,
    Opt<DateTime>? publishedAt,
    Opt<DateTime>? lastConfirmedAt,
    ListingStats? stats,
  }) => PublisherListing(
    id: id,
    content: content ?? this.content,
    status: status ?? this.status,
    strengthPct: strengthPct ?? this.strengthPct,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    statusNote: statusNote == null ? this.statusNote : statusNote.value,
    previousStatus: previousStatus == null ? this.previousStatus : previousStatus.value,
    publishedAt: publishedAt == null ? this.publishedAt : publishedAt.value,
    lastConfirmedAt: lastConfirmedAt == null ? this.lastConfirmedAt : lastConfirmedAt.value,
    stats: stats ?? this.stats,
    ratingAvg: ratingAvg,
    ratingCount: ratingCount,
    documentsRequested: documentsRequested,
    documentsNote: documentsNote,
  );
}

/// The signed, role-specific declaration text (section 6.1). Versioned by
/// the Super Admin after legal review.
@immutable
class DeclarationText {
  const DeclarationText({required this.role, required this.version, required this.common, required this.roleSpecific});

  final UserRole role;
  final int version;
  final List<String> common;
  final String roleSpecific;
}

/// What the publisher submits with a listing (section 6.2). The server adds
/// time, device, IP and the SHA-256 hash, and stores the record immutably.
@immutable
class DeclarationSignature {
  const DeclarationSignature({
    required this.declarationVersion,
    required this.typedName,
    required this.signaturePng,
    required this.agreed,
  });

  final int declarationVersion;
  final String typedName;
  final List<int> signaturePng;
  final bool agreed;
}

/// A document sent to the moderators for a listing's review (PRIV-03). It is
/// stored privately and deleted 30 days after the decision.
@immutable
class SentDocument {
  const SentDocument({required this.id, required this.contentType, required this.bytes, this.uploadedAt});

  final String id;
  final String contentType;
  final int bytes;
  final DateTime? uploadedAt;

  bool get isPdf => contentType == 'application/pdf';
}
