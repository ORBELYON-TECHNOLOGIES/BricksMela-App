import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:bm_api/bm_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tokens implements TokenStore {
  AuthTokens? value = const AuthTokens(accessToken: 'a', refreshToken: 'r');
  @override
  Future<AuthTokens?> read() async => value;
  @override
  Future<void> write(AuthTokens tokens) async => value = tokens;
  @override
  Future<void> clear() async => value = null;
}

/// A server whose answers the test releases one by one, so requests can be
/// held "on their way".
class _Server implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final List<Completer<ResponseBody>> _waiting = [];

  /// Requests the client dropped before they were answered.
  int dropped = 0;

  /// When set, every request is answered at once with this.
  Object? Function(RequestOptions o)? answer;

  /// When true, every request fails as if there were no network.
  bool offline = false;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) {
    requests.add(o);
    if (offline) return Future.error(DioException.connectionError(requestOptions: o, reason: 'offline'));
    final now = answer;
    if (now != null) return Future.value(_body(now(o)));
    final held = Completer<ResponseBody>();
    _waiting.add(held);
    unawaited(
      cancel?.then((_) {
        if (held.isCompleted) return;
        dropped++;
        _waiting.remove(held);
        held.completeError(DioException.requestCancelled(requestOptions: o, reason: 'dropped'));
      }),
    );
    return held.future;
  }

  /// Answers the oldest request still held.
  void release(Object? json) => _waiting.removeAt(0).complete(_body(json));

  static ResponseBody _body(Object? json) => ResponseBody.fromString(
    jsonEncode(json),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

DateTime _clock = DateTime(2026, 12, 20, 10);

(ApiClient, _Server) _client() {
  _clock = DateTime(2026, 12, 20, 10);
  final server = _Server();
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1', validateStatus: (_) => true))..httpClientAdapter = server;
  final client = ApiClient(
    config: const ApiConfig(baseUrl: 'https://api.test/v1', clientVersion: 'test'),
    tokens: _Tokens(),
    dio: dio,
    clock: () => _clock,
  );
  return (client, server);
}

/// Waits until the server has been asked [count] times, and checks that it
/// is not asked again.
Future<void> _arrived(_Server server, int count) async {
  await _until(() => server.requests.length >= count);
  await Future<void>.delayed(const Duration(milliseconds: 5));
  expect(server.requests, hasLength(count));
}

Future<void> _until(bool Function() done) async {
  for (var i = 0; i < 400 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
  expect(done(), isTrue);
}

void main() {
  group('identical reads asked for together are one request', () {
    test('every asker gets the one answer', () async {
      final (client, server) = _client();
      final reads = [for (var i = 0; i < 5; i++) client.get('/config', auth: false)];
      await _arrived(server, 1);
      server.release({'v': 1});
      expect(await Future.wait(reads), everyElement({'v': 1}));
      expect(client.stats.sent, 1);
      expect(client.stats.shared, 4);
      // Once answered, the next read is a new request: nothing is remembered
      // unless the read says its answer keeps.
      final again = client.get('/config', auth: false);
      await _arrived(server, 2);
      server.release({'v': 2});
      expect(await again, {'v': 2});
    });

    test('a different question is a different request; the order of its parts is not', () async {
      final (client, server) = _client();
      final a = client.get('/listings/search', query: {'placeId': 'loc:1', 'sort': 'newest'});
      final b = client.get('/listings/search', query: {'sort': 'newest', 'placeId': 'loc:1', 'cursor': null});
      final c = client.get('/listings/search', query: {'placeId': 'loc:2', 'sort': 'newest'});
      await _arrived(server, 2);
      server
        ..release({'n': 1})
        ..release({'n': 2});
      expect(await a, {'n': 1});
      expect(await b, {'n': 1});
      expect(await c, {'n': 2});
    });

    test('a failure reaches every asker, and the next read tries again', () async {
      final (client, server) = _client();
      server.answer = (_) => {'ok': true};
      server.offline = true;
      final reads = [for (var i = 0; i < 3; i++) client.get('/config', auth: false, retry: false)];
      for (final r in reads) {
        await expectLater(r, throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.network)));
      }
      expect(server.requests, hasLength(1), reason: 'retry: false asks once');
      server.offline = false;
      expect(await client.get('/config', auth: false), {'ok': true});
    });

    test('a read asked for after a write never joins a request that left before it', () async {
      final (client, server) = _client();
      final before = client.get('/me/favourites');
      await _arrived(server, 1);
      final write = client.post('/me/favourites/bm-1');
      await _arrived(server, 2);
      server
        ..release({'items': <Object>[]})
        ..release(<String, Object>{});
      await write;
      expect(await before, {'items': <Object>[]});
      final during = client.get('/me/favourites');
      final after = client.get('/me/favourites');
      await _arrived(server, 3);
      expect(server.requests.where((r) => r.method == 'GET'), hasLength(2));
      server.release({
        'items': ['bm-1'],
      });
      expect(await during, await after);
    });
  });

  group('giving a read up', () {
    test('ends it for that asker only; the request is dropped when all have given up', () async {
      final (client, server) = _client();
      final first = Cancel();
      final second = Cancel();
      final a = client.get('/search/suggest', query: {'q': 'kor'}, auth: false, cancel: first);
      final b = client.get('/search/suggest', query: {'q': 'kor'}, auth: false, cancel: second);
      await _arrived(server, 1);

      first();
      await expectLater(a, throwsA(isA<RequestCancelled>()));
      expect(server.dropped, 0, reason: 'someone still waits');

      second();
      await expectLater(b, throwsA(isA<RequestCancelled>()));
      await _until(() => server.dropped == 1);
      expect(client.stats.dropped, 1);

      // The same words asked again are a new request, not the dropped one.
      final c = client.get('/search/suggest', query: {'q': 'kor'}, auth: false);
      await _arrived(server, 2);
      server.release({'items': <Object>[]});
      expect(await c, {'items': <Object>[]});
    });

    test('one asker giving up does not take the answer from the others', () async {
      final (client, server) = _client();
      final gaveUp = Cancel();
      final a = client.get('/listings/search/count', query: {'placeId': 'loc:1'}, cancel: gaveUp);
      final b = client.get('/listings/search/count', query: {'placeId': 'loc:1'});
      await _arrived(server, 1);
      gaveUp();
      await expectLater(a, throwsA(isA<RequestCancelled>()));
      server.release({'total': 7});
      expect(await b, {'total': 7});
      expect(server.dropped, 0);
    });

    test('a read already given up never leaves the phone', () async {
      final (client, server) = _client();
      final cancel = Cancel()..call();
      expect(cancel.isCancelled, isTrue);
      await expectLater(client.get('/config', auth: false, cancel: cancel), throwsA(isA<RequestCancelled>()));
      expect(server.requests, isEmpty);
    });
  });

  group('answers that keep are remembered in memory', () {
    test('until they are as old as the read allows', () async {
      final (client, server) = _client();
      var served = 0;
      server.answer = (_) => {'n': ++served};
      const fresh = Duration(minutes: 5);
      expect(await client.get('/locations/suggest', query: {'q': 'salt'}, auth: false, fresh: fresh), {'n': 1});
      expect(await client.get('/locations/suggest', query: {'q': 'salt'}, auth: false, fresh: fresh), {'n': 1});
      expect(client.peek('/locations/suggest', query: {'q': 'salt'}), {'n': 1});
      expect(client.peek('/locations/suggest', query: {'q': 'salz'}), isNull);
      expect(server.requests, hasLength(1));
      expect(client.stats.fromMemory, 1);

      _clock = _clock.add(const Duration(minutes: 4, seconds: 59));
      expect(await client.get('/locations/suggest', query: {'q': 'salt'}, auth: false, fresh: fresh), {'n': 1});
      _clock = _clock.add(const Duration(seconds: 1));
      expect(client.peek('/locations/suggest', query: {'q': 'salt'}), isNull);
      expect(await client.get('/locations/suggest', query: {'q': 'salt'}, auth: false, fresh: fresh), {'n': 2});
      expect(server.requests, hasLength(2));
    });

    test('a read that does not say its answer keeps always asks the server', () async {
      final (client, server) = _client();
      server.answer = (_) => {'ok': true};
      await client.get('/me');
      await client.get('/me');
      expect(server.requests, hasLength(2));
      expect(client.peek('/me'), isNull);
    });

    test('only so many are kept: the least recently used go first', () async {
      final (client, server) = _client();
      server.answer = (o) => {'q': o.queryParameters['q']};
      const fresh = Duration(minutes: 5);
      Future<void> ask(int i) => client.get('/search/suggest', query: {'q': 'w$i'}, auth: false, fresh: fresh);
      for (var i = 0; i < 160; i++) {
        await ask(i);
      }
      await ask(0); // used again, so it outlives w1
      await ask(160);
      expect(client.peek('/search/suggest', query: {'q': 'w0'}), isNotNull);
      expect(client.peek('/search/suggest', query: {'q': 'w1'}), isNull);
      expect(client.peek('/search/suggest', query: {'q': 'w160'}), isNotNull);
    });

    test('another account starts with nothing remembered, even from an answer still on its way', () async {
      final (client, server) = _client();
      const fresh = Duration(minutes: 5);
      server.answer = (_) => {'total': 3};
      await client.get('/listings/search/count', query: {'placeId': 'loc:1'}, fresh: fresh);
      expect(client.peek('/listings/search/count', query: {'placeId': 'loc:1'}), isNotNull);

      server.answer = null;
      final slow = client.get('/listings/search/count', query: {'placeId': 'loc:2'}, fresh: fresh);
      await _arrived(server, 2);
      await client.setTokens(const AuthTokens(accessToken: 'b', refreshToken: 's'));
      expect(client.peek('/listings/search/count', query: {'placeId': 'loc:1'}), isNull);
      server.release({'total': 9});
      expect(await slow, {'total': 9});
      expect(client.peek('/listings/search/count', query: {'placeId': 'loc:2'}), isNull);

      await client.clearTokens();
      expect(client.peek('/listings/search/count', query: {'placeId': 'loc:1'}), isNull);
    });
  });

  group('the search box', () {
    (BricksMelaApi, ApiClient, _Server) wired() {
      final (client, server) = _client();
      return (createHttpApi(client), client, server);
    }

    test('asks once for the same words however they are spaced or cased, and can show them again at once', () async {
      final (api, client, server) = wired();
      server.answer = (_) => {
        'items': [
          {'id': 'loc:1', 'name': 'Salt Lake', 'kind': 'locality', 'city': 'Kolkata', 'state': 'West Bengal'},
        ],
        'filters': {'category': 'pg', 'rentMaxPaise': 800000},
        'didYouMean': 'Salt Lake',
      };
      expect(api.listings.suggested('pg in slat lake under 8k', near: 'city:kol'), isNull);
      final first = await api.listings.suggest('  PG in  Slat Lake under 8k ', near: 'city:kol');
      expect(first.places.single.name, 'Salt Lake');
      expect(first.filters?.category, PropertyCategory.pg);
      expect(first.filters?.rentMaxPaise, 800000);
      expect(first.didYouMean, 'Salt Lake');
      expect(server.requests.single.queryParameters, {'q': 'pg in slat lake under 8k', 'near': 'city:kol'});
      expect(server.requests.single.headers.containsKey('Authorization'), isFalse);

      await api.listings.suggest('pg in slat lake under 8k', near: 'city:kol');
      expect(server.requests, hasLength(1));
      expect(api.listings.suggested('PG in slat lake under 8k', near: 'city:kol')?.places.single.id, 'loc:1');
      // Another search area may put other places first.
      expect(api.listings.suggested('pg in slat lake under 8k'), isNull);
      expect(client.stats.fromMemory, 1);
    });

    test('nothing typed asks nothing; only places means no filters', () async {
      final (api, _, server) = wired();
      server.answer = (_) => {'items': <Object>[]};
      expect((await api.listings.suggest('   ')).isEmpty, isTrue);
      expect(api.listings.suggested('')?.isEmpty, isTrue);
      expect(server.requests, isEmpty);
      final none = await api.listings.suggest('zzzz');
      expect(none.places, isEmpty);
      expect(none.filters, isNull);
      expect(none.didYouMean, isNull);
    });

    test('typing on gives up the earlier letters; a lost connection is not asked for three times', () async {
      final (api, client, server) = wired();
      final kor = Cancel();
      final early = api.listings.suggest('kor', cancel: kor);
      await _arrived(server, 1);
      kor();
      await expectLater(early, throwsA(isA<RequestCancelled>()));
      await _until(() => server.dropped == 1);

      server.offline = true;
      await expectLater(api.listings.suggest('kora'), throwsA(isA<ApiException>()));
      expect(server.requests, hasLength(2));
      expect(client.stats.sent, 2);
    });

    test('a count and a PIN code are remembered for a while; a search is not', () async {
      final (api, _, server) = wired();
      server.answer = (o) => o.uri.path.endsWith('/count')
          ? {'total': 12}
          : o.uri.path.contains('/pincodes/')
          ? {'pincode': '700091', 'city': 'Kolkata', 'state': 'West Bengal', 'localities': <Object>[]}
          : {'items': <Object>[], 'total': 0};
      const place = SearchPlace(id: 'loc:1', name: 'Salt Lake', kind: PlaceKind.locality, city: 'Kolkata');
      const query = SearchQuery(place: place);
      expect(await api.listings.count(query), 12);
      expect(await api.listings.count(query), 12);
      await api.account.pincode('700091');
      await api.account.pincode('700091');
      await api.listings.search(query);
      await api.listings.search(query);
      expect(server.requests.map((r) => r.uri.path.replaceFirst('/v1', '')), [
        '/listings/search/count',
        '/locations/pincodes/700091',
        '/listings/search',
        '/listings/search',
      ]);
      _clock = _clock.add(const Duration(seconds: 31));
      await api.listings.count(query);
      expect(server.requests, hasLength(5));
    });
  });
}
