import 'package:meta/meta.dart';

import 'billing.dart';
import 'enums.dart';
import 'listing_views.dart';

/// The tenant's side of a Tag ('I am interested', BR-12).
@immutable
class TagInfo {
  const TagInfo({
    required this.leadId,
    required this.listingId,
    required this.shareCall,
    required this.shareWhatsApp,
    required this.taggedAt,
    this.message = '',
    this.roomOptionId,
    this.withdrawnAt,
  });

  final String leadId;
  final String listingId;
  final bool shareCall;
  final bool shareWhatsApp;
  final DateTime taggedAt;
  final String message;
  final String? roomOptionId;
  final DateTime? withdrawnAt;

  bool get isActive => withdrawnAt == null;
}

/// What the tenant explicitly agrees to share. Nothing is shared and no lead
/// is created until this is confirmed (TAG-01).
@immutable
class TagRequest {
  const TagRequest({
    required this.listingId,
    required this.shareCall,
    required this.shareWhatsApp,
    required this.idempotencyKey,
    this.message = '',
    this.roomOptionId,
  }) : assert(shareCall || shareWhatsApp, 'At least one contact method must be shared');

  static const int maxMessageLength = 300;

  final String listingId;
  final bool shareCall;
  final bool shareWhatsApp;

  /// Ten rapid taps create one lead (TAG-02).
  final String idempotencyKey;
  final String message;
  final String? roomOptionId;
}

/// A listing in the tenant's Tagged tab.
@immutable
class TaggedListing {
  const TaggedListing({required this.tag, required this.preview, this.myRating});

  final TagInfo tag;
  final ListingPreview preview;
  final int? myRating;
}

@immutable
class LeadEvent {
  const LeadEvent({required this.status, required this.at});
  final LeadStatus status;
  final DateTime at;
}

/// The record a Tag creates in the publisher's dashboard. The tenant's number
/// is present only while the Tag is not withdrawn. Leads cannot be exported.
@immutable
class Lead {
  const Lead({
    required this.id,
    required this.listingId,
    required this.listingName,
    required this.tenantName,
    required this.shareCall,
    required this.shareWhatsApp,
    required this.createdAt,
    required this.status,
    this.phone,
    this.whatsapp,
    this.message = '',
    this.roomOptionLabel,
    this.visitAt,
    this.notes = '',
    this.history = const [],
  });

  static const int maxNotesLength = 1000;

  final String id;
  final String listingId;
  final String listingName;
  final String tenantName;
  final bool shareCall;
  final bool shareWhatsApp;
  final DateTime createdAt;
  final LeadStatus status;

  /// Number for calls. Null once the tenant has withdrawn the Tag.
  final String? phone;

  /// The tenant's WhatsApp-verified number (differs from [phone] only when
  /// the tenant added a separate calling number).
  final String? whatsapp;

  String? get whatsappNumber => whatsapp ?? phone;
  final String message;
  final String? roomOptionLabel;
  final DateTime? visitAt;
  final String notes;
  final List<LeadEvent> history;

  bool get isWithdrawn => phone == null;
  bool get isNew => status == LeadStatus.fresh;
}

@immutable
class ReviewReply {
  const ReviewReply({required this.text, required this.at});
  final String text;
  final DateTime at;
}

/// A rating of 1 to 5 stars with an optional comment (BR-23).
@immutable
class Review {
  const Review({
    required this.id,
    required this.listingId,
    required this.authorName,
    required this.stars,
    required this.createdAt,
    this.listingName = '',
    this.text = '',
    this.reply,
    this.isMine = false,
  });

  static const int maxLength = 500;

  final String id;
  final String listingId;
  final String listingName;
  final String authorName;
  final int stars;
  final String text;
  final DateTime createdAt;

  /// The owner or broker may post one public reply per review.
  final ReviewReply? reply;
  final bool isMine;
}

/// The publisher's verified number, returned only by 'Show number' to a
/// tenant with an active plan (ACCESS-03). Never cached, logged or shown in
/// notifications.
@immutable
class RevealedContact {
  const RevealedContact({required this.phone, String? whatsapp, this.bestTimeToCall = '', this.tapsLeftToday})
    : whatsapp = whatsapp ?? phone;

  /// Number for calls (the separate calling number when the publisher has one).
  final String phone;

  /// The WhatsApp-verified number.
  final String whatsapp;
  final String bestTimeToCall;

  /// Fair-use allowance left today (40 per day at launch).
  final int? tapsLeftToday;
}

/// Owner / broker dashboard overview (section 3.3).
@immutable
class DashboardOverview {
  const DashboardOverview({
    required this.liveListings,
    required this.newLeads,
    required this.viewsThisWeek,
    required this.ratingAvg,
    required this.ratingCount,
    this.entitlement,
    this.pendingAvailability = 0,
  });

  final int liveListings;
  final int newLeads;
  final int viewsThisWeek;
  final double ratingAvg;
  final int ratingCount;
  final Entitlement? entitlement;

  /// Listings waiting for a one-tap availability confirmation (BR-27).
  final int pendingAvailability;
}

/// Per-day counts for one listing or for all of them (counts only, BR-30).
@immutable
class AnalyticsSeries {
  const AnalyticsSeries({
    required this.from,
    required this.views,
    required this.uniqueViewers,
    required this.favourites,
    required this.numberTaps,
    required this.tags,
  });

  /// Longest range a publisher can request (12 months).
  static const int maxDays = 366;

  final DateTime from;
  final List<int> views;
  final List<int> uniqueViewers;
  final List<int> favourites;
  final List<int> numberTaps;
  final List<int> tags;

  static int _sum(List<int> v) => v.fold(0, (a, b) => a + b);

  ListingStats get totals => ListingStats(
    views: _sum(views),
    uniqueViewers: _sum(uniqueViewers),
    favourites: _sum(favourites),
    numberTaps: _sum(numberTaps),
    tags: _sum(tags),
  );
}
