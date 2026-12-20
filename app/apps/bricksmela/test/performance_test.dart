import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:bm_search/bm_search.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

/// Battery, memory and speed rules that can be proven without a phone.
void main() {
  setUpAll(loadBrandFonts);

  group('a still screen draws nothing (battery)', () {
    // With animations ON, once a screen has loaded and its entrance motion
    // has finished, no frame may be scheduled: nothing ticks, nothing repaints.
    Future<void> expectIdle(WidgetTester tester, UserRole? role, List<String> routes) async {
      final backend = FakeBackend(role: role);
      if (role == UserRole.tenant) backend.subscribe();
      final router = await pumpApp(tester, backend, motion: true);
      for (final route in routes) {
        router.go(route);
        // Load, entrance animations and one full sheen sweep.
        await settle(tester, 16);
        expect(tester.takeException(), isNull, reason: route);
        expect(tester.binding.hasScheduledFrame, isFalse, reason: '$route keeps drawing while idle');
      }
    }

    testWidgets('guest: home with Featured badges, results, listing', (tester) async {
      await expectIdle(tester, null, ['/home', '/results', '/l/bm-1', '/account']);
    });

    testWidgets('tenant: home, results, unlocked listing, favourites, plans', (tester) async {
      await expectIdle(tester, UserRole.tenant, ['/home', '/results', '/l/bm-1', '/favourites', '/tagged', '/account']);
    });

    testWidgets('owner: dashboard, listings, leads, analytics', (tester) async {
      await expectIdle(tester, UserRole.owner, ['/dashboard', '/listings', '/leads', '/analytics', '/reviews']);
    });

    testWidgets('the champagne sheen sweeps, then rests, then sweeps again', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(child: BmGoldBadge(label: 'Featured')),
        ),
      );
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isTrue, reason: 'first sweep');
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'resting');
      // Nothing is drawn for the whole rest.
      await tester.pump(const Duration(seconds: 5));
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'still resting');
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.hasScheduledFrame, isTrue, reason: 'next sweep');
    });
  });

  group('photos are decoded at the size they are shown (memory)', () {
    Future<int?> decodeWidth(WidgetTester tester, Widget child, {double dpr = 3}) async {
      tester.view
        ..devicePixelRatio = dpr
        ..physicalSize = Size(360 * dpr, 640 * dpr);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: BmTheme.light(),
          home: Center(child: SizedBox(width: 104, height: 104, child: child)),
        ),
      );
      final image = tester.widget<Image>(find.byType(Image)).image;
      return image is ResizeImage ? image.width : null;
    }

    testWidgets('a 104 px thumbnail is not decoded at full screen width', (tester) async {
      final width = await decodeWidth(
        tester,
        const BmPhotoSize(
          size: Size.square(104),
          child: BmPhoto(url: 'https://cdn.bricksmela.com/t/a.webp'),
        ),
      );
      // 104 logical px, cropped from a 16:9 photo, at 3x.
      expect(width, (104 * 16 / 9 * 3).ceil());
      expect(width, lessThan(360 * 3));
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('without a hint the screen width is the limit, capped at the stored size', (tester) async {
      expect(await decodeWidth(tester, const BmPhoto(url: 'https://cdn.bricksmela.com/t/a.webp')), 1080);
      expect(await decodeWidth(tester, const BmPhoto(url: 'https://cdn.bricksmela.com/t/b.webp'), dpr: 6), 1600);
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('cached-first (speed and offline reading)', () {
    test('the saved copy is shown first, then replaced by the fresh one', () async {
      final seen = <String>[];
      final result = await cachedFirst<String>(
        read: (from) async => from == ReadFrom.cache ? 'saved' : 'fresh',
        onSaved: seen.add,
      );
      expect(seen, ['saved']);
      expect(result, 'fresh');
    });

    test('offline, the saved copy is the answer; with nothing saved the error is shown', () async {
      Future<String> offline(ReadFrom from) async =>
          from == ReadFrom.cache ? 'saved' : throw const ApiException(ApiErrorCode.network);
      expect(await cachedFirst<String>(read: offline, onSaved: (_) {}), 'saved');

      await expectLater(
        cachedFirst<String>(
          read: (from) async =>
              from == ReadFrom.cache ? throw const CacheMiss() : throw const ApiException(ApiErrorCode.network),
          onSaved: (_) => fail('nothing was saved'),
        ),
        throwsA(isA<ApiException>()),
      );
    });

    test('a refusal from the server is never hidden behind a saved copy', () async {
      await expectLater(
        cachedFirst<String>(
          read: (from) async =>
              from == ReadFrom.cache ? 'saved' : throw const ApiException(ApiErrorCode.accountSuspended),
          onSaved: (_) {},
        ),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.accountSuspended)),
      );
    });

    ProviderContainer containerFor(FakeBackend backend) {
      final container = ProviderContainer(overrides: [apiProvider.overrideWithValue(backend.api)]);
      addTearDown(container.dispose);
      return container;
    }

    const query = SearchQuery(
      place: SearchPlace(id: 'loc-1', name: 'Salt Lake', kind: PlaceKind.locality, city: 'Kolkata'),
    );
    final savedPage = SearchPage(items: [preview(90), preview(91)], total: 2);

    test('search shows the saved first page at once and replaces it with the server answer', () async {
      final backend = FakeBackend()..listings.savedPage = savedPage;
      final container = containerFor(backend);
      final states = <SearchState>[];
      container.listen(searchProvider, (_, next) => states.add(next));

      await container.read(searchProvider.notifier).run(query);

      final savedShown = states.firstWhere((s) => s.items.isNotEmpty);
      expect(savedShown.items.map((i) => i.id), ['bm-90', 'bm-91']);
      expect(savedShown.loading, isTrue, reason: 'still refreshing');
      expect(savedShown.hasMore, isFalse, reason: 'a saved page is never paged from');
      final last = container.read(searchProvider);
      expect(last.loading, isFalse);
      expect(last.items, hasLength(20));
      expect(last.total, 24);
    });

    test('offline, the saved page stays readable with no error; with nothing saved the error shows', () async {
      final backend = FakeBackend()
        ..listings.savedPage = savedPage
        ..listings.offline = true;
      final container = containerFor(backend);
      await container.read(searchProvider.notifier).run(query);
      var state = container.read(searchProvider);
      expect(state.items, hasLength(2));
      expect(state.error, isNull);
      expect(state.loading, isFalse);

      backend.listings.savedPage = null;
      await container.read(searchProvider.notifier).run(query.copyWith(sort: SearchSort.rentLowToHigh));
      state = container.read(searchProvider);
      expect(state.error, isA<ApiException>());
    });

    test('a Near me search is never answered from the phone', () async {
      final backend = FakeBackend()..listings.savedPage = savedPage;
      final container = containerFor(backend);
      final states = <SearchState>[];
      container.listen(searchProvider, (_, next) => states.add(next));
      await container
          .read(searchProvider.notifier)
          .run(const SearchQuery(nearMe: true), position: (lat: 22.57, lng: 88.36));
      expect(states.any((s) => s.items.any((i) => i.id == 'bm-90')), isFalse);
      expect(backend.listings.searches, 1);
    });

    test('a newer search wins even when an older one answers later', () async {
      final backend = FakeBackend();
      final container = containerFor(backend);
      final controller = container.read(searchProvider.notifier);
      final first = controller.run(query);
      backend.listings.resultCount = 3;
      final second = controller.run(query.copyWith(sort: SearchSort.rentLowToHigh));
      await Future.wait([first, second]);
      final state = container.read(searchProvider);
      expect(state.query.sort, SearchSort.rentLowToHigh);
      expect(state.loading, isFalse);
    });
  });
}
