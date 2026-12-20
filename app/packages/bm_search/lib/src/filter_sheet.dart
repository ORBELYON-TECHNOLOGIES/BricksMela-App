import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/search_l10n.dart';
import 'state.dart';

/// All filter groups of section 21.4 F with a live 'Show N homes' button.
/// Every filter is available to every user, including free users.
abstract final class FilterSheet {
  /// Resolves to the chosen filters, or null if the sheet was dismissed.
  static Future<SearchFilters?> show(BuildContext context, SearchState search) {
    final draft = ValueNotifier<SearchFilters>(search.query.filters);
    return BmSheet.show<SearchFilters>(
      context,
      title: SearchL10n.of(context).filters,
      maxWidth: 640,
      owned: [draft],
      builder: (_) => _FilterBody(draft: draft),
      footer: (_) => _FilterFooter(draft: draft, search: search),
    );
  }
}

class _FilterBody extends StatelessWidget {
  const _FilterBody({required this.draft});

  final ValueNotifier<SearchFilters> draft;

  // Slider stops in rupees; the last stop means 'no upper limit'.
  static const double _rentCeiling = 100000;
  // Built-up area in sq ft; the last stop means 'no upper limit'.
  static const double _areaCeiling = 5000;
  // 'Move in by': days from today, with their labels.
  static const List<(int, String)> _moveInBy = [(0, 'now'), (14, 'twoWeeks'), (30, 'oneMonth'), (90, 'threeMonths')];
  static const List<int> _amountStops = [0, 10000, 25000, 50000, 100000, 200000, 500000];

  @override
  Widget build(BuildContext context) {
    final l = SearchL10n.of(context);
    final core = context.core;
    return ValueListenableBuilder<SearchFilters>(
      valueListenable: draft,
      builder: (context, f, _) {
        void set(SearchFilters next) => draft.value = next;
        Widget group(String title, List<Widget> chips) => Padding(
          padding: const EdgeInsets.only(bottom: BmSpace.x6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(title, style: context.text.titleMedium)),
              const Gap.x3(),
              BmChipWrap(children: chips),
            ],
          ),
        );
        List<Widget> flags(List<FilterFlag> values) => [
          for (final flag in values)
            BmChip(
              label: core.flagLabel(flag.name),
              selected: f.flags.contains(flag),
              onTap: () => set(f.copyWith(flags: SearchFilters.toggled(f.flags, flag))),
            ),
        ];
        Widget amount(String title, int? paise, void Function(int? paise) onChanged) {
          final index = paise == null
              ? 0
              : _amountStops.indexWhere((s) => s * 100 >= paise).clamp(1, _amountStops.length - 1);
          return Padding(
            padding: const EdgeInsets.only(bottom: BmSpace.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$title: ${paise == null ? l.anyAmount : l.upTo(BmFormat.inr(paise))}',
                  style: context.text.labelLarge,
                ),
                Slider(
                  value: index.toDouble(),
                  max: (_amountStops.length - 1).toDouble(),
                  divisions: _amountStops.length - 1,
                  semanticFormatterCallback: (v) => v == 0 ? l.anyAmount : BmFormat.inr(_amountStops[v.round()] * 100),
                  onChanged: (v) => onChanged(v == 0 ? null : _amountStops[v.round()] * 100),
                ),
              ],
            ),
          );
        }

        final low = (f.rentMinPaise ?? 0) / 100;
        final high = f.rentMaxPaise == null ? _rentCeiling : (f.rentMaxPaise! / 100).clamp(0, _rentCeiling).toDouble();
        final rentText = switch ((f.rentMinPaise, f.rentMaxPaise)) {
          (null, null) => l.rentAny,
          (final min?, null) => l.rentFrom(BmFormat.inr(min)),
          (null, final max?) => l.rentUpTo(BmFormat.inr(max)),
          (final min?, final max?) => l.rentRange(BmFormat.inr(min), BmFormat.inr(max)),
        };
        final shared = f.category?.isSharedHousing ?? true;
        final areaLow = (f.areaMinSqft ?? 0).toDouble().clamp(0, _areaCeiling).toDouble();
        final areaHigh = f.areaMaxSqft == null
            ? _areaCeiling
            : f.areaMaxSqft!.toDouble().clamp(0, _areaCeiling).toDouble();
        final areaText = switch ((f.areaMinSqft, f.areaMaxSqft)) {
          (null, null) => l.areaAny,
          (final min?, null) => l.areaFrom(BmFormat.indianGroup(min)),
          (null, final max?) => l.areaUpTo(BmFormat.indianGroup(max)),
          (final min?, final max?) => l.areaRange(BmFormat.indianGroup(min), BmFormat.indianGroup(max)),
        };
        final today = DateUtils.dateOnly(DateTime.now());

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            group(l.filterCategory, [
              for (final c in PropertyCategory.values)
                BmChip(
                  label: core.categoryLabel(c.name),
                  selected: f.category == c,
                  onTap: () => set(f.copyWith(category: Opt(f.category == c ? null : c))),
                ),
            ]),
            Text('${l.filterRent}: $rentText', style: context.text.titleMedium),
            RangeSlider(
              values: RangeValues(low.clamp(0, high), high),
              max: _rentCeiling,
              divisions: 100,
              onChanged: (v) => set(
                f.copyWith(
                  rentMinPaise: Opt(v.start <= 0 ? null : v.start.round() * 100),
                  rentMaxPaise: Opt(v.end >= _rentCeiling ? null : v.end.round() * 100),
                ),
              ),
            ),
            const Gap.x4(),
            group(l.filterMoveInBy, [
              for (final (days, choice) in _moveInBy)
                Builder(
                  builder: (context) {
                    final date = today.add(Duration(days: days));
                    final selected = f.availableBy != null && DateUtils.isSameDay(f.availableBy, date);
                    return BmChip(
                      label: l.moveInWithin(choice),
                      selected: selected,
                      onTap: () => set(f.copyWith(availableBy: Opt(selected ? null : date))),
                    );
                  },
                ),
            ]),
            group(l.filterBhk, [
              for (final b in BhkType.values.take(6))
                BmChip(
                  label: core.bhkLabel(b.name),
                  selected: f.bhk.contains(b),
                  onTap: () => set(f.copyWith(bhk: SearchFilters.toggled(f.bhk, b))),
                ),
            ]),
            if (shared)
              group(l.filterSharing, [
                for (final s in SharingType.values)
                  BmChip(
                    label: core.sharingLabel(s.name),
                    selected: f.sharing.contains(s),
                    onTap: () => set(f.copyWith(sharing: SearchFilters.toggled(f.sharing, s))),
                  ),
              ]),
            group(l.filterFurnishing, [
              for (final x in Furnishing.values)
                BmChip(
                  label: core.furnishingLabel(x.name),
                  selected: f.furnishing.contains(x),
                  onTap: () => set(f.copyWith(furnishing: SearchFilters.toggled(f.furnishing, x))),
                ),
            ]),
            group(l.filterWho, [
              for (final p in TenantPreference.values)
                BmChip(
                  label: core.preferenceLabel(p.name),
                  selected: f.preferences.contains(p),
                  onTap: () => set(f.copyWith(preferences: SearchFilters.toggled(f.preferences, p))),
                ),
            ]),
            if (shared)
              group(l.filterGender, [
                for (final g in GenderPreference.values)
                  BmChip(
                    label: core.genderLabel(g.name),
                    selected: f.gender == g,
                    onTap: () => set(f.copyWith(gender: Opt(f.gender == g ? null : g))),
                  ),
              ]),
            group(l.filterPublisher, [
              for (final r in UserRole.values)
                BmChip(
                  label: core.roleLabel(r.name),
                  selected: f.publishers.contains(r),
                  onTap: () => set(f.copyWith(publishers: SearchFilters.toggled(f.publishers, r))),
                ),
            ]),
            group(l.filterFood, [
              ...flags(const [FilterFlag.foodIncluded, FilterFlag.foodAvailable]),
              ...flags(const [FilterFlag.ac, FilterFlag.wifi, FilterFlag.lift, FilterFlag.powerBackup]),
            ]),
            if (shared) ...[
              group(l.filterMeals, [
                for (final m in MealType.values)
                  BmChip(
                    label: core.mealLabel(m.name),
                    selected: f.meals.contains(m),
                    onTap: () => set(f.copyWith(meals: SearchFilters.toggled(f.meals, m))),
                  ),
              ]),
              group(l.filterDiet, [
                for (final d in const [DietType.veg, DietType.nonVeg])
                  BmChip(
                    label: core.dietLabel(d.name),
                    selected: f.diet == d,
                    onTap: () => set(f.copyWith(diet: Opt(f.diet == d ? null : d))),
                  ),
              ]),
            ],
            group(l.filterTrust, flags(const [FilterFlag.rating4Plus, FilterFlag.recentlyConfirmed])),
            group(
              l.filterCosts,
              flags(const [FilterFlag.electricityIncluded, FilterFlag.maintenanceIncluded, FilterFlag.noBrokerage]),
            ),
            amount(l.filterMaxDeposit, f.maxDepositPaise, (v) => set(f.copyWith(maxDepositPaise: Opt(v)))),
            Text('${l.filterArea}: $areaText', style: context.text.titleMedium),
            RangeSlider(
              values: RangeValues(areaLow.clamp(0, areaHigh), areaHigh),
              max: _areaCeiling,
              divisions: 50,
              labels: RangeLabels(BmFormat.indianGroup(areaLow.round()), BmFormat.indianGroup(areaHigh.round())),
              onChanged: (v) => set(
                f.copyWith(
                  areaMinSqft: Opt(v.start <= 0 ? null : v.start.round()),
                  areaMaxSqft: Opt(v.end >= _areaCeiling ? null : v.end.round()),
                ),
              ),
            ),
            const Gap.x4(),
            amount(l.filterMaxMoveIn, f.maxMoveInPaise, (v) => set(f.copyWith(maxMoveInPaise: Opt(v)))),
            group(
              l.filterRules,
              flags(const [
                FilterFlag.couplesAllowed,
                FilterFlag.visitorsAllowed,
                FilterFlag.petsAllowed,
                FilterFlag.nonVegAllowed,
                FilterFlag.smokingAllowed,
                FilterFlag.access24h,
                FilterFlag.ownerNotOnPremises,
              ]),
            ),
            group(
              l.filterFacilities,
              flags(const [
                FilterFlag.attachedWashroom,
                FilterFlag.bikeParking,
                FilterFlag.carParking,
                FilterFlag.gasPipeline,
                FilterFlag.gated,
              ]),
            ),
            group(l.filterNearby, flags(const [FilterFlag.nearMetro, FilterFlag.nearRailway, FilterFlag.nearBusStop])),
          ],
        );
      },
    );
  }
}

/// Reset plus the live count. Count requests are debounced, a count that a
/// newer choice replaced is given up, and outdated answers are dropped, so
/// the number never flickers (SEARCH-10).
class _FilterFooter extends ConsumerStatefulWidget {
  const _FilterFooter({required this.draft, required this.search});

  final ValueNotifier<SearchFilters> draft;
  final SearchState search;

  @override
  ConsumerState<_FilterFooter> createState() => _FilterFooterState();
}

class _FilterFooterState extends ConsumerState<_FilterFooter> {
  static const Duration _debounce = Duration(milliseconds: 250);
  Timer? _timer;
  Cancel? _cancel;
  int _generation = 0;
  late int _count = widget.search.total;

  @override
  void initState() {
    super.initState();
    widget.draft.addListener(_schedule);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cancel?.call();
    widget.draft.removeListener(_schedule);
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(_debounce, _fetch);
  }

  Future<void> _fetch() async {
    final generation = ++_generation;
    final query = widget.search.query.copyWith(filters: widget.draft.value);
    _cancel?.call();
    final cancel = _cancel = Cancel();
    try {
      final count = await ref.read(apiProvider).listings.count(query, position: widget.search.position, cancel: cancel);
      if (mounted && generation == _generation) setState(() => _count = count);
    } on RequestCancelled {
      // A newer choice is being counted.
    } on ApiException {
      // Keep the last known count; applying the filters still works.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = SearchL10n.of(context);
    final capped = _count > SearchPage.countCap;
    return Row(
      children: [
        BmButton(
          label: l.reset,
          variant: BmButtonVariant.ghost,
          expand: false,
          onPressed: () => widget.draft.value = SearchFilters.none,
        ),
        const Gap.x3(),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _count.toDouble()),
              duration: BmMotion.of(context, BmMotion.standard),
              builder: (context, value, _) => BmButton(
                label: capped ? l.showHomesCapped : l.showHomes(BmFormat.indianGroup(value.round())),
                onPressed: () => Navigator.of(context).pop(widget.draft.value),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The 18 sorts, Best Match first with an explanation (section 21.4 E).
abstract final class SortSheet {
  static Future<SearchSort?> show(BuildContext context, SearchQuery query) {
    final l = SearchL10n.of(context);
    return BmSheet.show<SearchSort>(
      context,
      title: l.sortTitle,
      builder: (ctx) {
        final core = ctx.core;
        final c = ctx.bm;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final sort in SearchSort.values)
              Builder(
                builder: (context) {
                  final selected = sort == query.sort;
                  // Distance sorts only make sense around a place.
                  final enabled = !sort.needsPlace || query.canSortByDistance;
                  return Semantics(
                    selected: selected,
                    child: BmListRow(
                      title: core.sortLabel(sort.name),
                      subtitle: switch (sort) {
                        SearchSort.bestMatch => l.bestMatchInfo,
                        _ when !enabled => l.sortNeedsPlace,
                        _ => null,
                      },
                      onTap: enabled ? () => Navigator.of(context).pop(sort) : null,
                      trailing: Icon(
                        selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                        color: selected ? c.brandPrimary : c.hairline,
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
