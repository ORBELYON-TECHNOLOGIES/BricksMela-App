/// Role chosen at sign-up and fixed for the life of the account (BR-04).
enum UserRole {
  owner,
  broker,
  tenant;

  /// Owners and brokers post and manage; they have no search (BR-05).
  bool get isPublisherOnly => this != tenant;
}

enum AccountStatus { active, suspended, banned }

/// Rent-only categories (BR-02). Commercial property is out of scope.
enum PropertyCategory {
  house,
  villa,
  flat,
  pg,
  hostel,
  roommate;

  /// A PG or hostel is one listing with several room options (section 5.2).
  bool get hasRoomOptions => this == pg || this == hostel;

  /// Food and gender questions apply to shared housing only.
  bool get isSharedHousing => hasRoomOptions || this == roommate;
}

/// Listing life cycle (section 5.7).
enum ListingStatus {
  draft,
  pendingReview,
  changesRequested,
  live,
  liveNotConfirmed,
  pausedNotConfirmed,
  pausedPlanExpired,
  pausedByPublisher,
  full,
  rented,
  suspended,
  rejected,
  deleted;

  bool get inSearch => this == live || this == liveNotConfirmed;
  bool get isLive => inSearch;
  bool get isFinal => this == rejected || this == deleted;
}

enum BhkType { rk1, bhk1, bhk2, bhk3, bhk4, bhk5, privateRoom, sharedRoom }

enum SharingType { single, twoSharing, threeSharing, fourPlus }

enum Furnishing { furnished, semiFurnished, unfurnished }

enum FoodAvailability { included, extraCost, notAvailable }

enum MealType { breakfast, lunch, dinner }

enum DietType { veg, nonVeg, both }

enum TenantPreference { family, bachelorMen, bachelorWomen, students, workingProfessionals, couples }

enum GenderPreference { male, female, any }

enum NearbyCategory { metro, railway, busStop, landmark, market, hospital, school, office, other }

enum DistanceBand { under500m, km05to1, km1to2, km2to5, km5plus }

enum PhotoLabel {
  mainRoom,
  livingRoom,
  diningRoom,
  bedroom1,
  bedroom2,
  bedroom3,
  bedroom4,
  bedroom5,
  kitchen,
  washroom,
  balcony,
  exterior,
  entrance,
  parking,
  commonArea,
  amenities,
}

/// Where a search is centred. Curated by staff: locality, city, landmark.
/// From the India Post directory: pincode, area (a post office's place name)
/// and district (covers exactly its PIN codes, like a city). Fixed: state
/// (the 36 states and union territories; the search area of a search that
/// names no closer place).
enum PlaceKind {
  pincode,
  locality,
  city,
  landmark,
  area,
  district,
  state;

  /// A state, city or district search covers all of it; other places use a
  /// radius.
  bool get coversWhole => this == state || this == city || this == district;

  /// A state has no centre: distance sorts need a closer place.
  bool get hasCentre => this != state;
}

/// The 18 sorts of section 21.4 E, in display order.
enum SearchSort {
  bestMatch,
  nearest,
  farthest,
  rentLowToHigh,
  rentHighToLow,
  newest,
  oldest,
  recentlyUpdated,
  depositLow,
  depositHigh,
  rentPerSqftLow,
  rentPerSqftHigh,
  areaLargest,
  areaSmallest,
  availableSoonest,
  highestRated,
  mostReviewed,
  mostComplete;

  /// Distance sorts need a searched place or Near me.
  bool get needsPlace => this == nearest || this == farthest;
}

/// Yes / no filters of section 21.4 F. Ranged and multi-value filters live
/// on SearchFilters directly.
enum FilterFlag {
  foodIncluded,
  foodAvailable,
  rating4Plus,
  recentlyConfirmed,
  electricityIncluded,
  maintenanceIncluded,
  noBrokerage,
  couplesAllowed,
  visitorsAllowed,
  petsAllowed,
  nonVegAllowed,
  smokingAllowed,
  access24h,
  ownerNotOnPremises,
  attachedWashroom,
  bikeParking,
  carParking,
  lift,
  powerBackup,
  gasPipeline,
  wifi,
  gated,
  ac,
  nearMetro,
  nearRailway,
  nearBusStop,
}

enum PlanAudience { publisher, tenant }

enum EntitlementStatus { waiting, active, ended }

/// How a plan is paid for: Google Play Billing, or online through a payment
/// gateway: the server's one active gateway (Cashfree today).
enum PaymentChannel { googlePlay, online }

/// Payment states (section 4.6). A timeout is never treated as a failure.
enum PaymentState {
  pending,
  success,
  failed,
  duplicateReview,
  refundPending,
  refunded,
  reconciliationRequired;

  bool get isSettled => this != pending;
}

enum PromoKind { percentOff, flatOff, extraDays, freeTrial }

/// Lead statuses, settable in any order at any time (section 3.3).
enum LeadStatus { fresh, contacted, visitScheduled, negotiation, converted, closed }

enum ReportReason {
  fake,
  rented,
  wrongDetails,
  wrongLocation,
  duplicate,
  offensive,
  brokerNotDisclosed,
  discriminatoryRule,
  other,
}

enum ReportTarget { listing, review }

enum TicketStatus {
  open,
  inProgress,
  waitingForUser,
  resolved,
  closed;

  bool get canReply => this != closed;
}

enum LegalDocType { terms, privacy, refund }

enum NotificationType { leads, listingStatus, plan, availability, reviews, savedSearch, support, refunds }

/// What a publisher can do to their own listing from the Listings tab.
enum ListingAction { confirmAvailable, pause, resume, markRented, relist }

/// Machine-readable error codes of the single API error format (section 25.1).
enum ApiErrorCode {
  validation,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  rateLimited,
  network,
  server,
  invalidCode,
  planRequired,
  numberNotVerified,
  fairUseExceeded,
  alreadyTagged,
  nameMismatch,
  accountSuspended,
  integrityFailed,
  promoInvalid,
  emailInUse,
  weakPassword,
  dailyLimit,
}
