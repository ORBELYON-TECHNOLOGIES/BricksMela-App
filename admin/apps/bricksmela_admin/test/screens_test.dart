import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart' show PackageNotices, licencesProvider;
import 'package:bricksmela_admin/api.dart';
import 'package:bricksmela_admin/app.dart';
import 'package:bricksmela_admin/screens_ops.dart' show flagLabel;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers only what these screens ask; any other call fails the test.
class _Api implements AdminApi {
  _Api(this.user);

  final StaffUser user;

  @override
  Future<StaffUser?> restoreSession() async => user;

  @override
  Future<List<PricedPlan>> prices() async => const [
    PricedPlan(
      plan: Plan(
        code: 'tenant7',
        audience: PlanAudience.tenant,
        days: 7,
        shownPaise: 30000,
        pricePaise: 5000,
        priceVersion: 1,
      ),
      playSynced: false,
      playProductId: 'tenant_7_days',
    ),
    PricedPlan(
      plan: Plan(code: 'boost7', audience: PlanAudience.tenant, days: 7, shownPaise: 0, pricePaise: 0, priceVersion: 0),
      playSynced: true,
      active: false,
    ),
  ];

  @override
  Future<List<FaqDraft>> faq() async => const [];

  final List<(String, int?)> savedCosts = [];

  @override
  Future<CostMonth> costs(DateTime month) async => const CostMonth(
    items: [
      CostLine(item: 'vps', amountPaise: 150000, note: 'Invoice 4411'),
      CostLine(item: 'zeptomail'),
      CostLine(item: 'msg91'),
    ],
    totalPaise: 150000,
    previousTotalPaise: 140000,
    usage: {'email': 1234, 'smsOtp': 0, 'smsText': 0},
    photos: 600000,
    privateBytes: 66000000000,
    publicBytes: 1200000000,
  );

  @override
  Future<void> saveCost(DateTime month, String item, {required int? amountPaise, String note = ''}) async =>
      savedCosts.add((item, amountPaise));

  @override
  Future<List<LegalDoc>> legalDocs() async => [
    LegalDoc(
      type: LegalDocType.terms,
      version: 2,
      title: 'Terms of use',
      sections: const [(heading: 'About', body: 'Rent only.')],
      material: true,
      publishedAt: DateTime.utc(2026, 11, 1),
    ),
  ];

  @override
  Future<List<String>> wordList(WordListKind kind) async => kind == WordListKind.blocked ? ['for sale', 'resale'] : [];

  @override
  Future<List<LocalityDraft>> localities(String query) async => const [
    LocalityDraft(
      id: 'l1',
      name: 'Salt Lake',
      city: 'Kolkata',
      state: 'West Bengal',
      pincodes: ['700091'],
      lat: 22.58,
      lng: 88.41,
      aliases: [(alias: 'Bidhannagar', kind: AliasKind.oldName)],
    ),
  ];

  List<ReasonCode> codes = const [
    ReasonCode(code: 'saleOrRera', label: 'Sale / RERA-type property', decision: ModerationDecision.reject),
    ReasonCode(code: 'unclearPhotos', label: 'Unclear photos', decision: ModerationDecision.requestChanges),
    ReasonCode(code: 'oldRule', label: 'Old rule', decision: ModerationDecision.requestChanges, active: false),
  ];
  final List<List<ReasonCode>> savedCodes = [];

  @override
  Future<List<ReasonCode>> reasonCodes() async => codes;

  @override
  Future<void> saveReasonCodes(List<ReasonCode> list) async {
    savedCodes.add(list);
    codes = list;
  }

  List<ReportItem> reportItems = [
    ReportItem(
      target: ReportTarget.listing,
      targetId: 'l9',
      listingId: 'l9',
      listingName: 'Green Meadows Hostel',
      itemStatus: 'suspended',
      underReview: true,
      reporters: 3,
      reasons: const {'fake': 2, 'rented': 1},
      notes: const ['Photos are from another building'],
      firstAt: DateTime.utc(2026, 11, 20),
      lastAt: DateTime.utc(2026, 11, 21),
    ),
    ReportItem(
      target: ReportTarget.review,
      targetId: 'rv1',
      listingId: 'l2',
      listingName: 'Lake View Residency',
      reviewText: 'Rubbish service.',
      itemStatus: 'flagged',
      underReview: false,
      reporters: 1,
      reasons: const {'offensive': 1},
      firstAt: DateTime.utc(2026, 11, 22),
      lastAt: DateTime.utc(2026, 11, 22),
    ),
  ];
  final List<(ReportTarget, String, ReportDecision, String?)> decisions = [];
  final List<(String, ReviewState?, ReviewState?, String)> visibility = [];

  @override
  Future<List<QueueItem>> moderationQueue() async => const [];

  @override
  Future<List<ReportItem>> reports() async => reportItems;

  @override
  Future<void> decideReport(
    ReportTarget target,
    String id,
    ReportDecision decision, {
    String? reasonCode,
    String message = '',
  }) async {
    decisions.add((target, id, decision, reasonCode));
    reportItems = [
      for (final r in reportItems)
        if (r.targetId != id) r,
    ];
  }

  @override
  Future<List<StaffReview>> staffReviews({ReviewFilter filter = ReviewFilter.attention, String query = ''}) async => [
    if (filter == ReviewFilter.attention)
      StaffReview(
        id: 'rv1',
        listingId: 'l2',
        listingName: 'Lake View Residency',
        author: 'Tina P.',
        stars: 1,
        text: 'Rubbish service.',
        status: ReviewState.flagged,
        reply: 'Sorry to hear that.',
        replyStatus: ReviewState.visible,
        createdAt: DateTime.utc(2026, 11, 22),
      ),
  ];

  @override
  Future<void> setReviewVisibility(
    String id, {
    ReviewState? review,
    ReviewState? reply,
    required String reason,
  }) async => visibility.add((id, review, reply, reason));

  @override
  Future<List<ZeroResultPlace>> zeroResults(int days) async => [
    if (days >= 7)
      const ZeroResultPlace(
        placeId: 'po:700064:kankurgachi',
        name: 'Kankurgachi',
        kind: 'area',
        city: 'Kolkata',
        state: 'West Bengal',
        searches: 40,
        zeroResults: 31,
        withFilters: 12,
      ),
  ];

  @override
  Future<List<AbuseFlag>> abuseFlags() async => [
    AbuseFlag(
      kind: 'account',
      userId: 'u1',
      userName: 'Asha Roy',
      email: 'asha@example.com',
      endpoint: 'search',
      blocks: 3,
      firstAt: DateTime.utc(2026, 11, 21),
      lastAt: DateTime.utc(2026, 11, 22),
    ),
    AbuseFlag(
      kind: 'network',
      endpoint: 'details',
      blocks: 1,
      firstAt: DateTime.utc(2026, 11, 22),
      lastAt: DateTime.utc(2026, 11, 22),
    ),
  ];

  @override
  Future<AdminDashboard> dashboard() async => const AdminDashboard(
    newUsersByRole: {'tenant': 12},
    listingsByStatus: {'live': 30},
    revenuePaiseByPlan: {'tenant7': 50000},
    topCities: {'Kolkata': 20},
    queueSize: 2,
    oldestQueueHours: 3,
    activeSubscriptions: 9,
    tagsToday: 4,
    refundsPending: 0,
    errorRatePercent: 0.01,
  );

  List<TicketCategoryDraft> categories = const [
    TicketCategoryDraft(code: 'payment', label: 'Payment / refund'),
    TicketCategoryDraft(code: 'technical', label: 'Technical problem'),
    TicketCategoryDraft(code: 'other', label: 'Other'),
  ];
  final List<List<TicketCategoryDraft>> savedCategories = [];

  @override
  Future<List<TicketCategoryDraft>> ticketCategories() async => categories;

  @override
  Future<void> saveTicketCategories(List<TicketCategoryDraft> list) async {
    savedCategories.add(list);
    categories = list;
  }

  // Moderation case with a possible duplicate and a sent document.
  bool confirmed = false;
  final List<(String, String?)> duplicateCalls = [];

  @override
  Future<ModerationCase> moderationCase(String id) async => ModerationCase(
    item: QueueItem(
      id: id,
      listingName: 'Lake View Residency',
      category: PropertyCategory.flat,
      publisherName: 'Bikash Roy',
      publisherRole: UserRole.broker,
      city: 'Kolkata',
      submittedAt: DateTime.utc(2026, 11, 20, 5),
      flags: const ['duplicateAddress', 'duplicatePhotos'],
    ),
    content: const ListingContent(name: 'Lake View Residency', keyword: 'Salt Lake'),
    photos: const [],
    reasonCodes: const [],
    publisherLive: 0,
    publisherRejected: 0,
    publisherReports: 0,
    duplicates: [
      DuplicateCandidate(
        id: 'other-1',
        name: 'Lake View Residency, Block AB',
        status: 'live',
        publisherRole: UserRole.owner,
        samePublisher: false,
        reasons: const ['address', 'photo'],
        confirmed: confirmed,
      ),
    ],
    documents: [
      CaseDocument(
        id: 'doc-1',
        contentType: 'image/jpeg',
        bytes: 421888,
        uploadedAt: DateTime.utc(2026, 11, 21, 6),
        url: 'https://r2.test/private/documents/x?signed=get',
      ),
    ],
  );

  @override
  Future<void> confirmDuplicate(String id, String of) async {
    duplicateCalls.add((id, of));
    confirmed = true;
  }

  @override
  Future<void> separateDuplicate(String id) async {
    duplicateCalls.add((id, null));
    confirmed = false;
  }

  // Typed nearby places (LIST-10).
  List<PlaceRequest> places = [
    PlaceRequest(
      id: 'p1',
      name: 'Ganguly Sweets',
      pincode: '700091',
      city: 'Kolkata',
      category: 'market',
      status: PlaceRequestStatus.open,
      listings: 3,
      updatedAt: DateTime.utc(2026, 11, 20),
    ),
  ];
  final List<(String, PlaceRequestStatus)> placeDecisions = [];

  @override
  Future<List<PlaceRequest>> placeRequests({PlaceRequestStatus status = PlaceRequestStatus.open}) async => places;

  @override
  Future<void> decidePlaceRequest(String id, PlaceRequestStatus status) async {
    placeDecisions.add((id, status));
    places = [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

const _owner = StaffUser(id: 's1', name: 'Owner Account', email: 'o@b.co', isSuperAdmin: true);

Future<GoRouterHolder> _pump(
  WidgetTester tester,
  _Api api, {
  Size size = const Size(420, 900),
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [adminApiProvider.overrideWithValue(api), ...overrides]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const AdminApp()));
  await tester.pumpAndSettle();
  return GoRouterHolder(container);
}

/// Content sections are a sideways-scrolling row on phones: bring the chip
/// into view, then tap it.
Future<void> openSection(WidgetTester tester, String name) async {
  await tester.ensureVisible(find.text(name));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

class GoRouterHolder {
  GoRouterHolder(this.container);
  final ProviderContainer container;
  void go(String location) => container.read(adminRouterProvider).go(location);
}

void main() {
  testWidgets('a temporary password must be changed before anything else', (tester) async {
    final api = _Api(
      const StaffUser(id: 's2', name: 'New Admin', email: 'n@b.co', isSuperAdmin: false, mustChangePassword: true),
    );
    final app = await _pump(tester, api);
    expect(find.text('Change your password'), findsOneWidget);
    app.go('/dashboard');
    await tester.pumpAndSettle();
    expect(find.text('Change your password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('open-source licences', () {
    final notices = licencesProvider.overrideWith(
      (ref) async => const [
        PackageNotices('alpha_kit', [
          LicenseEntryWithLineBreaks(['alpha_kit'], 'Copyright (c) Alpha Authors\n\nPermission is hereby granted.'),
        ]),
      ],
    );
    const support = StaffUser(
      id: 's4',
      name: 'Asha Rao',
      email: 'a@b.co',
      isSuperAdmin: false,
      permissions: {
        AdminFeature.tickets: {AdminAction.view},
      },
    );

    for (final staff in [_owner, support]) {
      testWidgets('on a phone the More tab opens them: ${staff.name}', (tester) async {
        await _pump(tester, _Api(staff), overrides: [notices]);
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        // The same sheet holds the password and sign-out rows for everyone.
        expect(find.text('Sign out'), findsOneWidget);
        await tester.tap(find.text('Open-source licences'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Government Open Data Licence - India'), findsOneWidget);
        expect(find.text('1 licence'), findsOneWidget);
        await tester.tap(find.text('alpha_kit'));
        await tester.pumpAndSettle();
        expect(find.text('Copyright (c) Alpha Authors'), findsOneWidget);
        expect(find.text('Permission is hereby granted.'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('alpha_kit'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('on a wide screen the side rail opens them', (tester) async {
      await _pump(tester, _Api(_owner), size: const Size(1366, 800), overrides: [notices]);
      await tester.tap(find.byTooltip('Open-source licences'));
      await tester.pumpAndSettle();
      expect(find.text('alpha_kit'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an address for a package that is not in the app shows a clear message', (tester) async {
      final app = await _pump(tester, _Api(_owner), overrides: [notices]);
      app.go(AdminRoutes.licence('nope'));
      await tester.pumpAndSettle();
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a mistyped or old address shows a clear page with a way back, never a crash', (tester) async {
    final app = await _pump(tester, _Api(_owner));
    for (final path in ['/nope', '/dashboard/nope', '/moderationx', '/moderation/a/b']) {
      app.go(path);
      await tester.pumpAndSettle();
      expect(find.text('Page not found'), findsOneWidget, reason: path);
      expect(tester.takeException(), isNull, reason: path);
    }
    await tester.tap(find.text('Open the panel'));
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android back: inside a section, to its list, to the dashboard, then out of the app', (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var exits = 0;
    bool? appHandlesBack;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exits++;
      if (call.method == 'SystemNavigator.setFrameworkHandlesBack') appHandlesBack = call.arguments as bool;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final app = await _pump(tester, _Api(_owner));
    String at() => app.container.read(adminRouterProvider).state.uri.path;
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    app.go('/moderation/l-2');
    await tester.pumpAndSettle();
    await back();
    expect(at(), '/moderation');
    // Predictive back must know beforehand that the app takes this Back.
    expect(appHandlesBack, isTrue);
    await back();
    expect(at(), '/dashboard');
    for (final section in ['/users', '/prices', '/audit']) {
      app.go(section);
      await tester.pumpAndSettle();
      expect(appHandlesBack, isTrue, reason: section);
      await back();
      expect(at(), '/dashboard', reason: section);
    }
    app.go('/dashboard/costs');
    await tester.pumpAndSettle();
    await back();
    expect(at(), '/dashboard');
    expect(exits, 0);
    expect(appHandlesBack, isFalse);
    await back();
    expect(exits, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('prices show store products and Play matching', (tester) async {
    final app = await _pump(tester, _Api(_owner));
    app.go('/prices');
    await tester.pumpAndSettle();
    expect(find.text('tenant_7_days'), findsOneWidget);
    expect(find.text('Not set up'), findsWidgets);
    expect(find.text('Mark Play price updated'), findsOneWidget);
    expect(find.text('Inactive until priced'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(320, 640), Size(1280, 800)]) {
    testWidgets('monthly costs (COST-01) at ${size.width.toInt()} wide', (tester) async {
      final api = _Api(_owner);
      final app = await _pump(tester, api, size: size);
      app.go('/dashboard/costs');
      await tester.pumpAndSettle();
      expect(find.text('Monthly costs'), findsOneWidget);
      expect(find.text('VPS'), findsOneWidget);
      expect(find.textContaining('Invoice 4411'), findsOneWidget);
      expect(find.text('Not entered'), findsNWidgets(2));
      expect(find.textContaining('1,234 emails sent'), findsOneWidget);
      // A cost is entered from its invoice.
      await tester.ensureVisible(find.text('ZeptoMail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ZeptoMail'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '250');
      await tester.ensureVisible(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(api.savedCosts, [('zeptomail', 25000)]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('content sections at ${size.width.toInt()} wide', (tester) async {
      final app = await _pump(tester, _Api(_owner), size: size);
      app.go('/content');
      await tester.pumpAndSettle();
      await openSection(tester, 'Legal documents');
      expect(find.text('Terms of use'), findsWidgets);
      expect(find.textContaining('Version 2'), findsOneWidget);
      await openSection(tester, 'Word lists');
      expect(find.text('2 phrases'), findsOneWidget);
      expect(find.text('No phrases'), findsOneWidget);
      await openSection(tester, 'Localities');
      expect(find.text('Salt Lake'), findsOneWidget);
      expect(find.text('Bidhannagar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('reports are decided and reviews moderated at ${size.width.toInt()} wide', (tester) async {
      final api = _Api(_owner);
      final app = await _pump(tester, api, size: size);
      app.go('/moderation');
      await tester.pumpAndSettle();
      await openSection(tester, 'Reports');
      // An item hidden automatically by several reports leads, with its reasons.
      expect(find.text('Hidden until you decide'), findsOneWidget);
      expect(find.text('3 reporters'), findsOneWidget);
      expect(find.textContaining('Fake × 2'), findsOneWidget);
      expect(find.textContaining('Photos are from another building'), findsOneWidget);

      // Taking action on a listing needs a rejection reason code.
      await tester.tap(find.text('Take action').first);
      await tester.pumpAndSettle();
      expect(find.text('Reject this listing'), findsOneWidget);
      await tester.ensureVisible(find.text('Sale / RERA-type property'));
      await tester.tap(find.text('Sale / RERA-type property'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Take action').last);
      await tester.tap(find.text('Take action').last);
      await tester.pumpAndSettle();
      expect(api.decisions.single, (ReportTarget.listing, 'l9', ReportDecision.actionTaken, 'saleOrRera'));
      expect(find.text('Green Meadows Hostel'), findsNothing);

      // Dismissing a review report after confirming.
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dismiss').last);
      await tester.pumpAndSettle();
      expect(api.decisions.last, (ReportTarget.review, 'rv1', ReportDecision.dismissed, null));
      expect(find.text('No open reports'), findsOneWidget);

      // Reviews: the flagged one needs attention; hiding it asks for a reason.
      // The "decided" toast floats over the foot of the list for 4 seconds;
      // let it go, as a moderator would, before using what is under it.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await openSection(tester, 'Reviews');
      expect(find.text('Needs attention'), findsOneWidget);
      expect(find.text('Flagged'), findsOneWidget);
      await tester.ensureVisible(find.text('Hide review'));
      await tester.tap(find.text('Hide review'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Abusive words');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(api.visibility.single, ('rv1', ReviewState.hidden, null, 'Abusive words'));
      await tester.ensureVisible(find.text('Hide reply'));
      await tester.tap(find.text('Hide reply'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(api.visibility.last, ('rv1', null, ReviewState.hidden, ''));
      await openSection(tester, 'Hidden');
      expect(find.text('No reviews here.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('searches with no results and scraping blocks at ${size.width.toInt()} wide', (tester) async {
      final app = await _pump(tester, _Api(_owner), size: size);
      app.go('/dashboard');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Searches with no results'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Searches with no results'));
      await tester.pumpAndSettle();
      expect(find.text('Kankurgachi'), findsOneWidget);
      expect(find.text('31 of 40 searches found nothing'), findsOneWidget);
      expect(find.text('12 of them with filters applied'), findsOneWidget);
      await openSection(tester, 'Last day');
      expect(find.text('No empty searches'), findsOneWidget);

      app.go('/dashboard/traffic');
      await tester.pumpAndSettle();
      expect(find.text('Blocked scraping'), findsWidgets);
      expect(find.text('Asha Roy'), findsOneWidget);
      expect(find.text('asha@example.com'), findsOneWidget);
      expect(find.textContaining('Blocked 3 times'), findsOneWidget);
      expect(find.textContaining('Listing details'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ticket categories are edited without a release at ${size.width.toInt()} wide', (tester) async {
      final api = _Api(_owner);
      final app = await _pump(tester, api, size: size);
      app.go('/content');
      await tester.pumpAndSettle();
      await openSection(tester, 'Ticket categories');
      expect(find.text('Payment / refund'), findsOneWidget);
      expect(find.text('technical'), findsOneWidget);

      // A new category: the code is checked before saving.
      await tester.tap(find.text('New category'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      Future<void> save() async {
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
      }

      await tester.enterText(fields.at(0), 'Billing');
      await tester.enterText(fields.at(1), 'Billing question');
      await save();
      expect(find.textContaining('Start with a small letter'), findsOneWidget);
      await tester.enterText(fields.at(0), 'payment');
      await save();
      expect(find.text('This code already exists.'), findsOneWidget);
      await tester.enterText(fields.at(0), 'billingQuestion');
      await save();
      expect(api.savedCategories.single.map((c) => c.code), ['payment', 'technical', 'other', 'billingQuestion']);
      expect(api.savedCategories.single.last.label, 'Billing question');

      // Other cannot be switched off: emailed tickets use it.
      final other = find.ancestor(of: find.text('Other'), matching: find.byType(Row)).first;
      await tester.ensureVisible(find.descendant(of: other, matching: find.text('Edit')));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: other, matching: find.text('Edit')));
      await tester.pumpAndSettle();
      expect(find.text('Always offered: emailed tickets use it.'), findsOneWidget);
      await tester.tap(find.text('Offered in the app'));
      await tester.pumpAndSettle();
      await save();
      expect(api.savedCategories.last.firstWhere((c) => c.code == 'other').active, isTrue);

      // Another category can be switched off; it stays listed as Inactive.
      final technical = find.ancestor(of: find.text('Technical problem'), matching: find.byType(Row)).first;
      await tester.tap(find.descendant(of: technical, matching: find.text('Edit')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Offered in the app'));
      await tester.pumpAndSettle();
      await save();
      expect(api.savedCategories.last.firstWhere((c) => c.code == 'technical').active, isFalse);
      expect(find.text('Inactive'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('reason codes are edited without a release at ${size.width.toInt()} wide', (tester) async {
      final api = _Api(_owner);
      final app = await _pump(tester, api, size: size);
      app.go('/content');
      await tester.pumpAndSettle();
      await openSection(tester, 'Reason codes');
      // Grouped by decision; an inactive code is marked.
      Future<void> reveal(Finder f) => tester.scrollUntilVisible(f, 120, scrollable: find.byType(Scrollable).last);
      expect(find.text('Request changes'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
      await reveal(find.text('Sale / RERA-type property'));
      expect(find.text('Reject'), findsOneWidget);

      // A new code: the format and duplicates are checked before saving.
      await tester.tap(find.text('New reason code'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '9 bad code');
      await tester.enterText(fields.at(1), 'Duplicate of another listing');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Start with a letter'), findsOneWidget);
      await tester.enterText(fields.at(0), 'SALEORRERA');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('This code already exists.'), findsOneWidget);
      expect(api.savedCodes, isEmpty);
      await tester.enterText(fields.at(0), 'duplicateListing');
      await tester.ensureVisible(find.text('Reject').last);
      await tester.tap(find.text('Reject').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(api.savedCodes, hasLength(1));
      final saved = api.savedCodes.single;
      expect(saved.map((c) => c.code), ['saleOrRera', 'unclearPhotos', 'oldRule', 'duplicateListing']);
      expect(saved.last.decision, ModerationDecision.reject);
      expect(saved.last.label, 'Duplicate of another listing');
      await reveal(find.text('Duplicate of another listing'));
      expect(find.text('Duplicate of another listing'), findsOneWidget);

      // Editing keeps the code and its place; it can be switched off.
      final sale = find.ancestor(of: find.text('Sale / RERA-type property'), matching: find.byType(Row)).first;
      await reveal(find.descendant(of: sale, matching: find.text('Edit')));
      // Past the floating button (the list leaves room below its last row).
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -160));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: sale, matching: find.text('Edit')));
      await tester.pumpAndSettle();
      expect(find.text('saleOrRera'), findsWidgets);
      await reveal(find.text('Offered to moderators'));
      await tester.tap(find.text('Offered to moderators'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final edited = api.savedCodes.last;
      expect(edited.map((c) => c.code), ['saleOrRera', 'unclearPhotos', 'oldRule', 'duplicateListing']);
      expect(edited.first.active, isFalse);
      expect(edited.skip(1).map((c) => c.active), [true, false, true]);
      await reveal(find.text('Sale / RERA-type property'));
      expect(find.descendant(of: sale, matching: find.text('Inactive')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in const [Size(320, 640), Size(1280, 800)]) {
    testWidgets('duplicates are confirmed and separated, documents listed, at ${size.width.toInt()} wide', (
      tester,
    ) async {
      final api = _Api(_owner);
      final app = await _pump(tester, api, size: size);
      app.go('/moderation/l-2');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Same property'));
      await tester.pumpAndSettle();
      expect(find.text('Lake View Residency, Block AB'), findsOneWidget);
      expect(find.text('Same address'), findsOneWidget);
      expect(find.text('Same photo'), findsOneWidget);
      await tester.tap(find.text('Same property'));
      await tester.pumpAndSettle();
      expect(api.duplicateCalls, [('l-2', 'other-1')]);
      expect(find.text('Confirmed: same property'), findsOneWidget);
      await tester.ensureVisible(find.text('Separate'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Separate'));
      await tester.pumpAndSettle();
      expect(api.duplicateCalls.last, ('l-2', null));
      await tester.ensureVisible(find.text('Document 1'));
      await tester.pumpAndSettle();
      expect(find.textContaining('412 KB'), findsOneWidget);
      expect(find.textContaining('Links work for 10 minutes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('typed nearby places are curated at ${size.width.toInt()} wide (LIST-10)', (tester) async {
      final api = _Api(_owner);
      final app = await _pump(tester, api, size: size);
      app.go('/content');
      await tester.pumpAndSettle();
      await openSection(tester, 'Typed places');
      expect(find.text('Ganguly Sweets'), findsOneWidget);
      expect(find.text('Typed in 3 listings'), findsOneWidget);
      expect(find.textContaining('700091, Kolkata'), findsOneWidget);
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(api.placeDecisions, [('p1', PlaceRequestStatus.dismissed)]);
      expect(find.text('Nothing to curate'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('moderation flag codes are shown as words', () {
    expect(flagLabel('photoSafetyPending'), 'Photo safety pending');
    expect(flagLabel('duplicateAddress'), 'Duplicate address');
    expect(flagLabel('duplicate_photos'), 'Duplicate photos');
    expect(flagLabel(''), '');
  });
}
