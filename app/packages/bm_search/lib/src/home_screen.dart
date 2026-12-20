import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:bm_listing/bm_listing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../l10n/gen/search_l10n.dart';
import 'area.dart';
import 'state.dart';

/// Starts a search and opens the results. A search that names no place is
/// scoped to the search area, chosen first if this phone has none yet.
void openResults(BuildContext context, WidgetRef ref, SearchQuery query, {GeoPoint? position}) =>
    unawaited(_openResults(context, ref, query, position: position));

Future<void> _openResults(BuildContext context, WidgetRef ref, SearchQuery query, {GeoPoint? position}) async {
  var area = ref.read(searchAreaProvider);
  if (!query.hasPlace && area == null) {
    area = await showSearchAreaPicker(context, required: true);
    if (area == null || !context.mounted) return;
  }
  unawaited(ref.read(searchProvider.notifier).run(scopedTo(query, area), position: position));
  final onResults = GoRouterState.of(context).matchedLocation == BmRoutes.results;
  if (!onResults) unawaited(context.push(BmRoutes.results));
}

/// 'Near me': asks for location only now; if denied, search simply continues
/// by place (SEARCH-02).
Future<void> searchNearMe(BuildContext context, WidgetRef ref, {SearchFilters filters = SearchFilters.none}) async {
  final l = SearchL10n.of(context);
  final result = await ref.read(deviceLocationProvider).current();
  if (!context.mounted) return;
  final point = result.point;
  if (point == null) {
    BmToast.show(context, result.failure == LocationFailure.denied ? l.nearMeDenied : l.nearMeUnavailable);
    return;
  }
  openResults(context, ref, SearchQuery(nearMe: true, filters: filters), position: point);
}

/// Voice search with the phone's own speech recognition (SEARCH-11). The
/// recognised text is parsed by the server into a place and filters.
class VoiceSearch {
  VoiceSearch();

  final SpeechToText _speech = SpeechToText();

  /// Listens once and returns the recognised words, or null if speech is
  /// unavailable or nothing was heard.
  Future<String?> listenOnce() async {
    final completer = Completer<String?>();
    void finish(String? words) {
      if (!completer.isCompleted) completer.complete(words == null || words.trim().isEmpty ? null : words.trim());
    }

    try {
      final available = await _speech.initialize(
        onError: (_) => finish(null),
        onStatus: (status) {
          if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) {
            Future<void>.delayed(const Duration(milliseconds: 400), () => finish(_speech.lastRecognizedWords));
          }
        },
      );
      if (!available) return null;
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: 'en_IN',
          listenFor: const Duration(seconds: 10),
          pauseFor: const Duration(seconds: 3),
        ),
        onResult: (SpeechRecognitionResult r) {
          if (r.finalResult) finish(r.recognizedWords);
        },
      );
      return await completer.future.timeout(const Duration(seconds: 14), onTimeout: () => _speech.lastRecognizedWords);
    } on Exception {
      return null;
    } finally {
      await _speech.stop();
    }
  }
}

final voiceSearchProvider = Provider<VoiceSearch>((ref) => VoiceSearch());

/// Runs a voice search end to end and opens the results.
Future<void> runVoiceSearch(BuildContext context, WidgetRef ref) async {
  final l = SearchL10n.of(context);
  BmToast.show(context, l.voiceListening);
  final words = await ref.read(voiceSearchProvider).listenOnce();
  if (!context.mounted) return;
  if (words == null) return BmToast.show(context, l.voiceUnavailable);
  final parsed = await guarded(context, () => ref.read(apiProvider).listings.parseQuery(words));
  if (parsed == null || !context.mounted) return;
  if (parsed.place == null && parsed.filters.isEmpty) return BmToast.show(context, l.voiceNotUnderstood);
  openResults(context, ref, SearchQuery(place: parsed.place, filters: parsed.filters));
}

/// Tenant home (J2): one smart search box with voice, quick chips, Near me,
/// recent searches, popular localities and recently viewed homes. Guests can
/// search without signing in.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = SearchL10n.of(context);
    final user = ref.watch(currentUserProvider);
    final config = ref.watch(appConfigProvider);
    final helpers = ref.watch(searchHelpersProvider).valueOrNull;
    final recent = ref.watch(recentSearchesProvider).valueOrNull ?? const <SearchPlace>[];
    final viewed = ref.watch(recentlyViewedProvider).valueOrNull ?? const <ListingPreview>[];
    final area = ref.watch(searchAreaProvider);

    Widget section(String title, Widget child, {Widget? action}) => Padding(
      padding: const EdgeInsets.only(top: BmSpace.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(header: true, child: Text(title, style: context.text.titleMedium)),
              ),
              ?action,
            ],
          ),
          const Gap.x3(),
          child,
        ],
      ),
    );
    Widget places(List<SearchPlace> items, IconData icon) => BmChipWrap(
      children: [
        for (final p in items)
          BmChip(
            label: p.name,
            icon: icon,
            showCheck: false,
            onTap: () => openResults(context, ref, SearchQuery(place: p)),
          ),
      ],
    );

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(searchHelpersProvider)
            ..invalidate(recentSearchesProvider)
            ..invalidate(recentlyViewedProvider);
          await ref.read(searchHelpersProvider.future).catchError((Object _) => const SearchHelpers());
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: BmColors.royalGradient,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(BmRadius.sheet)),
                ),
                child: SafeArea(
                  bottom: false,
                  child: BmContent(
                    maxWidth: BmBreakpoints.wideContentMax,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, BmSpace.x6, 0, BmSpace.x6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const BmLogoMark(size: 44, onDark: true),
                          const Gap.x4(),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: Semantics(
                              header: true,
                              child: Text(
                                user == null ? l.homeGreeting : l.homeGreetingName(user.firstName),
                                style: BmType.display34.copyWith(color: Colors.white),
                              ),
                            ),
                          ),
                          const Gap.x4(),
                          _AreaPill(area: area),
                          const Gap.x4(),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 640),
                            child: _SearchBar(voiceEnabled: config.voiceSearchEnabled),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: BmContent(
                maxWidth: BmBreakpoints.wideContentMax,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    section(
                      l.quickFilters,
                      BmChipWrap(
                        children: [
                          BmChip(
                            label: l.nearMe,
                            icon: Icons.near_me_rounded,
                            showCheck: false,
                            onTap: () => searchNearMe(context, ref),
                          ),
                          for (final chip in helpers?.quickChips ?? const <QuickChip>[])
                            BmChip(
                              label: chip.label,
                              showCheck: false,
                              onTap: () => openResults(context, ref, SearchQuery(filters: chip.filters)),
                            ),
                        ],
                      ),
                    ),
                    if (recent.isNotEmpty)
                      section(
                        l.recentSearches,
                        places(recent, Icons.history_rounded),
                        action: BmLink(
                          label: l.clearRecent,
                          onTap: () async {
                            await guarded(context, ref.read(apiProvider).listings.clearRecentSearches);
                            ref.invalidate(recentSearchesProvider);
                          },
                        ),
                      ),
                    if (helpers != null && helpers.popularLocalities.isNotEmpty)
                      section(l.popularLocalities, places(helpers.popularLocalities, Icons.location_on_outlined)),
                    // Featured homes appear only while Boost is switched on.
                    if (config.boostEnabled && helpers != null && helpers.featured.isNotEmpty)
                      section(l.featuredHomes, ListingRail(items: helpers.featured, heroScope: 'home-featured')),
                    if (viewed.isNotEmpty)
                      section(l.recentlyViewed, ListingRail(items: viewed, heroScope: 'home-recent')),
                    const Gap.x6(),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: BmButton(
                          label: area == null ? l.browseAll : l.browseAllIn(area.name),
                          variant: BmButtonVariant.outline,
                          icon: Icons.travel_explore_rounded,
                          onPressed: () => openResults(context, ref, const SearchQuery()),
                        ),
                      ),
                    ),
                    // Clearance for the frosted bottom navigation.
                    const SizedBox(height: 112),
                    // First launch: a search area must be chosen.
                    const _RequireArea(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 'Searching in West Bengal': opens the search area picker.
class _AreaPill extends StatelessWidget {
  const _AreaPill({required this.area});

  final SearchPlace? area;

  @override
  Widget build(BuildContext context) {
    final l = SearchL10n.of(context);
    final shape = BmShape.rounded(BmRadius.pill);
    return Pressable(
      onTap: () => unawaited(showSearchAreaPicker(context)),
      shape: shape,
      semanticLabel: area == null ? l.areaChoose : '${l.areaSearchingIn(area!.name)}. ${l.areaChange}',
      decoration: ShapeDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        shape: StadiumBorder(side: BorderSide(color: BmColors.lightGold.withValues(alpha: 0.55))),
      ),
      // The whole pill is the touch area: 48 dp high at least.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kBmMinTouch),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: BmSpace.x4, vertical: BmSpace.x2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.place_rounded, size: 18, color: BmColors.lightGold),
              const Gap.x2(),
              Flexible(
                child: Text(
                  area == null ? l.areaChoose : l.areaSearchingIn(area!.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelLarge?.copyWith(color: Colors.white),
                ),
              ),
              const Gap.x1(),
              const Icon(Icons.expand_more_rounded, size: 20, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the search area picker once, unskippable, when this phone has no
/// search area yet.
class _RequireArea extends ConsumerStatefulWidget {
  const _RequireArea();

  @override
  ConsumerState<_RequireArea> createState() => _RequireAreaState();
}

class _RequireAreaState extends ConsumerState<_RequireArea> {
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _asked || ref.read(searchAreaProvider) != null) return;
      _asked = true;
      unawaited(showSearchAreaPicker(context, required: true));
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _SearchBar extends ConsumerWidget {
  const _SearchBar({required this.voiceEnabled});

  final bool voiceEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = SearchL10n.of(context);
    final c = context.bm;
    final shape = BmShape.rounded(BmRadius.card);
    return Row(
      children: [
        Expanded(
          child: Hero(
            tag: 'search-box',
            child: Pressable(
              onTap: () => context.push(BmRoutes.search),
              semanticLabel: l.searchBoxLabel,
              shape: shape,
              decoration: ShapeDecoration(color: c.surfaceCard, shape: shape, shadows: BmShadow.level2(c)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: BmSpace.x4),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, color: c.brandPrimary),
                      const Gap.x3(),
                      Expanded(
                        child: Text(
                          l.searchHint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodyLarge?.copyWith(color: c.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (voiceEnabled) ...[
          const Gap.x2(),
          BmIconButton(
            icon: Icons.mic_rounded,
            filled: true,
            tooltip: l.voiceSearch,
            onPressed: () => runVoiceSearch(context, ref),
          ),
        ],
      ],
    );
  }
}
