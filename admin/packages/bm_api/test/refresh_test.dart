import 'dart:convert';
import 'dart:typed_data';

import 'package:bm_api/bm_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tokens implements TokenStore {
  AuthTokens? value = const AuthTokens(accessToken: 'old-access', refreshToken: 'old-refresh');

  @override
  Future<AuthTokens?> read() async => value;
  @override
  Future<void> write(AuthTokens tokens) async => value = tokens;
  @override
  Future<void> clear() async => value = null;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<String> paths = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) {
    paths.add(options.path);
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

(ApiClient, _Adapter, _Tokens) _client(Future<ResponseBody> Function(RequestOptions) handler) {
  final adapter = _Adapter(handler);
  final tokens = _Tokens();
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1', validateStatus: (_) => true))
    ..httpClientAdapter = adapter;
  final client = ApiClient(
    config: const ApiConfig(baseUrl: 'https://api.test/v1', clientVersion: 'test'),
    tokens: tokens,
    dio: dio,
  );
  return (client, adapter, tokens);
}

const _fresh = {'accessToken': 'new-access', 'refreshToken': 'new-refresh'};

void main() {
  test('every request carries the random install ID when the app has one', () async {
    final seen = <Object?>[];
    final adapter = _Adapter((o) async {
      seen.add(o.headers['X-Device-Id']);
      return _json(200, {});
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1', validateStatus: (_) => true))
      ..httpClientAdapter = adapter;
    final client = ApiClient(
      config: const ApiConfig(
        baseUrl: 'https://api.test/v1',
        clientVersion: 'test',
        installId: 'a1b2c3d4e5f60718293a4b5c6d7e8f90',
      ),
      tokens: _Tokens(),
      dio: dio,
    );
    await client.get('/config', auth: false);
    await client.post('/me/favourites', body: {'listingId': 'x'});
    expect(seen, ['a1b2c3d4e5f60718293a4b5c6d7e8f90', 'a1b2c3d4e5f60718293a4b5c6d7e8f90']);
    // Without one, no header is sent at all.
    final (plain, plainAdapter, _) = _client((o) async {
      seen.add(o.headers.containsKey('X-Device-Id'));
      return _json(200, {});
    });
    await plain.get('/config', auth: false);
    expect(seen.last, isFalse);
    expect(plainAdapter.paths, ['/config']);
  });

  test('a request still in flight when a refresh finishes never presents the rotated token again (AUTH-05)', () async {
    // /slow is answered (401) only after the refresh triggered by /fast has
    // completed. Presenting old-refresh a second time would revoke the device.
    final (client, adapter, tokens) = _client((o) async {
      if (o.path.endsWith('/auth/refresh')) {
        final body = jsonDecode(await utf8.decodeStream(Stream.value(utf8.encode(jsonEncode(o.data)))));
        expect((body as Map)['refreshToken'], 'old-refresh', reason: 'a rotated refresh token was reused');
        return _json(200, _fresh);
      }
      final authorised = o.headers['Authorization'] == 'Bearer new-access';
      if (o.path == '/slow' && !authorised) await Future<void>.delayed(const Duration(milliseconds: 60));
      return authorised ? _json(200, {'path': o.path}) : _json(401, {});
    });

    final results = await Future.wait([client.get('/fast'), client.get('/slow')]);
    expect(results.map((r) => r['path']), ['/fast', '/slow']);
    expect(adapter.paths.where((p) => p.endsWith('/auth/refresh')), hasLength(1));
    expect(tokens.value?.refreshToken, 'new-refresh');
  });

  test('being offline during a refresh is a connection error and keeps the session', () async {
    final (client, _, tokens) = _client((o) async {
      if (o.path.endsWith('/auth/refresh')) {
        throw DioException.connectionError(requestOptions: o, reason: 'offline');
      }
      return _json(401, {});
    });
    await expectLater(
      client.post('/me/favourites'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.network)),
    );
    expect(tokens.value?.refreshToken, 'old-refresh');
  });

  test('a server fault during a refresh is reported as such and keeps the session', () async {
    final (client, _, tokens) = _client((o) async => _json(o.path.endsWith('/auth/refresh') ? 503 : 401, {}));
    var expired = false;
    final sub = client.sessionExpired.listen((_) => expired = true);
    await expectLater(
      client.post('/me/favourites'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.server)),
    );
    await sub.cancel();
    expect(expired, isFalse);
    expect(tokens.value, isNotNull);
  });

  test('only a rejected refresh ends the session', () async {
    final (client, _, tokens) = _client((o) async => _json(401, {}));
    final expired = expectLater(client.sessionExpired, emits(null));
    await expectLater(
      client.post('/me/favourites'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.unauthorized)),
    );
    await expired;
    expect(tokens.value, isNull);
  });
}
