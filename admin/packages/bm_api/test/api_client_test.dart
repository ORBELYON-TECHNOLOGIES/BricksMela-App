import 'dart:convert';
import 'dart:typed_data';

import 'package:bm_api/bm_api.dart';
import 'package:bm_api/src/http/codec.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryTokens implements TokenStore {
  _MemoryTokens([this.value]);
  AuthTokens? value;

  @override
  Future<AuthTokens?> read() async => value;
  @override
  Future<void> write(AuthTokens tokens) async => value = tokens;
  @override
  Future<void> clear() async => value = null;
}

/// Scripted transport: each request is answered by [handler].
class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body, {Map<String, List<String>> headers = const {}}) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
    ...headers,
  },
);

(ApiClient, _Adapter, _MemoryTokens) _client(
  ResponseBody Function(RequestOptions) handler, {
  AuthTokens? tokens,
  AppCheckTokenProvider? appCheck,
}) {
  final adapter = _Adapter(handler);
  final store = _MemoryTokens(tokens);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1', validateStatus: (_) => true))
    ..httpClientAdapter = adapter;
  return (
    ApiClient(
      config: const ApiConfig(baseUrl: 'https://api.test/v1', clientVersion: 'test'),
      tokens: store,
      dio: dio,
      appCheck: appCheck,
    ),
    adapter,
    store,
  );
}

const _old = AuthTokens(accessToken: 'old-access', refreshToken: 'old-refresh');

void main() {
  test('sends the bearer token and returns the JSON body', () async {
    final (client, adapter, _) = _client((_) => _json(200, {'ok': true}), tokens: _old);
    expect(await client.get('/me'), {'ok': true});
    expect(adapter.requests.single.headers['Authorization'], 'Bearer old-access');
  });

  test('an expired access token is refreshed once, rotated, and the request repeated', () async {
    final (client, adapter, store) = _client((o) {
      if (o.path.endsWith('/auth/refresh')) {
        return _json(200, {'accessToken': 'new-access', 'refreshToken': 'new-refresh'});
      }
      return o.headers['Authorization'] == 'Bearer new-access' ? _json(200, {'id': 'u1'}) : _json(401, {});
    }, tokens: _old);
    expect(await client.get('/me'), {'id': 'u1'});
    expect(store.value?.refreshToken, 'new-refresh');
    expect(adapter.requests.map((r) => r.path), ['/me', '/auth/refresh', '/me']);
  });

  test('concurrent 401s share a single refresh, so a rotated token is never reused', () async {
    final (client, adapter, _) = _client((o) {
      if (o.path.endsWith('/auth/refresh')) {
        return _json(200, {'accessToken': 'new-access', 'refreshToken': 'new-refresh'});
      }
      return o.headers['Authorization'] == 'Bearer new-access' ? _json(200, {}) : _json(401, {});
    }, tokens: _old);
    await Future.wait([client.get('/a'), client.get('/b'), client.get('/c')]);
    expect(adapter.requests.where((r) => r.path.endsWith('/auth/refresh')), hasLength(1));
  });

  test('a rejected refresh clears the session and signals expiry', () async {
    final (client, _, store) = _client((_) => _json(401, {}), tokens: _old);
    final expired = expectLater(client.sessionExpired, emits(null));
    await expectLater(
      client.get('/me'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.unauthorized)),
    );
    await expired;
    expect(store.value, isNull);
  });

  test('maps the single error format, including field errors and the request ID', () async {
    final (client, _, _) = _client(
      (_) => _json(422, {
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'Please correct the highlighted fields.',
          'requestId': 'req-1',
          'fields': {'email': 'invalid'},
        },
      }),
    );
    await expectLater(
      client.post('/auth/email/otp', auth: false),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', ApiErrorCode.validation)
            .having((e) => e.fields, 'fields', {'email': 'invalid'})
            .having((e) => e.requestId, 'requestId', 'req-1'),
      ),
    );
  });

  test('HTTP 429 carries Retry-After', () async {
    final (client, _, _) = _client(
      (_) => _json(
        429,
        {},
        headers: {
          'retry-after': ['30'],
        },
      ),
    );
    await expectLater(
      client.post('/listings/x/tag', auth: false),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', ApiErrorCode.rateLimited)
            .having((e) => e.retryAfter, 'retryAfter', const Duration(seconds: 30)),
      ),
    );
  });

  test('domain error codes map to typed errors; unknown 5xx is a server error', () async {
    final (planRequired, _, _) = _client(
      (_) => _json(403, {
        'error': {'code': 'PLAN_REQUIRED'},
      }),
    );
    await expectLater(
      planRequired.get('/x', auth: false),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.planRequired)),
    );
    final (server, _, _) = _client((_) => _json(503, 'unavailable'));
    await expectLater(
      server.post('/x', auth: false),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.server)),
    );
  });

  test('retried writes carry an Idempotency-Key; sensitive calls carry App Check', () async {
    final (client, adapter, _) = _client((_) => _json(200, {}), appCheck: () async => 'app-check-token');
    await client.post('/orders', auth: false, idempotencyKey: 'key-1', sensitive: true);
    expect(adapter.requests.single.headers['Idempotency-Key'], 'key-1');
    expect(adapter.requests.single.headers['X-Firebase-AppCheck'], 'app-check-token');
  });

  test('a failed integrity verdict blocks sensitive actions before any request (AUTH-10)', () async {
    final (client, adapter, _) = _client((_) => _json(200, {}), appCheck: () async => null);
    await expectLater(
      client.post('/orders', auth: false, sensitive: true),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.integrityFailed)),
    );
    expect(adapter.requests, isEmpty);
    // Browsing free previews still works.
    expect(await client.get('/listings/search', auth: false), isEmpty);
  });

  test('Show number splits the calling and WhatsApp numbers', () async {
    final (client, _, _) = _client(
      (_) => _json(200, {
        'phone': '+919811122233',
        'whatsapp': '+919830012345',
        'bestTimeToCall': '',
        'tapsLeftToday': 39,
      }),
      tokens: _old,
    );
    final contact = await HttpListingApi(client).revealNumber('l1');
    expect(contact.phone, '9811122233');
    expect(contact.whatsapp, '9830012345');
  });

  test('a contact without a separate calling number uses one number for both', () async {
    final (client, _, _) = _client((_) => _json(200, {'phone': '+919830012345'}), tokens: _old);
    final contact = await HttpListingApi(client).revealNumber('l1');
    expect(contact.phone, '9830012345');
    expect(contact.whatsapp, '9830012345');
  });

  test('SMS sign-in posts the number without a token and stores the session', () async {
    final (client, adapter, store) = _client((o) {
      if (o.path.endsWith('/auth/phone/otp')) return _json(204, <String, dynamic>{});
      return _json(200, {
        'accessToken': 'a',
        'refreshToken': 'r',
        'user': {'id': 'u1', 'role': 'owner', 'email': 'a@b.c', 'createdAt': '2026-11-16T00:00:00Z'},
      });
    });
    final auth = HttpAuthApi(client);
    await auth.requestPhoneSignInCode('9830012345');
    final user = await auth.signInWithPhone('9830012345', '123456');
    expect(user.id, 'u1');
    expect(store.value?.accessToken, 'a');
    expect(adapter.requests.first.path, endsWith('/auth/phone/otp'));
    expect(adapter.requests.first.headers['Authorization'], isNull);
    expect(adapter.requests.last.data, {'number': '9830012345', 'code': '123456'});
  });

  test('empty query values are dropped', () async {
    final (client, adapter, _) = _client((_) => _json(200, {}));
    await client.get('/listings/search', auth: false, query: {'placeId': null, 'sort': 'bestMatch', 'cursor': ''});
    expect(adapter.requests.single.queryParameters, {'sort': 'bestMatch'});
  });

  group('codec', () {
    test('a locked listing decodes to the free preview only (ACCESS-01)', () {
      final view = listingViewFromJson({
        'access': 'preview',
        'preview': {
          'id': 'bm-1',
          'name': 'Sunrise',
          'category': 'flat',
          'publisherRole': 'owner',
          'city': 'Kolkata',
          'rentPaise': 1500000,
        },
        // Even if a server bug leaked more, a locked view has nowhere to put it.
        'listing': {
          'content': {
            'address': {'fullAddress': 'secret'},
          },
        },
      });
      expect(view, isA<LockedListing>());
      expect(view.preview.rentPaise, 1500000);
    });

    test('listing content survives a round trip', () {
      final content = ListingContent(
        category: PropertyCategory.pg,
        name: 'Lakeview PG',
        address: const ListingAddress(
          fullAddress: '1 Road',
          pincode: '700091',
          locality: 'Salt Lake',
          showFullAddress: false,
        ),
        aliases: const ['Bidhannagar'],
        roomOptions: const [
          RoomOption(
            id: 'o1',
            sharing: SharingType.twoSharing,
            rentPaise: 600000,
            depositPaise: 600000,
            availableBeds: 2,
            ac: true,
          ),
        ],
        furnishing: Furnishing.furnished,
        amenities: const {'wifi', 'lift'},
        food: const FoodInfo(
          availability: FoodAvailability.included,
          meals: {MealType.breakfast, MealType.dinner},
          diet: DietType.veg,
        ),
        rent: const RentInfo(electricityIncluded: true, advanceRentMonths: 1),
        rules: const HouseRules(whoCanStay: {TenantPreference.students}, gender: GenderPreference.female, pets: false),
        gate: const GateTimings(access24h: false, opensAtMinutes: 300, closesAtMinutes: 1380),
        terms: RentalTerms(availableFrom: DateTime.utc(2026, 12, 1), agreementMonths: 11),
      );
      final back = contentFromJson(jsonDecode(jsonEncode(contentToJson(content))) as Json);
      expect(back.category, PropertyCategory.pg);
      expect(back.address.showFullAddress, isFalse);
      expect(back.roomOptions.single.availableBeds, 2);
      expect(back.food.meals, {MealType.breakfast, MealType.dinner});
      expect(back.rules.pets, isFalse);
      expect(back.rules.smoking, isNull);
      expect(back.gate.closesAtMinutes, 1380);
      expect(back.terms.availableFrom, DateTime.utc(2026, 12, 1));
      expect(back.displayRentPaise, 600000);
    });

    test('numbers from the server become the 10 digits the app dials after +91', () {
      expect(nationalNumber('+919830012345'), '9830012345');
      expect(nationalNumber('9830012345'), '9830012345');
      expect(nationalNumber(null), isNull);
      final lead = leadFromJson({
        'id': 'l1',
        'status': 'fresh',
        'createdAt': '2026-11-16T00:00:00Z',
        'phone': '+919811122233',
        'whatsapp': '+919830012345',
      });
      expect(lead.phone, '9811122233');
      expect(lead.whatsappNumber, '9830012345');
      final older = leadFromJson({
        'id': 'l2',
        'status': 'fresh',
        'createdAt': '2026-11-16T00:00:00Z',
        'phone': '+919830012345',
      });
      expect(older.whatsappNumber, '9830012345');
      final user = userFromJson({
        'id': 'u1',
        'role': 'owner',
        'email': 'a@b.c',
        'createdAt': '2026-11-16T00:00:00Z',
        'callingNumber': '9811122233',
      });
      expect(user.callingNumber, '9811122233');
    });

    test('an unknown payment state is never read as success', () {
      final order = orderFromJson({
        'id': 'o1',
        'state': 'SOMETHING_NEW',
        'createdAt': '2026-11-16T00:00:00Z',
        'plan': {'code': 't7'},
        'breakdown': <String, dynamic>{},
      });
      expect(order.state, PaymentState.pending);
    });

    test('search filters become flat query parameters', () {
      const query = SearchQuery(
        radiusKm: 10,
        sort: SearchSort.rentLowToHigh,
        filters: SearchFilters(
          category: PropertyCategory.pg,
          rentMaxPaise: 800000,
          bhk: {BhkType.bhk1, BhkType.bhk2},
          flags: {FilterFlag.wifi},
        ),
      );
      final params = queryToParams(query, cursor: '20');
      expect(params['bhk'], 'bhk1,bhk2');
      expect(params['flags'], 'wifi');
      expect(params['rentMaxPaise'], 800000);
      expect(params['cursor'], '20');
      expect(params.containsKey('lat'), isFalse);
    });
  });
}
