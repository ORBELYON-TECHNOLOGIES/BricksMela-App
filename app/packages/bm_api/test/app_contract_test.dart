import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bm_api/bm_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// The server's real answers to the public app's calls, recorded by
/// TestPublicAppFixtures (backend/internal/app/app_fixtures_test.go). Each
/// is read here by the app's own HTTP client and decoders, so a field the
/// server renames or retypes fails here (or the backend test fails when the
/// answers change shape).
final Map<String, dynamic> _fixtures =
    jsonDecode(File('test/fixtures/app_api.json').readAsStringSync()) as Map<String, dynamic>;

final RegExp _id = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');

class _Server implements HttpClientAdapter {
  /// Answers that replace a recorded one for the next calls (the same
  /// address answered for a guest and for a subscriber).
  final Map<String, Object?> replace = {};
  final List<RequestOptions> requests = [];

  static String key(RequestOptions o) {
    final path = o.uri.path.replaceFirst('/v1', '').split('/').map((s) => _id.hasMatch(s) ? '{id}' : s).join('/');
    return '${o.method} $path';
  }

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(o);
    final k = key(o);
    final recorded = replace.containsKey(k) ? replace[k] : _fixtures[k];
    if (recorded == null) return ResponseBody.fromString('{"error":{"code":"NOT_FOUND"}}', 404, headers: _json);
    return ResponseBody.fromString(jsonEncode(recorded), 200, headers: _json);
  }

  static const _json = {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  };

  @override
  void close({bool force = false}) {}
}

class _Tokens implements TokenStore {
  AuthTokens? value = const AuthTokens(accessToken: 'a', refreshToken: 'r');
  @override
  Future<AuthTokens?> read() async => value;
  @override
  Future<void> write(AuthTokens tokens) async => value = tokens;
  @override
  Future<void> clear() async => value = null;
}

(BricksMelaApi, _Server) _api() {
  final server = _Server();
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1', validateStatus: (_) => true))..httpClientAdapter = server;
  final client = ApiClient(
    config: const ApiConfig(
      baseUrl: 'https://api.test/v1',
      clientVersion: 'test',
      installId: '0123456789abcdef0123456789abcdef',
    ),
    tokens: _Tokens(),
    dio: dio,
  );
  return (createHttpApi(client), server);
}

const _salt = SearchPlace(
  id: 'loc:01936b2f-0000-7000-8000-00000000a001',
  name: 'Salt Lake',
  kind: PlaceKind.locality,
  city: 'Kolkata',
);

void main() {
  test('every recorded server answer is read by the app', () {
    final source = File('lib/src/http/http_apis.dart').readAsStringSync();
    for (final key in _fixtures.keys) {
      var path = key.split(' ')[1].split('/{').first;
      // A value the app fills in (a PIN code, a document type) is matched by
      // the fixed part of the path before it.
      if (!source.contains("'$path")) path = path.substring(0, path.lastIndexOf('/') + 1);
      expect(
        path.length > 1 && source.contains("'$path"),
        isTrue,
        reason: '$key is recorded but the app never calls $path',
      );
    }
  });

  test('guest reads: configuration, catalogue, places, search and the free preview', () async {
    final (api, server) = _api();
    final config = await api.account.config();
    expect(config, isNotNull);
    expect((await api.account.catalog()).amenities, isNotEmpty);
    final plans = await api.billing.plans(PlanAudience.tenant);
    final week = plans.firstWhere((p) => p.code == 'tenant7');
    expect(week.pricePaise, 5000);
    expect(week.days, 7);
    final places = await api.listings.suggestPlaces('salt');
    expect(places.map((p) => p.name), contains('Salt Lake'));
    final pin = await api.account.pincode('700091');
    expect(pin!.city, 'Kolkata');
    expect(pin.localities, contains('Salt Lake'));
    final parsed = await api.listings.parseQuery('PG near Salt Lake under 8000');
    expect(parsed.place?.name, 'Salt Lake');
    expect(parsed.filters.category, PropertyCategory.pg);
    expect(parsed.filters.rentMaxPaise, 800000);
    final typed = await api.listings.suggest('PG near Salt Lake under 8000');
    expect(typed.places.first.name, 'Salt Lake');
    expect(typed.filters?.category, PropertyCategory.pg);
    expect(typed.filters?.rentMaxPaise, 800000);
    expect(typed.didYouMean, isNull);
    await api.listings.searchHelpers();
    final regions = await api.listings.searchRegions();
    expect(regions.primeCities.map((p) => p.name), ['Kolkata']);
    expect(regions.states, hasLength(36));
    final wb = regions.states.singleWhere((s) => s.id == 'state:west-bengal');
    expect(wb.kind, PlaceKind.state);
    expect(wb.name, 'West Bengal');
    expect(wb.kind.coversWhole && !wb.kind.hasCentre, isTrue);
    final page = await api.listings.search(const SearchQuery(place: _salt));
    expect(page.total, 1);
    final card = page.items.single;
    expect(card.name, 'Lake View Residency');
    expect(card.rentPaise, 1800000);
    expect(card.publisherRole, UserRole.owner);
    expect(card.city, 'Kolkata');
    expect(await api.listings.count(const SearchQuery(place: _salt)), 1);
    server.replace['GET /listings/{id}'] = _fixtures['GET /listings/{id} (preview)'];
    final locked = await api.listings.listing(card.id);
    expect(locked, isA<LockedListing>());
    expect((locked as LockedListing).preview.name, 'Lake View Residency');
    expect(await api.account.faq(), isNotEmpty);
    expect((await api.account.legal(LegalDocType.terms)).title, 'Terms of use');
    expect(await api.account.ticketCategories(), isNotEmpty);
  });

  test('a subscribed tenant: details, Show number, favourites, saved searches, Tag, review, plans', () async {
    final (api, server) = _api();
    final user = await api.auth.signInWithCode('tina@example.com', '123456');
    expect(user.role, UserRole.tenant);
    expect(user.email, 'tina@example.com');
    expect((await api.auth.restoreSession())!.email, 'tina@example.com');
    final open = await api.listings.listing('01936b2f-0000-7000-8000-000000000001');
    expect(open, isA<UnlockedListing>());
    final details = (open as UnlockedListing).details;
    expect(details.content.address.locality, 'Salt Lake');
    expect(details.content.name, 'Lake View Residency');
    expect(details.publisher.role, UserRole.owner);
    final number = await api.listings.revealNumber(details.preview.id);
    expect(number.phone, '9830012345');
    expect(number.tapsLeftToday, 39);
    expect(await api.listings.favourites(), hasLength(1));
    expect(await api.listings.compare([details.preview.id]), hasLength(1));
    expect(await api.listings.recentlyViewed(), isNotEmpty);
    expect((await api.listings.recentSearches()).map((p) => p.name), contains('Salt Lake'));
    final saved = await api.listings.saveSearch(const SearchQuery(place: _salt));
    expect(saved.query.place?.name, 'Salt Lake');
    expect(await api.listings.savedSearches(), hasLength(1));
    final tag = await api.listings.tag(
      TagRequest(listingId: details.preview.id, shareCall: true, shareWhatsApp: true, idempotencyKey: 'k1'),
    );
    expect(tag.shareCall, isTrue);
    expect((await api.listings.tagged()).single.preview.name, 'Lake View Residency');
    final review = await api.listings.saveReview(
      details.preview.id,
      stars: 4,
      text: 'Bright rooms and a helpful owner.',
    );
    expect(review.stars, 4);
    final plan = await api.billing.entitlement(PlanAudience.tenant);
    expect(plan!.status, EntitlementStatus.active);
    expect(plan.planDays, 7);
    final invoices = await api.billing.invoices();
    expect(invoices.single.number, startsWith('BM/'));
    final quote = await api.billing.quote('tenant30');
    expect(quote.basePaise, 10000);
    expect(quote.gstPaise, 1800);
    final order = await api.billing.createOrder(
      const CheckoutRequest(
        planCode: 'tenant30',
        channel: PaymentChannel.online,
        gateways: ['cashfree', 'razorpay'],
        autoRenew: false,
        idempotencyKey: 'k2',
      ),
    );
    expect(order.state, PaymentState.pending);
    expect(order.channel, PaymentChannel.online);
    // Cashfree takes every new online payment; its checkout opens with a
    // payment session, not a public key.
    expect(order.gateway, 'cashfree');
    expect(order.checkout?.gateway, 'cashfree');
    expect(order.checkout?.orderRef, isNotEmpty);
    expect(order.checkout?.session, isNotEmpty);
    expect(order.checkout?.publicKey, isNull);
    expect(order.checkout?.sandbox, isFalse);
    expect(order.breakdown.basePaise + order.breakdown.gstPaise, 11800);
    await api.account.notificationPrefs();
    // The push address goes to the server as the backend's handler reads it
    // (identity handleDevice: pushToken, platform); the answer has no body.
    server.replace['POST /me/devices'] = <String, Object?>{};
    await api.account.registerDevice('installation-1');
    expect(server.requests.last.path, '/me/devices');
    expect(server.requests.last.data, {'pushToken': 'installation-1', 'platform': 'android'});
    final ticket = await api.account.createTicket(
      const TicketCategory(code: 'other', label: 'Other'),
      'How do I change my plan?',
    );
    expect(ticket.id, isNotEmpty);
    expect(await api.account.tickets(), hasLength(1));
  });

  test('the publisher: listings, documents, declaration, dashboard, leads and reviews', () async {
    final (api, _) = _api();
    final mine = await api.publisher.myListings();
    expect(mine.single.status, ListingStatus.live);
    expect(mine.single.content.name, 'Lake View Residency');
    final one = await api.publisher.myListing(mine.single.id);
    expect(one.documentsRequested, isFalse);
    expect(await api.publisher.documents(mine.single.id), isEmpty);
    final declaration = await api.publisher.declaration();
    expect(declaration.role, UserRole.owner);
    expect(declaration.common, isNotEmpty);
    await api.auth.kycStatus();
    final overview = await api.publisher.overview();
    expect(overview.liveListings, 1);
    expect(overview.newLeads, 1);
    final analytics = await api.publisher.analytics(days: 7);
    expect(analytics.views, isNotEmpty);
    final leads = await api.publisher.leads();
    expect(leads.single.tenantName, 'Tina P.');
    expect(leads.single.phone, '9123456780');
    final reviews = await api.publisher.reviews();
    expect(reviews.single.stars, 4);
    final replied = await api.publisher.replyToReview(reviews.single.id, 'Thank you, Tina.');
    expect(replied.reply?.text, 'Thank you, Tina.');
    final draft = await api.publisher.saveListing(null, const ListingContent(name: 'Second Home'));
    expect(draft.status, ListingStatus.draft);
  });
}
