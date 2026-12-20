import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:meta/meta.dart';

import '../models/account.dart';
import '../models/enums.dart';

typedef Json = Map<String, dynamic>;

/// Where and how the app reaches the API. Values come from build
/// configuration (`--dart-define`), never from source code (section 23).
@immutable
class ApiConfig {
  const ApiConfig({
    required this.baseUrl,
    required this.clientVersion,
    this.connectTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 20),
    this.installId,
  });

  /// For example `https://api.bricksmela.com/v1` (app) or
  /// `https://api.bricksmela.com/admin/v1` (staff, separate token audience).
  final String baseUrl;
  final String clientVersion;

  /// A random ID made at first launch (never a hardware or advertising ID).
  /// The server uses it for per-device limits and unique-viewer counts
  /// (section 24); reinstalling the app makes a new one.
  final String? installId;
  final Duration connectTimeout;
  final Duration receiveTimeout;
}

@immutable
class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  /// PASETO v4.public, 15 minutes (AUTH-05).
  final String accessToken;

  /// Random 256-bit, rotated on every use, 30 days per device.
  final String refreshToken;
}

/// Token persistence. The app implementation uses the device's secure
/// storage; tokens are never written to logs, preferences or analytics.
abstract interface class TokenStore {
  Future<AuthTokens?> read();
  Future<void> write(AuthTokens tokens);
  Future<void> clear();
}

/// Where a cacheable read is answered from (SRS 22.1, cached-first screens).
enum ReadFrom {
  /// The server. The answer is also saved on the phone.
  network,

  /// The copy saved on the phone; throws [CacheMiss] when there is none.
  cache,
}

/// There is no saved copy of the requested read.
class CacheMiss implements Exception {
  const CacheMiss();
}

/// Saved copies of a few safe reads, so screens open instantly and can be
/// read offline. Only free-preview data and the user's own listings are ever
/// saved (ACCESS-01); everything is erased when the account changes.
abstract interface class ResponseCache {
  Future<String?> read(String key);
  Future<void> write(String key, String body);
  Future<void> clear();
}

/// Lets a screen give up a read it no longer needs: the person typed another
/// letter, changed a filter or left. The read then ends with
/// [RequestCancelled], and the request itself is dropped once nobody else is
/// waiting for the same answer.
class Cancel {
  final CancelToken _token = CancelToken();

  bool get isCancelled => _token.isCancelled;

  void call() {
    if (!_token.isCancelled) _token.cancel();
  }
}

/// The read was given up by the screen that asked for it. Never shown to the
/// person: the screen has already moved on.
class RequestCancelled implements Exception {
  const RequestCancelled();
}

/// What the client did with the reads it was asked for, for tests and
/// debug overlays: how many went to the server and how many did not have to.
class ReadStats {
  /// Requests sent to the server (a retry counts again).
  int sent = 0;

  /// Reads answered from memory, with no request.
  int fromMemory = 0;

  /// Reads that joined an identical request already on its way.
  int shared = 0;

  /// Requests dropped because every screen waiting for them gave up.
  int dropped = 0;
}

/// Supplies a Firebase App Check token (Play Integrity) for sensitive
/// endpoints, or null when the device cannot produce one (AUTH-10).
typedef AppCheckTokenProvider = Future<String?> Function();

/// One HTTP client for every endpoint: authentication, single-flight token
/// refresh with rotation, idempotency keys, App Check, bounded retries for
/// safe reads, and mapping of every failure to [ApiException].
///
/// Reads are shared and remembered here, so no screen has to: identical
/// reads asked for at the same moment are one request; a read marked
/// `fresh` is answered from memory until it is that old; and a read whose
/// every asker has given up is dropped. All of it is forgotten when the
/// account changes.
class ApiClient {
  ApiClient({
    required ApiConfig config,
    required TokenStore tokens,
    AppCheckTokenProvider? appCheck,
    ResponseCache? cache,
    Dio? dio,
    DateTime Function()? clock,
    this.refreshPath = '/auth/refresh',
  }) : _tokens = tokens,
       _now = clock ?? DateTime.now,
       _installId = config.installId,
       _appCheck = appCheck,
       _cache = cache,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: config.baseUrl,
               connectTimeout: config.connectTimeout,
               receiveTimeout: config.receiveTimeout,
               sendTimeout: config.receiveTimeout,
               contentType: Headers.jsonContentType,
               responseType: ResponseType.json,
               headers: {'Accept': Headers.jsonContentType, 'X-Client-Version': config.clientVersion},
               // Every status is handled here so errors map in one place.
               validateStatus: (_) => true,
             ),
           );

  static const int _maxReadRetries = 2;

  /// How many answers are remembered: a few kilobytes each, the least
  /// recently used dropped first.
  static const int _memoryLimit = 160;
  static const String _appCheckHeader = 'X-Firebase-AppCheck';
  static const String _idempotencyHeader = 'Idempotency-Key';

  static const String _deviceHeader = 'X-Device-Id';

  final Dio _dio;
  final TokenStore _tokens;
  final String? _installId;
  final AppCheckTokenProvider? _appCheck;
  final ResponseCache? _cache;
  final String refreshPath;
  final StreamController<void> _expired = StreamController<void>.broadcast();
  Future<AuthTokens?>? _refreshing;
  final DateTime Function() _now;
  final Random _jitter = Random();
  final Map<String, _Flight> _flights = {};
  final LinkedHashMap<String, _Remembered> _memory = LinkedHashMap();

  /// Raised whenever the account changes: an answer asked for by one
  /// account is never remembered for, or shared with, the next.
  int _account = 0;

  final ReadStats stats = ReadStats();

  /// Fires when the session can no longer be refreshed (refresh token
  /// expired, revoked or reused): the app returns to sign-in.
  Stream<void> get sessionExpired => _expired.stream;

  /// Starts a session. Saved reads of any earlier account are erased first,
  /// so one account can never be shown another's data.
  Future<void> setTokens(AuthTokens tokens) async {
    _forget();
    await _clearCache();
    await _tokens.write(tokens);
  }

  Future<void> clearTokens() async {
    _forget();
    await _clearCache();
    await _tokens.clear();
  }

  Future<bool> get hasSession async => await _tokens.read() != null;

  /// [from] marks the read as safe to keep on the phone: `network` fetches
  /// and saves it, `cache` returns the saved copy or throws [CacheMiss].
  ///
  /// [fresh] marks an answer that is the same for a while (place
  /// suggestions, a PIN code, a count): it is remembered in memory and given
  /// again, with no request, until it is that old. [cancel] gives the read
  /// up ([RequestCancelled]). [timeout] and [retry] suit reads made while
  /// typing, where a late answer is worth nothing.
  Future<Json> get(
    String path, {
    Map<String, Object?>? query,
    bool auth = true,
    Cancel? cancel,
    ReadFrom? from,
    Duration? fresh,
    Duration? timeout,
    bool retry = true,
  }) async {
    final cache = _cache;
    final key = _cacheKey(path, query);
    if (from == ReadFrom.cache) {
      final saved = cache == null ? null : await _readSaved(cache, key);
      if (saved == null) throw const CacheMiss();
      return saved;
    }
    if (cancel != null && cancel.isCancelled) throw const RequestCancelled();
    if (fresh != null) {
      final remembered = _remembered(key);
      if (remembered != null) return remembered;
    }
    final account = _account;
    final answer = await _share(
      key,
      cancel,
      (token) => _send('GET', path, query: query, auth: auth, cancel: token, timeout: timeout, retry: retry),
    );
    if (account == _account) {
      if (fresh != null) _remember(key, answer, fresh);
      // Saving is best-effort: a full or failing disk must never fail a read.
      if (from != null && cache != null) unawaited(cache.write(key, jsonEncode(answer)).catchError((Object _) {}));
    }
    return answer;
  }

  /// The remembered answer to a `fresh` read, when there is one: lets a
  /// screen show it in the same frame instead of waiting for a future.
  Json? peek(String path, {Map<String, Object?>? query}) => _remembered(_cacheKey(path, query), count: false);

  Json? _remembered(String key, {bool count = true}) {
    final entry = _memory.remove(key);
    if (entry == null) return null;
    if (!_now().isBefore(entry.until)) return null;
    // Put back as the most recently used.
    _memory[key] = entry;
    if (count) stats.fromMemory++;
    return entry.answer;
  }

  void _remember(String key, Json answer, Duration fresh) {
    _memory.remove(key);
    _memory[key] = _Remembered(answer, _now().add(fresh));
    while (_memory.length > _memoryLimit) {
      _memory.remove(_memory.keys.first);
    }
  }

  /// One request for identical reads asked for at the same moment (a screen
  /// and the sheet above it, a rebuild, a double tap). Each asker can give
  /// up alone; the request is dropped only when all of them have.
  Future<Json> _share(String key, Cancel? cancel, Future<Json> Function(CancelToken token) start) {
    var flight = _flights[key];
    if (flight == null) {
      final created = flight = _Flight();
      _flights[key] = created;
      created.answer = start(created.token).whenComplete(() {
        if (identical(_flights[key], created)) _flights.remove(key);
      });
    } else {
      stats.shared++;
    }
    final joined = flight;
    joined.waiting++;
    if (cancel == null) return joined.answer;
    final mine = Completer<Json>();
    joined.answer.then(
      (answer) {
        if (!mine.isCompleted) mine.complete(answer);
      },
      onError: (Object error, StackTrace stack) {
        if (!mine.isCompleted) mine.completeError(error, stack);
      },
    );
    cancel._token.whenCancel.then((_) {
      if (mine.isCompleted) return;
      mine.completeError(const RequestCancelled());
      if (--joined.waiting == 0) {
        if (identical(_flights[key], joined)) _flights.remove(key);
        stats.dropped++;
        joined.token.cancel();
      }
    });
    return mine.future;
  }

  /// A read asked for after a write must see the write: it never joins a
  /// request that left before it.
  void _afterWrite() => _flights.clear();

  void _forget() {
    _account++;
    _flights.clear();
    _memory.clear();
  }

  static String _cacheKey(String path, Map<String, Object?>? query) {
    final entries = [
      for (final e in (query ?? const <String, Object?>{}).entries)
        if (e.value != null && e.value != '') '${e.key}=${e.value}',
    ]..sort();
    return entries.isEmpty ? path : '$path?${entries.join('&')}';
  }

  static Future<Json?> _readSaved(ResponseCache cache, String key) async {
    try {
      final body = await cache.read(key);
      final decoded = body == null ? null : jsonDecode(body);
      return decoded is Map ? decoded.cast<String, dynamic>() : null;
    } on Object {
      // An unreadable or damaged copy is the same as no copy.
      return null;
    }
  }

  Future<void> _clearCache() async {
    try {
      await _cache?.clear();
    } on Object {
      // Nothing useful can be done here; the next write replaces the files.
    }
  }

  /// [idempotencyKey] is required for writes that may be retried (payments,
  /// Tags, submissions, OTP requests). [sensitive] attaches App Check.
  Future<Json> post(String path, {Object? body, bool auth = true, String? idempotencyKey, bool sensitive = false}) =>
      _send('POST', path, body: body, auth: auth, idempotencyKey: idempotencyKey, sensitive: sensitive);

  Future<Json> patch(String path, {Object? body}) => _send('PATCH', path, body: body);

  Future<Json> put(String path, {Object? body}) => _send('PUT', path, body: body);

  Future<Json> delete(String path, {Object? body, bool sensitive = false}) =>
      _send('DELETE', path, body: body, sensitive: sensitive);

  /// Uploads bytes to a signed object-storage URL. Sent without the session
  /// token: the URL itself is the one-object, exact-size credential.
  Future<void> putObject(String signedUrl, List<int> bytes, {required String contentType}) async {
    try {
      final response = await _dio.putUri<Object?>(
        Uri.parse(signedUrl),
        data: Stream.fromIterable([bytes]),
        options: Options(
          headers: {Headers.contentLengthHeader: bytes.length},
          contentType: contentType,
          sendTimeout: const Duration(seconds: 60),
        ),
      );
      final status = response.statusCode ?? 0;
      if (status < 200 || status >= 300) throw const ApiException(ApiErrorCode.server);
    } on DioException {
      throw const ApiException(ApiErrorCode.network);
    }
  }

  void dispose() {
    _expired.close();
    _dio.close();
  }

  Future<Json> _send(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    bool auth = true,
    String? idempotencyKey,
    bool sensitive = false,
    CancelToken? cancel,
    Duration? timeout,
    bool retry = true,
  }) async {
    if (method != 'GET') _afterWrite();
    try {
      return await _exchange(
        method,
        path,
        query: query,
        body: body,
        auth: auth,
        idempotencyKey: idempotencyKey,
        sensitive: sensitive,
        cancel: cancel,
        timeout: timeout,
        retry: retry,
      );
    } finally {
      if (method != 'GET') _afterWrite();
    }
  }

  Future<Json> _exchange(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    bool auth = true,
    String? idempotencyKey,
    bool sensitive = false,
    CancelToken? cancel,
    Duration? timeout,
    bool retry = true,
  }) async {
    final headers = <String, Object?>{_idempotencyHeader: ?idempotencyKey, _deviceHeader: ?_installId};
    if (sensitive) {
      final token = await _appCheck?.call();
      // Without a valid integrity verdict the server refuses these actions;
      // fail early with the same clear error.
      if (_appCheck != null && token == null) throw const ApiException(ApiErrorCode.integrityFailed);
      if (token != null) headers[_appCheckHeader] = token;
    }
    final cleanQuery = query == null ? null : ({...query}..removeWhere((_, v) => v == null || v == ''));
    var refreshed = false;
    var attempt = 0;
    while (true) {
      final tokens = auth ? await _tokens.read() : null;
      try {
        stats.sent++;
        final response = await _dio.request<Object?>(
          path,
          data: body,
          queryParameters: cleanQuery,
          cancelToken: cancel,
          options: Options(
            method: method,
            headers: {...headers, if (tokens != null) 'Authorization': 'Bearer ${tokens.accessToken}'},
            receiveTimeout: timeout,
            sendTimeout: timeout,
          ),
        );
        final status = response.statusCode ?? 0;
        if (status == 401 && auth && tokens != null && !refreshed) {
          // Access token expired: refresh once, then repeat the request.
          refreshed = true;
          if (await _refresh(tokens) != null) continue;
          throw const ApiException(ApiErrorCode.unauthorized);
        }
        if (status >= 200 && status < 300) return _asJson(response.data);
        throw _errorFrom(response);
      } on DioException catch (e) {
        if (e.type == DioExceptionType.cancel) throw const RequestCancelled();
        // Only safe reads are retried automatically, with back-off. Writes
        // are repeated by the caller with the same idempotency key. The
        // wait varies a little so phones that lost the network together
        // do not all come back in the same instant.
        if (method == 'GET' && retry && attempt < _maxReadRetries) {
          attempt++;
          await Future<void>.delayed(Duration(milliseconds: 300 * attempt * attempt + _jitter.nextInt(120)));
          if (cancel != null && cancel.isCancelled) throw const RequestCancelled();
          continue;
        }
        throw const ApiException(ApiErrorCode.network);
      }
    }
  }

  /// Rotates the refresh token. Returns the fresh tokens, or null when the
  /// session has ended (the refresh token expired, was revoked or reused).
  ///
  /// A rotated refresh token must never be presented twice, because reuse
  /// revokes the device (AUTH-05). Two things guarantee that:
  /// concurrent 401s share one refresh, and a request that was still in
  /// flight when a refresh finished adopts the stored tokens instead of
  /// refreshing again with the old one.
  Future<AuthTokens?> _refresh(AuthTokens stale) {
    return _refreshing ??= () async {
      try {
        final current = await _tokens.read();
        if (current != null && current.refreshToken != stale.refreshToken) return current;
        final response = await _dio.post<Object?>(refreshPath, data: {'refreshToken': stale.refreshToken});
        final status = response.statusCode ?? 0;
        if (status == 200) {
          final fresh = tokensFromJson(_asJson(response.data));
          await _tokens.write(fresh);
          return fresh;
        }
        if (status == 401 || status == 403) {
          _forget();
          await _clearCache();
          await _tokens.clear();
          _expired.add(null);
          return null;
        }
        // The server is unwell: keep the session and say so honestly.
        throw _errorFrom(response);
      } on DioException {
        // Offline: keep the session; this is a connection problem, not a
        // sign-in problem.
        throw const ApiException(ApiErrorCode.network);
      } finally {
        _refreshing = null;
      }
    }();
  }

  static AuthTokens tokensFromJson(Json json) =>
      AuthTokens(accessToken: json['accessToken'] as String, refreshToken: json['refreshToken'] as String);

  static Json _asJson(Object? data) => data is Map ? data.cast<String, dynamic>() : const <String, dynamic>{};

  /// Maps the one error format `{"error":{"code","message","requestId","fields"}}`.
  static ApiException _errorFrom(Response<Object?> response) {
    final status = response.statusCode ?? 0;
    final error = _asJson(_asJson(response.data)['error']);
    // The body may not be ours (an edge or proxy error page): read every
    // part defensively.
    final wire = error['code'];
    final retryAfter = int.tryParse(response.headers.value('retry-after') ?? '');
    return ApiException(
      _codes[wire] ?? _codeForStatus(status),
      message: _text(error['message']),
      requestId: _text(error['requestId']),
      fields: switch (error['fields']) {
        final Map<Object?, Object?> fields => fields.map((k, v) => MapEntry('$k', '$v')),
        _ => const {},
      },
      retryAfter: retryAfter == null ? null : Duration(seconds: retryAfter),
    );
  }

  static String? _text(Object? v) => v is String ? v : null;

  static ApiErrorCode _codeForStatus(int status) => switch (status) {
    400 || 422 => ApiErrorCode.validation,
    401 => ApiErrorCode.unauthorized,
    403 => ApiErrorCode.forbidden,
    404 || 410 => ApiErrorCode.notFound,
    409 => ApiErrorCode.conflict,
    429 => ApiErrorCode.rateLimited,
    _ => ApiErrorCode.server,
  };

  static const Map<String, ApiErrorCode> _codes = {
    'VALIDATION_ERROR': ApiErrorCode.validation,
    'UNAUTHORIZED': ApiErrorCode.unauthorized,
    'FORBIDDEN': ApiErrorCode.forbidden,
    'NOT_FOUND': ApiErrorCode.notFound,
    'CONFLICT': ApiErrorCode.conflict,
    'RATE_LIMITED': ApiErrorCode.rateLimited,
    'INVALID_CODE': ApiErrorCode.invalidCode,
    'PLAN_REQUIRED': ApiErrorCode.planRequired,
    'NUMBER_NOT_VERIFIED': ApiErrorCode.numberNotVerified,
    'FAIR_USE_EXCEEDED': ApiErrorCode.fairUseExceeded,
    'ALREADY_TAGGED': ApiErrorCode.alreadyTagged,
    'NAME_MISMATCH': ApiErrorCode.nameMismatch,
    'ACCOUNT_SUSPENDED': ApiErrorCode.accountSuspended,
    'INTEGRITY_FAILED': ApiErrorCode.integrityFailed,
    'PROMO_INVALID': ApiErrorCode.promoInvalid,
    'EMAIL_IN_USE': ApiErrorCode.emailInUse,
    'WEAK_PASSWORD': ApiErrorCode.weakPassword,
    'DAILY_LIMIT': ApiErrorCode.dailyLimit,
  };
}

/// One request that several identical reads are waiting for.
class _Flight {
  final CancelToken token = CancelToken();
  late final Future<Json> answer;
  int waiting = 0;
}

class _Remembered {
  const _Remembered(this.answer, this.until);
  final Json answer;
  final DateTime until;
}
