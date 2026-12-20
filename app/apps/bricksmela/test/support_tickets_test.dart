import 'package:bm_api/bm_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// Contact support (SUP-01): the categories are the server's (staff edit
/// them without a release), and the ticket is sent with the chosen one.
void main() {
  setUpAll(loadBrandFonts);

  for (final size in const [phone, tablet]) {
    testWidgets('a ticket is opened in a category from the server at ${size.width.toInt()} wide', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant);
      final router = await pumpApp(tester, backend, size: size);
      router.go('/account/help');
      await settle(tester);

      final open = find.text('Open a ticket');
      await tester.ensureVisible(open);
      await tester.pump();
      await tester.tap(open);
      await settle(tester, 4);
      // The server's list, including a category no app release knew about.
      for (final label in ['Account', 'Payment / refund', 'Safety concern', 'Other']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // Nothing is sent until a category and a message are given.
      await tester.enterText(find.byType(TextField).last, 'Someone was rude at the visit.');
      await tester.pump();
      expect(backend.account.created, isEmpty);
      await tester.tap(find.text('Safety concern'));
      await tester.pump();
      final send = find.text('Send');
      await tester.ensureVisible(send);
      await tester.pump();
      await tester.tap(send);
      await settle(tester, 4);
      expect(backend.account.created, [('safety', 'Someone was rude at the visit.')]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a ticket shows its category label from the server', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant);
    final router = await pumpApp(tester, backend);
    router.go('/account/tickets');
    await settle(tester);
    expect(find.textContaining('Payment / refund'), findsWidgets);
  });
}
