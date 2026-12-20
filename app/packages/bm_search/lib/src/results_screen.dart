import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:bm_listing/bm_listing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/search_l10n.dart';
import 'area.dart';
import 'filter_sheet.dart';
import 'home_screen.dart';
import 'state.dart';

IconData _placeIcon(PlaceKind kind) => switch (kind) {
  PlaceKind.pincode => Icons.pin_outlined,
  PlaceKind.locality => Icons.location_on_outlined,
  PlaceKind.city => Icons.location_city_rounded,
  PlaceKind.landmark => Icons.flag_outlined,
  PlaceKind.area => Icons.markunread_mailbox_outlined,
  PlaceKind.district => Icons.map_outlined,
  PlaceKind.state => Icons.map_rounded,
};

/// Full-screen suggestions (section 21.4 B): one box for PIN code, locality,
/// city or landmark, which also reads words that describe a home ('2 bhk
/// flat in Salt Lake under 15k') into filters.
///
/// Each letter is answered at once when the answer is already known. If it
/// is not, the app waits about half a round trip before asking, so a fast
/// connection answers nearly every letter and a slow one is asked when the
/// person pauses. A newer letter gives up the request before it, and only
/// the latest answer is ever shown.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  // The wait before asking, until a round trip has been measured, and its
  // bounds after.
  static const int _firstWaitMs = 120;
  static const int _shortestWaitMs = 80;
  static const int _longestWaitMs = 250;

  final TextEditingController _text = TextEditingController();
  Timer? _timer;
  Cancel? _cancel;
  int _generation = 0;
  SearchSuggestions _typed = SearchSuggestions.none;
  bool _loading = false;
  ApiException? _failed;

  /// A running average of how long the server takes to answer from here.
  int? _roundTripMs;

  @override
  void dispose() {
    _timer?.cancel();
    _cancel?.call();
    _text.dispose();
    super.dispose();
  }

  String? get _near => ref.read(searchAreaProvider)?.id;

  Duration _wait(String query) {
    // A whole PIN code: there is nothing more to type.
    if (Validators.pincode(query)) return Duration.zero;
    final trip = _roundTripMs;
    return Duration(milliseconds: trip == null ? _firstWaitMs : (trip ~/ 2).clamp(_shortestWaitMs, _longestWaitMs));
  }

  void _onChanged(String value) {
    _timer?.cancel();
    _cancel?.call();
    _generation++;
    final query = value.trim();
    final known = query.isEmpty ? SearchSuggestions.none : ref.read(apiProvider).listings.suggested(query, near: _near);
    if (known != null) {
      // Nothing typed, or words already answered (a letter taken back, the
      // same search again): shown in this frame, with no request.
      setState(() {
        _typed = known;
        _loading = false;
        _failed = null;
      });
      return;
    }
    setState(() => _loading = true);
    _timer = Timer(_wait(query), () => _fetch(query));
  }

  Future<void> _fetch(String query) async {
    final generation = ++_generation;
    final cancel = _cancel = Cancel();
    final watch = Stopwatch()..start();
    try {
      final typed = await ref.read(apiProvider).listings.suggest(query, near: _near, cancel: cancel);
      final took = watch.elapsedMilliseconds;
      _roundTripMs = _roundTripMs == null ? took : (_roundTripMs! * 3 + took) ~/ 4;
      if (!mounted || generation != _generation) return;
      setState(() {
        _typed = typed;
        _loading = false;
        _failed = null;
      });
    } on RequestCancelled {
      // Another letter was typed.
    } on ApiException catch (e) {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _failed = e;
        });
      }
    }
  }

  void _choose(SearchPlace place) {
    final current = ref.read(searchProvider).query;
    // Filters named in the words replace the ones in use; otherwise filters
    // are kept when only the place changes.
    final typed = _text.text.trim().isEmpty ? null : _typed.filters;
    ref
        .read(searchProvider.notifier)
        .run(SearchQuery(place: place, filters: typed ?? current.filters, sort: current.sort));
    context.pushReplacement(BmRoutes.results);
  }

  /// Words that only describe a home ('2 bhk flat under 15k') search the
  /// person's own area, chosen first if this phone has none yet.
  Future<void> _searchArea(SearchFilters filters) async {
    var area = ref.read(searchAreaProvider);
    area ??= await showSearchAreaPicker(context, required: true);
    if (area == null || !mounted) return;
    unawaited(ref.read(searchProvider.notifier).run(scopedTo(SearchQuery(filters: filters), area)));
    context.pushReplacement(BmRoutes.results);
  }

  /// The keyboard's search key takes the first thing offered.
  void _submit() {
    if (_text.text.trim().isEmpty || _loading) return;
    if (_typed.places.isNotEmpty) return _choose(_typed.places.first);
    final filters = _typed.filters;
    if (filters != null) unawaited(_searchArea(filters));
  }

  String _describe(SearchFilters f) {
    final core = context.core;
    return [
      if (f.category != null) core.categoryLabel(f.category!.name),
      for (final b in f.bhk) core.bhkLabel(b.name),
      if (f.gender != null) core.genderLabel(f.gender!.name),
      for (final v in f.furnishing) core.furnishingLabel(v.name),
      for (final v in f.flags) core.flagLabel(v.name),
      if (f.rentMaxPaise != null) SearchL10n.of(context).upTo(BmFormat.inr(f.rentMaxPaise!)),
    ].join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    final l = SearchL10n.of(context);
    final core = context.core;
    final c = context.bm;
    final query = _text.text.trim();
    final recent = ref.watch(recentSearchesProvider).valueOrNull ?? const <SearchPlace>[];
    final items = query.isEmpty ? recent : _typed.places;
    final filters = query.isEmpty ? null : _typed.filters;
    final area = ref.watch(searchAreaProvider);
    // What the words were read as, said once above the places.
    final note = query.isEmpty
        ? null
        : [
            if (_typed.didYouMean != null && items.isNotEmpty) l.showingFor(_typed.didYouMean!),
            if (filters != null && items.isNotEmpty) l.typedFilters(_describe(filters)),
          ].join('\n');
    final failed = _failed;
    return BmPage(
      title: '',
      body: BmContent(
        child: Column(
          children: [
            Hero(
              tag: 'search-box',
              child: Material(
                type: MaterialType.transparency,
                child: TextField(
                  controller: _text,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  onChanged: _onChanged,
                  onSubmitted: (_) => _submit(),
                  style: context.text.bodyLarge,
                  decoration: InputDecoration(
                    hintText: l.searchHint,
                    prefixIcon: Icon(Icons.search_rounded, color: c.brandPrimary),
                    suffixIcon: ref.watch(appConfigProvider).voiceSearchEnabled
                        ? BmIconButton(
                            icon: Icons.mic_rounded,
                            tooltip: l.voiceSearch,
                            onPressed: () => runVoiceSearch(context, ref),
                          )
                        : null,
                  ),
                ),
              ),
            ),
            SizedBox(height: 3, child: _loading ? const LinearProgressIndicator() : null),
            const Gap.x2(),
            if (note != null && note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: BmSpace.x2),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    liveRegion: true,
                    child: Text(note, style: context.text.bodyMedium?.copyWith(color: c.textSecondary)),
                  ),
                ),
              ),
            Expanded(
              child: items.isEmpty && filters != null
                  // Words that describe a home and name no place.
                  ? Align(
                      alignment: Alignment.topCenter,
                      child: BmListRow(
                        icon: Icons.tune_rounded,
                        title: _describe(filters),
                        subtitle: area == null ? l.typedChooseArea : l.typedInArea(area.name),
                        onTap: () => _searchArea(filters),
                        trailing: Icon(Icons.arrow_forward_rounded, size: 18, color: c.textSecondary),
                      ),
                    )
                  : items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(top: BmSpace.x8),
                      child: Text(
                        query.isEmpty || _loading
                            ? l.typeToSearch
                            : failed != null
                            ? errorMessage(core, failed)
                            : l.noSuggestions(query),
                        textAlign: TextAlign.center,
                        style: context.text.bodyLarge?.copyWith(color: c.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: items.length + (query.isEmpty ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (query.isEmpty && index == 0) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: BmSpace.x2),
                            child: Text(l.recentSearches, style: context.text.labelMedium),
                          );
                        }
                        final place = items[index - (query.isEmpty ? 1 : 0)];
                        return BmListRow(
                          icon: query.isEmpty ? Icons.history_rounded : _placeIcon(place.kind),
                          title: place.name,
                          // Same-named areas differ by PIN code.
                          subtitle: [
                            core.placeKindLabel(place.kind.name),
                            if (place.kind == PlaceKind.area && place.pincode != null) place.pincode!,
                            if (place.city.isNotEmpty) place.city,
                          ].join('  ·  '),
                          onTap: () => _choose(place),
                          trailing: Icon(Icons.north_west_rounded, size: 18, color: c.textSecondary),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Search results (J2): free-preview cards, sorted by Best Match, with
/// filters, sorts, radius, infinite scroll and helpful next steps when there
/// are few results.
class ResultsScreen extends ConsumerStatefulWidget {
  const ResultsScreen({super.key});

  @override
  ConsumerState<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends ConsumerState<ResultsScreen> {
  // The next page is fetched when the user is this many cards from the end.
  static const int _prefetchDistance = 5;
  static const int _fewResults = 5;

  @override
  void initState() {
    super.initState();
    // Opened directly (deep link, restored state): all homes in the search
    // area, chosen first if this phone has none yet.
    if (!ref.read(searchProvider).started) {
      Future.microtask(() async {
        var area = ref.read(searchAreaProvider);
        if (area == null && mounted) area = await showSearchAreaPicker(context, required: true);
        if (area == null || !mounted) return;
        unawaited(ref.read(searchProvider.notifier).run(SearchQuery(place: area)));
      });
    }
  }

  Future<void> _filters(SearchState state) async {
    final filters = await FilterSheet.show(context, state);
    if (filters != null) unawaited(ref.read(searchProvider.notifier).setFilters(filters));
  }

  Future<void> _sort(SearchState state) async {
    final sort = await SortSheet.show(context, state.query);
    if (sort != null) unawaited(ref.read(searchProvider.notifier).setSort(sort));
  }

  Future<void> _save(SearchState state) async {
    final l = SearchL10n.of(context);
    final user = ref.read(currentUserProvider);
    if (user == null) {
      BmToast.show(context, l.signInToSave);
      return context.push<void>(BmRoutes.signUp(UserRole.tenant));
    }
    try {
      await ref.read(apiProvider).listings.saveSearch(state.query);
      if (!mounted) return;
      ref.invalidate(savedSearchesProvider);
      BmToast.show(context, l.searchSaved, tone: BmTone.success);
    } on ApiException catch (e) {
      if (!mounted) return;
      final limit = e.code == ApiErrorCode.conflict;
      BmToast.show(context, limit ? l.savedLimit : errorMessage(context.core, e), tone: BmTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = SearchL10n.of(context);
    final core = context.core;
    final c = context.bm;
    final state = ref.watch(searchProvider);
    final controller = ref.read(searchProvider.notifier);
    final settings = ref.watch(settingsProvider);
    final config = ref.watch(appConfigProvider);
    final query = state.query;
    final compact = settings.compactResults;
    final title = query.place?.name ?? (query.nearMe ? l.resultsNearMe : l.resultsAll);
    final showSkeleton = state.loading && state.items.isEmpty;
    final radiusApplies = query.nearMe || (query.place != null && !query.place!.kind.coversWhole);

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: BmButton(
                label: query.filters.isEmpty ? l.filters : l.filtersCount(query.filters.activeCount),
                icon: Icons.tune_rounded,
                variant: query.filters.isEmpty ? BmButtonVariant.outline : BmButtonVariant.secondary,
                size: BmButtonSize.medium,
                onPressed: () => _filters(state),
              ),
            ),
            const Gap.x3(),
            Expanded(
              child: BmButton(
                label: core.sortLabel(query.sort.name),
                icon: Icons.swap_vert_rounded,
                variant: BmButtonVariant.outline,
                size: BmButtonSize.medium,
                onPressed: () => _sort(state),
              ),
            ),
          ],
        ),
        if (radiusApplies) ...[
          const Gap.x3(),
          BmChipWrap(
            children: [
              for (final km in SearchQuery.radiiKm)
                BmChip(
                  label: l.withinKm(km),
                  selected: query.radiusKm == km,
                  showCheck: false,
                  onTap: () => controller.setRadius(km),
                ),
            ],
          ),
        ],
        const Gap.x3(),
        if (!showSkeleton)
          Semantics(
            liveRegion: true,
            child: Text(
              state.totalIsCapped ? l.resultCountCapped : l.resultCount(state.total, BmFormat.indianGroup(state.total)),
              style: context.text.titleMedium,
            ),
          ),
        if (config.priceInsightEnabled && state.typicalRent != null)
          Text(
            l.typicalRent(BmFormat.inr(state.typicalRent!.lowPaise), BmFormat.inr(state.typicalRent!.highPaise)),
            style: context.text.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        const Gap.x3(),
      ],
    );

    final List<Widget> body;
    if (showSkeleton) {
      body = [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: BmSpace.page),
          sliver: ListingSliver(
            compact: compact,
            itemCount: 6,
            itemBuilder: (_, _) => ListingCardSkeleton(compact: compact),
          ),
        ),
      ];
    } else if (state.error != null && state.items.isEmpty) {
      final offline = state.error is ApiException && (state.error! as ApiException).code == ApiErrorCode.network;
      body = [
        SliverFillRemaining(
          hasScrollBody: false,
          child: BmEmptyState(
            art: offline ? BmEmptyArt.offline : BmEmptyArt.error,
            title: offline ? core.offlineTitle : core.errTitle,
            message: errorMessage(core, state.error!),
            actionLabel: core.actionRetry,
            onAction: controller.refresh,
          ),
        ),
      ];
    } else if (state.items.isEmpty) {
      body = [
        SliverFillRemaining(
          hasScrollBody: false,
          child: BmEmptyState(
            art: BmEmptyArt.search,
            title: l.emptyTitle,
            message: l.emptyBody,
            actionLabel: config.savedSearchAlertsEnabled ? l.saveSearch : null,
            onAction: () => _save(state),
            secondaryLabel: query.filters.isEmpty ? null : l.clearFilters,
            onSecondary: () => controller.setFilters(SearchFilters.none),
          ),
        ),
      ];
    } else {
      body = [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: BmSpace.page),
          sliver: ListingSliver(
            compact: compact,
            itemCount: state.items.length,
            itemBuilder: (context, index) {
              if (index >= state.items.length - _prefetchDistance && state.hasMore && !state.loadingMore) {
                Future.microtask(controller.loadMore);
              }
              final preview = state.items[index];
              return StaggeredEntrance(
                key: ValueKey(preview.id),
                index: index,
                child: compact ? ListingListTile(preview: preview) : ListingCard(preview: preview),
              );
            },
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(BmSpace.page),
            child: state.loadingMore
                ? const Center(child: CircularProgressIndicator())
                : !state.hasMore && state.items.length < _fewResults
                ? _FewResults(state: state, onSave: () => _save(state))
                : !state.hasMore
                ? Text(l.endOfResults, textAlign: TextAlign.center, style: context.text.bodySmall)
                : const SizedBox.shrink(),
          ),
        ),
      ];
    }

    return BmPage(
      title: title,
      actions: [
        if (config.savedSearchAlertsEnabled)
          BmIconButton(icon: Icons.bookmark_add_outlined, tooltip: l.saveSearch, onPressed: () => _save(state)),
        BmIconButton(
          icon: compact ? Icons.view_agenda_outlined : Icons.view_list_rounded,
          tooltip: compact ? l.viewCards : l.viewList,
          onPressed: () => ref.read(settingsProvider.notifier).setCompactResults(!compact),
        ),
        BmIconButton(
          icon: Icons.search_rounded,
          tooltip: l.searchBoxLabel,
          onPressed: () => context.push(BmRoutes.search),
        ),
      ],
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: controller.refresh,
            child: AnimatedOpacity(
              // Old results stay in place and dim while new ones load.
              opacity: state.loading && state.items.isNotEmpty ? 0.5 : 1,
              duration: BmMotion.of(context, BmMotion.standard),
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(BmSpace.page, BmSpace.x2, BmSpace.page, 0),
                      child: header,
                    ),
                  ),
                  ...body,
                  const SliverToBoxAdapter(child: Gap.x8()),
                ],
              ),
            ),
          ),
          if (state.loading && state.items.isNotEmpty)
            const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 3)),
        ],
      ),
    );
  }
}

/// Fewer than 5 results: offer the next distance, nearby localities and
/// 'Save search and alert me' (SEARCH-08).
class _FewResults extends ConsumerWidget {
  const _FewResults({required this.state, required this.onSave});

  final SearchState state;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = SearchL10n.of(context);
    final query = state.query;
    final next = query.hasPlace ? query.nextRadiusKm : null;
    return BmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.fewResultsTitle, style: context.text.displaySmall),
          const Gap.x3(),
          if (next != null)
            BmButton(
              label: l.moreWithinKm(next),
              variant: BmButtonVariant.secondary,
              size: BmButtonSize.medium,
              onPressed: () => ref.read(searchProvider.notifier).setRadius(next),
            ),
          if (state.nearbyLocalities.isNotEmpty) ...[
            const Gap.x4(),
            Text(l.nearbyLocalities, style: context.text.labelLarge),
            const Gap.x2(),
            BmChipWrap(
              children: [
                for (final p in state.nearbyLocalities)
                  BmChip(
                    label: p.name,
                    icon: Icons.location_on_outlined,
                    showCheck: false,
                    onTap: () => openResults(context, ref, query.copyWith(place: Opt(p))),
                  ),
              ],
            ),
          ],
          if (ref.watch(appConfigProvider).savedSearchAlertsEnabled) ...[
            const Gap.x4(),
            BmButton(
              label: l.saveSearch,
              icon: Icons.notifications_active_outlined,
              variant: BmButtonVariant.outline,
              size: BmButtonSize.medium,
              onPressed: onSave,
            ),
          ],
        ],
      ),
    );
  }
}

/// Saved searches (up to 10) with alerts when a matching home goes live (J13).
class SavedSearchesScreen extends ConsumerWidget {
  const SavedSearchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = SearchL10n.of(context);
    final value = ref.watch(savedSearchesProvider);
    return BmPage(
      title: l.savedSearchesTitle,
      body: AsyncView<List<SavedSearch>>(
        value: value,
        onRetry: () => ref.invalidate(savedSearchesProvider),
        builder: (items) => items.isEmpty
            ? BmEmptyState(art: BmEmptyArt.search, title: l.savedEmptyTitle, message: l.savedEmptyBody)
            : ListView.separated(
                padding: const EdgeInsets.all(BmSpace.page),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Gap.x3(),
                itemBuilder: (context, i) {
                  final s = items[i];
                  final q = s.query;
                  final name = q.place?.name ?? (q.nearMe ? l.resultsNearMe : l.resultsAll);
                  final filters = l.filtersApplied(q.filters.activeCount);
                  return BmContent(
                    padding: EdgeInsets.zero,
                    child: BmCard(
                      onTap: () => openResults(context, ref, q),
                      // What a screen reader says for the card: which search it opens.
                      semanticLabel: '$name. $filters',
                      child: BmListRow(
                        icon: Icons.bookmark_rounded,
                        title: name,
                        subtitle: '$filters  ·  ${l.savedOn(BmFormat.date(s.createdAt))}',
                        trailing: BmIconButton(
                          icon: Icons.delete_outline_rounded,
                          tooltip: l.deleteSaved,
                          onPressed: () async {
                            await guarded(context, () => ref.read(apiProvider).listings.deleteSavedSearch(s.id));
                            ref.invalidate(savedSearchesProvider);
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
