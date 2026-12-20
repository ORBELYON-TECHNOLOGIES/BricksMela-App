import 'package:bm_api/bm_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// The search box as it is typed (section 21.4 B, SEARCH-01/10/12): how often
/// it asks the server, what it shows for words that describe a home, and
/// what happens to answers that arrive late or not at all.
void main() {
  setUpAll(loadBrandFonts);

  const saltLake = SearchPlace(
    id: 'loc-1',
    name: 'Salt Lake',
    kind: PlaceKind.locality,
    city: 'Kolkata',
    pincode: '700091',
  );
  const pg = SearchFilters(category: PropertyCategory.pg, gender: GenderPreference.female, rentMaxPaise: 800000);

  Future<FakeBackend> open(WidgetTester tester, {List<SearchPlace> places = const [saltLake]}) async {
    final backend = FakeBackend(role: UserRole.tenant);
    backend.listings.suggestions = places;
    final router = await pumpApp(tester, backend);
    router.go('/search');
    await settle(tester);
    return backend;
  }

  Future<void> type(WidgetTester tester, String text) => tester.enterText(find.byType(TextField).first, text);

  testWidgets('letters typed quickly are one request, for the last of them', (tester) async {
    final backend = await open(tester);
    for (final text in ['s', 'sa', 'sal', 'salt']) {
      await type(tester, text);
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(backend.listings.typed, isEmpty, reason: 'still typing');
    await settle(tester, 2);
    expect(backend.listings.typed, ['salt']);
    expect(find.text('Salt Lake'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('words already answered are shown at once, with no request', (tester) async {
    final backend = await open(tester);
    backend.listings.known['salt'] = const SearchSuggestions(places: [saltLake]);
    await type(tester, 'salt');
    await tester.pump();
    expect(find.text('Salt Lake'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await settle(tester, 2);
    expect(backend.listings.typed, isEmpty);
  });

  testWidgets('a whole PIN code is asked for without waiting', (tester) async {
    final backend = await open(tester);
    await type(tester, '70009');
    await tester.pump(const Duration(milliseconds: 20));
    expect(backend.listings.typed, isEmpty);
    await type(tester, '700091');
    await tester.pump(Duration.zero);
    expect(backend.listings.typed, ['700091']);
    await settle(tester, 2);
  });

  testWidgets('words that describe a home and a place: the place is searched with those filters', (tester) async {
    final backend = await open(tester);
    backend.listings.typedFilters = pg;
    await type(tester, 'pg for girls in salt lake under 8k');
    await settle(tester, 2);
    expect(find.text('Also applied: PG  ·  Women  ·  Up to ₹8,000'), findsOneWidget);
    await tester.tap(find.text('Salt Lake'));
    await settle(tester, 6);
    final query = backend.listings.lastQuery!;
    expect(query.place?.id, 'loc-1');
    expect(query.filters.category, PropertyCategory.pg);
    expect(query.filters.gender, GenderPreference.female);
    expect(query.filters.rentMaxPaise, 800000);
    expect(tester.takeException(), isNull);
  });

  testWidgets('words that only describe a home search the chosen area', (tester) async {
    final backend = await open(tester, places: const []);
    backend.listings.typedFilters = pg;
    await type(tester, 'pg for girls under 8k');
    await settle(tester, 2);
    expect(find.text('PG  ·  Women  ·  Up to ₹8,000'), findsOneWidget);
    expect(find.text('Search in West Bengal'), findsOneWidget);
    expect(find.textContaining('No place matches'), findsNothing);
    await tester.tap(find.text('Search in West Bengal'));
    await settle(tester, 6);
    final query = backend.listings.lastQuery!;
    expect(query.place?.id, 'state:west-bengal');
    expect(query.filters.category, PropertyCategory.pg);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a typing slip says which place is shown', (tester) async {
    final backend = await open(tester);
    backend.listings.didYouMean = 'Salt Lake';
    await type(tester, 'slat lake');
    await settle(tester, 2);
    expect(find.text('Showing places for “Salt Lake”'), findsOneWidget);
  });

  testWidgets('the keyboard search key takes the first place offered', (tester) async {
    final backend = await open(tester);
    await type(tester, 'salt');
    await settle(tester, 2);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester, 6);
    expect(backend.listings.lastQuery?.place?.id, 'loc-1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('no connection is said as it is, never as "no place matches"', (tester) async {
    final backend = await open(tester);
    backend.listings.offline = true;
    await type(tester, 'salt');
    await settle(tester, 2);
    expect(find.textContaining('No place matches'), findsNothing);
    expect(find.textContaining("couldn't reach BricksMela"), findsOneWidget);
    // Back online: the next letter is answered.
    backend.listings.offline = false;
    await type(tester, 'salt l');
    await settle(tester, 2);
    expect(find.text('Salt Lake'), findsOneWidget);
  });

  testWidgets('nothing known for the words says so', (tester) async {
    await open(tester, places: const []);
    await type(tester, 'zzzzqqq');
    await settle(tester, 2);
    expect(find.textContaining('No place matches “zzzzqqq”'), findsOneWidget);
  });
}
