import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bricksmela/push.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// Stands in for Firebase Cloud Messaging: the test decides the address,
/// whether Google reports it, and which messages arrive.
class _Source implements PushSource {
  _Source({this.launch});

  /// What Google reports after [register]; null when it reports nothing.
  String? address = 'install-1';
  final PushMessage? launch;
  bool fails = false;
  int permissionAsks = 0;
  int registrations = 0;
  final StreamController<String> _registered = StreamController<String>.broadcast();
  final StreamController<PushMessage> _received = StreamController<PushMessage>.broadcast();
  final StreamController<PushMessage> _opened = StreamController<PushMessage>.broadcast();

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    if (fails) throw Exception('Google Play services is missing');
    return true;
  }

  @override
  Future<void> register() async {
    registrations++;
    final reported = address;
    if (reported != null) _registered.add(reported);
  }

  @override
  Stream<String> get registered => _registered.stream;
  @override
  Stream<PushMessage> get received => _received.stream;
  @override
  Stream<PushMessage> get opened => _opened.stream;
  @override
  Future<PushMessage?> launchedBy() async => launch;

  void replaceAddress(String next) => _registered.add(address = next);
  void arrive(PushMessage message) => _received.add(message);
  void tap(PushMessage message) => _opened.add(message);
}

String _at(GoRouter router) => router.state.uri.path;

void main() {
  group('the screen a tapped message opens', () {
    String? to(Map<String, String> data, [UserRole role = UserRole.owner]) => pushLocation(data, role);

    test('follows the type and the record the server names', () {
      expect(to({'type': 'leads', 'leadId': 'lead-1', 'listingId': 'bm-1'}), BmRoutes.lead('lead-1'));
      expect(to({'type': 'leads'}), BmRoutes.leads);
      expect(to({'type': 'savedSearch', 'listingId': 'bm-1', 'savedSearchId': 's1'}, UserRole.tenant), '/l/bm-1');
      expect(to({'type': 'savedSearch'}, UserRole.tenant), BmRoutes.savedSearches);
      expect(to({'type': 'listingStatus', 'listingId': 'bm-1', 'status': 'live'}), BmRoutes.myListings);
      expect(to({'type': 'availability', 'listingId': 'bm-1', 'action': 'confirmAvailable'}), BmRoutes.myListings);
      expect(to({'type': 'reviews', 'listingId': 'bm-1'}), BmRoutes.reviews);
      expect(to({'type': 'support', 'ticketId': 't-1'}), BmRoutes.ticket('t-1'));
      expect(to({'type': 'refunds'}), BmRoutes.invoices);
      expect(to({'screen': 'kyc'}), BmRoutes.account);
    });

    test('opens the plan of the role the message was sent to', () {
      expect(to({'type': 'plan'}, UserRole.tenant), BmRoutes.subscription(PlanAudience.tenant));
      expect(to({'type': 'plan'}, UserRole.owner), BmRoutes.subscription(PlanAudience.publisher));
      expect(to({'type': 'plan', 'orderId': 'o-1'}, UserRole.broker), BmRoutes.subscription(PlanAudience.publisher));
    });

    test('is none for a message about no screen, and an ID is never trusted as a path', () {
      expect(to({}), isNull);
      expect(to({'type': 'support'}), isNull);
      expect(to({'type': 'somethingNew', 'listingId': 'bm-1'}), isNull);
      expect(to({'type': 'leads', 'leadId': '../account'}), '/leads/..%2Faccount');
    });

    test('every tab the mapping can return is switched to, not pushed', () {
      expect(pushTabs, containsAll([BmRoutes.leads, BmRoutes.myListings, BmRoutes.account]));
    });
  });

  group('registration', () {
    late _Source source;
    late List<String> sent;
    late List<String> saved;
    ApiException? refuse;

    PushCoordinator coordinator({String? kept}) => PushCoordinator(
      source: source,
      saved: kept,
      save: saved.add,
      register: (address) async {
        if (refuse != null) throw refuse!;
        sent.add(address);
      },
      onReceived: (_) {},
      onOpened: (_, {required launch}) {},
    )..start();

    setUp(() {
      source = _Source();
      sent = [];
      saved = [];
      refuse = null;
    });

    test('nothing is asked or sent while nobody is signed in', () async {
      final push = coordinator();
      source.replaceAddress('install-2');
      await pumpEventQueue();
      expect(source.permissionAsks, 0);
      expect(sent, isEmpty);
      push.dispose();
    });

    test('a sign-in asks for permission and sends the address once', () async {
      final push = coordinator();
      await push.signedIn();
      await pumpEventQueue();
      expect(source.permissionAsks, 1);
      expect(source.registrations, 1);
      expect(sent, ['install-1']);
      expect(saved, ['install-1']);
      push.dispose();
    });

    test('the kept address is sent when Google reports nothing again', () async {
      source.address = null;
      final push = coordinator(kept: 'install-kept');
      await push.signedIn();
      await pumpEventQueue();
      expect(sent, ['install-kept']);
      expect(saved, isEmpty);
      push.dispose();
    });

    test('a replaced address is sent and kept; the same one is not sent twice', () async {
      final push = coordinator();
      await push.signedIn();
      await pumpEventQueue();
      source.replaceAddress('install-1');
      source.replaceAddress('install-2');
      await pumpEventQueue();
      expect(sent, ['install-1', 'install-2']);
      expect(saved, ['install-1', 'install-2']);
      push.dispose();
    });

    test('the next person to sign in on the phone gets the address for their session', () async {
      final push = coordinator();
      await push.signedIn();
      await pumpEventQueue();
      push.signedOut();
      source.replaceAddress('install-2');
      await pumpEventQueue();
      expect(sent, ['install-1']);
      await push.signedIn();
      await pumpEventQueue();
      expect(sent, ['install-1', 'install-2']);
      push.dispose();
    });

    test('a refused or offline registration is sent again at the next report', () async {
      refuse = const ApiException(ApiErrorCode.network);
      final push = coordinator();
      await push.signedIn();
      await pumpEventQueue();
      expect(sent, isEmpty);
      refuse = null;
      source.replaceAddress('install-1');
      await pumpEventQueue();
      expect(sent, ['install-1']);
      push.dispose();
    });

    test('a phone without Google Play services signs in as usual', () async {
      source.fails = true;
      final push = coordinator();
      await runZonedGuarded(push.signedIn, (_, _) {});
      expect(sent, isEmpty);
      push.dispose();
    });
  });

  group('in the app', () {
    testWidgets('a signed-in owner is registered, and a tapped lead message opens the lead', (tester) async {
      final backend = FakeBackend(role: UserRole.owner);
      final source = _Source();
      final router = await pumpApp(tester, backend, overrides: [pushSourceProvider.overrideWithValue(source)]);
      expect(backend.account.pushTokens, ['install-1']);
      expect(_at(router), BmRoutes.dashboard);

      source.tap(
        const PushMessage(title: 'New lead', data: {'type': 'leads', 'leadId': 'lead-1', 'listingId': 'bm-1'}),
      );
      await settle(tester);
      expect(_at(router), BmRoutes.lead('lead-1'));
      // It opened over the dashboard: Back returns there.
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(_at(router), BmRoutes.dashboard);
    });

    testWidgets('a tap that starts the app opens its screen first; a tab is switched to', (tester) async {
      final backend = FakeBackend(role: UserRole.owner);
      final source = _Source(launch: const PushMessage(data: {'type': 'support', 'ticketId': 't-1'}));
      final router = await pumpApp(tester, backend, overrides: [pushSourceProvider.overrideWithValue(source)]);
      expect(_at(router), BmRoutes.ticket('t-1'));

      source.tap(const PushMessage(data: {'type': 'listingStatus', 'listingId': 'bm-1', 'status': 'live'}));
      await settle(tester);
      expect(_at(router), BmRoutes.myListings);
    });

    testWidgets('a message that arrives while the app is open is shown in the app', (tester) async {
      final source = _Source();
      await pumpApp(
        tester,
        FakeBackend(role: UserRole.tenant),
        overrides: [pushSourceProvider.overrideWithValue(source)],
      );
      source.arrive(const PushMessage(title: 'Plan reminder', body: 'Your plan ends tomorrow.'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('Plan reminder'), findsOneWidget);
      expect(find.textContaining('Your plan ends tomorrow.'), findsOneWidget);
      await settle(tester, 20);
    });

    testWidgets('a guest is never registered, and a tapped message opens nothing private', (tester) async {
      final backend = FakeBackend();
      final source = _Source();
      final router = await pumpApp(tester, backend, overrides: [pushSourceProvider.overrideWithValue(source)]);
      final before = _at(router);
      source.tap(const PushMessage(data: {'type': 'leads', 'leadId': 'lead-1'}));
      await settle(tester);
      expect(source.permissionAsks, 0);
      expect(backend.account.pushTokens, isEmpty);
      expect(_at(router), before);
    });

    testWidgets('a build without a push source starts and registers nothing', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant);
      final router = await pumpApp(tester, backend);
      expect(_at(router), BmRoutes.home);
      expect(backend.account.pushTokens, isEmpty);
    });
  });
}
