import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// A fixed licence list, so the screens are checked without reading the
/// build's own notices file.
final _notices = licencesProvider.overrideWith(
  (ref) async => const [
    PackageNotices('alpha_kit', [
      LicenseEntryWithLineBreaks(['alpha_kit'], 'Copyright (c) Alpha Authors\n\nPermission is hereby granted.'),
    ]),
    PackageNotices('Inter', [
      LicenseEntryWithLineBreaks(['Inter'], 'Copyright 2016 The Inter Project Authors'),
      LicenseEntryWithLineBreaks(['Inter'], 'SIL Open Font License, Version 1.1'),
    ]),
  ],
);

void main() {
  setUpAll(loadBrandFonts);

  for (final role in <UserRole?>[null, ...UserRole.values]) {
    testWidgets('Account opens the licence list and each licence in full: ${role?.name ?? 'guest'}', (tester) async {
      final router = await pumpApp(tester, FakeBackend(role: role), overrides: [_notices]);
      router.go(BmRoutes.account);
      await settle(tester);
      // Bring the row to the middle of the screen, clear of the tab bar.
      final row = find.text('Open-source licences');
      await tester.scrollUntilVisible(row, 200);
      await tester.drag(find.byType(Scrollable).first, Offset(0, phone.height / 2 - tester.getCenter(row).dy));
      await settle(tester);
      await tester.tap(row);
      await settle(tester);

      expect(router.state.uri.path, BmRoutes.licences);
      expect(find.textContaining('free software and fonts'), findsOneWidget);
      // The PIN code directory's licence asks for this credit.
      expect(find.textContaining('Government Open Data Licence - India'), findsOneWidget);
      expect(find.text('alpha_kit'), findsOneWidget);
      expect(find.text('1 licence'), findsOneWidget);
      expect(find.text('2 licences'), findsOneWidget);

      await tester.tap(find.text('alpha_kit'));
      await settle(tester);
      expect(router.state.uri.path, BmRoutes.licence('alpha_kit'));
      expect(find.text('Copyright (c) Alpha Authors'), findsOneWidget);
      expect(find.text('Permission is hereby granted.'), findsOneWidget);

      await tester.pageBack();
      await settle(tester);
      expect(router.state.uri.path, BmRoutes.licences);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a licence address for a package that is not in the app shows a clear message', (tester) async {
    final router = await pumpApp(tester, FakeBackend(), overrides: [_notices]);
    router.go(BmRoutes.licence('not a package/..'));
    await settle(tester);
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Copyright (c) Alpha Authors'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the licence list fits a small phone at the largest text size', (tester) async {
    final router = await pumpApp(tester, FakeBackend(), overrides: [_notices], textScale: 2);
    router.go(BmRoutes.licences);
    await settle(tester);
    await tester.scrollUntilVisible(find.text('alpha_kit'), 200);
    expect(find.text('alpha_kit'), findsOneWidget);
    router.go(BmRoutes.licence('Inter'));
    await settle(tester);
    expect(find.text('SIL Open Font License, Version 1.1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('both bundled fonts ship their licence text', (tester) async {
    final entries = (await tester.runAsync(() => bmFontLicences().toList()))!;
    expect([for (final e in entries) e.packages.single], ['Inter', 'Cormorant Garamond']);
    for (final entry in entries) {
      final text = entry.paragraphs.map((p) => p.text).join('\n');
      expect(text, contains('SIL Open Font License'), reason: entry.packages.single);
      expect(text, contains('Copyright'), reason: entry.packages.single);
    }
  });

  // A test run has no packages' notices file (the build writes it), so this
  // checks what the app adds to it: the fonts.
  testWidgets('the app adds both fonts to its licence list', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final packages = (await tester.runAsync(() => container.read(licencesProvider.future)))!;
    final names = {for (final p in packages) p.name};
    expect(names, containsAll(['Inter', 'Cormorant Garamond']));
  });
}
