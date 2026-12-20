import 'dart:async';
import 'dart:convert';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/search_l10n.dart';

/// The search area picker's choices: popular cities, then every state and
/// union territory. Read from the phone first, then refreshed.
final searchRegionsProvider = FutureProvider<SearchRegions>((ref) {
  final api = ref.watch(apiProvider).listings;
  var alive = true;
  ref.onDispose(() => alive = false);
  return cachedFirst(
    read: (from) => api.searchRegions(from: from),
    onSaved: (saved) => alive ? ref.state = AsyncData(saved) : null,
  );
});

/// The user's search area: a prime city or a state. A search that names no
/// closer place (Browse all, a quick filter, a voice search with filters
/// only) lists homes there, so no search ever reads all of India. Kept on
/// this phone only; nothing personal.
class SearchAreaController extends Notifier<SearchPlace?> {
  static const String _key = 'search.area';

  @override
  SearchPlace? build() => _decode(ref.watch(sharedPreferencesProvider).getString(_key));

  void choose(SearchPlace area) {
    state = area;
    final encoded = jsonEncode({
      'id': area.id,
      'name': area.name,
      'kind': area.kind.name,
      'city': area.city,
      'state': area.state,
    });
    unawaited(ref.read(sharedPreferencesProvider).setString(_key, encoded));
  }

  static SearchPlace? _decode(String? raw) {
    if (raw == null) return null;
    final Object? j;
    try {
      j = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (j is! Map) return null;
    final Map<Object?, Object?> m = j;
    final id = m['id'];
    final kind = PlaceKind.values.asNameMap()[m['kind']];
    if (id is! String || id.isEmpty || kind == null) return null;
    String text(String k) => switch (m[k]) {
      final String s => s,
      _ => '',
    };
    return SearchPlace(id: id, name: text('name'), kind: kind, city: text('city'), state: text('state'));
  }
}

final searchAreaProvider = NotifierProvider<SearchAreaController, SearchPlace?>(SearchAreaController.new);

/// [query] scoped to [area] when it names no place of its own. A state has no
/// centre, so a distance sort falls back to Best Match there.
SearchQuery scopedTo(SearchQuery query, SearchPlace? area) {
  if (query.hasPlace || area == null) return query;
  final scoped = query.copyWith(place: Opt(area));
  return scoped.sort.needsPlace && !scoped.canSortByDistance ? scoped.copyWith(sort: SearchSort.bestMatch) : scoped;
}

/// Opens the search area picker. When [required] the user must choose
/// before going on (first launch): the sheet cannot be dismissed.
Future<SearchPlace?> showSearchAreaPicker(BuildContext context, {bool required = false}) =>
    showModalBottomSheet<SearchPlace>(
      context: context,
      // Above the bottom navigation, which the tab's own navigator sits under.
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: !required,
      enableDrag: !required,
      backgroundColor: Colors.transparent,
      builder: (_) => PopScope(
        canPop: !required,
        child: SearchAreaSheet(required: required),
      ),
    );

/// The search area picker: a royal header with a filter box, the prime
/// cities as large tiles, then every state and union territory.
class SearchAreaSheet extends ConsumerStatefulWidget {
  const SearchAreaSheet({super.key, this.required = false});

  final bool required;

  @override
  ConsumerState<SearchAreaSheet> createState() => _SearchAreaSheetState();
}

class _SearchAreaSheetState extends ConsumerState<SearchAreaSheet> {
  final TextEditingController _filter = TextEditingController();

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _choose(SearchPlace place) {
    BmHaptics.selection();
    ref.read(searchAreaProvider.notifier).choose(place);
    Navigator.of(context).pop(place);
  }

  bool _matches(SearchPlace p, String q) =>
      q.isEmpty || p.name.toLowerCase().contains(q) || p.state.toLowerCase().contains(q);

  @override
  Widget build(BuildContext context) {
    final l = SearchL10n.of(context);
    final c = context.bm;
    final regions = ref.watch(searchRegionsProvider);
    final current = ref.watch(searchAreaProvider);
    final q = _filter.text.trim().toLowerCase();

    final List<Widget> content;
    final data = regions.valueOrNull;
    if (data == null && regions.hasError) {
      content = [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(BmSpace.page),
            child: BmEmptyState(
              title: l.areaLoadFailedTitle,
              message: l.areaLoadFailed,
              art: BmEmptyArt.search,
              actionLabel: l.areaRetry,
              onAction: () => ref.invalidate(searchRegionsProvider),
            ),
          ),
        ),
      ];
    } else if (data == null) {
      content = [
        SliverPadding(
          padding: const EdgeInsets.all(BmSpace.page),
          sliver: SliverList.separated(
            itemCount: 6,
            separatorBuilder: (_, _) => const Gap.x3(),
            itemBuilder: (_, _) => const BmSkeleton(height: 56, radius: BmRadius.card),
          ),
        ),
      ];
    } else {
      final cities = data.primeCities.where((p) => _matches(p, q)).toList();
      // Tiles grow with the text size (up to 200%) so names never clip.
      final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final states = data.states.where((p) => _matches(p, q)).toList();
      content = [
        if (cities.isNotEmpty) ...[
          _heading(context, l.areaPrimeCities),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: BmSpace.page),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                mainAxisExtent: 80 + 44 * textScale,
                mainAxisSpacing: BmSpace.x3,
                crossAxisSpacing: BmSpace.x3,
              ),
              itemCount: cities.length,
              itemBuilder: (_, i) => StaggeredEntrance(
                index: i,
                child: _CityTile(
                  place: cities[i],
                  selected: current?.id == cities[i].id,
                  onTap: () => _choose(cities[i]),
                ),
              ),
            ),
          ),
        ],
        if (states.isNotEmpty) ...[
          _heading(context, l.areaAllStates),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: BmSpace.page),
            sliver: SliverList.builder(
              itemCount: states.length,
              itemBuilder: (_, i) {
                final s = states[i];
                final selected = current?.id == s.id;
                return BmListRow(
                  icon: Icons.map_rounded,
                  title: s.name,
                  onTap: () => _choose(s),
                  trailing: selected
                      ? Icon(Icons.check_circle_rounded, color: c.brandPrimary, semanticLabel: l.areaSelected)
                      : Icon(Icons.chevron_right_rounded, color: c.textSecondary),
                );
              },
            ),
          ),
        ],
        if (cities.isEmpty && states.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(BmSpace.x8),
              child: Text(
                l.areaNoMatch(_filter.text.trim()),
                textAlign: TextAlign.center,
                style: context.text.bodyLarge?.copyWith(color: c.textSecondary),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: BmSpace.x8)),
      ];
    }

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(BmRadius.sheet)),
      child: ColoredBox(
        color: c.surfaceBase,
        child: FractionallySizedBox(
          heightFactor: 0.94,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(child: _header(context, l)),
              ...content,
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(BuildContext context, String title) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(BmSpace.page, BmSpace.x6, BmSpace.page, BmSpace.x3),
    sliver: SliverToBoxAdapter(
      child: Semantics(header: true, child: Text(title, style: context.text.titleMedium)),
    ),
  );

  Widget _header(BuildContext context, SearchL10n l) {
    final c = context.bm;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: BmColors.royalGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(BmRadius.sheet)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(BmSpace.page, BmSpace.x3, BmSpace.page, BmSpace.x6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(BmRadius.pill),
                ),
              ),
            ),
            const Gap.x4(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(gradient: BmColors.champagneGradient, shape: BoxShape.circle),
                  child: Padding(
                    padding: EdgeInsets.all(BmSpace.x3),
                    child: Icon(Icons.travel_explore_rounded, color: BmColors.deepNavy),
                  ),
                ),
                const Spacer(),
                if (!widget.required)
                  IconButton(
                    tooltip: l.areaClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
              ],
            ),
            const Gap.x4(),
            Semantics(
              header: true,
              child: Text(l.areaTitle, style: BmType.display28.copyWith(color: Colors.white)),
            ),
            const Gap.x2(),
            Text(l.areaSubtitle, style: context.text.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.86))),
            const Gap.x4(),
            DecoratedBox(
              decoration: ShapeDecoration(
                color: c.surfaceCard,
                shape: BmShape.rounded(BmRadius.card),
                shadows: BmShadow.level2(c),
              ),
              child: TextField(
                controller: _filter,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                style: context.text.bodyLarge,
                decoration: InputDecoration(
                  hintText: l.areaFilterHint,
                  prefixIcon: Icon(Icons.search_rounded, color: c.brandPrimary),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A prime city: a large tile with its monogram, name and state.
class _CityTile extends StatelessWidget {
  const _CityTile({required this.place, required this.selected, required this.onTap});

  final SearchPlace place;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final shape = BmShape.rounded(BmRadius.card);
    final onTile = selected ? Colors.white : c.textPrimary;
    final initial = place.name.isEmpty ? '?' : place.name.characters.first.toUpperCase();
    return Pressable(
      onTap: onTap,
      shape: shape,
      semanticLabel: '${place.name}, ${place.state}',
      decoration: selected
          ? ShapeDecoration(gradient: BmColors.royalGradient, shape: shape, shadows: BmShadow.level2(c))
          : ShapeDecoration(color: c.surfaceCard, shape: shape, shadows: BmShadow.level1(c)),
      child: Padding(
        padding: const EdgeInsets.all(BmSpace.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(gradient: BmColors.champagneGradient, shape: BoxShape.circle),
                  child: SizedBox.square(
                    dimension: 36,
                    child: Center(
                      child: Text(
                        initial,
                        style: context.text.titleMedium?.copyWith(
                          color: BmColors.deepNavy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                if (selected) const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              ],
            ),
            const Spacer(),
            Text(
              place.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleMedium?.copyWith(color: onTile, fontWeight: FontWeight.w700),
            ),
            Text(
              place.state,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodySmall?.copyWith(color: selected ? Colors.white70 : c.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
