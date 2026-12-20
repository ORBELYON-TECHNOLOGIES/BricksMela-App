import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:bm_api/bm_api.dart';
import 'package:bm_api/src/http/codec.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Corner cases and hostile input: the rules must hold for every value, and
/// nothing a server or a user sends may crash the app.
void main() {
  group('money never goes wrong, for every price', () {
    Plan plan(int paise) => Plan(
      code: 'tenant_7',
      audience: PlanAudience.tenant,
      days: 7,
      shownPaise: paise * 6,
      pricePaise: paise,
      priceVersion: 1,
    );

    test('taxable + GST = total, nothing is negative, discount never exceeds the price', () {
      final random = Random(20261117);
      for (var i = 0; i < 20000; i++) {
        final price = random.nextInt(50000000);
        final kind = PromoKind.values[i % PromoKind.values.length];
        final promo = i.isEven
            ? null
            : PromoOffer(code: 'CODE$i', kind: kind, value: random.nextInt(60000000) - 1000, minPayablePaise: 0);
        final q = Pricing.quote(plan(price), gstRateBasisPoints: 1800, promo: promo);
        expect(q.discountPaise, inInclusiveRange(0, price), reason: '$price $kind ${promo?.value}');
        expect(q.taxablePaise, greaterThanOrEqualTo(0));
        expect(q.gstPaise, greaterThanOrEqualTo(0));
        expect(q.totalPaise, q.taxablePaise + q.gstPaise);
        expect(q.extraDays, greaterThanOrEqualTo(0));
      }
    });

    test('a free trial and a 100% code cost exactly nothing, GST included', () {
      for (final promo in const [
        PromoOffer(code: 'TRIAL', kind: PromoKind.freeTrial, value: 0),
        PromoOffer(code: 'FULL', kind: PromoKind.percentOff, value: 100),
        PromoOffer(code: 'OVER', kind: PromoKind.percentOff, value: 250),
        PromoOffer(code: 'FLAT', kind: PromoKind.flatOff, value: 99999999),
      ]) {
        final q = Pricing.quote(plan(5000), gstRateBasisPoints: 1800, promo: promo);
        expect(q.totalPaise, 0, reason: promo.code);
        expect(q.isFree, isTrue);
      }
    });

    test('a negative discount value can never raise the price', () {
      for (final kind in [PromoKind.percentOff, PromoKind.flatOff]) {
        final q = Pricing.quote(
          plan(5000),
          gstRateBasisPoints: 1800,
          promo: PromoOffer(code: 'NEG', kind: kind, value: -500),
        );
        expect(q.discountPaise, 0);
        expect(q.totalPaise, 5900);
      }
    });

    test('CGST + SGST always add up to the GST, even for odd paise', () {
      for (var gst = 0; gst < 5000; gst++) {
        final same = Gst.split(gst, sameState: true);
        expect(same.cgst + same.sgst, gst);
        expect(same.igst, 0);
        expect((same.cgst - same.sgst).abs(), lessThanOrEqualTo(1));
        final other = Gst.split(gst, sameState: false);
        expect(other.igst, gst);
        expect(other.cgst + other.sgst, 0);
      }
    });
  });

  group('photo order (MEDIA-01)', () {
    List<ListingPhoto> photos(int n) => [
      for (var i = 0; i < n; i++) ListingPhoto(id: 'p$i', label: PhotoLabel.mainRoom, isCover: i == 0),
    ];
    List<String> ids(List<ListingPhoto> list) => [for (final p in list) p.id];

    test('moves one place, and stops at both ends', () {
      final list = photos(4);
      expect(ids(PhotoOrder.move(list, 'p1', 1)), ['p0', 'p2', 'p1', 'p3']);
      expect(ids(PhotoOrder.move(list, 'p1', -1)), ['p1', 'p0', 'p2', 'p3']);
      expect(PhotoOrder.move(list, 'p0', -1), same(list));
      expect(PhotoOrder.move(list, 'p3', 1), same(list));
      expect(PhotoOrder.move(list, 'missing', 1), same(list));
      expect(PhotoOrder.move(const [], 'p0', 1), isEmpty);
      expect(PhotoOrder.move(photos(1), 'p0', 1), hasLength(1));
    });

    test('after 5,000 random moves no photo is lost, duplicated or changed, and the cover stays the cover', () {
      final random = Random(7);
      var list = photos(10);
      for (var i = 0; i < 5000; i++) {
        list = PhotoOrder.move(list, 'p${random.nextInt(12)}', random.nextBool() ? 1 : -1);
      }
      expect(ids(list).toSet(), ids(photos(10)).toSet());
      expect(list, hasLength(10));
      expect(list.where((p) => p.isCover).single.id, 'p0');
    });
  });

  group('hostile text never crashes a check or gets through it', () {
    final hostile = [
      '',
      ' ',
      '\n\t\r',
      '\u0000',
      '${String.fromCharCode(0x202E)}evil${String.fromCharCode(0x202C)}', // right-to-left override
      '😀' * 500,
      'a' * 100000,
      "'; DROP TABLE users; --",
      '<script>alert(1)</script>',
      '%00%0a',
      '٠١٢٣٤٥', // Arabic-Indic digits
      '１２３４５６', // full-width digits
      '-123456',
      '+12345',
      '1e5000',
      '0x1F4A9',
    ];

    test('format checks reject all of it', () {
      for (final v in hostile) {
        expect(Validators.email(v), isFalse, reason: 'email "$v"');
        expect(Validators.pincode(v), isFalse, reason: 'pincode "$v"');
        expect(Validators.mobile(v), isFalse, reason: 'mobile "$v"');
        expect(Validators.gstin(v), isFalse, reason: 'gstin "$v"');
        expect(Validators.otp(v), isFalse, reason: 'otp "$v"');
        // Letters and digits only are a well-formed code; the server decides if it exists.
        if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(v)) expect(Validators.promoCode(v), isFalse, reason: 'promo "$v"');
      }
    });

    test('the edges of each format', () {
      expect(Validators.pincode('100000'), isTrue);
      expect(Validators.pincode('099999'), isFalse);
      expect(Validators.pincode('7000911'), isFalse);
      expect(Validators.mobile('6000000000'), isTrue);
      expect(Validators.mobile('5999999999'), isFalse);
      expect(Validators.mobile('98300123456'), isFalse);
      expect(Validators.otp('000000'), isTrue);
      expect(Validators.otp('00000'), isFalse);
      expect(Validators.otp('0000000'), isFalse);
      expect(Validators.otp(' 12345'), isFalse);
      expect(Validators.otp('-12345'), isFalse);
      expect(Validators.otp('+12345'), isFalse);
      expect(Validators.otp('12 345'), isFalse);
      expect(Validators.passwordLength('a' * 7), isFalse);
      expect(Validators.passwordLength('a' * 8), isTrue);
      expect(Validators.passwordLength('a' * 64), isTrue);
      expect(Validators.passwordLength('a' * 65), isFalse);
      expect(Validators.promoCode('abc'), isFalse);
      expect(Validators.promoCode('abcd'), isTrue);
      expect(Validators.promoCode('a' * 20), isTrue);
      expect(Validators.promoCode('a' * 21), isFalse);
      expect(Validators.promoCode('SAVE-10'), isFalse);
      expect(Validators.email('a@b.co'), isTrue);
      expect(Validators.email('a@b.c'), isFalse);
      expect(Validators.email('a b@c.com'), isFalse);
      expect(Validators.email('a@@b.com'), isFalse);
    });

    test('a signature name matches only the same name, in any script', () {
      expect(NameMatch.matches('সুমিতা  ভট্টাচার্য', ' সুমিতা ভট্টাচার্য '), isTrue);
      expect(NameMatch.matches('ÉLODIE Dupont', 'élodie dupont'), isTrue);
      expect(NameMatch.matches('Sumita\tBhattacharya', 'sumita bhattacharya'), isTrue);
      expect(NameMatch.matches('', ''), isFalse);
      expect(NameMatch.matches('   ', '   '), isFalse);
      expect(NameMatch.matches('Sumita', 'Sumita Bhattacharya'), isFalse);
      expect(NameMatch.matches('SumitaBhattacharya', 'Sumita Bhattacharya'), isFalse);
      for (final v in hostile) {
        expect(NameMatch.matches(v, 'Sumita Bhattacharya'), isFalse);
      }
    });

    test('contact details are removed however they are written, quickly even for the longest text', () {
      for (final text in [
        'call 9830012345 now',
        'call +91 98300 12345 now',
        'call 98300-12345 now',
        'call 9 8 3 0 0 1 2 3 4 5 now',
        'call 98300  12345 now',
        'call 98300\t\t\t 12345 now',
        'WhatsApp (98) 300-12.345 now',
        'फ़ोन ९८३००१२३४५ करें',
        'ফোন ৯৮৩০০১২৩৪৫ করুন',
        'mail me at owner.name+flat@gmail.com please',
        'see https://example.com/flat?id=1',
        'see www.example.in/flat',
        'see example.com today',
      ]) {
        expect(_leaksContact(text), isTrue, reason: 'sample must contain a contact: $text');
        expect(_leaksContact(ContactScrubber.scrub(text)), isFalse, reason: text);
      }
      // Ordinary descriptions are left alone.
      for (final text in [
        'Rent 12,500 per month, deposit 25,000. 2 BHK on the 3rd floor.',
        '700091 Salt Lake, 1200 sq ft, 5 minutes from the metro',
        'Available from 1 December. No brokerage.',
      ]) {
        expect(ContactScrubber.scrub(text), text);
      }
      final watch = Stopwatch()..start();
      for (final text in ['a' * 2000, '9' * 2000, '@' * 2000, 'a.' * 1000, 'w' * 1999 + '@', ...hostile]) {
        ContactScrubber.scrub(text);
      }
      expect(watch.elapsedMilliseconds, lessThan(1500), reason: 'a text field must never freeze the screen');
    });
  });

  group('whatever the server sends, the app does not crash', () {
    test('whole numbers arrive as 12 or 12.0; anything else is treated as absent', () {
      expect(intOrNull(12), 12);
      expect(intOrNull(12.0), 12);
      expect(intOrNull(-3), -3);
      expect(intOrNull(null), isNull);
      expect(intOrNull('12'), isNull);
      expect(intOrNull(true), isNull);
      expect(intOrNull(double.nan), isNull);
      expect(intOrNull(double.infinity), isNull);
      expect(intOrNull(const <String, dynamic>{}), isNull);
    });

    test('a listing preview with only an id, unknown types and numbers as decimals still loads', () {
      final p = previewFromJson({
        'id': 'bm-1',
        'category': 'villa-from-a-newer-server',
        'publisherRole': 'agency',
        'rentPaise': 1250000.0,
        'ratingAvg': 4,
        'ratingCount': 3.0,
        'lockedPhotoCount': null,
        'featured': null,
        'somethingNew': {'nested': true},
      });
      expect(p.id, 'bm-1');
      expect(p.name, '');
      expect(p.rentPaise, 1250000);
      expect(p.ratingAvg, 4.0);
      expect(p.ratingCount, 3);
      expect(p.lockedPhotoCount, 0);
      expect(p.featured, isFalse);
    });

    test('a results page with missing or wrong-shaped parts is an empty page, not a crash', () {
      for (final json in <Map<String, dynamic>>[
        {},
        {'items': null, 'total': null},
        {'items': <dynamic>[], 'total': 0, 'nearbyLocalities': null, 'typicalRent': null},
        {'items': <dynamic>[], 'total': 1000.0, 'nextCursor': null},
      ]) {
        final page = pageFromJson(json);
        expect(page.items, isEmpty);
        expect(page.nextCursor, isNull);
      }
    });

    test('listing content survives a round trip with every optional part missing', () {
      final content = contentFromJson(const {});
      final again = contentFromJson(jsonDecode(jsonEncode(contentToJson(content))) as Map<String, dynamic>);
      expect(contentToJson(again), contentToJson(content));
    });

    ApiClient clientAnswering(int status, String body, {String contentType = 'text/html'}) {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1', validateStatus: (_) => true))
        ..httpClientAdapter = _Fixed(status, body, contentType);
      return ApiClient(
        config: const ApiConfig(baseUrl: 'https://api.test/v1', clientVersion: 'test'),
        tokens: _NoTokens(),
        dio: dio,
      );
    }

    test('an HTML error page from the edge, an empty body and broken JSON all map to a clear error', () async {
      final cases = {
        (502, '<html><body>Bad gateway</body></html>'): ApiErrorCode.server,
        (503, ''): ApiErrorCode.server,
        (429, 'Too many requests'): ApiErrorCode.rateLimited,
        (404, 'null'): ApiErrorCode.notFound,
        (403, '[1,2,3]'): ApiErrorCode.forbidden,
        (409, '{"error":"not an object"}'): ApiErrorCode.conflict,
        (422, '{"error":{"code":"SOMETHING_NEW","fields":null}}'): ApiErrorCode.validation,
        (418, '{"error":{"code":12345}}'): ApiErrorCode.server,
      };
      for (final MapEntry(key: (status, body), value: code) in cases.entries) {
        final type = body.startsWith('{') || body.startsWith('[') || body == 'null' ? 'application/json' : 'text/html';
        await expectLater(
          clientAnswering(status, body, contentType: type).post('/x'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code for $status "$body"', code)),
        );
      }
    });

    test('a success with an empty or non-object body is an empty answer', () async {
      for (final body in ['', 'null', '[]', '"ok"', '42']) {
        final type = body.isEmpty ? 'text/plain' : 'application/json';
        expect(await clientAnswering(200, body, contentType: type).post('/x'), isEmpty, reason: body);
      }
      expect(await clientAnswering(204, '').delete('/x'), isEmpty);
    });
  });
}

/// An independent check, not the scrubber's own patterns: any '@', any web
/// address, or six or more digits once spaces and dashes are ignored.
bool _leaksContact(String s) {
  final lower = s.toLowerCase();
  return s.contains('@') ||
      lower.contains('http') ||
      lower.contains('www.') ||
      RegExp(r'\.(com|in)\b').hasMatch(lower) ||
      RegExp(r'\p{Nd}{6,}', unicode: true).hasMatch(s.replaceAll(RegExp(r'[\s\-.()]'), ''));
}

class _NoTokens implements TokenStore {
  @override
  Future<AuthTokens?> read() async => null;
  @override
  Future<void> write(AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

class _Fixed implements HttpClientAdapter {
  _Fixed(this.status, this.body, this.contentType);
  final int status;
  final String body;
  final String contentType;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    body,
    status,
    headers: {
      Headers.contentTypeHeader: [contentType],
    },
  );

  @override
  void close({bool force = false}) {}
}
