import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:bm_search/bm_search.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// The search area: a first launch must choose a prime city or a state
/// before searching; a search that names no closer place is scoped to it, so
/// no search reads all of India; it can be changed from the home header and
/// is remembered on the phone.
void main() {
  setUpAll(loadBrandFonts);

  Future<void> tapText(WidgetTester tester, String text) async {
    final f = find.text(text).last;
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await settle(tester, 4);
  }

  /// Scrolls the picker until [f] is built and on screen (large text pushes
  /// the lists below the fold).
  Future<void> reveal(WidgetTester tester, Finder f) async {
    final list = find.descendant(of: find.byType(SearchAreaSheet), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(f, 120, scrollable: list);
    await settle(tester, 2);
  }

  /// Taps a row of the states list (a city tile may show the same state).
  Future<void> tapState(WidgetTester tester, String name) async {
    final f = find.ancestor(of: find.text(name), matching: find.byType(BmListRow));
    await reveal(tester, f);
    await tester.tap(f);
    await settle(tester, 4);
  }

  for (final (size, scale) in const [(phone, 1.0), (Size(320, 640), 2.0), (tablet, 1.0)]) {
    testWidgets('first launch chooses an area before searching, ${size.width.toInt()} wide at ${scale}x text', (
      tester,
    ) async {
      final backend = FakeBackend(role: UserRole.tenant);
      await pumpApp(tester, backend, size: size, textScale: scale, areaChosen: false);

      // The picker opens by itself and cannot be dismissed without a choice.
      expect(find.text('Where are you looking?'), findsOneWidget);
      expect(find.byTooltip('Close'), findsNothing);
      await reveal(tester, find.text('Prime cities'));
      await tester.tapAt(const Offset(4, 4));
      await settle(tester, 3);
      expect(find.text('Where are you looking?'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await reveal(tester, find.text('Kolkata'));
      await tapText(tester, 'Kolkata');
      expect(find.text('Where are you looking?'), findsNothing);
      expect(find.text('Searching in Kolkata'), findsOneWidget);

      // Browse all is scoped to the chosen area.
      final home = find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(find.text('Browse all homes in Kolkata'), 200, scrollable: home);
      await tapText(tester, 'Browse all homes in Kolkata');
      expect(backend.listings.lastQuery?.place?.id, 'city:kol');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a returning user searches in their state; quick filters are scoped to it', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant);
    await pumpApp(tester, backend);
    expect(find.text('Where are you looking?'), findsNothing);
    expect(find.text('Searching in West Bengal'), findsOneWidget);

    await tapText(tester, 'Under ₹10k');
    final q = backend.listings.lastQuery!;
    expect(q.place?.id, 'state:west-bengal');
    expect(q.place?.kind, PlaceKind.state);
    expect(q.filters.rentMaxPaise, 1000000);
    // A state has no centre: distance sorts are not offered there.
    expect(q.canSortByDistance, isFalse);
  });

  testWidgets('the area is changed from the home header, filtered by typing and remembered', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant);
    await pumpApp(tester, backend);
    await tapText(tester, 'Searching in West Bengal');
    expect(find.byTooltip('Close'), findsOneWidget);
    await reveal(tester, find.text('All states and union territories'));

    await tester.enterText(find.byType(TextField).last, 'maha');
    await settle(tester, 2);
    // Mumbai's tile matches by its state; West Bengal and Kolkata do not.
    expect(find.text('Mumbai'), findsOneWidget);
    expect(find.text('Kolkata'), findsNothing);
    expect(find.ancestor(of: find.text('West Bengal'), matching: find.byType(BmListRow)), findsNothing);
    await tester.enterText(find.byType(TextField).last, 'atlantis');
    await settle(tester, 2);
    expect(find.textContaining('No city or state matches'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'maha');
    await settle(tester, 2);
    await tapState(tester, 'Maharashtra');

    expect(find.text('Searching in Maharashtra'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('search.area'), contains('state:maharashtra'));
    await tapText(tester, 'Browse all homes in Maharashtra');
    expect(backend.listings.lastQuery?.place?.id, 'state:maharashtra');
    expect(tester.takeException(), isNull);
  });

  test('a search scoped to a state drops distance sorts; a named place is kept', () {
    const state = SearchPlace(id: 'state:goa', name: 'Goa', kind: PlaceKind.state, city: '', state: 'Goa');
    const salt = SearchPlace(id: 'loc-1', name: 'Salt Lake', kind: PlaceKind.locality, city: 'Kolkata');
    final scoped = scopedTo(const SearchQuery(sort: SearchSort.nearest), state);
    expect(scoped.place, state);
    expect(scoped.sort, SearchSort.bestMatch);
    expect(scopedTo(const SearchQuery(place: salt, sort: SearchSort.nearest), state).place, salt);
    expect(scopedTo(const SearchQuery(nearMe: true), state).place, isNull);
    expect(scopedTo(const SearchQuery(), null).place, isNull);
  });

  test('a stored area that cannot be read is asked for again', () async {
    for (final raw in ['{not json', '[1]', '{"id":"state:goa","kind":"castle"}', '{"id":"","kind":"state"}']) {
      SharedPreferences.setMockInitialValues({'search.area': raw});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      expect(container.read(searchAreaProvider), isNull, reason: raw);
      container.dispose();
    }
    SharedPreferences.setMockInitialValues({'search.area': '{"id":"state:goa","name":"Goa","kind":"state","state":7}'});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    final goa = container.read(searchAreaProvider);
    expect((goa?.id, goa?.name, goa?.kind, goa?.state), ('state:goa', 'Goa', PlaceKind.state, ''));
  });
}
