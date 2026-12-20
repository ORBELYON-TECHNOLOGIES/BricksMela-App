import 'dart:typed_data';

import 'package:bm_api/bm_api.dart';
import 'package:bm_design/bm_design.dart';
import 'package:bm_post/bm_post.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// Answers each pick with the next queued result: a document, null
/// (cancelled) or an error.
class FakeDocumentSource implements DocumentSource {
  final List<Object?> queue = [];
  int picks = 0;

  @override
  Future<PickedDocument?> pick({required bool camera}) async {
    picks++;
    final next = queue.removeAt(0);
    if (next is Exception) throw next;
    return next as PickedDocument?;
  }
}

Uint8List jpeg(int size) => Uint8List(size)..setAll(0, [0xFF, 0xD8, 0xFF, 0xE0]);

void main() {
  setUpAll(loadBrandFonts);

  Future<void> openNearby(WidgetTester tester) async {
    final header = find.text('Nearby places').first;
    await tester.ensureVisible(header);
    await tester.pump();
    await tester.tap(header);
    await settle(tester, 3);
  }

  Future<void> addPlace(WidgetTester tester, String text, {String? pick}) async {
    final add = find.text('Add a nearby place').first;
    await tester.ensureVisible(add);
    await tester.pump();
    await tester.tap(add);
    await settle(tester, 3);
    final field = find.descendant(
      of: find.widgetWithText(BmTextField, 'Place name'),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(field, text);
    // Suggestions wait for a short pause in typing.
    await tester.pump(const Duration(milliseconds: 350));
    await settle(tester, 2);
    if (pick != null) {
      // Only localities, landmarks and areas: never a city or a PIN code.
      expect(find.widgetWithText(BmListRow, pick), findsOneWidget);
      expect(find.widgetWithText(BmListRow, 'Kolkata'), findsNothing);
      expect(find.widgetWithText(BmListRow, '700091'), findsNothing);
      await tester.tap(find.text(pick).last);
      await settle(tester, 2);
      expect(find.text('From the BricksMela place list.'), findsOneWidget);
    }
    await tester.tap(find.widgetWithText(BmButton, 'Save').last);
    await settle(tester, 3);
  }

  testWidgets('nearby places are picked from the BricksMela list or typed (LIST-10)', (tester) async {
    final backend = FakeBackend(role: UserRole.owner);
    backend.listings.suggestions = const [
      SearchPlace(id: 'loc:salt', name: 'Salt Lake', kind: PlaceKind.locality, city: 'Kolkata'),
      SearchPlace(id: 'city:kol', name: 'Kolkata', kind: PlaceKind.city, city: 'Kolkata'),
      SearchPlace(id: 'pin:700091', name: '700091', kind: PlaceKind.pincode, city: 'Kolkata'),
    ];
    final router = await pumpApp(tester, backend, size: const Size(420, 900));
    router.go('/post/bm-3');
    await settle(tester);
    await openNearby(tester);

    await addPlace(tester, 'Sal', pick: 'Salt Lake');
    await addPlace(tester, 'Ganguly Sweets');
    await tester.pump(const Duration(milliseconds: 1500));
    await settle(tester, 2);
    final nearby = backend.publisher.saves.last.nearby;
    final picked = nearby.firstWhere((n) => n.name == 'Salt Lake');
    final typed = nearby.firstWhere((n) => n.name == 'Ganguly Sweets');
    expect(picked.placeId, 'loc:salt');
    expect(typed.placeId, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing a picked name makes it a typed place again', (tester) async {
    final backend = FakeBackend(role: UserRole.owner);
    final router = await pumpApp(tester, backend, size: const Size(420, 900));
    router.go('/post/bm-3');
    await settle(tester);
    await openNearby(tester);
    final add = find.text('Add a nearby place').first;
    await tester.ensureVisible(add);
    await tester.pump();
    await tester.tap(add);
    await settle(tester, 3);
    final field = find.descendant(
      of: find.widgetWithText(BmTextField, 'Place name'),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(field, 'Salt');
    await tester.pump(const Duration(milliseconds: 350));
    await settle(tester, 2);
    await tester.tap(find.text('Salt Lake').last);
    await settle(tester, 2);
    await tester.enterText(field, 'Salt Lake Stadium');
    await tester.pump(const Duration(milliseconds: 350));
    await settle(tester, 2);
    await tester.tap(find.widgetWithText(BmButton, 'Save').last);
    await settle(tester, 3);
    await tester.pump(const Duration(milliseconds: 1500));
    await settle(tester, 2);
    final place = backend.publisher.saves.last.nearby.firstWhere((n) => n.name == 'Salt Lake Stadium');
    expect(place.placeId, isNull);
    expect(tester.takeException(), isNull);
  });

  for (final size in const [phone, tablet]) {
    testWidgets('requested documents are sent from My listings at ${size.width.toInt()} wide (PRIV-03)', (
      tester,
    ) async {
      final backend = FakeBackend(role: UserRole.owner)..publisher.documentsRequested = true;
      final source = FakeDocumentSource();
      final router = await pumpApp(
        tester,
        backend,
        size: size,
        overrides: [documentSourceProvider.overrideWithValue(source)],
      );
      router.go('/listings');
      await settle(tester);
      expect(find.text('Documents requested'), findsOneWidget);
      expect(find.textContaining('electricity bill'), findsOneWidget);
      await tester.tap(find.widgetWithText(BmButton, 'Send documents').first);
      await settle(tester, 3);
      expect(find.text('Nothing sent yet.'), findsOneWidget);
      expect(find.textContaining('deleted 30 days after the decision'), findsOneWidget);

      // Cancelled: nothing sent. Too big and unreadable: refused on the phone.
      source.queue.addAll([null, PickedDocument(jpeg(6 * 1024 * 1024), 'image/jpeg'), const DocumentUnreadable()]);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.widgetWithText(BmButton, 'Take photo'));
        await settle(tester, 3);
        if (i == 1) expect(find.textContaining('over 5 MB'), findsOneWidget);
        if (i == 2) expect(find.textContaining("can't be read"), findsOneWidget);
      }
      expect(backend.publisher.sentDocuments, isEmpty);

      source.queue.add(PickedDocument(jpeg(3 * 1024), 'image/jpeg'));
      await tester.tap(find.widgetWithText(BmButton, 'Choose photo'));
      await settle(tester, 3);
      expect(backend.publisher.sentDocuments, hasLength(1));
      expect(backend.publisher.sentDocuments.single.contentType, 'image/jpeg');
      expect(find.text('Document 1'), findsOneWidget);
      expect(find.textContaining('3 KB'), findsOneWidget);
      expect(source.picks, 4);
      expect(tester.takeException(), isNull);
    });
  }

  test('document types are read from the bytes, not the name', () {
    expect(DocumentRules.typeOf([0xFF, 0xD8, 0xFF, 0xE0]), 'image/jpeg');
    expect(DocumentRules.typeOf([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]), 'image/png');
    expect(DocumentRules.typeOf('RIFF....WEBPVP8 '.codeUnits), 'image/webp');
    expect(DocumentRules.typeOf('RIFF....WAVEfmt '.codeUnits), isNull);
    expect(DocumentRules.typeOf('%PDF-1.7'.codeUnits), isNull);
    expect(DocumentRules.typeOf(const []), isNull);
  });
}
