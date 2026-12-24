import 'dart:math';

import '../contracts/apis.dart';
import '../models/account.dart';
import '../models/billing.dart';
import '../models/engagement.dart';
import '../models/enums.dart';
import '../models/listing.dart';
import '../models/listing_views.dart';
import '../models/search.dart';
import 'api_client.dart';
import 'codec.dart';

/// Builds the production API over one [ApiClient] (endpoints of section 25.2).
BricksMelaApi createHttpApi(ApiClient client) => BricksMelaApi(
  auth: HttpAuthApi(client),
  listings: HttpListingApi(client),
  publisher: HttpPublisherApi(client),
  billing: HttpBillingApi(client),
  account: HttpAccountApi(client),
);

final Random _secureRandom = Random.secure();

/// A fresh 128-bit key per user action; retries of that action reuse it.
String newIdempotencyKey() =>
    [for (var i = 0; i < 16; i++) _secureRandom.nextInt(256).toRadixString(16).padLeft(2, '0')].join();

Json _obj(Object? v) => v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};

class HttpAuthApi implements AuthApi {
  HttpAuthApi(this._c);
  final ApiClient _c;

  /// Sign-in responses carry the user and a token pair; tokens go straight
  /// to secure storage and are never held by screens.
  Future<AppUser> _session(Json json) async {
    await _c.setTokens(ApiClient.tokensFromJson(json));
    return userFromJson(_obj(json['user']));
  }

  @override
  Future<AppUser?> restoreSession() async {
    if (!await _c.hasSession) return null;
    try {
      return userFromJson(await _c.get('/me'));
    } on ApiException catch (e) {
      if (e.code == ApiErrorCode.unauthorized) return null;
      rethrow;
    }
  }

  @override
  Future<void> startSignUp(SignUpRequest request) => _c.post(
    '/auth/email/otp',
    auth: false,
    sensitive: true,
    idempotencyKey: newIdempotencyKey(),
    body: {'purpose': 'signUp', ...signUpToJson(request)},
  );

  @override
  Future<AppUser> completeSignUp(SignUpRequest request, String code) async => _session(
    await _c.post(
      request.password == null ? '/auth/email/verify' : '/auth/password/signup',
      auth: false,
      body: {'code': code, ...signUpToJson(request)},
    ),
  );

  @override
  Future<void> requestSignInCode(String email) => _c.post(
    '/auth/email/otp',
    auth: false,
    sensitive: true,
    idempotencyKey: newIdempotencyKey(),
    body: {'purpose': 'signIn', 'email': email.trim().toLowerCase()},
  );

  @override
  Future<AppUser> signInWithCode(String email, String code) async => _session(
    await _c.post('/auth/email/verify', auth: false, body: {'email': email.trim().toLowerCase(), 'code': code}),
  );

  @override
  Future<AppUser> signInWithPassword(String email, String password) async => _session(
    await _c.post(
      '/auth/password/login',
      auth: false,
      body: {'email': email.trim().toLowerCase(), 'password': password},
    ),
  );

  @override
  Future<AppUser?> signInWithGoogle(String idToken) async {
    try {
      return await _session(await _c.post('/auth/google', auth: false, body: {'idToken': idToken}));
    } on ApiException catch (e) {
      // No account yet for this Google identity: the user chooses a role.
      if (e.code == ApiErrorCode.notFound) return null;
      rethrow;
    }
  }

  @override
  Future<AppUser> signUpWithGoogle(SignUpRequest request, String idToken) async =>
      _session(await _c.post('/auth/google', auth: false, body: {'idToken': idToken, 'signUp': signUpToJson(request)}));

  @override
  Future<void> requestPasswordReset(String email) => _c.post(
    '/auth/email/otp',
    auth: false,
    sensitive: true,
    idempotencyKey: newIdempotencyKey(),
    body: {'purpose': 'passwordReset', 'email': email.trim().toLowerCase()},
  );

  @override
  Future<void> resetPassword(String email, String code, String newPassword) => _c.post(
    '/auth/password/reset',
    auth: false,
    body: {'email': email.trim().toLowerCase(), 'code': code, 'password': newPassword},
  );

  @override
  Future<void> signOut({bool allDevices = false}) async {
    try {
      await _c.post('/auth/logout', body: {'allDevices': allDevices});
    } on ApiException {
      // Signing out must always succeed locally, even offline.
    } finally {
      await _c.clearTokens();
    }
  }

  @override
  Future<void> requestWhatsAppCode(String number) =>
      _c.post('/me/verify/whatsapp', sensitive: true, idempotencyKey: newIdempotencyKey(), body: {'number': number});

  @override
  Future<AppUser> confirmWhatsAppCode(String number, String code) async =>
      userFromJson(await _c.post('/me/verify/whatsapp/confirm', body: {'number': number, 'code': code}));

  @override
  Future<void> requestPhoneSignInCode(String number) => _c.post(
    '/auth/phone/otp',
    auth: false,
    sensitive: true,
    idempotencyKey: newIdempotencyKey(),
    body: {'number': number},
  );

  @override
  Future<AppUser> signInWithPhone(String number, String code) async =>
      _session(await _c.post('/auth/phone/verify', auth: false, body: {'number': number, 'code': code}));

  @override
  Future<void> requestCallingNumberCode(String number) =>
      _c.post('/me/calling-number', sensitive: true, idempotencyKey: newIdempotencyKey(), body: {'number': number});

  @override
  Future<AppUser> confirmCallingNumber(String number, String code) async =>
      userFromJson(await _c.post('/me/calling-number/confirm', body: {'number': number, 'code': code}));

  @override
  Future<AppUser> removeCallingNumber() async => userFromJson(await _c.delete('/me/calling-number'));

  @override
  Future<KycState> kycStatus() async => kycFromJson(await _c.get('/me/kyc'));

  @override
  Future<KycState> startKyc() async => kycFromJson(await _c.post('/me/kyc', sensitive: true));

  @override
  Future<KycState> checkKyc() async => kycFromJson(await _c.post('/me/kyc/check'));

  @override
  Future<void> requestEmailCode() =>
      _c.post('/auth/email/otp', sensitive: true, idempotencyKey: newIdempotencyKey(), body: {'purpose': 'confirm'});

  @override
  Future<AppUser> changeName(String newName, String code) async =>
      userFromJson(await _c.patch('/me', body: {'fullName': newName.trim(), 'code': code}));

  @override
  Future<void> requestEmailChange(String newEmail) => _c.post(
    '/me/email/change',
    sensitive: true,
    idempotencyKey: newIdempotencyKey(),
    body: {'email': newEmail.trim().toLowerCase()},
  );

  @override
  Future<AppUser> confirmEmailChange(String newEmail, String oldCode, String newCode) async => userFromJson(
    await _c.post(
      '/me/email/change/confirm',
      body: {'email': newEmail.trim().toLowerCase(), 'oldCode': oldCode, 'newCode': newCode},
    ),
  );

  @override
  Future<AppUser> acceptLegal(int version) async =>
      userFromJson(await _c.post('/me/legal/accept', body: {'version': version}));
}

class HttpListingApi implements ListingApi {
  HttpListingApi(this._c);
  final ApiClient _c;

  /// The same words name the same places for everyone, for a while.
  static const Duration _suggestionsFresh = Duration(minutes: 5);

  /// A count is right for as long as the server's own cached count is.
  static const Duration _countFresh = Duration(seconds: 30);

  /// A read made while typing is worth nothing late, and is not repeated:
  /// the next letter asks again.
  static const Duration _typingTimeout = Duration(seconds: 8);

  /// What is typed, as the server reads it: case and extra spaces do not
  /// matter, so they do not make a second request either.
  static String _typed(String text) => text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static Map<String, Object?> _typedQuery(String text, String? near) => {
    'q': _typed(text),
    if (near != null && near.isNotEmpty) 'near': near,
  };

  @override
  Future<List<SearchPlace>> suggestPlaces(String query) async => listOf(
    (await _c.get('/locations/suggest', query: {'q': _typed(query)}, auth: false, fresh: _suggestionsFresh))['items'],
    placeFromJson,
  );

  @override
  Future<SearchSuggestions> suggest(String text, {String? near, Cancel? cancel}) async {
    if (_typed(text).isEmpty) return SearchSuggestions.none;
    return suggestionsFromJson(
      await _c.get(
        '/search/suggest',
        query: _typedQuery(text, near),
        auth: false,
        cancel: cancel,
        fresh: _suggestionsFresh,
        timeout: _typingTimeout,
        retry: false,
      ),
    );
  }

  @override
  SearchSuggestions? suggested(String text, {String? near}) {
    if (_typed(text).isEmpty) return SearchSuggestions.none;
    final answer = _c.peek('/search/suggest', query: _typedQuery(text, near));
    return answer == null ? null : suggestionsFromJson(answer);
  }

  @override
  Future<SearchHelpers> searchHelpers({ReadFrom from = ReadFrom.network}) async =>
      helpersFromJson(await _c.get('/search/helpers', auth: false, from: from));

  @override
  Future<SearchRegions> searchRegions({ReadFrom from = ReadFrom.network}) async =>
      regionsFromJson(await _c.get('/locations/regions', auth: false, from: from));

  @override
  Future<ParsedQuery> parseQuery(String text) async {
    final json = await _c.get('/search/parse', query: {'q': text}, auth: false);
    return ParsedQuery(
      place: json['place'] == null ? null : placeFromJson(_obj(json['place'])),
      filters: filtersFromJson(_obj(json['filters'])),
    );
  }

  @override
  Future<SearchPage> search(
    SearchQuery query, {
    String? cursor,
    GeoPoint? position,
    ReadFrom from = ReadFrom.network,
    Cancel? cancel,
  }) async {
    // Only the first page of a place search is kept on the phone. Later
    // pages belong to a server snapshot, and a position is never stored.
    final cacheable = cursor == null && position == null;
    if (!cacheable && from == ReadFrom.cache) throw const CacheMiss();
    return pageFromJson(
      await _c.get(
        '/listings/search',
        query: queryToParams(query, cursor: cursor, position: position),
        from: cacheable ? from : null,
        cancel: cancel,
      ),
    );
  }

  @override
  Future<int> count(SearchQuery query, {GeoPoint? position, Cancel? cancel}) async =>
      intOrNull(
        (await _c.get(
          '/listings/search/count',
          query: queryToParams(query, position: position),
          cancel: cancel,
          fresh: _countFresh,
        ))['total'],
      ) ??
      0;

  @override
  Future<List<SearchPlace>> recentSearches() async =>
      listOf((await _c.get('/me/recent-searches'))['items'], placeFromJson);

  @override
  Future<void> clearRecentSearches() => _c.delete('/me/recent-searches');

  @override
  Future<List<ListingPreview>> recentlyViewed({ReadFrom from = ReadFrom.network}) async =>
      listOf((await _c.get('/me/recently-viewed', from: from))['items'], previewFromJson);

  @override
  Future<ListingView> listing(String id) async => listingViewFromJson(await _c.get('/listings/$id'));

  @override
  Future<RevealedContact> revealNumber(String listingId) async {
    final json = await _c.post('/listings/$listingId/reveal-number', sensitive: true);
    return RevealedContact(
      phone: nationalNumber(json['phone'])!,
      whatsapp: nationalNumber(json['whatsapp']),
      bestTimeToCall: json['bestTimeToCall'] as String? ?? '',
      tapsLeftToday: intOrNull(json['tapsLeftToday']),
    );
  }

  @override
  Future<Set<String>> favouriteIds() async => {
    for (final id in ((await _c.get('/me/favourites', query: {'view': 'ids'}))['ids'] as List? ?? const [])) '$id',
  };

  @override
  Future<List<ListingPreview>> favourites({ReadFrom from = ReadFrom.network}) async =>
      listOf((await _c.get('/me/favourites', from: from))['items'], previewFromJson);

  @override
  Future<void> setFavourite(String listingId, {required bool favourite}) => favourite
      ? _c.post('/me/favourites', body: {'listingId': listingId})
      : _c.delete('/me/favourites', body: {'listingId': listingId});

  @override
  Future<List<ListingDetails>> compare(List<String> listingIds) async =>
      listOf((await _c.get('/me/compare', query: {'ids': listingIds.join(',')}))['items'], detailsFromJson);

  @override
  Future<List<SavedSearch>> savedSearches() async =>
      listOf((await _c.get('/me/saved-searches'))['items'], savedSearchFromJson);

  @override
  Future<SavedSearch> saveSearch(SearchQuery query) async =>
      savedSearchFromJson(await _c.post('/me/saved-searches', body: {'query': queryToJson(query)}));

  @override
  Future<void> deleteSavedSearch(String id) => _c.delete('/me/saved-searches', body: {'id': id});

  @override
  Future<TagInfo> tag(TagRequest request) async => tagFromJson(
    await _c.post(
      '/listings/${request.listingId}/tag',
      sensitive: true,
      idempotencyKey: request.idempotencyKey,
      body: {
        'shareCall': request.shareCall,
        'shareWhatsApp': request.shareWhatsApp,
        'message': request.message,
        'roomOptionId': request.roomOptionId,
        // Explicit consent is recorded with every Tag (TAG-01).
        'consent': true,
      },
    ),
  );

  @override
  Future<void> withdrawTag(String listingId) => _c.delete('/listings/$listingId/tag');

  @override
  Future<List<TaggedListing>> tagged() async => listOf(
    (await _c.get('/me/dashboard/tagged'))['items'],
    (j) => TaggedListing(
      tag: tagFromJson(_obj(j['tag'])),
      preview: previewFromJson(_obj(j['preview'])),
      myRating: intOrNull(j['myRating']),
    ),
  );

  @override
  Future<Review> saveReview(String listingId, {required int stars, required String text}) async =>
      reviewFromJson(await _c.post('/listings/$listingId/reviews', body: {'stars': stars, 'text': text}));

  @override
  Future<void> deleteReview(String listingId) => _c.delete('/listings/$listingId/reviews');

  @override
  Future<void> report({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String note = '',
  }) => _c.post('/reports', body: {'target': target.name, 'targetId': targetId, 'reason': reason.name, 'note': note});
}

class HttpPublisherApi implements PublisherApi {
  HttpPublisherApi(this._c);
  final ApiClient _c;

  static const String _webp = 'image/webp';

  @override
  Future<List<PublisherListing>> myListings({ReadFrom from = ReadFrom.network}) async =>
      listOf((await _c.get('/me/listings', from: from))['items'], publisherListingFromJson);

  @override
  Future<PublisherListing> myListing(String id) async => publisherListingFromJson(await _c.get('/me/listings/$id'));

  @override
  Future<PublisherListing> saveListing(String? id, ListingContent content) async => publisherListingFromJson(
    id == null
        ? await _c.post('/me/listings', body: contentToJson(content), sensitive: true)
        : await _c.patch('/me/listings/$id', body: contentToJson(content)),
  );

  @override
  Future<void> deleteListing(String id) => _c.delete('/me/listings/$id');

  @override
  Future<ListingPhoto> uploadPhoto(String listingId, List<int> webpBytes, PhotoLabel label) async {
    // The signed URL is for one object, image/webp and this exact size.
    final ticket = await _c.post(
      '/me/listings/$listingId/photos/upload-urls',
      sensitive: true,
      body: {
        'photos': [
          {'bytes': webpBytes.length, 'contentType': _webp, 'label': label.name},
        ],
      },
    );
    final uploads = ticket['uploads'];
    // The server answers one slot per photo asked for; anything else is a
    // server fault, reported as such rather than as a crash.
    if (uploads is! List || uploads.isEmpty) throw const ApiException(ApiErrorCode.server);
    final slot = _obj(uploads.first);
    await _c.putObject(slot['uploadUrl'] as String, webpBytes, contentType: _webp);
    return ListingPhoto(id: slot['photoId'] as String, label: label, bytes: webpBytes.length);
  }

  @override
  Future<List<SentDocument>> documents(String listingId) async =>
      listOf((await _c.get('/me/listings/$listingId/documents'))['items'], sentDocumentFromJson);

  @override
  Future<SentDocument> sendDocument(String listingId, List<int> bytes, String contentType) async {
    final ticket = await _c.post(
      '/me/listings/$listingId/documents/upload-url',
      sensitive: true,
      body: {'contentType': contentType, 'bytes': bytes.length},
    );
    final url = ticket['uploadUrl'];
    final id = ticket['documentId'];
    if (url is! String || id is! String) throw const ApiException(ApiErrorCode.server);
    await _c.putObject(url, bytes, contentType: contentType);
    return sentDocumentFromJson(await _c.post('/me/listings/$listingId/documents/$id/uploaded'));
  }

  @override
  Future<DeclarationText> declaration() async => declarationFromJson(await _c.get('/me/declaration'));

  @override
  Future<PublisherListing> submit(String id, DeclarationSignature signature) async => publisherListingFromJson(
    await _c.post(
      '/me/listings/$id/declaration',
      sensitive: true,
      idempotencyKey: newIdempotencyKey(),
      body: {
        'declarationVersion': signature.declarationVersion,
        'typedName': signature.typedName,
        'signaturePng': signature.signaturePng,
        'agreed': signature.agreed,
      },
    ),
  );

  @override
  Future<PublisherListing> act(String id, ListingAction action) async => publisherListingFromJson(
    action == ListingAction.confirmAvailable
        ? await _c.post('/me/listings/$id/confirm-available')
        : await _c.patch('/me/listings/$id', body: {'action': action.name}),
  );

  @override
  Future<PublisherListing> setBeds(String id, String roomOptionId, int beds) async => publisherListingFromJson(
    await _c.patch('/me/listings/$id', body: {'roomOptionId': roomOptionId, 'availableBeds': beds}),
  );

  @override
  Future<DashboardOverview> overview() async => overviewFromJson(await _c.get('/me/dashboard/overview'));

  @override
  Future<AnalyticsSeries> analytics({required int days, String? listingId}) async =>
      analyticsFromJson(await _c.get('/me/dashboard/analytics', query: {'days': days, 'listingId': listingId}));

  @override
  Future<List<Review>> reviews() async => listOf((await _c.get('/me/dashboard/reviews'))['items'], reviewFromJson);

  @override
  Future<Review> replyToReview(String reviewId, String text) async =>
      reviewFromJson(await _c.post('/reviews/$reviewId/reply', body: {'text': text}));

  @override
  Future<List<Lead>> leads() async => listOf((await _c.get('/me/dashboard/leads'))['items'], leadFromJson);

  @override
  Future<Lead> updateLead(String id, {LeadStatus? status, Opt<DateTime>? visitAt, String? notes}) async => leadFromJson(
    await _c.patch(
      '/me/leads/$id',
      body: {
        'status': ?status?.name,
        if (visitAt != null) 'visitAt': visitAt.value?.toUtc().toIso8601String(),
        'notes': ?notes,
      },
    ),
  );
}

class HttpBillingApi implements BillingApi {
  HttpBillingApi(this._c);
  final ApiClient _c;

  @override
  Future<List<Plan>> plans(PlanAudience audience) async =>
      listOf((await _c.get('/plans', query: {'audience': audience.name}))['items'], planFromJson);

  @override
  Future<PriceBreakdown> quote(String planCode, {String? promoCode}) async =>
      breakdownFromJson(await _c.post('/promo/validate', body: {'planCode': planCode, 'promoCode': ?promoCode}));

  @override
  Future<Order> createOrder(CheckoutRequest request) async => orderFromJson(
    await _c.post(
      '/orders',
      sensitive: true,
      idempotencyKey: request.idempotencyKey,
      // No amount is sent: the server decides price, discount and GST.
      body: {
        'planCode': request.planCode,
        'channel': request.channel.name,
        if (request.channel == PaymentChannel.online) 'gateways': request.gateways,
        'autoRenew': request.autoRenew,
        'billingPincode': ?request.billingPincode,
        'promoCode': ?request.promoCode,
        'gstin': ?request.gstin,
      },
    ),
  );

  @override
  Future<Order> confirmOrder(String orderId, {PaymentProof? proof}) async => orderFromJson(
    await _c.post(
      '/orders/$orderId/confirm',
      sensitive: true,
      idempotencyKey: 'confirm-$orderId',
      body: {
        'paymentId': ?proof?.paymentId,
        'signature': ?proof?.signature,
        'playPurchaseToken': ?proof?.playPurchaseToken,
      },
    ),
  );

  @override
  Future<Entitlement?> entitlement(PlanAudience audience) async {
    final json = (await _c.get('/me/subscriptions', query: {'audience': audience.name}))['entitlement'];
    return json == null ? null : entitlementFromJson(_obj(json));
  }

  @override
  Future<Entitlement> setAutoRenew(PlanAudience audience, {required bool enabled}) async => entitlementFromJson(
    _obj((await _c.patch('/me/subscriptions', body: {'audience': audience.name, 'autoRenew': enabled}))['entitlement']),
  );

  @override
  Future<List<Invoice>> invoices() async => listOf((await _c.get('/me/invoices'))['items'], invoiceFromJson);

  @override
  Future<Uri> invoicePdf(String invoiceNumber) async =>
      Uri.parse((await _c.post('/me/invoices/pdf', body: {'number': invoiceNumber}))['url'] as String);
}

class HttpAccountApi implements AccountApi {
  HttpAccountApi(this._c);
  final ApiClient _c;

  @override
  Future<AppConfig> config() async => configFromJson(await _c.get('/config', auth: false));

  @override
  Future<Catalog> catalog() async => catalogFromJson(await _c.get('/catalog/amenities', auth: false));

  @override
  Future<PincodeInfo?> pincode(String pincode) async {
    try {
      // A PIN code's place does not change while the app is open.
      return pincodeFromJson(
        await _c.get('/locations/pincodes/$pincode', auth: false, fresh: const Duration(hours: 1)),
      );
    } on ApiException catch (e) {
      if (e.code == ApiErrorCode.notFound) return null;
      rethrow;
    }
  }

  @override
  Future<NotificationPrefs> notificationPrefs() async => prefsFromJson(await _c.get('/me/notifications'));

  @override
  Future<NotificationPrefs> saveNotificationPrefs(NotificationPrefs prefs) async =>
      prefsFromJson(await _c.patch('/me/notifications', body: prefsToJson(prefs)));

  @override
  Future<void> registerDevice(String pushToken) =>
      _c.post('/me/devices', body: {'pushToken': pushToken, 'platform': 'android'});

  @override
  Future<List<FaqArticle>> faq({String query = ''}) async =>
      listOf((await _c.get('/help/faq', query: {'q': query}, auth: false))['items'], faqFromJson);

  @override
  Future<List<SupportTicket>> tickets() async => listOf((await _c.get('/support/tickets'))['items'], ticketFromJson);

  @override
  Future<List<TicketCategory>> ticketCategories() async =>
      listOf((await _c.get('/support/categories', auth: false))['items'], ticketCategoryFromJson);

  @override
  Future<SupportTicket> createTicket(TicketCategory category, String message) async => ticketFromJson(
    await _c.post(
      '/support/tickets',
      idempotencyKey: newIdempotencyKey(),
      body: {'category': category.code, 'message': message},
    ),
  );

  @override
  Future<SupportTicket> replyToTicket(String id, String message) async =>
      ticketFromJson(await _c.post('/support/tickets/$id/messages', body: {'message': message}));

  @override
  Future<LegalDocument> legal(LegalDocType type) async =>
      legalFromJson(await _c.get('/legal/${type.name}', auth: false));

  @override
  Future<void> requestDataExport() => _c.post('/me/data-export', idempotencyKey: newIdempotencyKey());

  @override
  Future<void> deleteAccount(String code) async {
    await _c.delete('/me', body: {'code': code}, sensitive: true);
    await _c.clearTokens();
  }
}
