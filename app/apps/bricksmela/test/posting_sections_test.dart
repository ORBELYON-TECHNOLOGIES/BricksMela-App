import 'package:bm_api/bm_api.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// The listing form's 13 sections (LIST-01), each opened on a phone and a
/// tablet: every one lays out without errors and shows its own questions,
/// and edits are saved as a draft.
void main() {
  setUpAll(loadBrandFonts);

  // Section title -> something only that section shows (the draft is a PG,
  // so the Food section applies).
  const sections = {
    'Identity and address': 'Property or building name',
    'Search keywords': 'Top location keyword',
    'Nearby places': 'Salt Lake Metro',
    'Photos': 'Cover',
    'Rooms and specifications': 'Rent per person / month',
    'Furnishing': 'What is provided',
    'Food': 'Meals',
    'Rent and charges': 'Deposit refund conditions',
    'Move-in cost': 'Calculated from what you entered',
    'House rules and who can stay': 'Who can stay',
    'Gate timings': 'Gate opens',
    'Rental terms': 'Best time to call',
    'Description': 'Describe the home',
  };

  Future<void> open(WidgetTester tester, String title) async {
    final header = find.text(title).first;
    await tester.ensureVisible(header);
    await tester.pump();
    await tester.tap(header);
    await settle(tester, 3);
  }

  for (final size in const [phone, tablet]) {
    testWidgets('every section opens cleanly at ${size.width.toInt()} wide', (tester) async {
      final backend = FakeBackend(role: UserRole.owner);
      final router = await pumpApp(tester, backend, size: size);
      router.go('/post/bm-3');
      await settle(tester);
      expect(find.text('Edit property'), findsWidgets);

      for (final MapEntry(key: title, value: marker) in sections.entries) {
        if (title != 'Identity and address') await open(tester, title);
        expect(find.textContaining(marker, skipOffstage: false), findsWidgets, reason: '$title should show "$marker"');
        expect(tester.takeException(), isNull, reason: '$title at ${size.width}');
      }
    });
  }

  testWidgets('edits in several sections are saved as one draft', (tester) async {
    final backend = FakeBackend(role: UserRole.owner);
    final router = await pumpApp(tester, backend, size: const Size(420, 900));
    router.go('/post/bm-3');
    await settle(tester);

    Future<void> type(String label, String text) async {
      final field = find.descendant(
        of: find.widgetWithText(BmTextField, label).first,
        matching: find.byType(TextFormField),
      );
      await tester.ensureVisible(field);
      await tester.pump();
      await tester.enterText(field, text);
      await tester.pump();
    }

    await type('Property or building name', 'Lakeview Girls PG');
    await open(tester, 'Search keywords');
    await type('Top location keyword', 'Sector V');
    await open(tester, 'Rent and charges');
    await type('Deposit refund conditions', 'Refunded within 7 days of moving out.');
    await open(tester, 'Description');
    await type('Describe the home', 'Quiet rooms near the metro. Call 98300 12345 to visit.');

    // Autosave waits briefly after the last keystroke.
    await tester.pump(const Duration(milliseconds: 1500));
    await settle(tester, 2);
    final saved = backend.publisher.saves.last;
    expect(saved.name, 'Lakeview Girls PG');
    expect(saved.keyword, 'Sector V');
    expect(saved.rent.depositTerms, 'Refunded within 7 days of moving out.');
    expect(saved.description, startsWith('Quiet rooms near the metro.'));
    // What was not touched is kept.
    expect(saved.roomOptions, hasLength(2));
    expect(saved.food.meals, contains(MealType.breakfast));
    expect(find.text('Draft saved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
