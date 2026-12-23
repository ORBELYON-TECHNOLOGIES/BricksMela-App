import 'package:bm_api/bm_api.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester, 4);
}

void main() {
  setUpAll(loadBrandFonts);

  group('free preview (BR-10, ACCESS-01)', () {
    testWidgets('a guest sees the preview and an Unlock action, and nothing private', (tester) async {
      final router = await pumpApp(tester, FakeBackend());
      router.go('/l/bm-1');
      await settle(tester);
      expect(find.text('Unlock everything'), findsOneWidget);
      expect(find.text('+4 photos'), findsOneWidget);
      // No contact or Tag actions, and no address, for a free viewer.
      expect(find.text('Show number'), findsNothing);
      expect(find.text('I am interested'), findsNothing);
      expect(find.textContaining('700091'), findsNothing);
    });

    testWidgets('an owner opening a shared link sees the preview only, with no way to buy a tenant plan', (
      tester,
    ) async {
      final router = await pumpApp(tester, FakeBackend(role: UserRole.owner));
      router.go('/l/bm-1');
      await settle(tester);
      expect(find.text('Unlock everything'), findsNothing);
      expect(find.text('Show number'), findsNothing);
      expect(find.textContaining('Owners and brokers see the free preview only'), findsOneWidget);
    });
  });

  testWidgets('a removed listing says so, with no pointless Try again; Close leaves (WEB-02)', (tester) async {
    final router = await pumpApp(tester, FakeBackend(role: UserRole.tenant));
    router.go('/l/bm-gone');
    await settle(tester);
    expect(find.text('This listing is no longer available.'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await _tap(tester, find.text('Close'));
    expect(router.routerDelegate.currentConfiguration.uri.path, '/home');
  });

  testWidgets('when another device ends the session, the user is told and sent to sign in (AUTH-05)', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant);
    final router = await pumpApp(tester, backend);
    // Saved searches need an account (Favourites stays open to guests).
    router.go('/saved-searches');
    await settle(tester);
    backend.sessionEnded.add(null);
    await settle(tester);
    expect(find.text('You have been signed out. Please sign in again.'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/sign-in');
    // Let the notice time out so no timer outlives the test.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the review preview shows the description without contact details (5.1)', (tester) async {
    final backend = FakeBackend(role: UserRole.owner)..givePublisherPlan();
    backend.publisher.descriptionOverride = 'Bright rooms. Call 98300 12345 or mail me@example.com today.';
    final router = await pumpApp(tester, backend, size: const Size(420, 900));
    router.go('/post/bm-3');
    await settle(tester);
    await _tap(tester, find.text('Review and sign'));
    expect(find.text('Review your listing'), findsOneWidget);
    expect(find.textContaining('98300'), findsNothing);
    expect(find.textContaining('@example.com'), findsNothing);
    expect(find.textContaining('Bright rooms.'), findsOneWidget);
  });

  group('Tag (J4, TAG-01, TAG-02)', () {
    testWidgets('nothing is shared until a contact method and consent are given', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant)..subscribe();
      final router = await pumpApp(tester, backend);
      router.go('/l/bm-1');
      await settle(tester);

      await _tap(tester, find.text('I am interested'));
      expect(find.text('Share your interest'), findsOneWidget);
      // The sheet says exactly what will be shared.
      expect(find.text('Your name: Sumita Bhattacharya'), findsOneWidget);

      await _tap(tester, find.text('Send my interest'));
      expect(find.text('Choose at least one way to be contacted.'), findsOneWidget);
      expect(backend.listings.tagRequests, isEmpty);

      await _tap(tester, find.widgetWithText(BmChip, 'WhatsApp'));
      await _tap(tester, find.text('Send my interest'));
      // Still no consent: nothing sent.
      expect(backend.listings.tagRequests, isEmpty);
    });

    testWidgets('confirming sends one lead with exactly what was chosen; cancelling shares nothing', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant)..subscribe();
      final router = await pumpApp(tester, backend);
      router.go('/l/bm-1');
      await settle(tester);

      // Cancel first: nothing is shared.
      await _tap(tester, find.text('I am interested'));
      await _tap(tester, find.text('Cancel'));
      expect(backend.listings.tagRequests, isEmpty);

      await _tap(tester, find.text('I am interested'));
      await _tap(tester, find.widgetWithText(BmChip, 'WhatsApp'));
      await _tap(tester, find.text('I agree to share these details with the publisher of this listing.'));
      await _tap(tester, find.text('Send my interest'));

      expect(backend.listings.tagRequests, hasLength(1));
      final request = backend.listings.tagRequests.single;
      expect(request.shareWhatsApp, isTrue);
      expect(request.shareCall, isFalse);
      expect(request.idempotencyKey, isNotEmpty);
      // The listing now shows the Tag as sent.
      expect(find.text('Interest sent'), findsOneWidget);
    });

    testWidgets('a retry of the same form keeps its key; a changed form, or a refused key, gets a new one', (
      tester,
    ) async {
      final backend = FakeBackend(role: UserRole.tenant)..subscribe();
      final router = await pumpApp(tester, backend);
      router.go('/l/bm-1');
      await settle(tester);
      final sent = backend.listings.tagRequests;
      Future<void> send(ApiErrorCode refusedWith, {String? says}) async {
        backend.listings.refuseNextTag = ApiException(refusedWith);
        await _tap(tester, find.text('Send my interest'));
        if (says != null) expect(find.text(says), findsOneWidget);
        // Let the error toast leave, so it never covers the button.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }

      await _tap(tester, find.text('I am interested'));
      await _tap(tester, find.widgetWithText(BmChip, 'WhatsApp'));
      await _tap(tester, find.text('I agree to share these details with the publisher of this listing.'));

      // The same form sent twice: one key, so the server can only make one lead.
      await send(ApiErrorCode.network);
      await send(ApiErrorCode.network);
      expect(sent, hasLength(2));
      expect(sent[1].idempotencyKey, sent[0].idempotencyKey);

      // The form changed: a new request, so a new key.
      await _tap(tester, find.widgetWithText(BmChip, 'Call'));
      await send(
        ApiErrorCode.conflict,
        says: 'This request was already sent with different details. Please start it again.',
      );
      expect(sent[2].shareCall, isTrue);
      expect(sent[2].idempotencyKey, isNot(sent[1].idempotencyKey));
      // The server refused that key as already used with other details: the
      // sheet says so and stays open, and the next try is a new request.
      expect(find.text('Share your interest'), findsOneWidget);
      await _tap(tester, find.text('Send my interest'));
      expect(sent, hasLength(4));
      expect(sent[3].idempotencyKey, isNot(sent[2].idempotencyKey));
      expect(find.text('Interest sent'), findsOneWidget);
    });

    testWidgets('a tenant without a verified number is asked to verify before anything is shared (BR-33)', (
      tester,
    ) async {
      final backend = FakeBackend(role: UserRole.tenant, verified: false)..subscribe();
      final router = await pumpApp(tester, backend);
      router.go('/l/bm-1');
      await settle(tester);

      await _tap(tester, find.text('I am interested'));
      await _tap(tester, find.widgetWithText(BmChip, 'Call'));
      await _tap(tester, find.text('I agree to share these details with the publisher of this listing.'));
      await _tap(tester, find.text('Send my interest'));

      expect(find.text('Verify your WhatsApp number'), findsOneWidget);
      expect(backend.listings.tagRequests, isEmpty);
    });
  });

  testWidgets('Show number reveals the verified number with Call and WhatsApp (ACCESS-03)', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant)..subscribe();
    final router = await pumpApp(tester, backend);
    router.go('/l/bm-1');
    await settle(tester);
    expect(find.textContaining('9830012345'), findsNothing);

    await _tap(tester, find.text('Show number'));
    expect(backend.listings.reveals, ['bm-1']);
    expect(find.text('+91 9830012345'), findsOneWidget);
    expect(find.text('Best time to call: Call 9 am to 8 pm'), findsOneWidget);
    expect(find.text('39 number views left today'), findsOneWidget);
  });

  testWidgets('with a separate calling number, Show number gives it for calls and the WhatsApp number too (AUTH-04)', (
    tester,
  ) async {
    final backend = FakeBackend(role: UserRole.tenant)..subscribe();
    backend.listings.contact = const RevealedContact(phone: '9811122233', whatsapp: '9830012345');
    final router = await pumpApp(tester, backend);
    router.go('/l/bm-1');
    await settle(tester);
    await _tap(tester, find.text('Show number'));
    expect(find.text('+91 9811122233'), findsOneWidget);
    expect(find.text('WhatsApp: +91 9830012345'), findsOneWidget);
  });

  group('SMS codes (AUTH-04, code ready)', () {
    testWidgets('sign-in by phone is hidden while SMS is switched off', (tester) async {
      final router = await pumpApp(tester, FakeBackend());
      router.go('/sign-in');
      await settle(tester);
      expect(find.text('Sign in with your phone number'), findsNothing);
    });

    testWidgets('switched on: a code to a verified number signs in', (tester) async {
      final backend = FakeBackend();
      backend.account.appConfig = const AppConfig(smsOtpEnabled: true);
      final router = await pumpApp(tester, backend);
      router.go('/sign-in');
      await settle(tester);
      await _tap(tester, find.text('Sign in with your phone number'));
      expect(find.text('Sign in with your phone'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '9830012345');
      await _tap(tester, find.text('Send code by SMS'));
      expect(find.textContaining('If +91 9830012345 is verified on a BricksMela account'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '123456');
      await settle(tester);
      expect(backend.auth.user, isNotNull);
    });

    testWidgets('the profile offers a calling number only while SMS is on', (tester) async {
      final off = FakeBackend(role: UserRole.owner);
      var router = await pumpApp(tester, off);
      router.go('/account/profile');
      await settle(tester);
      expect(find.text('Calling number'), findsNothing);

      final on = FakeBackend(role: UserRole.owner);
      on.account.appConfig = const AppConfig(smsOtpEnabled: true);
      router = await pumpApp(tester, on);
      router.go('/account/profile');
      await settle(tester);
      expect(find.text('Calling number'), findsOneWidget);
      expect(find.text('Calls go to your WhatsApp number'), findsOneWidget);
    });
  });

  group('e-KYC (MOD-05, code ready)', () {
    testWidgets('a subscriber sees the Verified ID badge of a verified publisher', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant)..subscribe();
      final router = await pumpApp(tester, backend);
      router.go('/l/bm-1');
      await settle(tester);
      expect(find.text('Verified ID'), findsOneWidget);
    });

    testWidgets('publishers verify through DigiLocker only while it is switched on', (tester) async {
      final off = FakeBackend(role: UserRole.owner);
      var router = await pumpApp(tester, off);
      router.go('/account/profile');
      await settle(tester);
      expect(find.text('ID verification'), findsNothing);

      final on = FakeBackend(role: UserRole.owner);
      on.account.appConfig = const AppConfig(ekycEnabled: true);
      router = await pumpApp(tester, on);
      router.go('/account/profile');
      await settle(tester);
      expect(find.text('Not verified'), findsOneWidget);
      await _tap(tester, find.text('Verify'));
      await _tap(tester, find.text('Open DigiLocker'));
      expect(on.launcher.opened, [Uri.parse('https://digilocker.test/login/1')]);
      await _tap(tester, find.text('I have finished in DigiLocker'));
      expect(on.auth.kycCalls, ['start', 'check']);
      expect(find.text('Your ID is verified.'), findsOneWidget);
    });

    testWidgets('a name that differs from the Aadhaar is explained, not verified', (tester) async {
      final backend = FakeBackend(role: UserRole.owner);
      backend.account.appConfig = const AppConfig(ekycEnabled: true);
      backend.auth.kycResult = KycStatus.nameMismatch;
      final router = await pumpApp(tester, backend);
      router.go('/account/profile');
      await settle(tester);
      await _tap(tester, find.text('Verify'));
      await _tap(tester, find.text('Open DigiLocker'));
      await _tap(tester, find.text('I have finished in DigiLocker'));
      expect(find.textContaining('does not match your account name'), findsOneWidget);
      expect(find.text('Open DigiLocker'), findsOneWidget);
    });

    testWidgets('tenants are never offered ID verification', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant);
      backend.account.appConfig = const AppConfig(ekycEnabled: true);
      final router = await pumpApp(tester, backend);
      router.go('/account/profile');
      await settle(tester);
      expect(find.text('ID verification'), findsNothing);
    });
  });

  group('sign-up (J1)', () {
    testWidgets('needs a full name, a valid email, the 18+ confirmation and the terms', (tester) async {
      final backend = FakeBackend();
      final router = await pumpApp(tester, backend);
      router.go('/sign-up/owner');
      await settle(tester);

      await _tap(tester, find.text('Continue'));
      expect(find.text('Enter your first and last name.'), findsOneWidget);
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.text('Please confirm both statements to continue.'), findsOneWidget);
      expect(backend.auth.signUps, isEmpty);
    });

    testWidgets('promotional consent is never pre-ticked; the code step follows a valid form', (tester) async {
      final backend = FakeBackend();
      final router = await pumpApp(tester, backend);
      router.go('/sign-up/broker');
      await settle(tester);

      await tester.enterText(find.byType(TextFormField).at(0), 'Rohit Sharma');
      await tester.enterText(find.byType(TextFormField).at(1), 'rohit@example.com');
      await _tap(tester, find.text('I confirm that I am 18 years of age or older.'));
      await _tap(tester, find.text('I accept the Terms of use and the Privacy notice.'));
      await _tap(tester, find.text('Continue'));

      final request = backend.auth.signUps.single;
      expect(request.role, UserRole.broker);
      expect(request.fullName, 'Rohit Sharma');
      expect(request.ageConfirmed && request.termsAccepted, isTrue);
      expect(request.promoConsent, isFalse);
      expect(request.password, isNull);
      expect(find.text('Enter the 6-digit code'), findsOneWidget);
      // Let the resend countdown finish so no timer outlives the test.
      await tester.pump(const Duration(seconds: 61));
    });
  });

  group('posting (J5)', () {
    testWidgets('an incomplete listing cannot go to review; the first missing section is opened', (tester) async {
      final backend = FakeBackend(role: UserRole.owner);
      final router = await pumpApp(tester, backend);
      router.go('/post');
      await settle(tester);

      await _tap(tester, find.text('Review and sign'));
      expect(find.text('Complete section 1: Identity and address'), findsOneWidget);
      expect(find.text('Choose the property type.'), findsOneWidget);
      expect(find.text('Review your listing'), findsNothing);
      expect(backend.publisher.submissions, isEmpty);
    });

    testWidgets('a draft is saved automatically while typing', (tester) async {
      final backend = FakeBackend(role: UserRole.owner);
      final router = await pumpApp(tester, backend);
      router.go('/post');
      await settle(tester);

      await tester.enterText(find.byType(TextFormField).first, 'Lakeview Residency');
      // Autosave waits briefly after the last keystroke.
      await tester.pump(const Duration(milliseconds: 1500));
      await settle(tester, 2);
      expect(backend.publisher.saves, isNotEmpty);
      expect(backend.publisher.saves.last.name, 'Lakeview Residency');
      expect(find.text('Draft saved'), findsOneWidget);
    });

    testWidgets('submission needs the matching name, a drawn signature and agreement (DECL-01)', (tester) async {
      final backend = FakeBackend(role: UserRole.owner)..givePublisherPlan();
      final router = await pumpApp(tester, backend, size: const Size(420, 900));
      router.go('/post/bm-3');
      await settle(tester);

      await _tap(tester, find.text('Review and sign'));
      expect(find.text('Review your listing'), findsOneWidget);
      await _tap(tester, find.text('Continue to declaration'));
      expect(find.text('Property Listing Declaration'), findsOneWidget);

      // Nothing filled in: blocked, with each reason shown.
      await _tap(tester, find.text('Sign and submit'));
      expect(find.text('This does not match the name on your account.'), findsOneWidget);
      expect(find.text('Please draw your signature.'), findsOneWidget);
      expect(find.text('Please tick to agree.'), findsOneWidget);
      expect(backend.publisher.submissions, isEmpty);

      // A different name is still blocked.
      await tester.enterText(find.byType(TextFormField).first, 'Someone Else');
      await _tap(tester, find.text('Sign and submit'));
      expect(backend.publisher.submissions, isEmpty);

      // The account name (any capitals or spacing), a signature and the tick.
      await tester.enterText(find.byType(TextFormField).first, '  sumita   BHATTACHARYA ');
      final pad = find.byType(SignaturePad);
      await tester.ensureVisible(pad);
      await tester.pump();
      await tester.dragFrom(tester.getCenter(pad) - const Offset(60, 0), const Offset(120, 24));
      await tester.pump();
      await _tap(tester, find.text('I agree to this declaration'));
      await _tap(tester, find.text('Sign and submit'));
      // Encoding the signature as PNG is real engine work, outside fake time.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
      await settle(tester, 4);

      final signature = backend.publisher.submissions.single;
      expect(signature.agreed, isTrue);
      expect(signature.declarationVersion, 1);
      expect(signature.signaturePng, isNotEmpty);
      expect(find.text('Listing submitted'), findsOneWidget);
    });
  });

  testWidgets('checkout shows price, GST and total before payment; a cancelled payment charges nothing (J3)', (
    tester,
  ) async {
    final backend = FakeBackend(role: UserRole.tenant);
    final router = await pumpApp(tester, backend, size: const Size(420, 900));
    router.go('/plans/tenant');
    await settle(tester);

    expect(find.text('₹59 for 7 days, incl. GST'), findsOneWidget);
    expect(find.text('₹50 + ₹9 GST'), findsOneWidget);
    expect(find.text('Reference price ₹354'), findsOneWidget);
    expect(find.text('Pay ₹59'), findsOneWidget);

    await _tap(tester, find.text('Pay ₹59'));
    // Google Play is selected first: no billing PIN code and no promo are sent.
    final order = backend.billing.orders.single;
    expect(order.channel, PaymentChannel.googlePlay);
    expect(order.billingPincode, isNull);
    expect(order.autoRenew, isFalse);
    expect(find.text('Payment cancelled. You have not been charged.'), findsOneWidget);
  });

  testWidgets('an online payment that needs a WhatsApp number asks to verify it first', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant, verified: false);
    backend.billing.refuseNextOnline = const ApiException(ApiErrorCode.numberNotVerified);
    final router = await pumpApp(tester, backend, size: const Size(420, 900));
    router.go('/plans/tenant');
    await settle(tester);

    await _tap(tester, find.text('UPI, cards, net banking, wallets'));
    await tester.enterText(
      find.descendant(of: find.widgetWithText(BmTextField, 'Billing PIN code'), matching: find.byType(TextField)),
      '700091',
    );
    await _tap(tester, find.text('Pay ₹59'));

    final order = backend.billing.orders.single;
    expect(order.channel, PaymentChannel.online);
    expect(order.gateways, ['cashfree', 'razorpay']);
    expect(find.text('Verify your WhatsApp number'), findsOneWidget);
  });

  testWidgets('paying again after changing the billing PIN code or GSTIN is a new order, not the old key', (
    tester,
  ) async {
    final backend = FakeBackend(role: UserRole.tenant);
    final router = await pumpApp(tester, backend, size: const Size(420, 900));
    router.go('/plans/tenant');
    await settle(tester);
    final orders = backend.billing.orders;
    Finder field(String label) =>
        find.descendant(of: find.widgetWithText(BmTextField, label), matching: find.byType(TextField));
    Future<void> pay(ApiErrorCode refusedWith) async {
      backend.billing.refuseNextOnline = ApiException(refusedWith);
      await tester.ensureVisible(find.text('Pay ₹59'));
      await _tap(tester, find.text('Pay ₹59'));
    }

    await _tap(tester, find.text('UPI, cards, net banking, wallets'));
    await tester.enterText(field('Billing PIN code'), '700091');

    // The same details twice: the same key, so the server keeps one order.
    await pay(ApiErrorCode.network);
    await pay(ApiErrorCode.network);
    expect(orders, hasLength(2));
    expect(orders[1].idempotencyKey, orders[0].idempotencyKey);

    // A different billing PIN code is a different order.
    await tester.enterText(field('Billing PIN code'), '700064');
    await pay(ApiErrorCode.network);
    expect(orders[2].billingPincode, '700064');
    expect(orders[2].idempotencyKey, isNot(orders[1].idempotencyKey));

    // So is adding a GSTIN.
    await tester.ensureVisible(field('GSTIN for a business invoice'));
    await tester.enterText(field('GSTIN for a business invoice'), '19AAAAA0000A1Z5');
    await pay(ApiErrorCode.conflict);
    expect(orders[3].gstin, '19AAAAA0000A1Z5');
    expect(orders[3].idempotencyKey, isNot(orders[2].idempotencyKey));

    // The server refused that key as used with other details: the screen says
    // so, stays on the form, and the next try is sent as a new request.
    expect(find.text('This request was already sent with different details. Please start it again.'), findsOneWidget);
    await pay(ApiErrorCode.network);
    expect(orders[4].idempotencyKey, isNot(orders[3].idempotencyKey));
  });
}
