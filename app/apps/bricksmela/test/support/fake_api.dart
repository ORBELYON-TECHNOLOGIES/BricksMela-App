import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';

/// Test double for the backend. Lives under `test/` only: it answers each
/// contract with fixed values and records the writes tests care about.
final DateTime kNow = DateTime.utc(2026, 11, 16, 6);

AppUser testUser(UserRole role, {bool verified = true}) => AppUser(
  id: 'user-${role.name}',
  role: role,
  email: '${role.name}@example.com',
  fullName: 'Sumita Bhattacharya',
  createdAt: DateTime.utc(2026, 8),
  whatsappNumber: verified ? '9830012345' : null,
  whatsappVerified: verified,
);

/// When true, every listing carries the longest and largest values a server
/// could send: an unbroken 300-character name in mixed scripts, a very long
/// city, a rent in crores and huge counts. Reset by the test that sets it.
bool extremeData = false;

final String _extremeName = '${'Royal' * 40}রয়্যালঅর্কিড🏠${'x' * 80}';

ListingPreview preview(int i, {PropertyCategory category = PropertyCategory.flat, bool featured = false}) =>
    ListingPreview(
      id: 'bm-$i',
      // A long name exercises wrapping and ellipsis.
      name: extremeData ? _extremeName : (i.isEven ? 'Royal Orchid Homes Residency Tower $i' : 'Sunrise $i'),
      category: category,
      publisherRole: UserRole.values[i % 3],
      city: extremeData ? 'Thiruvananthapuram-Kazhakkoottam-Technopark-Phase-III-Extension-Area' : 'Thiruvananthapuram',
      // A URL exercises the real image path; the test network answers with an
      // error, so the placeholder stays, as it would offline.
      coverUrl: 'https://cdn.bricksmela.com/t/cover-$i.webp',
      rentPaise: extremeData ? 9999999999900 : 1250000 + i * 100000,
      rentIsFrom: extremeData || category.hasRoomOptions,
      ratingAvg: extremeData ? 5 : 4.2,
      ratingCount: extremeData ? 99999 : i % 4,
      lockedPhotoCount: extremeData ? 99 : 4,
      featured: featured,
    );

ListingContent content({PropertyCategory category = PropertyCategory.pg}) => ListingContent(
  category: category,
  name: 'Green Meadows Hostel',
  address: const ListingAddress(
    fullAddress: '12, Green Meadows, Salt Lake, Kolkata 700091',
    pincode: '700091',
    locality: 'Salt Lake',
    city: 'Kolkata',
    district: 'North 24 Parganas',
    state: 'West Bengal',
    landmark: 'Near Sector V',
  ),
  keyword: 'Salt Lake',
  aliases: const ['Bidhannagar', 'Sector V'],
  nearby: const [NearbyPlace(name: 'Salt Lake Metro', category: NearbyCategory.metro, band: DistanceBand.km05to1)],
  photos: const [
    ListingPhoto(id: 'p1', label: PhotoLabel.mainRoom, bytes: 90000, isCover: true),
    ListingPhoto(id: 'p2', label: PhotoLabel.kitchen, bytes: 80000),
  ],
  specs: const RoomSpecs(washrooms: 3, floor: 3, totalFloors: 8, propertyAgeYears: 2, facing: 'South'),
  roomOptions: const [
    RoomOption(
      id: 'o1',
      sharing: SharingType.single,
      rentPaise: 1050000,
      depositPaise: 2100000,
      availableBeds: 2,
      ac: true,
    ),
    RoomOption(id: 'o2', sharing: SharingType.twoSharing, rentPaise: 890000, depositPaise: 1780000, availableBeds: 3),
  ],
  furnishing: Furnishing.semiFurnished,
  furnishingItems: const {'bed', 'wardrobe'},
  amenities: const {'wifi', 'lift', 'water_24h'},
  food: const FoodInfo(
    availability: FoodAvailability.included,
    meals: {MealType.breakfast, MealType.dinner},
    diet: DietType.veg,
  ),
  rent: const RentInfo(
    depositTerms: 'Refunded within 15 days of moving out, less any damages.',
    advanceRentMonths: 0,
    firstMonthAtMoveIn: true,
    maintenanceIncluded: true,
    electricityIncluded: false,
    electricityNote: 'Separate meter, paid as per bill',
    oneTimeChargesPaise: 0,
  ),
  rules: const HouseRules(
    whoCanStay: {TenantPreference.students, TenantPreference.workingProfessionals},
    gender: GenderPreference.any,
    visitors: true,
    smoking: false,
    pets: false,
  ),
  gate: const GateTimings(access24h: false, opensAtMinutes: 300, closesAtMinutes: 1380),
  terms: RentalTerms(
    availableFrom: DateTime.now(),
    agreementMonths: 11,
    noticeDays: 30,
    callWindow: 'Call 9 am to 8 pm',
  ),
  description: 'Bright and airy home a short walk from daily needs and public transport.',
);

ListingDetails details(int i, {TagInfo? tag}) {
  final c = content();
  return ListingDetails(
    preview: preview(i, category: PropertyCategory.pg),
    content: c,
    signals: HonestSignals(publishedAt: kNow, updatedAt: kNow, viewedToday: 16, savedBy: 13, recentlyConfirmed: true),
    publisher: PublisherIdentity(
      displayName: 'Priya N.',
      role: UserRole.owner,
      memberSince: DateTime.utc(2026, 9),
      whatsappVerified: true,
      // The first listing's publisher passed e-KYC ('Verified ID').
      idVerified: i == 1,
    ),
    moveInCost: MoveInCalculator.compute(c, publisherRole: UserRole.owner),
    strengthPct: 82,
    reviews: [
      Review(
        id: 'r1',
        listingId: 'bm-$i',
        authorName: 'Aditi',
        stars: 4,
        text: 'Clean and well maintained. The owner was responsive.',
        createdAt: kNow,
        reply: ReviewReply(text: 'Thank you!', at: kNow),
      ),
    ],
    myTag: tag,
  );
}

class FakeAuth implements AuthApi {
  FakeAuth(this.user);
  AppUser? user;
  final List<SignUpRequest> signUps = [];

  @override
  Future<AppUser?> restoreSession() async {
    await restoreGate?.future;
    return user;
  }

  /// When set, restoring the session waits for it: the app is still starting.
  Completer<void>? restoreGate;
  @override
  Future<void> startSignUp(SignUpRequest request) async => signUps.add(request);
  @override
  Future<AppUser> completeSignUp(SignUpRequest request, String code) async =>
      user = testUser(request.role, verified: false);
  @override
  Future<void> requestSignInCode(String email) async {}
  @override
  Future<AppUser> signInWithCode(String email, String code) async => user = testUser(UserRole.tenant);
  @override
  Future<AppUser> signInWithPassword(String email, String password) async => user = testUser(UserRole.tenant);
  @override
  Future<AppUser?> signInWithGoogle(String idToken) async => null;
  @override
  Future<AppUser> signUpWithGoogle(SignUpRequest request, String idToken) async => user = testUser(request.role);
  @override
  Future<void> requestPasswordReset(String email) async {}
  @override
  Future<void> resetPassword(String email, String code, String newPassword) async {}
  @override
  Future<void> signOut({bool allDevices = false}) async => user = null;
  @override
  Future<void> requestWhatsAppCode(String number) async {}
  @override
  Future<AppUser> confirmWhatsAppCode(String number, String code) async => user = testUser(user!.role);
  @override
  Future<void> requestPhoneSignInCode(String number) async {}
  @override
  Future<AppUser> signInWithPhone(String number, String code) async => user = testUser(UserRole.owner);
  @override
  Future<void> requestCallingNumberCode(String number) async {}
  @override
  Future<AppUser> confirmCallingNumber(String number, String code) async =>
      user = user!.copyWith(callingNumber: number);
  @override
  Future<AppUser> removeCallingNumber() async => user = user!.copyWith(clearCallingNumber: true);

  /// The next DigiLocker result the fake server reports.
  KycStatus kycResult = KycStatus.verified;
  final List<String> kycCalls = [];
  @override
  Future<KycState> kycStatus() async => const KycState(status: KycStatus.none);
  @override
  Future<KycState> startKyc() async {
    kycCalls.add('start');
    return KycState(status: KycStatus.pending, url: Uri.parse('https://digilocker.test/login/1'));
  }

  @override
  Future<KycState> checkKyc() async {
    kycCalls.add('check');
    return KycState(status: kycResult);
  }

  @override
  Future<void> requestEmailCode() async {}
  @override
  Future<AppUser> changeName(String newName, String code) async => user!;
  @override
  Future<void> requestEmailChange(String newEmail) async {}
  @override
  Future<AppUser> confirmEmailChange(String newEmail, String oldCode, String newCode) async => user!;
  @override
  Future<AppUser> acceptLegal(int version) async => user!;
}

class FakeListings implements ListingApi {
  bool unlocked = false;
  int resultCount = 24;
  TagInfo? tagInfo;
  final List<TagRequest> tagRequests = [];

  /// The next Tag is refused with this error, once.
  ApiException? refuseNextTag;
  final List<String> reveals = [];

  /// What Show number answers.
  RevealedContact contact = const RevealedContact(
    phone: '9830012345',
    bestTimeToCall: 'Call 9 am to 8 pm',
    tapsLeftToday: 39,
  );
  final Set<String> savedIds = {'bm-1', 'bm-2', 'bm-3'};

  /// The first page an earlier visit left on the phone, if any.
  SearchPage? savedPage;

  /// When true the server cannot be reached.
  bool offline = false;
  int searches = 0;

  /// The query of the latest search sent to the server.
  SearchQuery? lastQuery;

  @override
  Future<List<SearchPlace>> suggestPlaces(String query) async => suggestions;

  /// The search box: every text asked for, and what the words are read as.
  final List<String> typed = [];
  SearchFilters? typedFilters;
  String? didYouMean;

  @override
  Future<SearchSuggestions> suggest(String text, {String? near, Cancel? cancel}) async {
    typed.add(text);
    if (offline) throw const ApiException(ApiErrorCode.network);
    return SearchSuggestions(places: suggestions, filters: typedFilters, didYouMean: didYouMean);
  }

  @override
  SearchSuggestions? suggested(String text, {String? near}) => known[text];

  /// Answers the app already has for some words.
  final Map<String, SearchSuggestions> known = {};

  /// What the place search box offers.
  List<SearchPlace> suggestions = const [
    SearchPlace(id: 'loc-1', name: 'Salt Lake', kind: PlaceKind.locality, city: 'Kolkata', pincode: '700091'),
  ];

  /// The search area picker's choices.
  SearchRegions regions = const SearchRegions(
    primeCities: [
      SearchPlace(id: 'city:kol', name: 'Kolkata', kind: PlaceKind.city, city: 'Kolkata', state: 'West Bengal'),
      SearchPlace(id: 'city:mum', name: 'Mumbai', kind: PlaceKind.city, city: 'Mumbai', state: 'Maharashtra'),
    ],
    states: [
      SearchPlace(id: 'state:maharashtra', name: 'Maharashtra', kind: PlaceKind.state, city: '', state: 'Maharashtra'),
      SearchPlace(id: 'state:west-bengal', name: 'West Bengal', kind: PlaceKind.state, city: '', state: 'West Bengal'),
    ],
  );
  @override
  Future<SearchRegions> searchRegions({ReadFrom from = ReadFrom.network}) async => _fresh(from) ?? regions;
  @override
  Future<SearchHelpers> searchHelpers({ReadFrom from = ReadFrom.network}) async =>
      _fresh(from) ??
      SearchHelpers(
        quickChips: const [
          QuickChip(id: 'a', label: 'Under ₹10k', filters: SearchFilters(rentMaxPaise: 1000000)),
          QuickChip(
            id: 'b',
            label: 'PG for women',
            filters: SearchFilters(category: PropertyCategory.pg),
          ),
        ],
        popularLocalities: const [
          SearchPlace(id: 'loc-1', name: 'Salt Lake', kind: PlaceKind.locality, city: 'Kolkata', pincode: '700091'),
        ],
        featured: [preview(7, featured: true), preview(8, featured: true)],
      );
  @override
  Future<ParsedQuery> parseQuery(String text) async => const ParsedQuery();
  @override
  Future<SearchPage> search(
    SearchQuery query, {
    String? cursor,
    GeoPoint? position,
    ReadFrom from = ReadFrom.network,
    Cancel? cancel,
  }) async {
    if (from == ReadFrom.cache) return savedPage ?? (throw const CacheMiss());
    searches++;
    lastQuery = query;
    if (offline) throw const ApiException(ApiErrorCode.network);
    return SearchPage(
      items: [for (var i = 0; i < (resultCount < 20 ? resultCount : 20); i++) preview(i)],
      total: resultCount,
      typicalRent: const RentRange(lowPaise: 1380000, highPaise: 2220000),
      nearbyLocalities: const [
        SearchPlace(id: 'loc-2', name: 'New Town', kind: PlaceKind.locality, city: 'Kolkata', pincode: '700156'),
      ],
    );
  }

  @override
  Future<int> count(SearchQuery query, {GeoPoint? position, Cancel? cancel}) async => resultCount;
  @override
  Future<List<SearchPlace>> recentSearches() async => const [];
  @override
  Future<void> clearRecentSearches() async {}
  @override
  Future<List<ListingPreview>> recentlyViewed({ReadFrom from = ReadFrom.network}) async =>
      _fresh(from) ?? [preview(5), preview(6)];
  @override
  Future<ListingView> listing(String id) async => id == 'bm-gone'
      ? throw const ApiException(ApiErrorCode.notFound)
      : unlocked
      ? UnlockedListing(details(1, tag: tagInfo))
      : LockedListing(preview(1, category: PropertyCategory.pg));
  @override
  Future<RevealedContact> revealNumber(String listingId) async {
    reveals.add(listingId);
    return contact;
  }

  @override
  Future<Set<String>> favouriteIds() async => {...savedIds};
  @override
  Future<List<ListingPreview>> favourites({ReadFrom from = ReadFrom.network}) async =>
      _fresh(from) ?? [preview(1), preview(2), preview(3)];
  @override
  Future<void> setFavourite(String listingId, {required bool favourite}) async =>
      favourite ? savedIds.add(listingId) : savedIds.remove(listingId);
  @override
  Future<List<ListingDetails>> compare(List<String> listingIds) async => [details(1), details(2), details(3)];
  @override
  Future<List<SavedSearch>> savedSearches() async => [
    SavedSearch(id: 's1', query: const SearchQuery(), createdAt: kNow),
  ];
  @override
  Future<SavedSearch> saveSearch(SearchQuery query) async => SavedSearch(id: 's2', query: query, createdAt: kNow);
  @override
  Future<void> deleteSavedSearch(String id) async {}
  @override
  Future<TagInfo> tag(TagRequest request) async {
    tagRequests.add(request);
    final refusal = refuseNextTag;
    if (refusal != null) {
      refuseNextTag = null;
      throw refusal;
    }
    return tagInfo = TagInfo(
      leadId: 'lead-1',
      listingId: request.listingId,
      shareCall: request.shareCall,
      shareWhatsApp: request.shareWhatsApp,
      taggedAt: kNow,
    );
  }

  @override
  Future<void> withdrawTag(String listingId) async => tagInfo = null;
  @override
  Future<List<TaggedListing>> tagged() async => [
    TaggedListing(
      tag: TagInfo(leadId: 'lead-1', listingId: 'bm-1', shareCall: true, shareWhatsApp: true, taggedAt: kNow),
      preview: preview(1),
      myRating: 4,
    ),
  ];
  @override
  Future<Review> saveReview(String listingId, {required int stars, required String text}) async =>
      Review(id: 'r9', listingId: listingId, authorName: 'Me', stars: stars, text: text, createdAt: kNow, isMine: true);
  @override
  Future<void> deleteReview(String listingId) async {}
  @override
  Future<void> report({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String note = '',
  }) async {}
}

class FakePublisher implements PublisherApi {
  final List<DeclarationSignature> submissions = [];
  final List<ListingContent> saves = [];
  ListingStatus status = ListingStatus.live;

  /// The status of the listing the editor opens (a draft unless set).
  ListingStatus editStatus = ListingStatus.draft;

  /// A description as the publisher typed it, when a test needs one.
  String? descriptionOverride;

  /// When true, the first listing waits for documents a moderator asked for.
  bool documentsRequested = false;

  /// Documents sent so far, as the server would list them.
  final List<SentDocument> sentDocuments = [];

  PublisherListing listing(int i, {ListingStatus? status}) => PublisherListing(
    id: 'bm-$i',
    content: descriptionOverride == null ? content() : content().copyWith(description: descriptionOverride),
    status: documentsRequested && i == 1 ? ListingStatus.pendingReview : status ?? this.status,
    documentsRequested: documentsRequested && i == 1,
    documentsNote: documentsRequested && i == 1
        ? 'Supporting documents needed. Please send the electricity bill'
        : null,
    strengthPct: 82,
    createdAt: kNow,
    updatedAt: kNow,
    publishedAt: DateTime.utc(2026, 10),
    stats: const ListingStats(views: 1215, uniqueViewers: 400, favourites: 14, numberTaps: 15, tags: 3),
    ratingAvg: 3.8,
    ratingCount: 4,
  );

  Lead lead(int i) => Lead(
    id: 'lead-$i',
    listingId: 'bm-1',
    listingName: 'Green Meadows Hostel',
    tenantName: 'Aditi Roy',
    shareCall: true,
    shareWhatsApp: true,
    createdAt: kNow,
    status: LeadStatus.values[i % LeadStatus.values.length],
    phone: i == 2 ? null : '9900011223',
    message: 'Is the flat available from next week? I can visit on Saturday.',
    roomOptionLabel: 'single',
    history: [LeadEvent(status: LeadStatus.fresh, at: kNow)],
  );

  @override
  Future<List<PublisherListing>> myListings({ReadFrom from = ReadFrom.network}) async =>
      _fresh(from) ??
      [listing(1), listing(2, status: ListingStatus.liveNotConfirmed), listing(3, status: ListingStatus.draft)];
  @override
  Future<PublisherListing> myListing(String id) async => listing(1, status: editStatus);
  @override
  Future<PublisherListing> saveListing(String? id, ListingContent c) async {
    saves.add(c);
    return PublisherListing(
      id: id ?? 'bm-new',
      content: c,
      status: ListingStatus.draft,
      strengthPct: 0,
      createdAt: kNow,
      updatedAt: kNow,
    );
  }

  @override
  Future<void> deleteListing(String id) async {}
  @override
  Future<ListingPhoto> uploadPhoto(String listingId, List<int> webpBytes, PhotoLabel label) async =>
      ListingPhoto(id: 'up-1', label: label, bytes: webpBytes.length);
  @override
  Future<List<SentDocument>> documents(String listingId) async => List.of(sentDocuments);
  @override
  Future<SentDocument> sendDocument(String listingId, List<int> bytes, String contentType) async {
    final doc = SentDocument(
      id: 'doc-${sentDocuments.length + 1}',
      contentType: contentType,
      bytes: bytes.length,
      uploadedAt: kNow,
    );
    sentDocuments.add(doc);
    return doc;
  }

  @override
  Future<DeclarationText> declaration() async => const DeclarationText(
    role: UserRole.owner,
    version: 1,
    common: ['The property details are accurate and not misleading.', 'The property is advertised for rent only.'],
    roleSpecific: 'I am the legal owner of this property and have the right to rent it.',
  );
  @override
  Future<PublisherListing> submit(String id, DeclarationSignature signature) async {
    submissions.add(signature);
    return listing(1, status: ListingStatus.pendingReview);
  }

  @override
  Future<PublisherListing> act(String id, ListingAction action) async => listing(1);
  @override
  Future<PublisherListing> setBeds(String id, String roomOptionId, int beds) async => listing(1);
  @override
  Future<DashboardOverview> overview() async => DashboardOverview(
    liveListings: 9,
    newLeads: 2,
    viewsThisWeek: 995,
    ratingAvg: 3.7,
    ratingCount: 12,
    pendingAvailability: 1,
    entitlement: Entitlement(
      audience: PlanAudience.publisher,
      status: EntitlementStatus.active,
      planDays: 30,
      autoRenew: true,
      startsAt: kNow,
      endsAt: DateTime.utc(2026, 12, 4, 18, 29, 59),
      renewalPricePaise: 10000,
    ),
  );
  @override
  Future<AnalyticsSeries> analytics({required int days, String? listingId}) async => AnalyticsSeries(
    from: kNow.subtract(Duration(days: days - 1)),
    views: List.generate(days, (i) => 10 + i % 7),
    uniqueViewers: List.generate(days, (i) => 5 + i % 4),
    favourites: List.filled(days, 1),
    numberTaps: List.filled(days, 1),
    tags: List.generate(days, (i) => i % 5 == 0 ? 1 : 0),
  );
  @override
  Future<List<Review>> reviews() async => [
    Review(
      id: 'r1',
      listingId: 'bm-1',
      listingName: 'Green Meadows Hostel',
      authorName: 'Aditi',
      stars: 4,
      text: 'Clean and tidy.',
      createdAt: kNow,
    ),
  ];
  @override
  Future<Review> replyToReview(String reviewId, String text) async => Review(
    id: reviewId,
    listingId: 'bm-1',
    authorName: 'Aditi',
    stars: 4,
    createdAt: kNow,
    reply: ReviewReply(text: text, at: kNow),
  );
  @override
  Future<List<Lead>> leads() async => [lead(0), lead(1), lead(2)];
  @override
  Future<Lead> updateLead(String id, {LeadStatus? status, Opt<DateTime>? visitAt, String? notes}) async => lead(1);
}

class FakeBilling implements BillingApi {
  Entitlement? tenantPlan;
  Entitlement? publisherPlan;
  final List<CheckoutRequest> orders = [];

  /// Refuses the next online order with this error, as the server does when
  /// the payment gateway needs something first (a verified number).
  ApiException? refuseNextOnline;

  static const List<Plan> _plans = [
    Plan(
      code: 'tenant_7',
      audience: PlanAudience.tenant,
      days: 7,
      shownPaise: 30000,
      pricePaise: 5000,
      priceVersion: 1,
    ),
    Plan(
      code: 'tenant_30',
      audience: PlanAudience.tenant,
      days: 30,
      shownPaise: 50000,
      pricePaise: 10000,
      priceVersion: 1,
    ),
  ];

  @override
  Future<List<Plan>> plans(PlanAudience audience) async => _plans;
  @override
  Future<PriceBreakdown> quote(String planCode, {String? promoCode}) async =>
      Pricing.quote(_plans.firstWhere((p) => p.code == planCode), gstRateBasisPoints: 1800);
  @override
  Future<Order> createOrder(CheckoutRequest request) async {
    orders.add(request);
    final refusal = refuseNextOnline;
    if (refusal != null && request.channel == PaymentChannel.online) {
      refuseNextOnline = null;
      throw refusal;
    }
    final plan = _plans.firstWhere((p) => p.code == request.planCode);
    return _order = Order(
      id: 'order-1',
      plan: plan,
      breakdown: Pricing.quote(plan, gstRateBasisPoints: 1800),
      channel: request.channel,
      autoRenew: request.autoRenew,
      state: PaymentState.pending,
      createdAt: kNow,
    );
  }

  Order? _order;

  /// What the server says about a paid order. Null: it cannot be reached.
  PaymentState? confirmAs;

  @override
  Future<Order> confirmOrder(String orderId, {PaymentProof? proof}) async {
    final state = confirmAs;
    final order = _order;
    if (state == null || order == null) throw const ApiException(ApiErrorCode.server);
    return Order(
      id: order.id,
      plan: order.plan,
      breakdown: order.breakdown,
      channel: order.channel,
      autoRenew: order.autoRenew,
      state: state,
      createdAt: order.createdAt,
    );
  }

  @override
  Future<Entitlement?> entitlement(PlanAudience audience) async =>
      audience == PlanAudience.tenant ? tenantPlan : publisherPlan;
  @override
  Future<Entitlement> setAutoRenew(PlanAudience audience, {required bool enabled}) async =>
      tenantPlan!.copyWith(autoRenew: enabled);
  final List<String> pdfRequests = [];

  @override
  Future<Uri> invoicePdf(String invoiceNumber) async {
    pdfRequests.add(invoiceNumber);
    return Uri.parse('https://cdn.bricksmela.com/t/invoice.pdf');
  }

  @override
  Future<List<Invoice>> invoices() async => [
    Invoice(
      number: 'BM/2026-27/000001',
      issuedAt: kNow,
      description: 'tenant_7',
      buyerName: 'Sumita Bhattacharya',
      placeOfSupply: 'West Bengal',
      sacCode: '998599',
      taxablePaise: 5000,
      cgstPaise: 450,
      sgstPaise: 450,
      igstPaise: 0,
    ),
  ];
}

class FakeAccount implements AccountApi {
  /// What the server's /config answers; tests switch code-ready features on.
  AppConfig appConfig = const AppConfig(
    grievanceOfficerName: 'Grievance Officer',
    grievanceOfficerEmail: 'grievance@bricksmela.com',
  );

  @override
  Future<AppConfig> config() async => appConfig;
  @override
  Future<Catalog> catalog() async => const Catalog(
    amenities: [
      CatalogItem(code: 'wifi', label: 'Wi-Fi'),
      CatalogItem(code: 'lift', label: 'Lift'),
      CatalogItem(code: 'water_24h', label: '24-hour water'),
    ],
    furnishingItems: [
      CatalogItem(code: 'bed', label: 'Bed'),
      CatalogItem(code: 'wardrobe', label: 'Wardrobe'),
    ],
  );
  @override
  Future<PincodeInfo?> pincode(String pincode) async => const PincodeInfo(
    pincode: '700091',
    city: 'Kolkata',
    district: 'North 24 Parganas',
    state: 'West Bengal',
    localities: ['Salt Lake', 'Bidhannagar', 'Sector V'],
  );
  @override
  Future<NotificationPrefs> notificationPrefs() async =>
      NotificationPrefs(enabled: NotificationType.values.toSet(), promotional: false);
  @override
  Future<NotificationPrefs> saveNotificationPrefs(NotificationPrefs prefs) async => prefs;

  /// The push addresses the app registered, in order.
  final List<String> pushTokens = [];
  @override
  Future<void> registerDevice(String pushToken) async => pushTokens.add(pushToken);
  @override
  Future<List<FaqArticle>> faq({String query = ''}) async => const [
    FaqArticle(
      id: 'f1',
      category: 'Plans',
      question: 'When does my plan end?',
      answer: 'At 11:59:59 pm IST on its last day.',
    ),
  ];
  @override
  Future<List<SupportTicket>> tickets() async => [
    SupportTicket(
      id: 'BM-T1001',
      category: const TicketCategory(code: 'payment', label: 'Payment / refund'),
      status: TicketStatus.open,
      createdAt: kNow,
      messages: [
        TicketMessage(text: 'My payment went through but the plan did not start.', at: kNow, fromStaff: false),
        TicketMessage(text: 'We are checking this with the payment provider.', at: kNow, fromStaff: true),
      ],
    ),
  ];

  /// What the server offers when a ticket is opened (staff edit it).
  List<TicketCategory> categories = const [
    TicketCategory(code: 'account', label: 'Account'),
    TicketCategory(code: 'payment', label: 'Payment / refund'),
    TicketCategory(code: 'safety', label: 'Safety concern'),
    TicketCategory(code: 'other', label: 'Other'),
  ];
  final List<(String, String)> created = [];

  @override
  Future<List<TicketCategory>> ticketCategories() async => categories;
  @override
  Future<SupportTicket> createTicket(TicketCategory category, String message) async {
    created.add((category.code, message));
    return (await tickets()).first;
  }

  @override
  Future<SupportTicket> replyToTicket(String id, String message) async => (await tickets()).first;
  @override
  Future<LegalDocument> legal(LegalDocType type) async => LegalDocument(
    type: type,
    version: 1,
    title: 'Terms of use',
    sections: const [(heading: 'About BricksMela', body: 'BricksMela is a rent-only listing platform.')],
    publishedAt: kNow,
  );
  @override
  Future<void> requestDataExport() async {}
  @override
  Future<void> deleteAccount(String code) async {}
}

/// Records what the app asked the phone to open instead of opening it.
class RecordingLauncher extends ContactLauncher {
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return uri.scheme == 'https';
  }

  @override
  Future<bool> call(String number) async {
    opened.add(Uri(scheme: 'tel', path: number));
    return true;
  }

  @override
  Future<bool> whatsApp(String number, {String message = ''}) async {
    opened.add(Uri.https('wa.me', '/91$number'));
    return true;
  }
}

class FakeBackend {
  /// The four services can be replaced, for a server that is slow to answer
  /// or an account with nothing in it.
  FakeBackend({
    UserRole? role,
    bool verified = true,
    FakeListings? listings,
    FakePublisher? publisher,
    FakeBilling? billing,
    FakeAccount? account,
  }) : auth = FakeAuth(role == null ? null : testUser(role, verified: verified)),
       listings = listings ?? FakeListings(),
       publisher = publisher ?? FakePublisher(),
       billing = billing ?? FakeBilling(),
       account = account ?? FakeAccount();

  final FakeAuth auth;
  final FakeListings listings;
  final FakePublisher publisher;
  final FakeBilling billing;
  final FakeAccount account;
  final RecordingLauncher launcher = RecordingLauncher();

  /// Fires when the server refuses to refresh the session.
  final StreamController<void> sessionEnded = StreamController<void>.broadcast();

  Future<void> dispose() => sessionEnded.close();

  /// Gives the tenant an active plan and unlocked listings.
  void subscribe() {
    listings.unlocked = true;
    billing.tenantPlan = Entitlement(
      audience: PlanAudience.tenant,
      status: EntitlementStatus.active,
      planDays: 7,
      autoRenew: false,
      startsAt: kNow,
      endsAt: DateTime.utc(2099),
    );
  }

  /// Gives the publisher an active plan, as needed to submit a listing.
  void givePublisherPlan() {
    billing.publisherPlan = Entitlement(
      audience: PlanAudience.publisher,
      status: EntitlementStatus.active,
      planDays: 30,
      autoRenew: false,
      startsAt: kNow,
      endsAt: DateTime.utc(2099),
    );
  }

  BricksMelaApi get api =>
      BricksMelaApi(auth: auth, listings: listings, publisher: publisher, billing: billing, account: account);
}

/// Nothing is saved on a fresh install: a read from the cache misses, exactly
/// as the real client does. Returns null for a network read.
Never? _fresh(ReadFrom from) => from == ReadFrom.cache ? throw const CacheMiss() : null;
