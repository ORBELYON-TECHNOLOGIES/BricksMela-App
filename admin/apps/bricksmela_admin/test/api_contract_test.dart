import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bm_api/bm_api.dart';
import 'package:bricksmela_admin/api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// The server's real answers, recorded by the backend test
/// TestAdminAppFixtures (backend/internal/app/admin_fixtures_test.go).
/// When this test fails after an API change, the app no longer reads what
/// the server sends.
final Map<String, dynamic> _fixtures =
    jsonDecode(File('test/fixtures/admin_api.json').readAsStringSync()) as Map<String, dynamic>;

final _id = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');

/// Serves recorded answers; writes without a recording answer 204 and are kept.
class _Server implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  static String key(RequestOptions o) {
    var path = o.uri.path.replaceFirst('/admin/v1', '');
    path = path.split('/').map((s) => _id.hasMatch(s) ? '{id}' : s).join('/');
    path = path.replaceFirst(RegExp(r'^/content/word-lists/\w+$'), '/content/word-lists/{kind}');
    return '${o.method} $path';
  }

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(o);
    final recorded = _fixtures[key(o)];
    if (recorded == null) {
      if (o.method == 'GET') return ResponseBody.fromString('{"error":{"code":"NOT_FOUND"}}', 404, headers: _json);
      return ResponseBody.fromString('', 204);
    }
    return ResponseBody.fromString(jsonEncode(recorded), 200, headers: _json);
  }

  static const _json = {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  };

  RequestOptions last(String method, String pathPart) =>
      requests.lastWhere((r) => r.method == method && r.uri.path.contains(pathPart));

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

(HttpAdminApi, _Server, _Tokens) _api() {
  final server = _Server();
  final tokens = _Tokens();
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/admin/v1', validateStatus: (_) => true))
    ..httpClientAdapter = server;
  final client = ApiClient(
    config: const ApiConfig(baseUrl: 'https://api.test/admin/v1', clientVersion: 'test'),
    tokens: tokens,
    dio: dio,
  );
  return (HttpAdminApi(client), server, tokens);
}

Map<String, dynamic> _body(RequestOptions r) =>
    (r.data is String ? jsonDecode(r.data as String) : r.data) as Map<String, dynamic>;

void main() {
  test('every recorded server answer is read by the app', () {
    // Each fixture key must be one the app asks for, so the recording and the
    // client cannot cover different endpoints unnoticed.
    final source = File('lib/api.dart').readAsStringSync();
    for (final key in _fixtures.keys) {
      final path = key.split(' ')[1].split('/{').first;
      expect(source.contains("'$path"), isTrue, reason: '$key is recorded but the admin app never calls $path');
    }
  });

  test('sign-in, session and sign-out', () async {
    final (api, server, tokens) = _api();
    final challenge = await api.signIn('  Owner@BricksMela.com ', 'secret');
    expect(challenge.token, isNotEmpty);
    expect(_body(server.last('POST', '/auth/login'))['email'], 'owner@bricksmela.com');
    final staff = await api.verifyTotp(challenge, '123456');
    expect(staff.isSuperAdmin, isTrue);
    expect(staff.email, 'owner@bricksmela.com');
    expect(tokens.value?.accessToken, 'redacted-accessToken');
    final me = await api.restoreSession();
    expect(me?.name, 'Owner Admin');
    await api.changePassword(current: 'old', next: 'new', totp: '111111');
    expect(_body(server.last('POST', '/me/password')), {
      'currentPassword': 'old',
      'newPassword': 'new',
      'totp': '111111',
    });
    await api.signOut();
    expect(tokens.value, isNull);
    expect(await api.restoreSession(), isNull);
  });

  test('dashboard, costs and moderation', () async {
    final (api, server, _) = _api();
    final d = await api.dashboard();
    expect(d.queueSize, greaterThanOrEqualTo(0));
    expect(d.newUsersByRole.values.fold(0, (a, b) => a + b), greaterThanOrEqualTo(2));

    final month = await api.costs(DateTime(2026, 11));
    expect(month.items.firstWhere((c) => c.item == 'vps').amountPaise, 150000);
    expect(month.totalPaise, greaterThanOrEqualTo(150000));
    expect(server.last('GET', '/costs').uri.queryParameters['month'], '2026-11');
    await api.saveCost(DateTime(2026, 11), 'msg91', amountPaise: 2500, note: 'Bill 12');
    expect(server.last('PUT', '/costs/').uri.path, endsWith('/costs/2026-11/msg91'));

    final queue = await api.moderationQueue();
    expect(queue, hasLength(2));
    final item = queue.first;
    expect(item.listingName, 'Lake View Residency');
    expect(item.publisherName, isNotEmpty);
    expect(item.category, PropertyCategory.flat);
    expect(item.publisherRole, UserRole.owner);

    final c = await api.moderationCase(item.id);
    expect(c.item.id, item.id);
    expect(c.content.name, 'Lake View Residency');
    expect(c.photos, isNotEmpty);
    expect(c.reasonCodes.map((r) => r.code), contains('saleOrRera'));
    expect(c.reasonCodes.every((r) => r.decision != ModerationDecision.approve), isTrue);
    expect(c.declarationName, isNotNull);
    expect(c.declarationHash, hasLength(64));
    expect(c.declarationSignedAt, isNotNull);
    expect(await api.declarationPdfUrl(item.id), startsWith('https://'));
    // A possible duplicate with why it was found, and a document sent for review.
    final dup = c.duplicates.single;
    expect(dup.id, isNotEmpty);
    expect(dup.name, 'Lake View Residency');
    expect(dup.reasons, containsAll(['address', 'name', 'photo']));
    expect(dup.confirmed, isFalse);
    expect(dup.publisherRole, UserRole.owner);
    final doc = c.documents.single;
    expect(doc.isImage, isTrue);
    expect(doc.bytes, greaterThan(0));
    expect(doc.url, contains('signed=get'));
    await api.confirmDuplicate(item.id, dup.id);
    expect(server.last('POST', '/duplicate').uri.path, endsWith('/moderation/listings/${item.id}/duplicate'));
    expect(_body(server.last('POST', '/duplicate')), {'of': dup.id});
    await api.separateDuplicate(item.id);
    expect(server.last('POST', '/separate').uri.path, endsWith('/moderation/listings/${item.id}/separate'));

    await api.decide(item.id, ModerationDecision.reject, reasonCode: 'saleOrRera', message: 'Sale');
    final decided = server.last('POST', '/decision');
    expect(_body(decided), {'decision': 'reject', 'reasonCode': 'saleOrRera', 'message': 'Sale'});
    expect(decided.headers['Idempotency-Key'], isNotNull);
  });

  test('users, tickets and refunds', () async {
    final (api, server, _) = _api();
    final users = await api.users('');
    final tina = users.firstWhere((u) => u.email == 'tina@example.com');
    expect(tina.role, UserRole.tenant);
    expect(tina.status, AccountStatus.active);
    expect(users.firstWhere((u) => u.role == UserRole.owner).listingCount, 1);

    await api.sanction(tina.id, UserSanction.suspend7Days, reason: 'Spam');
    expect(_body(server.last('POST', '/sanction')), containsPair('sanction', 'suspend7Days'));
    expect(_body(server.last('POST', '/sanction')), containsPair('reason', 'Spam'));
    await api.resetSessions(tina.id);
    await api.exportUserData(tina.id);
    expect(server.last('POST', '/data-export').headers['Idempotency-Key'], isNotNull);

    final tickets = await api.tickets();
    expect(tickets.single.userName, 'Tina Paul');
    expect(tickets.single.ticket.category.code, 'payment');
    expect(tickets.single.ticket.category.label, 'Payment / refund');
    expect(tickets.single.ticket.messages, hasLength(2));
    expect(tickets.single.ticket.messages.last.fromStaff, isTrue);
    await api.replyToTicket(tickets.single.ticket.id, 'Done', resolve: true);
    expect(_body(server.last('POST', '/messages')), {'message': 'Done', 'resolve': true});

    final refunds = await api.refunds();
    expect(refunds.single.planCode, 'publisher7');
    expect(refunds.single.amountPaise, greaterThan(0));
    expect(refunds.single.status, 'due');
    await api.approveRefund(refunds.single.id, totp: '222222');
    expect(_body(server.last('POST', '/approve'))['totp'], '222222');
  });

  test('prices, promo codes, settings, staff and audit', () async {
    final (api, server, _) = _api();
    final prices = await api.prices();
    final tenant7 = prices.firstWhere((p) => p.plan.code == 'tenant7');
    expect(tenant7.plan.days, 7);
    expect(tenant7.plan.pricePaise, lessThan(tenant7.plan.shownPaise));
    await api.setPrice('tenant7', pricePaise: 6000, shownPaise: 30000, totp: '333333');
    expect(_body(server.last('POST', '/prices/tenant7')), {'pricePaise': 6000, 'shownPaise': 30000, 'totp': '333333'});

    final promos = await api.promos();
    final monsoon = promos.firstWhere((p) => p.code == 'MONSOON20');
    expect(monsoon.kind, PromoKind.percentOff);
    expect(monsoon.value, 20);
    expect(monsoon.perUserLimit, 1);
    expect(monsoon.paused, isFalse);
    await api.setPromoPaused('MONSOON20', paused: true);
    expect(_body(server.last('PATCH', '/promo/MONSOON20')), {'paused': true});
    // Resuming gives the discount out again: the authenticator code goes with it.
    await api.setPromoPaused('MONSOON20', paused: false, totp: '123456');
    expect(_body(server.last('PATCH', '/promo/MONSOON20')), {'paused': false, 'totp': '123456'});

    final settings = await api.settings();
    expect(settings.length, greaterThan(30));
    final perDay = settings.firstWhere((s) => s.key == 'listings.newPerDay');
    expect(perDay.kind, SettingKind.number);
    expect(perDay.min, isNotNull);
    expect(perDay.max, greaterThan(perDay.min!));
    expect(settings.where((s) => s.kind == SettingKind.toggle), isNotEmpty);
    await api.setSetting('listings.newPerDay', 15, totp: '444444');
    expect(_body(server.last('PATCH', '/settings/')), {'value': 15, 'totp': '444444'});

    final staff = await api.staff();
    expect(staff.map((s) => s.email), containsAll(['owner@bricksmela.com', 'mod@bricksmela.com']));
    final mod = staff.firstWhere((s) => s.email == 'mod@bricksmela.com');
    expect(mod.isSuperAdmin, isFalse);
    expect(mod.can(AdminFeature.moderation, AdminAction.approve), isTrue);
    expect(mod.can(AdminFeature.prices), isFalse);

    final audit = await api.audit('');
    expect(audit, isNotEmpty);
    expect(audit.map((a) => a.action), containsAll(['faq.save', 'promo.save']));
    expect(audit.every((a) => a.staffName.isNotEmpty || a.action.startsWith('user.')), isTrue);
  });

  test('reports, review moderation, searches with no results and scraping blocks', () async {
    final (api, server, _) = _api();
    final reports = await api.reports();
    final listing = reports.firstWhere((r) => r.target == ReportTarget.listing);
    final review = reports.firstWhere((r) => r.target == ReportTarget.review);
    expect(listing.listingName, 'Lake View Residency');
    expect(listing.reasons, {'fake': 1});
    expect(listing.notes, ['Seen elsewhere']);
    expect(listing.reporters, 1);
    expect(listing.underReview, isFalse);
    expect(review.reviewText, 'Rubbish service.');
    expect(review.itemStatus, 'flagged');
    await api.decideReport(
      ReportTarget.listing,
      listing.targetId,
      ReportDecision.actionTaken,
      reasonCode: 'saleOrRera',
      message: 'Sale',
    );
    expect(server.last('POST', '/decision').uri.path, endsWith('/reports/listing/${listing.targetId}/decision'));
    expect(_body(server.last('POST', '/decision')), {
      'decision': 'actionTaken',
      'reasonCode': 'saleOrRera',
      'message': 'Sale',
    });
    await api.decideReport(ReportTarget.review, review.targetId, ReportDecision.dismissed);
    expect(_body(server.last('POST', '/decision')), {'decision': 'dismissed', 'message': ''});

    final reviews = await api.staffReviews();
    final flagged = reviews.single;
    expect(flagged.status, ReviewState.flagged);
    expect(flagged.author, 'Tina P.');
    expect(flagged.stars, 1);
    expect(flagged.reply, 'Sorry to hear that.');
    expect(flagged.replyStatus, ReviewState.visible);
    expect(server.last('GET', '/reviews').uri.queryParameters['status'], 'attention');
    await api.setReviewVisibility(flagged.id, review: ReviewState.hidden, reason: 'Abusive');
    expect(_body(server.last('POST', '/visibility')), {'review': 'hidden', 'reason': 'Abusive'});
    await api.setReviewVisibility(flagged.id, reply: ReviewState.visible, reason: '');
    expect(_body(server.last('POST', '/visibility')), {'reply': 'visible', 'reason': ''});

    final gaps = await api.zeroResults(7);
    expect(gaps.single.placeId, 'pin:700064');
    expect(gaps.single.kind, 'pincode');
    expect(gaps.single.zeroResults, 1);
    expect(gaps.single.withFilters, 1);
    expect(gaps.single.state, 'West Bengal');
    expect(server.last('GET', '/search/zero-results').uri.queryParameters['days'], '7');

    final flags = await api.abuseFlags();
    final account = flags.firstWhere((f) => f.kind == 'account');
    expect(account.email, 'reporter@example.com');
    expect(account.userName, 'Asha Roy');
    expect(account.endpoint, 'search');
    expect(account.blocks, greaterThanOrEqualTo(1));
  });

  test('content: FAQ, legal documents, word lists and localities', () async {
    final (api, server, _) = _api();
    final faq = await api.faq();
    expect(faq.single.question, 'How do refunds work?');
    expect(faq.single.published, isTrue);
    await api.deleteFaq(faq.single.id!);
    expect(server.last('DELETE', '/content/faq/').method, 'DELETE');

    final legal = await api.legalDocs();
    final terms = legal.firstWhere((d) => d.type == LegalDocType.terms);
    expect(terms.title, 'Terms of use');
    expect(terms.sections.first.heading, '1. Use');
    expect(terms.material, isTrue);

    expect(await api.wordList(WordListKind.blocked), containsAll(['for sale', 'resale']));
    await api.saveWordList(WordListKind.abusive, ['idiot']);
    expect(_body(server.last('POST', '/content/word-lists/abusive')), {
      'phrases': ['idiot'],
    });

    final codes = await api.reasonCodes();
    expect(codes.map((c) => c.code), contains('saleOrRera'));
    expect(codes.every((c) => c.label.isNotEmpty && c.decision != ModerationDecision.approve), isTrue);
    await api.saveReasonCodes([codes.first.copyWith(active: false)]);
    final sent = _body(server.last('POST', '/content/reason-codes'))['items'] as List;
    expect(sent.single, {
      'code': codes.first.code,
      'label': codes.first.label,
      'decision': codes.first.decision.name,
      'active': false,
    });

    final categories = await api.ticketCategories();
    expect(categories.map((c) => c.code), containsAll(['payment', 'other']));
    expect(categories.firstWhere((c) => c.isOther).active, isTrue);
    expect(categories.every((c) => TicketCategoryDraft.validCode(c.code) && c.label.isNotEmpty), isTrue);
    await api.saveTicketCategories([
      const TicketCategoryDraft(code: 'safety', label: 'Safety concern'),
      const TicketCategoryDraft(code: 'other', label: 'Other'),
    ]);
    expect(_body(server.last('POST', '/content/ticket-categories')), {
      'items': [
        {'code': 'safety', 'label': 'Safety concern', 'active': true},
        {'code': 'other', 'label': 'Other', 'active': true},
      ],
    });

    final places = await api.localities('salt');
    final saltLake = places.firstWhere((l) => l.name == 'Salt Lake');
    expect(saltLake.pincodes, contains('700091'));
    expect(saltLake.lat, closeTo(22.58, 0.01));
    expect(saltLake.aliases.map((a) => a.alias), contains('Bidhannagar'));
    expect(saltLake.aliases.first.kind, AliasKind.oldName);

    final typed = await api.placeRequests();
    expect(server.last('GET', '/content/place-requests').uri.queryParameters['status'], 'open');
    final sweets = typed.single;
    expect(sweets.name, 'Ganguly Sweets');
    expect(sweets.pincode, '700091');
    expect(sweets.category, 'market');
    expect(sweets.listings, 1);
    expect(sweets.status, PlaceRequestStatus.open);
    await api.decidePlaceRequest(sweets.id, PlaceRequestStatus.dismissed);
    expect(_body(server.last('POST', '/content/place-requests/')), {'status': 'dismissed'});
  });
}
