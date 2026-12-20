import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final searchHelpersProvider = FutureProvider<SearchHelpers>((ref) {
  final api = ref.watch(apiProvider).listings;
  var alive = true;
  ref.onDispose(() => alive = false);
  return cachedFirst(
    read: (from) => api.searchHelpers(from: from),
    onSaved: (saved) => alive ? ref.state = AsyncData(saved) : null,
  );
});

final recentSearchesProvider = FutureProvider.autoDispose<List<SearchPlace>>((ref) {
  if (ref.watch(currentUserProvider.select((u) => u?.id)) == null) return const [];
  return ref.watch(apiProvider).listings.recentSearches();
});

final recentlyViewedProvider = FutureProvider.autoDispose<List<ListingPreview>>((ref) {
  if (ref.watch(currentUserProvider.select((u) => u?.id)) == null) return const [];
  final api = ref.watch(apiProvider).listings;
  var alive = true;
  ref.onDispose(() => alive = false);
  return cachedFirst(
    read: (from) => api.recentlyViewed(from: from),
    onSaved: (saved) => alive ? ref.state = AsyncData(saved) : null,
  );
});

final savedSearchesProvider = FutureProvider.autoDispose<List<SavedSearch>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(apiProvider).listings.savedSearches();
});

@immutable
class SearchState {
  const SearchState({
    this.query = const SearchQuery(),
    this.items = const [],
    this.total = 0,
    this.nextCursor,
    this.typicalRent,
    this.nearbyLocalities = const [],
    this.position,
    this.loading = false,
    this.loadingMore = false,
    this.error,
    this.started = false,
  });

  final SearchQuery query;
  final List<ListingPreview> items;
  final int total;
  final String? nextCursor;
  final RentRange? typicalRent;
  final List<SearchPlace> nearbyLocalities;

  /// Held in memory for the current 'Near me' search only.
  final GeoPoint? position;
  final bool loading;
  final bool loadingMore;
  final Object? error;
  final bool started;

  bool get hasMore => nextCursor != null;
  bool get totalIsCapped => total > SearchPage.countCap;

  SearchState copyWith({
    SearchQuery? query,
    List<ListingPreview>? items,
    int? total,
    Opt<String>? nextCursor,
    Opt<RentRange>? typicalRent,
    List<SearchPlace>? nearbyLocalities,
    Opt<GeoPoint>? position,
    bool? loading,
    bool? loadingMore,
    Opt<Object>? error,
  }) => SearchState(
    query: query ?? this.query,
    items: items ?? this.items,
    total: total ?? this.total,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor.value,
    typicalRent: typicalRent == null ? this.typicalRent : typicalRent.value,
    nearbyLocalities: nearbyLocalities ?? this.nearbyLocalities,
    position: position == null ? this.position : position.value,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    error: error == null ? this.error : error.value,
    started: true,
  );
}

/// Runs searches and pages through results. A search replaced by a newer one
/// is given up (its request is dropped) and whatever it answers is ignored:
/// the latest search always wins, and old results stay on screen until the
/// new ones arrive so they can cross-fade in place (SEARCH-10).
class SearchController extends Notifier<SearchState> {
  int _generation = 0;

  /// Gives up the requests of the search on screen.
  Cancel? _cancel;

  @override
  SearchState build() {
    // A different account or plan must never see the previous one's results.
    ref.watch(currentUserProvider.select((u) => u?.id));
    ref.onDispose(() => _cancel?.call());
    return const SearchState();
  }

  ListingApi get _api => ref.read(apiProvider).listings;

  Future<void> run(SearchQuery query, {GeoPoint? position}) async {
    final generation = ++_generation;
    _cancel?.call();
    final cancel = _cancel = Cancel();
    final point = query.nearMe ? (position ?? state.position) : null;
    state = state.copyWith(
      query: query,
      position: Opt(point),
      loading: true,
      loadingMore: false,
      error: const Opt(null),
    );
    // Cached-first: the saved first page of this exact search is shown at
    // once and replaced in place when the server answers.
    var showingSaved = false;
    if (point == null) {
      try {
        final saved = await _api.search(query, from: ReadFrom.cache);
        if (generation != _generation) return;
        showingSaved = true;
        state = state.copyWith(
          items: saved.items,
          total: saved.total,
          nextCursor: const Opt(null),
          typicalRent: Opt(saved.typicalRent),
          nearbyLocalities: saved.nearbyLocalities,
        );
      } on CacheMiss {
        // First time for this search.
      }
    }
    try {
      final page = await _api.search(query, position: point, cancel: cancel);
      if (generation != _generation) return;
      state = state.copyWith(
        items: page.items,
        total: page.total,
        nextCursor: Opt(page.nextCursor),
        typicalRent: Opt(page.typicalRent),
        nearbyLocalities: page.nearbyLocalities,
        loading: false,
      );
      ref.invalidate(recentSearchesProvider);
    } on RequestCancelled {
      // A newer search owns the screen now.
    } on ApiException catch (e) {
      if (generation != _generation) return;
      // Offline with a saved page: keep it readable instead of an error.
      final keepSaved = showingSaved && e.code == ApiErrorCode.network;
      state = state.copyWith(loading: false, error: keepSaved ? null : Opt(e));
    } catch (error, stack) {
      reportError(error, stack);
      if (generation != _generation) return;
      state = state.copyWith(loading: false, error: const Opt(ApiException(ApiErrorCode.server)));
    }
  }

  /// Fetches the next page from the ranked snapshot. Duplicates are dropped
  /// so a retried page can never show a home twice (SEARCH-06).
  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (cursor == null || state.loading || state.loadingMore) return;
    final generation = _generation;
    state = state.copyWith(loadingMore: true);
    try {
      final page = await _api.search(state.query, cursor: cursor, position: state.position, cancel: _cancel);
      if (generation != _generation) return;
      final seen = {for (final i in state.items) i.id};
      state = state.copyWith(
        items: [...state.items, ...page.items.where((i) => seen.add(i.id))],
        nextCursor: Opt(page.nextCursor),
        loadingMore: false,
      );
    } on RequestCancelled {
      // The search this page belonged to was replaced.
    } on ApiException {
      // The list stays usable; scrolling to the end again retries.
      if (generation == _generation) state = state.copyWith(loadingMore: false);
    } catch (error, stack) {
      // Never leave the list stuck on 'loading more'.
      reportError(error, stack);
      if (generation == _generation) state = state.copyWith(loadingMore: false);
    }
  }

  Future<void> refresh() => run(state.query);
  Future<void> setFilters(SearchFilters filters) => run(state.query.copyWith(filters: filters));
  Future<void> setSort(SearchSort sort) => run(state.query.copyWith(sort: sort));
  Future<void> setRadius(int km) => run(state.query.copyWith(radiusKm: km));
}

final searchProvider = NotifierProvider<SearchController, SearchState>(SearchController.new);
