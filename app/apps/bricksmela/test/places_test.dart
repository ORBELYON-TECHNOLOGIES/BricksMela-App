import 'package:bm_api/bm_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// Places from two sources (section 21.4 A/B): staff-curated localities and
/// cities, and India Post areas and districts. An area shows its PIN code; a
/// district, like a city, covers all of it, so no radius is offered.
void main() {
  setUpAll(loadBrandFonts);

  const curated = SearchPlace(
    id: 'loc-1',
    name: 'Salt Lake',
    kind: PlaceKind.locality,
    city: 'Kolkata',
    pincode: '700091',
  );
  const area = SearchPlace(
    id: 'po:700091:karunamoyee',
    name: 'Karunamoyee',
    kind: PlaceKind.area,
    city: 'North 24 Parganas',
    pincode: '700091',
  );
  const district = SearchPlace(
    id: 'dist:west-bengal:north-24-parganas',
    name: 'North 24 Parganas',
    kind: PlaceKind.district,
    city: 'North 24 Parganas',
  );

  Future<FakeBackend> choose(WidgetTester tester, Size size, String name) async {
    final backend = FakeBackend(role: UserRole.tenant);
    backend.listings.suggestions = const [curated, area, district];
    final router = await pumpApp(tester, backend, size: size);
    router.go('/search');
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'sal');
    await settle(tester, 4);
    expect(find.text('Locality  ·  Kolkata'), findsOneWidget);
    expect(find.text('Area  ·  700091  ·  North 24 Parganas'), findsOneWidget);
    expect(find.text('District  ·  North 24 Parganas'), findsOneWidget);
    await tester.tap(find.text(name).first);
    await settle(tester, 6);
    expect(tester.takeException(), isNull);
    return backend;
  }

  for (final size in const [phone, tablet]) {
    testWidgets('a district covers all of it at ${size.width.toInt()} wide', (tester) async {
      final backend = await choose(tester, size, 'North 24 Parganas');
      expect(backend.listings.lastQuery?.place?.kind, PlaceKind.district);
      expect(find.text('Within 5 km'), findsNothing);
    });

    testWidgets('an India Post area is searched around it at ${size.width.toInt()} wide', (tester) async {
      final backend = await choose(tester, size, 'Karunamoyee');
      expect(backend.listings.lastQuery?.place?.id, 'po:700091:karunamoyee');
      expect(find.text('Within 5 km'), findsOneWidget);
    });
  }
}
