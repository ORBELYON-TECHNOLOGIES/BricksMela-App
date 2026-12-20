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

class _Cache implements ResponseCache {
  final Map<String, String> files = {};
  bool broken = false;

  @override
  Future<String?> read(String key) async => broken ? throw const FormatException('disk') : files[key];
  @override
  Future<void> write(String key, String body) async => broken ? throw const FormatException('disk') : files[key] = body;
  @override
  Future<void> clear() async => broken ? throw const FormatException('disk') : files.clear();
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions options) handler;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) {
    calls++;
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

(ApiClient, _Adapter, _Cache, _Tokens) _client(Future<ResponseBody> Function(RequestOptions) handler) {
  final adapter = _Adapter(handler);
  final cache = _Cache();
  final tokens = _Tokens();
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1', validateStatus: (_) => true))
    ..httpClientAdapter = adapter;
  final client = ApiClient(
    config: const ApiConfig(baseUrl: 'https://api.test/v1', clientVersion: 'test'),
    tokens: tokens,
    cache: cache,
    dio: dio,
  );
  return (client, adapter, cache, tokens);
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  test('a network read is saved, and a cache read returns it without touching the network', () async {
    final (client, adapter, _, _) = _client(
      (o) async => _json(200, {
        'items': [1, 2],
        'name': '₹ রয়্যাল',
      }),
    );
    final fresh = await client.get('/me/favourites', from: ReadFrom.network);
    await _flush();
    final saved = await client.get('/me/favourites', from: ReadFrom.cache);
    expect(saved, fresh);
    expect(adapter.calls, 1);
  });

  test('a cache read with nothing saved is a miss', () async {
    final (client, adapter, _, _) = _client((o) async => _json(200, {}));
    await expectLater(client.get('/me/favourites', from: ReadFrom.cache), throwsA(isA<CacheMiss>()));
    expect(adapter.calls, 0);
  });

  test('reads not marked cacheable are never saved (locked details, numbers, leads)', () async {
    final (client, _, cache, _) = _client((o) async => _json(200, {'phone': '9830012345'}));
    await client.get('/listings/bm-1');
    await client.post('/listings/bm-1/reveal-number');
    await _flush();
    expect(cache.files, isEmpty);
  });

  test('different filters are different saved searches; parameter order does not matter', () async {
    final (client, _, cache, _) = _client((o) async => _json(200, {'q': o.queryParameters}));
    await client.get('/listings/search', query: {'place': 'loc-1', 'rentMax': 10000}, from: ReadFrom.network);
    await client.get('/listings/search', query: {'place': 'loc-1', 'rentMax': 20000}, from: ReadFrom.network);
    await _flush();
    expect(cache.files, hasLength(2));
    final saved = await client.get(
      '/listings/search',
      query: {'rentMax': 10000, 'place': 'loc-1', 'cursor': null},
      from: ReadFrom.cache,
    );
    expect((saved['q'] as Map)['rentMax'], 10000);
  });

  test('a failed read is not saved, and the earlier copy stays', () async {
    var fail = false;
    final (client, _, cache, _) = _client((o) async => fail ? _json(500, {}) : _json(200, {'v': 1}));
    await client.get('/me/listings', from: ReadFrom.network);
    await _flush();
    fail = true;
    await expectLater(client.get('/me/listings', from: ReadFrom.network), throwsA(isA<ApiException>()));
    expect((await client.get('/me/listings', from: ReadFrom.cache))['v'], 1);
    expect(cache.files, hasLength(1));
  });

  test('a broken disk never fails a read: saving is skipped and the cache reads as empty', () async {
    final (client, _, cache, _) = _client((o) async => _json(200, {'v': 1}));
    cache.broken = true;
    expect((await client.get('/me/listings', from: ReadFrom.network))['v'], 1);
    await _flush();
    await expectLater(client.get('/me/listings', from: ReadFrom.cache), throwsA(isA<CacheMiss>()));
    // Signing out still works.
    await client.clearTokens();
  });

  test('a damaged saved copy is a miss', () async {
    final (client, _, cache, _) = _client((o) async => _json(200, {}));
    cache.files['/me/listings'] = '{"items": [';
    await expectLater(client.get('/me/listings', from: ReadFrom.cache), throwsA(isA<CacheMiss>()));
    cache.files['/me/listings'] = '[1,2,3]';
    await expectLater(client.get('/me/listings', from: ReadFrom.cache), throwsA(isA<CacheMiss>()));
  });

  group('one account never sees another account\'s saved data', () {
    test('signing in erases saved reads', () async {
      final (client, _, cache, _) = _client((o) async => _json(200, {'v': 1}));
      await client.get('/me/favourites', from: ReadFrom.network);
      await _flush();
      await client.setTokens(const AuthTokens(accessToken: 'a2', refreshToken: 'r2'));
      expect(cache.files, isEmpty);
    });

    test('signing out erases saved reads', () async {
      final (client, _, cache, _) = _client((o) async => _json(200, {'v': 1}));
      await client.get('/me/favourites', from: ReadFrom.network);
      await _flush();
      await client.clearTokens();
      expect(cache.files, isEmpty);
    });

    test('an expired session erases saved reads', () async {
      var signedIn = true;
      final (client, _, cache, tokens) = _client((o) async => signedIn ? _json(200, {'v': 1}) : _json(401, {}));
      await client.get('/me/favourites', from: ReadFrom.network);
      await _flush();
      signedIn = false;
      await expectLater(client.get('/me/favourites', from: ReadFrom.network), throwsA(isA<ApiException>()));
      expect(cache.files, isEmpty);
      expect(tokens.value, isNull);
    });
  });

  test('without a cache, a network read works and a cache read is a miss', () async {
    final adapter = _Adapter((o) async => _json(200, {'v': 1}));
    final client = ApiClient(
      config: const ApiConfig(baseUrl: 'https://api.test/v1', clientVersion: 'test'),
      tokens: _Tokens(),
      dio: Dio(BaseOptions(baseUrl: 'https://api.test/v1', validateStatus: (_) => true))..httpClientAdapter = adapter,
    );
    expect((await client.get('/me/listings', from: ReadFrom.network))['v'], 1);
    await expectLater(client.get('/me/listings', from: ReadFrom.cache), throwsA(isA<CacheMiss>()));
  });
}
