/// JSON mapping between the REST API and the domain models. Field names are
/// camelCase, enum values are their Dart names, money is integer paise and
/// times are ISO-8601 UTC (section 24). Unknown enum values from a newer
/// server fall back safely so /v1 stays backward compatible (section 25.1).
library;

import '../models/account.dart';
import '../models/billing.dart';
import '../models/engagement.dart';
import '../models/enums.dart';
import '../models/listing.dart';
import '../models/listing_views.dart';
import '../models/search.dart';
import 'api_client.dart';

// ------------------------------------------------------------------ helpers

T _enum<T extends Enum>(List<T> values, Object? v, T fallback) => enumOrNull(values, v) ?? fallback;

T? enumOrNull<T extends Enum>(List<T> values, Object? v) {
  for (final e in values) {
    if (e.name == v) return e;
  }
  return null;
}

Set<T> _enumSet<T extends Enum>(List<T> values, Object? v) => {
  for (final x in (v as List? ?? const [])) ?enumOrNull(values, x),
};

List<String> _names(Iterable<Enum> values) => [for (final v in values) v.name];
DateTime _time(Object? v) => DateTime.parse(v as String).toUtc();
DateTime? _timeOrNull(Object? v) => v == null ? null : DateTime.parse(v as String).toUtc();
String? _iso(DateTime? t) => t?.toUtc().toIso8601String();
Json _obj(Object? v) => v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
List<T> listOf<T>(Object? v, T Function(Json) f) => [for (final x in (v as List? ?? const [])) f(_obj(x))];
List<String> _strings(Object? v) => [for (final x in (v as List? ?? const [])) '$x'];
List<int> _ints(Object? v) => [for (final x in (v as List? ?? const [])) (x as num).toInt()];
String _s(Object? v) => v as String? ?? '';
int _i(Object? v) => intOrNull(v) ?? 0;

/// A whole number from JSON, or null. Accepts `12` and `12.0` alike, so a
/// number that passed through another encoder never breaks a whole screen.
int? intOrNull(Object? v) => v is num && v.isFinite ? v.toInt() : null;

/// The server sends Indian numbers in E.164 ('+919830012345'); the app shows
/// and dials them as 10 digits after its own '+91' (ContactLauncher).
String? nationalNumber(Object? v) {
  final s = v as String?;
  if (s == null) return null;
  final digits = s.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.length == 12 && digits.startsWith('91') ? digits.substring(2) : digits;
}

double _d(Object? v) => (v as num? ?? 0).toDouble();
bool _b(Object? v, [bool fallback = false]) => v as bool? ?? fallback;

// ------------------------------------------------------------------ account

AppUser userFromJson(Json j) => AppUser(
  id: j['id'] as String,
  role: _enum(UserRole.values, j['role'], UserRole.tenant),
  email: j['email'] as String,
  fullName: _s(j['fullName']),
  createdAt: _time(j['createdAt']),
  status: _enum(AccountStatus.values, j['status'], AccountStatus.active),
  whatsappNumber: j['whatsappNumber'] as String?,
  whatsappVerified: _b(j['whatsappVerified']),
  callingNumber: j['callingNumber'] as String?,
  idVerified: _b(j['idVerified']),
  promoConsent: _b(j['promoConsent']),
  hasPassword: _b(j['hasPassword']),
  suspensionReason: j['suspensionReason'] as String?,
  suspendedUntil: _timeOrNull(j['suspendedUntil']),
  pendingLegalVersion: intOrNull(j['pendingLegalVersion']),
);

KycState kycFromJson(Json j) {
  final url = j['url'] as String?;
  final uri = url == null ? null : Uri.tryParse(url);
  return KycState(
    status: _enum(KycStatus.values, j['status'], KycStatus.none),
    verifiedAt: _timeOrNull(j['verifiedAt']),
    aadhaarLast4: j['aadhaarLast4'] as String?,
    // Only an https consent page is ever opened.
    url: uri != null && uri.scheme == 'https' ? uri : null,
  );
}

Json signUpToJson(SignUpRequest r) => {
  'role': r.role.name,
  'email': r.email.trim().toLowerCase(),
  'fullName': r.fullName.trim(),
  'ageConfirmed': r.ageConfirmed,
  'termsAccepted': r.termsAccepted,
  'promoConsent': r.promoConsent,
  'password': ?r.password,
};

AppConfig configFromJson(Json j) {
  const d = AppConfig();
  final f = _obj(j['features']);
  final fair = _obj(j['fairUse']);
  return AppConfig(
    tagEnabled: _b(f['tag'], d.tagEnabled),
    favouritesEnabled: _b(f['favourites'], d.favouritesEnabled),
    compareEnabled: _b(f['compare'], d.compareEnabled),
    reviewsEnabled: _b(f['reviews'], d.reviewsEnabled),
    roommateListingsEnabled: _b(f['roommateListings'], d.roommateListingsEnabled),
    savedSearchAlertsEnabled: _b(f['savedSearchAlerts'], d.savedSearchAlertsEnabled),
    voiceSearchEnabled: _b(f['voiceSearch'], d.voiceSearchEnabled),
    priceInsightEnabled: _b(f['priceInsight'], d.priceInsightEnabled),
    honestSignalsEnabled: _b(f['honestSignals'], d.honestSignalsEnabled),
    promoCodesEnabled: _b(f['promoCodes'], d.promoCodesEnabled),
    boostEnabled: _b(f['boost']),
    smsOtpEnabled: _b(f['smsOtp']),
    ekycEnabled: _b(f['ekyc']),
    showNumberPerDay: intOrNull(fair['showNumber']) ?? d.showNumberPerDay,
    tagsPerDay: intOrNull(fair['tags']) ?? d.tagsPerDay,
    detailViewsPerDay: intOrNull(fair['detailViews']) ?? d.detailViewsPerDay,
    maxPhotosPerListing: intOrNull(j['maxPhotosPerListing']) ?? d.maxPhotosPerListing,
    pausedRetentionDays: intOrNull(j['pausedRetentionDays']) ?? d.pausedRetentionDays,
    gstRateBasisPoints: intOrNull(j['gstRateBasisPoints']) ?? d.gstRateBasisPoints,
    grievanceOfficerName: _s(j['grievanceOfficerName']),
    grievanceOfficerEmail: _s(j['grievanceOfficerEmail']),
    supportEmail: j['supportEmail'] as String? ?? d.supportEmail,
    maintenanceMessage: j['maintenanceMessage'] as String?,
    forceUpdate: _b(j['forceUpdate']),
  );
}

CatalogItem _catalogItem(Json j) => CatalogItem(code: j['code'] as String, label: _s(j['label']));

Catalog catalogFromJson(Json j) => Catalog(
  amenities: listOf(j['amenities'], _catalogItem),
  furnishingItems: listOf(j['furnishingItems'], _catalogItem),
);

NotificationPrefs prefsFromJson(Json j) =>
    NotificationPrefs(enabled: _enumSet(NotificationType.values, j['enabled']), promotional: _b(j['promotional']));

Json prefsToJson(NotificationPrefs p) => {'enabled': _names(p.enabled), 'promotional': p.promotional};

/// A label missing (an older server) falls back to the code.
TicketCategory ticketCategoryFromJson(Json j) {
  final code = j['code'] as String? ?? 'other';
  final label = j['label'] as String?;
  return TicketCategory(code: code, label: label == null || label.isEmpty ? code : label);
}

SupportTicket ticketFromJson(Json j) => SupportTicket(
  id: j['id'] as String,
  category: ticketCategoryFromJson({'code': j['category'], 'label': j['categoryLabel']}),
  status: _enum(TicketStatus.values, j['status'], TicketStatus.open),
  createdAt: _time(j['createdAt']),
  resolvedAt: _timeOrNull(j['resolvedAt']),
  messages: listOf(
    j['messages'],
    (m) => TicketMessage(text: _s(m['text']), at: _time(m['at']), fromStaff: _b(m['fromStaff'])),
  ),
);

FaqArticle faqFromJson(Json j) => FaqArticle(
  id: j['id'] as String,
  category: _s(j['category']),
  question: _s(j['question']),
  answer: _s(j['answer']),
);

LegalDocument legalFromJson(Json j) => LegalDocument(
  type: _enum(LegalDocType.values, j['type'], LegalDocType.terms),
  version: _i(j['version']),
  title: _s(j['title']),
  publishedAt: _time(j['publishedAt']),
  sections: listOf(j['sections'], (s) => (heading: _s(s['heading']), body: _s(s['body']))),
);

// ------------------------------------------------------------------ listing

Json _addressToJson(ListingAddress a) => {
  'fullAddress': a.fullAddress,
  'pincode': a.pincode,
  'locality': a.locality,
  'city': a.city,
  'district': a.district,
  'state': a.state,
  'street': a.street,
  'landmark': a.landmark,
  'floorLabel': a.floorLabel,
  'directions': a.directions,
  'hasExactGps': a.hasExactGps,
  'showFullAddress': a.showFullAddress,
  if (a.gps != null) 'gps': {'lat': a.gps!.lat, 'lng': a.gps!.lng},
};

ListingAddress _addressFromJson(Json j) => ListingAddress(
  fullAddress: _s(j['fullAddress']),
  pincode: _s(j['pincode']),
  locality: _s(j['locality']),
  city: _s(j['city']),
  district: _s(j['district']),
  state: _s(j['state']),
  street: _s(j['street']),
  landmark: _s(j['landmark']),
  floorLabel: _s(j['floorLabel']),
  directions: _s(j['directions']),
  hasExactGps: _b(j['hasExactGps']),
  showFullAddress: _b(j['showFullAddress'], true),
);

Json _roomOptionToJson(RoomOption o) => {
  'id': o.id,
  'sharing': o.sharing?.name,
  'rentPaise': o.rentPaise,
  'depositPaise': o.depositPaise,
  'availableBeds': o.availableBeds,
  'attachedWashroom': o.attachedWashroom,
  'ac': o.ac,
  'balcony': o.balcony,
  'studyTable': o.studyTable,
};

RoomOption _roomOptionFromJson(Json j) => RoomOption(
  id: j['id'] as String,
  sharing: enumOrNull(SharingType.values, j['sharing']),
  rentPaise: intOrNull(j['rentPaise']),
  depositPaise: intOrNull(j['depositPaise']),
  // Defensive: beds can never be negative, whatever the wire says.
  availableBeds: _i(j['availableBeds']).clamp(0, 1 << 20),
  attachedWashroom: _b(j['attachedWashroom']),
  ac: _b(j['ac']),
  balcony: _b(j['balcony']),
  studyTable: _b(j['studyTable']),
);

Json photoToJson(ListingPhoto p) => {
  'id': p.id,
  'label': p.label.name,
  'roomOptionId': p.roomOptionId,
  'isCover': p.isCover,
};

ListingPhoto photoFromJson(Json j) => ListingPhoto(
  id: j['id'] as String,
  label: _enum(PhotoLabel.values, j['label'], PhotoLabel.mainRoom),
  url: j['url'] as String?,
  thumbUrl: j['thumbUrl'] as String?,
  blurHash: j['blurHash'] as String?,
  roomOptionId: j['roomOptionId'] as String?,
  bytes: _i(j['bytes']),
  isCover: _b(j['isCover']),
);

Json contentToJson(ListingContent c) => {
  'category': c.category?.name,
  'name': c.name.trim(),
  'address': _addressToJson(c.address),
  'keyword': c.keyword.trim(),
  'aliases': c.aliases,
  'nearby': [
    for (final n in c.nearby) {'name': n.name, 'category': n.category.name, 'band': n.band.name, 'placeId': ?n.placeId},
  ],
  'photos': [for (final p in c.photos) photoToJson(p)],
  'specs': {
    'bhk': c.specs.bhk?.name,
    'livingRooms': c.specs.livingRooms,
    'washrooms': c.specs.washrooms,
    'areaSqft': c.specs.areaSqft,
    'floor': c.specs.floor,
    'totalFloors': c.specs.totalFloors,
    'propertyAgeYears': c.specs.propertyAgeYears,
    'capacity': c.specs.capacity,
    'facing': c.specs.facing,
  },
  'roomOptions': [for (final o in c.roomOptions) _roomOptionToJson(o)],
  'furnishing': c.furnishing?.name,
  'furnishingItems': c.furnishingItems.toList(),
  'amenities': c.amenities.toList(),
  'food': {
    'availability': c.food.availability?.name,
    'meals': _names(c.food.meals),
    'diet': c.food.diet?.name,
    'extraCostPaise': c.food.extraCostPaise,
  },
  'rent': {
    'rentPaise': c.rent.rentPaise,
    'depositPaise': c.rent.depositPaise,
    'depositTerms': c.rent.depositTerms,
    'advanceRentMonths': c.rent.advanceRentMonths,
    'firstMonthAtMoveIn': c.rent.firstMonthAtMoveIn,
    'maintenanceIncluded': c.rent.maintenanceIncluded,
    'maintenancePaise': c.rent.maintenancePaise,
    'electricityIncluded': c.rent.electricityIncluded,
    'electricityNote': c.rent.electricityNote,
    'waterNote': c.rent.waterNote,
    'oneTimeChargesPaise': c.rent.oneTimeChargesPaise,
    'negotiable': c.rent.negotiable,
    'brokeragePaise': c.rent.brokeragePaise,
    'brokerageNote': c.rent.brokerageNote,
  },
  'rules': {
    'whoCanStay': _names(c.rules.whoCanStay),
    'gender': c.rules.gender?.name,
    'unmarriedCouples': c.rules.unmarriedCouples,
    'visitors': c.rules.visitors,
    'overnightGuests': c.rules.overnightGuests,
    'smoking': c.rules.smoking,
    'alcohol': c.rules.alcohol,
    'pets': c.rules.pets,
    'nonVegCooking': c.rules.nonVegCooking,
    'ownerOnPremises': c.rules.ownerOnPremises,
    'otherRules': c.rules.otherRules,
  },
  'gate': {
    'access24h': c.gate.access24h,
    'opensAtMinutes': c.gate.opensAtMinutes,
    'closesAtMinutes': c.gate.closesAtMinutes,
    'notes': c.gate.notes,
  },
  'terms': {
    'availableFrom': _iso(c.terms.availableFrom),
    'agreementMonths': c.terms.agreementMonths,
    'lockInMonths': c.terms.lockInMonths,
    'noticeDays': c.terms.noticeDays,
    'callWindow': c.terms.callWindow,
  },
  'description': c.description,
};

ListingContent contentFromJson(Json j) {
  final specs = _obj(j['specs']);
  final food = _obj(j['food']);
  final rent = _obj(j['rent']);
  final rules = _obj(j['rules']);
  final gate = _obj(j['gate']);
  final terms = _obj(j['terms']);
  return ListingContent(
    category: enumOrNull(PropertyCategory.values, j['category']),
    name: _s(j['name']),
    address: _addressFromJson(_obj(j['address'])),
    keyword: _s(j['keyword']),
    aliases: _strings(j['aliases']),
    nearby: listOf(
      j['nearby'],
      (n) => NearbyPlace(
        name: _s(n['name']),
        category: _enum(NearbyCategory.values, n['category'], NearbyCategory.other),
        band: _enum(DistanceBand.values, n['band'], DistanceBand.km5plus),
        placeId: n['placeId'] is String && (n['placeId'] as String).isNotEmpty ? n['placeId'] as String : null,
      ),
    ),
    photos: listOf(j['photos'], photoFromJson),
    specs: RoomSpecs(
      bhk: enumOrNull(BhkType.values, specs['bhk']),
      livingRooms: intOrNull(specs['livingRooms']),
      washrooms: intOrNull(specs['washrooms']),
      areaSqft: intOrNull(specs['areaSqft']),
      floor: intOrNull(specs['floor']),
      totalFloors: intOrNull(specs['totalFloors']),
      propertyAgeYears: intOrNull(specs['propertyAgeYears']),
      capacity: intOrNull(specs['capacity']),
      facing: _s(specs['facing']),
    ),
    roomOptions: listOf(j['roomOptions'], _roomOptionFromJson),
    furnishing: enumOrNull(Furnishing.values, j['furnishing']),
    furnishingItems: _strings(j['furnishingItems']).toSet(),
    amenities: _strings(j['amenities']).toSet(),
    food: FoodInfo(
      availability: enumOrNull(FoodAvailability.values, food['availability']),
      meals: _enumSet(MealType.values, food['meals']),
      diet: enumOrNull(DietType.values, food['diet']),
      extraCostPaise: intOrNull(food['extraCostPaise']),
    ),
    rent: RentInfo(
      rentPaise: intOrNull(rent['rentPaise']),
      depositPaise: intOrNull(rent['depositPaise']),
      depositTerms: _s(rent['depositTerms']),
      advanceRentMonths: intOrNull(rent['advanceRentMonths']),
      firstMonthAtMoveIn: rent['firstMonthAtMoveIn'] as bool?,
      maintenanceIncluded: rent['maintenanceIncluded'] as bool?,
      maintenancePaise: intOrNull(rent['maintenancePaise']),
      electricityIncluded: rent['electricityIncluded'] as bool?,
      electricityNote: _s(rent['electricityNote']),
      waterNote: _s(rent['waterNote']),
      oneTimeChargesPaise: intOrNull(rent['oneTimeChargesPaise']),
      negotiable: rent['negotiable'] as bool?,
      brokeragePaise: intOrNull(rent['brokeragePaise']),
      brokerageNote: _s(rent['brokerageNote']),
    ),
    rules: HouseRules(
      whoCanStay: _enumSet(TenantPreference.values, rules['whoCanStay']),
      gender: enumOrNull(GenderPreference.values, rules['gender']),
      unmarriedCouples: rules['unmarriedCouples'] as bool?,
      visitors: rules['visitors'] as bool?,
      overnightGuests: rules['overnightGuests'] as bool?,
      smoking: rules['smoking'] as bool?,
      alcohol: rules['alcohol'] as bool?,
      pets: rules['pets'] as bool?,
      nonVegCooking: rules['nonVegCooking'] as bool?,
      ownerOnPremises: rules['ownerOnPremises'] as bool?,
      otherRules: _s(rules['otherRules']),
    ),
    gate: GateTimings(
      access24h: gate['access24h'] as bool?,
      opensAtMinutes: intOrNull(gate['opensAtMinutes']),
      closesAtMinutes: intOrNull(gate['closesAtMinutes']),
      notes: _s(gate['notes']),
    ),
    terms: RentalTerms(
      availableFrom: _timeOrNull(terms['availableFrom']),
      agreementMonths: intOrNull(terms['agreementMonths']),
      lockInMonths: intOrNull(terms['lockInMonths']),
      noticeDays: intOrNull(terms['noticeDays']),
      callWindow: _s(terms['callWindow']),
    ),
    description: _s(j['description']),
  );
}

/// Reads only the free-preview fields (BR-10). Anything else in the payload
/// is ignored, so a locked listing can never surface hidden data.
ListingPreview previewFromJson(Json j) => ListingPreview(
  id: j['id'] as String,
  name: _s(j['name']),
  category: _enum(PropertyCategory.values, j['category'], PropertyCategory.flat),
  publisherRole: _enum(UserRole.values, j['publisherRole'], UserRole.owner),
  city: _s(j['city']),
  coverUrl: j['coverUrl'] as String?,
  coverThumbUrl: j['coverThumbUrl'] as String?,
  coverBlurHash: j['coverBlurHash'] as String?,
  rentPaise: intOrNull(j['rentPaise']),
  rentIsFrom: _b(j['rentIsFrom']),
  ratingAvg: _d(j['ratingAvg']),
  ratingCount: _i(j['ratingCount']),
  lockedPhotoCount: _i(j['lockedPhotoCount']),
  featured: _b(j['featured']),
);

MoveInCost _moveInFromJson(Json j) {
  final items = <MoveInItem, int>{};
  _obj(j['items']).forEach((key, value) {
    final item = enumOrNull(MoveInItem.values, key);
    if (item != null) items[item] = (value as num).toInt();
  });
  return MoveInCost(items: items, notStated: _enumSet(MoveInItem.values, j['notStated']));
}

Review reviewFromJson(Json j) {
  final reply = j['reply'];
  return Review(
    id: j['id'] as String,
    listingId: _s(j['listingId']),
    listingName: _s(j['listingName']),
    authorName: _s(j['authorName']),
    stars: _i(j['stars']).clamp(1, 5),
    text: _s(j['text']),
    createdAt: _time(j['createdAt']),
    isMine: _b(j['isMine']),
    reply: reply == null ? null : ReviewReply(text: _s(_obj(reply)['text']), at: _time(_obj(reply)['at'])),
  );
}

TagInfo tagFromJson(Json j) => TagInfo(
  leadId: j['leadId'] as String,
  listingId: j['listingId'] as String,
  shareCall: _b(j['shareCall']),
  shareWhatsApp: _b(j['shareWhatsApp']),
  taggedAt: _time(j['taggedAt']),
  message: _s(j['message']),
  roomOptionId: j['roomOptionId'] as String?,
  withdrawnAt: _timeOrNull(j['withdrawnAt']),
);

ListingDetails detailsFromJson(Json j) {
  final signals = _obj(j['signals']);
  final publisher = _obj(j['publisher']);
  return ListingDetails(
    preview: previewFromJson(_obj(j['preview'])),
    content: contentFromJson(_obj(j['content'])),
    signals: HonestSignals(
      publishedAt: _time(signals['publishedAt']),
      updatedAt: _time(signals['updatedAt']),
      viewedToday: intOrNull(signals['viewedToday']),
      savedBy: intOrNull(signals['savedBy']),
      belowTypicalRent: _b(signals['belowTypicalRent']),
      recentlyConfirmed: signals['recentlyConfirmed'] as bool?,
    ),
    publisher: PublisherIdentity(
      displayName: _s(publisher['displayName']),
      role: _enum(UserRole.values, publisher['role'], UserRole.owner),
      memberSince: _time(publisher['memberSince']),
      whatsappVerified: _b(publisher['whatsappVerified']),
      idVerified: _b(publisher['idVerified']),
    ),
    moveInCost: _moveInFromJson(_obj(j['moveInCost'])),
    strengthPct: _i(j['strengthPct']),
    reviews: listOf(j['reviews'], reviewFromJson),
    alsoListedBy: listOf(j['alsoListedBy'], previewFromJson),
    locationExact: _b(j['locationExact']),
    distanceKm: (j['distanceKm'] as num?)?.toDouble(),
    myTag: j['myTag'] == null ? null : tagFromJson(_obj(j['myTag'])),
    myReview: j['myReview'] == null ? null : reviewFromJson(_obj(j['myReview'])),
    viewerIsPublisher: _b(j['viewerIsPublisher']),
  );
}

/// `{"access":"full","listing":{...}}` or `{"access":"preview","preview":{...}}`.
ListingView listingViewFromJson(Json j) => j['access'] == 'full'
    ? UnlockedListing(detailsFromJson(_obj(j['listing'])))
    : LockedListing(previewFromJson(_obj(j['preview'])));

ListingStats _statsFromJson(Json j) => ListingStats(
  views: _i(j['views']),
  uniqueViewers: _i(j['uniqueViewers']),
  favourites: _i(j['favourites']),
  numberTaps: _i(j['numberTaps']),
  tags: _i(j['tags']),
);

PublisherListing publisherListingFromJson(Json j) => PublisherListing(
  id: j['id'] as String,
  content: contentFromJson(_obj(j['content'])),
  status: _enum(ListingStatus.values, j['status'], ListingStatus.draft),
  strengthPct: _i(j['strengthPct']),
  createdAt: _time(j['createdAt']),
  updatedAt: _time(j['updatedAt']),
  statusNote: j['statusNote'] as String?,
  previousStatus: enumOrNull(ListingStatus.values, j['previousStatus']),
  publishedAt: _timeOrNull(j['publishedAt']),
  lastConfirmedAt: _timeOrNull(j['lastConfirmedAt']),
  stats: _statsFromJson(_obj(j['stats'])),
  ratingAvg: _d(j['ratingAvg']),
  ratingCount: _i(j['ratingCount']),
  documentsRequested: j['documentsRequested'] == true,
  documentsNote: j['documentsNote'] is String && (j['documentsNote'] as String).isNotEmpty
      ? j['documentsNote'] as String
      : null,
);

SentDocument sentDocumentFromJson(Json j) => SentDocument(
  id: _s(j['id']),
  contentType: _s(j['contentType']),
  bytes: _i(j['bytes']),
  uploadedAt: _timeOrNull(j['uploadedAt']),
);

DeclarationText declarationFromJson(Json j) => DeclarationText(
  role: _enum(UserRole.values, j['role'], UserRole.owner),
  version: _i(j['version']),
  common: _strings(j['common']),
  roleSpecific: _s(j['roleSpecific']),
);

Lead leadFromJson(Json j) => Lead(
  id: j['id'] as String,
  listingId: _s(j['listingId']),
  listingName: _s(j['listingName']),
  tenantName: _s(j['tenantName']),
  shareCall: _b(j['shareCall']),
  shareWhatsApp: _b(j['shareWhatsApp']),
  createdAt: _time(j['createdAt']),
  status: _enum(LeadStatus.values, j['status'], LeadStatus.fresh),
  phone: nationalNumber(j['phone']),
  whatsapp: nationalNumber(j['whatsapp']),
  message: _s(j['message']),
  roomOptionLabel: j['roomOptionLabel'] as String?,
  visitAt: _timeOrNull(j['visitAt']),
  notes: _s(j['notes']),
  history: listOf(
    j['history'],
    (e) => LeadEvent(status: _enum(LeadStatus.values, e['status'], LeadStatus.fresh), at: _time(e['at'])),
  ),
);

// ------------------------------------------------------------------- search

SearchPlace placeFromJson(Json j) => SearchPlace(
  id: j['id'] as String,
  name: _s(j['name']),
  kind: _enum(PlaceKind.values, j['kind'], PlaceKind.locality),
  city: _s(j['city']),
  state: _s(j['state']),
  pincode: j['pincode'] as String?,
);

Json placeToJson(SearchPlace p) => {
  'id': p.id,
  'name': p.name,
  'kind': p.kind.name,
  'city': p.city,
  'state': p.state,
  'pincode': p.pincode,
};

Json filtersToJson(SearchFilters f) => {
  'category': ?f.category?.name,
  'rentMinPaise': ?f.rentMinPaise,
  'rentMaxPaise': ?f.rentMaxPaise,
  if (f.bhk.isNotEmpty) 'bhk': _names(f.bhk),
  if (f.sharing.isNotEmpty) 'sharing': _names(f.sharing),
  if (f.furnishing.isNotEmpty) 'furnishing': _names(f.furnishing),
  if (f.preferences.isNotEmpty) 'preferences': _names(f.preferences),
  'gender': ?f.gender?.name,
  if (f.publishers.isNotEmpty) 'publishers': _names(f.publishers),
  if (f.meals.isNotEmpty) 'meals': _names(f.meals),
  'diet': ?f.diet?.name,
  if (f.flags.isNotEmpty) 'flags': _names(f.flags),
  'maxMoveInPaise': ?f.maxMoveInPaise,
  'maxDepositPaise': ?f.maxDepositPaise,
  'areaMinSqft': ?f.areaMinSqft,
  'areaMaxSqft': ?f.areaMaxSqft,
  'availableBy': ?_dateOnly(f.availableBy),
};

SearchSuggestions suggestionsFromJson(Json j) => SearchSuggestions(
  places: listOf(j['items'], placeFromJson),
  filters: j['filters'] is Map ? filtersFromJson(_obj(j['filters'])) : null,
  didYouMean: switch (j['didYouMean']) {
    final String s when s.isNotEmpty => s,
    _ => null,
  },
);

SearchFilters filtersFromJson(Json j) => SearchFilters(
  category: enumOrNull(PropertyCategory.values, j['category']),
  rentMinPaise: intOrNull(j['rentMinPaise']),
  rentMaxPaise: intOrNull(j['rentMaxPaise']),
  bhk: _enumSet(BhkType.values, j['bhk']),
  sharing: _enumSet(SharingType.values, j['sharing']),
  furnishing: _enumSet(Furnishing.values, j['furnishing']),
  preferences: _enumSet(TenantPreference.values, j['preferences']),
  gender: enumOrNull(GenderPreference.values, j['gender']),
  publishers: _enumSet(UserRole.values, j['publishers']),
  meals: _enumSet(MealType.values, j['meals']),
  diet: enumOrNull(DietType.values, j['diet']),
  flags: _enumSet(FilterFlag.values, j['flags']),
  maxMoveInPaise: intOrNull(j['maxMoveInPaise']),
  maxDepositPaise: intOrNull(j['maxDepositPaise']),
  areaMinSqft: intOrNull(j['areaMinSqft']),
  areaMaxSqft: intOrNull(j['areaMaxSqft']),
  availableBy: j['availableBy'] is String ? DateTime.tryParse(j['availableBy'] as String) : null,
);

/// A calendar date as YYYY-MM-DD (the date as the user chose it).
String? _dateOnly(DateTime? d) => d == null
    ? null
    : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Json queryToJson(SearchQuery q) => {
  'place': q.place == null ? null : placeToJson(q.place!),
  'nearMe': q.nearMe,
  'radiusKm': q.radiusKm,
  'sort': q.sort.name,
  'filters': filtersToJson(q.filters),
};

SearchQuery queryFromJson(Json j) => SearchQuery(
  place: j['place'] == null ? null : placeFromJson(_obj(j['place'])),
  nearMe: _b(j['nearMe']),
  radiusKm: intOrNull(j['radiusKm']) ?? SearchQuery.defaultRadiusKm,
  sort: _enum(SearchSort.values, j['sort'], SearchSort.bestMatch),
  filters: filtersFromJson(_obj(j['filters'])),
);

/// Query-string form of a search (GET, cacheable at the edge). Multi-value
/// filters are comma-separated.
Map<String, Object?> queryToParams(SearchQuery q, {String? cursor, ({double lat, double lng})? position}) => {
  'placeId': q.place?.id,
  if (q.nearMe && position != null) ...{'lat': position.lat, 'lng': position.lng},
  'radiusKm': q.radiusKm,
  'sort': q.sort.name,
  'cursor': cursor,
  for (final e in filtersToJson(q.filters).entries) e.key: e.value is List ? (e.value as List).join(',') : e.value,
};

SearchPage pageFromJson(Json j) {
  final typical = j['typicalRent'];
  return SearchPage(
    items: listOf(j['items'], previewFromJson),
    total: _i(j['total']),
    nextCursor: j['nextCursor'] as String?,
    typicalRent: typical == null
        ? null
        : RentRange(lowPaise: _i(_obj(typical)['lowPaise']), highPaise: _i(_obj(typical)['highPaise'])),
    nearbyLocalities: listOf(j['nearbyLocalities'], placeFromJson),
  );
}

SearchHelpers helpersFromJson(Json j) => SearchHelpers(
  quickChips: listOf(
    j['quickChips'],
    (c) => QuickChip(id: c['id'] as String, label: _s(c['label']), filters: filtersFromJson(_obj(c['filters']))),
  ),
  popularLocalities: listOf(j['popularLocalities'], placeFromJson),
  featured: listOf(j['featured'], previewFromJson),
);

SearchRegions regionsFromJson(Json j) =>
    SearchRegions(primeCities: listOf(j['primeCities'], placeFromJson), states: listOf(j['states'], placeFromJson));

SavedSearch savedSearchFromJson(Json j) =>
    SavedSearch(id: j['id'] as String, query: queryFromJson(_obj(j['query'])), createdAt: _time(j['createdAt']));

PincodeInfo pincodeFromJson(Json j) => PincodeInfo(
  pincode: _s(j['pincode']),
  city: _s(j['city']),
  district: _s(j['district']),
  state: _s(j['state']),
  localities: _strings(j['localities']),
);

// ------------------------------------------------------------------ billing

Plan planFromJson(Json j) => Plan(
  code: j['code'] as String,
  audience: _enum(PlanAudience.values, j['audience'], PlanAudience.tenant),
  days: _i(j['days']),
  shownPaise: _i(j['shownPaise']),
  pricePaise: _i(j['pricePaise']),
  priceVersion: _i(j['priceVersion']),
);

PriceBreakdown breakdownFromJson(Json j) => PriceBreakdown(
  basePaise: _i(j['basePaise']),
  discountPaise: _i(j['discountPaise']),
  gstPaise: _i(j['gstPaise']),
  gstRateBasisPoints: _i(j['gstRateBasisPoints']),
  shownTotalPaise: _i(j['shownTotalPaise']),
  days: _i(j['days']),
  extraDays: _i(j['extraDays']),
  promoCode: j['promoCode'] as String?,
);

Entitlement entitlementFromJson(Json j) => Entitlement(
  audience: _enum(PlanAudience.values, j['audience'], PlanAudience.tenant),
  status: _enum(EntitlementStatus.values, j['status'], EntitlementStatus.ended),
  planDays: _i(j['planDays']),
  autoRenew: _b(j['autoRenew']),
  startsAt: _timeOrNull(j['startsAt']),
  endsAt: _timeOrNull(j['endsAt']),
  renewalPricePaise: intOrNull(j['renewalPricePaise']),
);

Order orderFromJson(Json j) => Order(
  id: j['id'] as String,
  plan: planFromJson(_obj(j['plan'])),
  breakdown: breakdownFromJson(_obj(j['breakdown'])),
  // Orders made before gateways were recorded say 'razorpay': online.
  channel: _enum(PaymentChannel.values, j['channel'], PaymentChannel.online),
  autoRenew: _b(j['autoRenew']),
  // An unknown state is never read as success.
  state: _enum(PaymentState.values, j['state'], PaymentState.pending),
  createdAt: _time(j['createdAt']),
  gateway: j['gateway'] as String?,
  checkout: switch (j['checkout']) {
    final Json c when c['gateway'] is String => GatewayCheckout(
      gateway: c['gateway'] as String,
      orderRef: c['orderRef'] as String?,
      subscriptionRef: c['subscriptionRef'] as String?,
      publicKey: c['publicKey'] as String?,
      session: c['session'] as String?,
      sandbox: _b(c['sandbox']),
    ),
    _ => null,
  },
  playProductId: j['playProductId'] as String?,
);

Invoice invoiceFromJson(Json j) => Invoice(
  number: j['number'] as String,
  issuedAt: _time(j['issuedAt']),
  description: _s(j['description']),
  buyerName: _s(j['buyerName']),
  buyerGstin: j['buyerGstin'] as String?,
  placeOfSupply: _s(j['placeOfSupply']),
  sacCode: _s(j['sacCode']),
  taxablePaise: _i(j['taxablePaise']),
  cgstPaise: _i(j['cgstPaise']),
  sgstPaise: _i(j['sgstPaise']),
  igstPaise: _i(j['igstPaise']),
  isCreditNote: _b(j['isCreditNote']),
);

DashboardOverview overviewFromJson(Json j) => DashboardOverview(
  liveListings: _i(j['liveListings']),
  newLeads: _i(j['newLeads']),
  viewsThisWeek: _i(j['viewsThisWeek']),
  ratingAvg: _d(j['ratingAvg']),
  ratingCount: _i(j['ratingCount']),
  entitlement: j['entitlement'] == null ? null : entitlementFromJson(_obj(j['entitlement'])),
  pendingAvailability: _i(j['pendingAvailability']),
);

AnalyticsSeries analyticsFromJson(Json j) => AnalyticsSeries(
  from: _time(j['from']),
  views: _ints(j['views']),
  uniqueViewers: _ints(j['uniqueViewers']),
  favourites: _ints(j['favourites']),
  numberTaps: _ints(j['numberTaps']),
  tags: _ints(j['tags']),
);
