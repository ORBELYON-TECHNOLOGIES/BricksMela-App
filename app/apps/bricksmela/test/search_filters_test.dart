import 'package:bm_api/bm_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// Search filters (SEARCH-03): the sheet sends exactly what was chosen,
/// shows how many homes match before applying, and Reset clears everything.
void main() {
  setUpAll(loadBrandFonts);

  Future<void> tapText(WidgetTester tester, String text) async {
    final f = find.text(text).last;
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await settle(tester, 3);
  }

  for (final size in const [phone, tablet]) {
    testWidgets('chosen filters are what the search sends, at ${size.width.toInt()} wide', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant);
      final router = await pumpApp(tester, backend, size: size);
      router.go('/results');
      await settle(tester);
      expect(backend.listings.lastQuery?.filters.isEmpty, isTrue);

      await tapText(tester, 'Filters');
      // The sheet counts the matching homes before anything is applied.
      expect(find.textContaining('Show '), findsWidgets);
      for (final chip in ['PG', 'Semi-furnished', 'Students', 'Women', 'Owner', 'Veg', 'Food included']) {
        await tapText(tester, chip);
      }
      expect(tester.takeException(), isNull);
      await tapText(tester, _showLabel(tester));

      final f = backend.listings.lastQuery!.filters;
      expect(f.category, PropertyCategory.pg);
      expect(f.furnishing, {Furnishing.semiFurnished});
      expect(f.preferences, {TenantPreference.students});
      expect(f.gender, GenderPreference.female);
      expect(f.publishers, {UserRole.owner});
      expect(f.activeCount, greaterThanOrEqualTo(6));
      expect(find.text('Filters (${f.activeCount})'), findsOneWidget);

      // Reset clears everything.
      await tapText(tester, 'Filters (${f.activeCount})');
      await tapText(tester, 'Reset');
      await tapText(tester, _showLabel(tester));
      expect(backend.listings.lastQuery!.filters.isEmpty, isTrue);
      expect(find.text('Filters'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('move-in date and built-up area are sent as chosen (21.4 F)', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant);
    final router = await pumpApp(tester, backend, size: tablet);
    router.go('/results');
    await settle(tester);
    await tapText(tester, 'Filters');
    await tapText(tester, 'In a month');
    expect(find.textContaining('Built-up area: Any size'), findsOneWidget);
    // Drag the area slider's lower end to the right.
    final area = find.byType(RangeSlider).last;
    await tester.ensureVisible(area);
    await tester.pump();
    final box = tester.getRect(area);
    await tester.dragFrom(Offset(box.left + 24, box.center.dy), Offset(box.width * 0.3, 0));
    await settle(tester, 2);
    expect(find.textContaining('+ sq ft'), findsOneWidget);
    await tapText(tester, _showLabel(tester));
    final f = backend.listings.lastQuery!.filters;
    final now = DateTime.now();
    final inAMonth = DateTime(now.year, now.month, now.day).add(const Duration(days: 30));
    expect(f.availableBy, inAMonth);
    expect(f.areaMinSqft, isNotNull);
    expect(f.areaMinSqft, greaterThan(0));
    expect(f.areaMaxSqft, isNull);
    // Tapping the chosen date again clears it.
    await tapText(tester, 'Filters (2)');
    await tapText(tester, 'In a month');
    await tapText(tester, _showLabel(tester));
    expect(backend.listings.lastQuery!.filters.availableBy, isNull);
    expect(tester.takeException(), isNull);
  });

  for (final (count, label) in const [(1000, '1,000 homes'), (1001, '1,000+ homes')]) {
    testWidgets('$count results read "$label" (SEARCH-07)', (tester) async {
      final backend = FakeBackend(role: UserRole.tenant)..listings.resultCount = count;
      final router = await pumpApp(tester, backend);
      router.go('/results');
      await settle(tester);
      expect(find.text(label), findsOneWidget);
    });
  }

  testWidgets('dismissing the sheet changes nothing', (tester) async {
    final backend = FakeBackend(role: UserRole.tenant);
    final router = await pumpApp(tester, backend);
    router.go('/results');
    await settle(tester);
    final before = backend.listings.searches;
    await tapText(tester, 'Filters');
    await tapText(tester, 'PG');
    // Back closes the sheet without applying.
    await tester.binding.handlePopRoute();
    await settle(tester, 3);
    expect(backend.listings.searches, before);
    expect(find.text('Filters'), findsOneWidget);
  });
}

/// The footer's "Show N homes" label, whatever the count.
String _showLabel(WidgetTester tester) {
  final w = find.textContaining(RegExp(r'^Show [0-9,+]+ homes$')).evaluate().last.widget as Text;
  return w.data!;
}
