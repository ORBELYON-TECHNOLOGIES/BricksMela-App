import '../models/enums.dart';
import '../models/listing.dart';
import '../models/listing_views.dart';
import 'text_rules.dart';

/// Value and text limits of section 5.3. Every limit has a boundary test.
abstract final class ListingLimits {
  static const int rentMinPaise = 500 * 100;
  static const int rentMaxPaise = 1000000 * 100;
  static const int depositMaxRentMultiple = 24;
  static const int maxAgreementMonths = 11;
  static const int availableFromMaxDaysAhead = 90;
  static const int maxNearbyPlaces = 10;
  static const int maxRoomOptions = 8;
  static const int minAliases = 1;
  static const int maxAliases = 5;
  static const int nameMax = 80;
  static const int aliasMax = 40;
  static const int descriptionMax = 2000;
  static const int sectionCount = 14;
}

/// Why a listing cannot be submitted yet. Each issue belongs to one of the
/// 14 form sections so the form can open the right one.
enum ListingIssue {
  categoryMissing(1),
  categoryNotAllowed(1),
  nameMissing(1),
  nameTooLong(1),
  addressMissing(1),
  pincodeInvalid(1),
  localityMissing(1),
  keywordMissing(2),
  aliasesMissing(2),
  tooManyAliases(2),
  aliasTooLong(2),
  tooManyNearby(3),
  photoMissing(4),
  tooManyPhotos(4),
  roomTypeMissing(5),
  roomOptionMissing(5),
  roomOptionIncomplete(5),
  tooManyRoomOptions(5),
  furnishingMissing(6),
  rentMissing(8),
  rentOutOfRange(8),
  depositMissing(8),
  depositOutOfRange(8),
  electricityMissing(8),
  brokerageMissing(8),
  whoCanStayMissing(10),
  gateMissing(11),
  availableFromMissing(12),
  availableFromOutOfRange(12),
  agreementTooLong(12),
  descriptionTooLong(13);

  const ListingIssue(this.section);

  /// 1-based section of the listing form (section 5.1).
  final int section;
}

/// The required set and limits of section 5.3. The server enforces the same
/// rules; this gives the publisher instant, specific feedback.
abstract final class ListingValidator {
  static List<ListingIssue> validate(
    ListingContent c, {
    required UserRole role,
    required DateTime now,
    int maxPhotos = PhotoRules.defaultMaxPhotos,
  }) {
    final issues = <ListingIssue>[];
    final category = c.category;
    if (category == null) {
      issues.add(ListingIssue.categoryMissing);
    } else if (role == UserRole.tenant && category != PropertyCategory.roommate) {
      // Tenants post Room / Roommate only (LIST-02).
      issues.add(ListingIssue.categoryNotAllowed);
    }
    final name = c.name.trim();
    if (name.isEmpty) issues.add(ListingIssue.nameMissing);
    if (name.length > ListingLimits.nameMax) issues.add(ListingIssue.nameTooLong);
    if (c.address.fullAddress.trim().isEmpty) issues.add(ListingIssue.addressMissing);
    if (!Validators.pincode(c.address.pincode)) issues.add(ListingIssue.pincodeInvalid);
    if (c.address.locality.trim().isEmpty) issues.add(ListingIssue.localityMissing);

    if (c.keyword.trim().isEmpty) issues.add(ListingIssue.keywordMissing);
    if (c.aliases.length < ListingLimits.minAliases) issues.add(ListingIssue.aliasesMissing);
    if (c.aliases.length > ListingLimits.maxAliases) issues.add(ListingIssue.tooManyAliases);
    if (c.aliases.any((a) => a.length > ListingLimits.aliasMax)) issues.add(ListingIssue.aliasTooLong);
    if (c.nearby.length > ListingLimits.maxNearbyPlaces) issues.add(ListingIssue.tooManyNearby);

    if (c.photos.isEmpty) issues.add(ListingIssue.photoMissing);
    if (c.photos.length > maxPhotos) issues.add(ListingIssue.tooManyPhotos);

    if (c.hasRoomOptions) {
      if (c.roomOptions.isEmpty) issues.add(ListingIssue.roomOptionMissing);
      if (c.roomOptions.any((o) => !o.isComplete)) issues.add(ListingIssue.roomOptionIncomplete);
      if (c.roomOptions.length > ListingLimits.maxRoomOptions) issues.add(ListingIssue.tooManyRoomOptions);
      for (final o in c.roomOptions.where((o) => o.isComplete)) {
        issues.addAll(_moneyIssues(o.rentPaise, o.depositPaise));
      }
    } else {
      if (c.specs.bhk == null) issues.add(ListingIssue.roomTypeMissing);
      issues.addAll(_moneyIssues(c.rent.rentPaise, c.rent.depositPaise));
    }
    if (c.furnishing == null) issues.add(ListingIssue.furnishingMissing);
    if (c.rent.electricityIncluded == null) issues.add(ListingIssue.electricityMissing);
    if (role == UserRole.broker && !c.rent.hasBrokerageDisclosure) issues.add(ListingIssue.brokerageMissing);

    if (c.rules.whoCanStay.isEmpty) issues.add(ListingIssue.whoCanStayMissing);
    if (!c.gate.isAnswered) issues.add(ListingIssue.gateMissing);

    final from = c.terms.availableFrom;
    if (from == null) {
      issues.add(ListingIssue.availableFromMissing);
    } else {
      final today = DateTime(now.year, now.month, now.day);
      final day = DateTime(from.year, from.month, from.day);
      final ahead = day.difference(today).inDays;
      if (ahead < 0 || ahead > ListingLimits.availableFromMaxDaysAhead) {
        issues.add(ListingIssue.availableFromOutOfRange);
      }
    }
    final months = c.terms.agreementMonths;
    if (months != null && months > ListingLimits.maxAgreementMonths) issues.add(ListingIssue.agreementTooLong);
    if (c.description.length > ListingLimits.descriptionMax) issues.add(ListingIssue.descriptionTooLong);
    return issues.toSet().toList();
  }

  static List<ListingIssue> _moneyIssues(int? rentPaise, int? depositPaise) {
    final issues = <ListingIssue>[];
    if (rentPaise == null) {
      issues.add(ListingIssue.rentMissing);
    } else if (!rentInRange(rentPaise)) {
      issues.add(ListingIssue.rentOutOfRange);
    }
    if (depositPaise == null) {
      issues.add(ListingIssue.depositMissing);
    } else if (rentPaise != null && !depositInRange(depositPaise, rentPaise)) {
      issues.add(ListingIssue.depositOutOfRange);
    }
    return issues;
  }

  /// Rent 500 to 10,00,000 per month.
  static bool rentInRange(int paise) => paise >= ListingLimits.rentMinPaise && paise <= ListingLimits.rentMaxPaise;

  /// Deposit 0 to 24 x rent.
  static bool depositInRange(int depositPaise, int rentPaise) =>
      depositPaise >= 0 && depositPaise <= rentPaise * ListingLimits.depositMaxRentMultiple;
}

/// Listing strength (section 5.4): photos 40% (8% per labelled photo, full
/// at 5) + optional fields 60% (share of the applicable ones that are filled).
abstract final class ListingStrength {
  static const int photoWeight = 40;
  static const int perPhoto = 8;
  static const int optionalWeight = 60;

  static int compute(ListingContent c) {
    final photos = (c.photos.length * perPhoto).clamp(0, photoWeight);
    final fields = _optionalFields(c);
    final filled = fields.where((f) => f).length;
    final optional = fields.isEmpty ? 0 : (optionalWeight * filled / fields.length).round();
    return (photos + optional).clamp(0, 100);
  }

  /// One entry per optional field that applies to this property type;
  /// true when the publisher has filled it.
  static List<bool> _optionalFields(ListingContent c) {
    final shared = c.category?.isSharedHousing ?? false;
    final furnished = c.furnishing == Furnishing.furnished || c.furnishing == Furnishing.semiFurnished;
    return [
      c.address.street.trim().isNotEmpty,
      c.address.landmark.trim().isNotEmpty,
      c.address.directions.trim().isNotEmpty,
      c.address.hasExactGps,
      c.nearby.isNotEmpty,
      c.specs.areaSqft != null,
      c.specs.washrooms != null,
      c.specs.floor != null,
      c.amenities.isNotEmpty,
      if (furnished) c.furnishingItems.isNotEmpty,
      if (shared) c.food.availability != null,
      if (shared) c.rules.gender != null,
      c.rent.advanceRentMonths != null,
      c.rent.firstMonthAtMoveIn != null,
      c.rent.maintenanceIncluded != null,
      c.rent.negotiable != null,
      c.rent.depositTerms.trim().isNotEmpty,
      c.rules.visitors != null,
      c.rules.smoking != null,
      c.rules.pets != null,
      c.rules.nonVegCooking != null,
      c.rules.ownerOnPremises != null,
      c.terms.agreementMonths != null,
      c.terms.noticeDays != null,
      c.terms.lockInMonths != null,
      c.terms.callWindow.trim().isNotEmpty,
      c.description.trim().isNotEmpty,
    ];
  }
}

/// Total move-in cost = deposit + advance rent + first month's rent (when
/// payable at move-in) + brokerage + one-time charges, without double
/// counting. Unknown amounts are 'not stated', never zero (LIST-07).
abstract final class MoveInCalculator {
  static MoveInCost compute(ListingContent c, {required UserRole publisherRole, RoomOption? option}) {
    final items = <MoveInItem, int>{};
    final unknown = <MoveInItem>{};
    final rent = option?.rentPaise ?? c.displayRentPaise;
    final deposit = option?.depositPaise ?? (c.hasRoomOptions ? _lowestOption(c)?.depositPaise : c.rent.depositPaise);

    deposit == null ? unknown.add(MoveInItem.deposit) : items[MoveInItem.deposit] = deposit;

    final months = c.rent.advanceRentMonths;
    if (months == null || rent == null) {
      unknown.add(MoveInItem.advanceRent);
    } else if (months > 0) {
      items[MoveInItem.advanceRent] = months * rent;
    }

    // Advance rent already covers the first month, so it is not added twice.
    final advanceCoversFirstMonth = (months ?? 0) > 0;
    if (!advanceCoversFirstMonth) {
      switch (c.rent.firstMonthAtMoveIn) {
        case true:
          rent == null ? unknown.add(MoveInItem.firstMonthRent) : items[MoveInItem.firstMonthRent] = rent;
        case null:
          unknown.add(MoveInItem.firstMonthRent);
        case false:
          break;
      }
    }

    final brokerage = c.rent.brokeragePaise;
    if (brokerage != null) {
      if (brokerage > 0) items[MoveInItem.brokerage] = brokerage;
    } else if (publisherRole == UserRole.broker || c.rent.brokerageNote.trim().isNotEmpty) {
      unknown.add(MoveInItem.brokerage);
    }

    final oneTime = c.rent.oneTimeChargesPaise;
    if (oneTime == null) {
      unknown.add(MoveInItem.oneTimeCharges);
    } else if (oneTime > 0) {
      items[MoveInItem.oneTimeCharges] = oneTime;
    }
    return MoveInCost(items: items, notStated: unknown);
  }

  static RoomOption? _lowestOption(ListingContent c) {
    final free = c.roomOptions.where((o) => o.hasFreeBed && o.rentPaise != null).toList()
      ..sort((a, b) => a.rentPaise!.compareTo(b.rentPaise!));
    return free.isEmpty ? null : free.first;
  }
}

/// Allowed status changes (section 5.9). Anything else is refused by the
/// server; the app uses this only to offer the actions that can succeed.
abstract final class ListingTransitions {
  static const Set<ListingStatus> _visible = {
    ListingStatus.live,
    ListingStatus.liveNotConfirmed,
    ListingStatus.pausedNotConfirmed,
  };

  static bool allowed(ListingStatus from, ListingStatus to) {
    if (from == to) return false;
    if (to == ListingStatus.deleted) return from != ListingStatus.deleted;
    if (from.isFinal) return false;
    return switch (to) {
      ListingStatus.pendingReview =>
        from == ListingStatus.draft || from == ListingStatus.changesRequested || _visible.contains(from),
      ListingStatus.changesRequested => from == ListingStatus.pendingReview,
      ListingStatus.rejected => from == ListingStatus.pendingReview || from == ListingStatus.suspended,
      ListingStatus.live =>
        from == ListingStatus.pendingReview ||
            from == ListingStatus.liveNotConfirmed ||
            from == ListingStatus.pausedNotConfirmed ||
            from == ListingStatus.pausedByPublisher ||
            from == ListingStatus.full ||
            from == ListingStatus.rented ||
            from == ListingStatus.suspended ||
            from == ListingStatus.pausedPlanExpired,
      ListingStatus.liveNotConfirmed => from == ListingStatus.live,
      ListingStatus.pausedNotConfirmed => from == ListingStatus.liveNotConfirmed,
      ListingStatus.pausedByPublisher || ListingStatus.full || ListingStatus.rented => _visible.contains(from),
      ListingStatus.suspended => from != ListingStatus.draft,
      ListingStatus.pausedPlanExpired => from != ListingStatus.draft && from != ListingStatus.suspended,
      ListingStatus.draft || ListingStatus.deleted => false,
    };
  }

  /// Publisher actions that can succeed for a listing in [status].
  static Set<ListingAction> actionsFor(ListingStatus status) => {
    if (_visible.contains(status)) ...{ListingAction.confirmAvailable, ListingAction.pause, ListingAction.markRented},
    if (status == ListingStatus.pausedByPublisher) ListingAction.resume,
    if (status == ListingStatus.rented) ListingAction.relist,
  };

  /// A listing can be edited unless a moderator's decision is final or it
  /// is hidden; Rejected listings may only be deleted (BR-22).
  static bool canEdit(ListingStatus status) =>
      !status.isFinal && status != ListingStatus.suspended && status != ListingStatus.pausedPlanExpired;
}

/// Edits that return a live listing to Pending Review and need a new
/// signature: category, address / PIN code / locality, keyword or aliases
/// (section 5.8). Every other edit saves at once.
abstract final class EditImpact {
  static bool needsReview(ListingContent before, ListingContent after) {
    if (before.category != after.category) return true;
    final a = before.address;
    final b = after.address;
    if (a.fullAddress.trim() != b.fullAddress.trim() || a.pincode != b.pincode || a.locality != b.locality) return true;
    if (before.keyword.trim() != after.keyword.trim()) return true;
    if (before.aliases.length != after.aliases.length) return true;
    for (var i = 0; i < before.aliases.length; i++) {
      if (before.aliases[i].trim() != after.aliases[i].trim()) return true;
    }
    return false;
  }
}

/// The order of a listing's photos, set by the publisher (MEDIA-01).
abstract final class PhotoOrder {
  /// [photos] with the photo [id] moved one place earlier ([by] = -1) or
  /// later (+1). An unknown id, or a move past either end, changes nothing.
  static List<ListingPhoto> move(List<ListingPhoto> photos, String id, int by) {
    final from = photos.indexWhere((p) => p.id == id);
    final to = from + by;
    if (from < 0 || to < 0 || to >= photos.length) return photos;
    final moved = [...photos];
    moved.insert(to, moved.removeAt(from));
    return moved;
  }
}
