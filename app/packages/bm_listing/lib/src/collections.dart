import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/listing_l10n.dart';
import 'cards.dart';
import 'sheets.dart';
import 'state.dart';

const double _tabBarClearance = 96;

/// Shown on tenant tabs to a guest: a clear next step instead of an error.
class _SignedOut extends StatelessWidget {
  const _SignedOut({required this.title, required this.art});

  final String title;
  final BmEmptyArt art;

  @override
  Widget build(BuildContext context) => BmEmptyState(
    art: art,
    title: title,
    message: ListingL10n.of(context).favouritesSignedOut,
    actionLabel: context.core.actionSignUp,
    onAction: () => context.push(BmRoutes.signUp(UserRole.tenant)),
    secondaryLabel: context.core.actionSignIn,
    onSecondary: () => context.push(BmRoutes.signIn),
  );
}

/// Favourites tab (FAV-01, FAV-02): unlimited saved homes, and compare up to
/// 3 side by side for tenants with an active plan.
class FavouritesScreen extends ConsumerStatefulWidget {
  const FavouritesScreen({super.key});

  @override
  ConsumerState<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends ConsumerState<FavouritesScreen> {
  static const int _maxCompare = 3;
  final Set<String> _selected = {};
  bool _selecting = false;

  void _startCompare() {
    final l = ListingL10n.of(context);
    if (!ref.read(hasTenantPlanProvider)) {
      BmToast.show(context, l.compareLocked);
      context.push(BmRoutes.plans(PlanAudience.tenant));
      return;
    }
    setState(() => _selecting = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = ListingL10n.of(context);
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return BmPage(
        title: l.favouritesTitle,
        body: _SignedOut(title: l.favouritesTitle, art: BmEmptyArt.heart),
      );
    }
    final value = ref.watch(favouriteListProvider);
    final compareOn = ref.watch(appConfigProvider).compareEnabled;
    final count = value.valueOrNull?.length ?? 0;
    return BmPage(
      title: l.favouritesTitle,
      automaticallyImplyLeading: false,
      actions: [
        if (compareOn && count >= 2)
          _selecting
              ? BmLink(
                  label: context.core.actionCancel,
                  onTap: () => setState(() {
                    _selecting = false;
                    _selected.clear();
                  }),
                )
              : BmLink(label: l.compare, onTap: _startCompare),
      ],
      body: AsyncView<List<ListingPreview>>(
        value: value,
        onRetry: () => ref.invalidate(favouriteListProvider),
        builder: (items) {
          if (items.isEmpty) {
            return BmEmptyState(
              art: BmEmptyArt.heart,
              title: l.favouritesEmptyTitle,
              message: l.favouritesEmptyBody,
              actionLabel: l.startSearching,
              onAction: () => context.go(BmRoutes.home),
            );
          }
          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: () => ref.refresh(favouriteListProvider.future),
                child: CustomScrollView(
                  slivers: [
                    if (_selecting)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(BmSpace.page, 0, BmSpace.page, BmSpace.x3),
                          child: BmBanner(message: l.comparePick),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(BmSpace.page, BmSpace.x2, BmSpace.page, _tabBarClearance + 64),
                      sliver: ListingSliver(
                        itemCount: items.length,
                        itemBuilder: (context, i) {
                          final p = items[i];
                          if (!_selecting) return ListingCard(preview: p, heroScope: 'favourites');
                          final picked = _selected.contains(p.id);
                          return ListingCard(
                            preview: p,
                            heroScope: 'favourites',
                            trailing: BmIconButton(
                              icon: picked ? Icons.check_circle_rounded : Icons.circle_outlined,
                              color: picked ? context.bm.brandPrimary : null,
                              filled: true,
                              tooltip: l.selectForCompare,
                              onPressed: picked || _selected.length < _maxCompare
                                  ? () => setState(() => picked ? _selected.remove(p.id) : _selected.add(p.id))
                                  : null,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              if (_selecting)
                Positioned(
                  left: BmSpace.page,
                  right: BmSpace.page,
                  bottom: _tabBarClearance,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: BmButton(
                        label: l.compareSelected(_selected.length),
                        icon: Icons.compare_arrows_rounded,
                        onPressed: _selected.length >= 2 ? () => context.push(BmRoutes.compareOf(_selected)) : null,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Compare view with aligned rows: rent, deposit, move-in cost, key facts
/// and rules (FAV-02). Scrolls sideways on narrow phones.
class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key, required this.ids});

  final String ids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ListingL10n.of(context);
    final core = context.core;
    final value = ref.watch(compareProvider(ids));
    String yesNo(bool? v) => v == null ? core.notStated : (v ? l.allowed : l.notAllowed);
    String money(int? paise) => paise == null ? core.notStated : BmFormat.inr(paise);
    return BmPage(
      title: l.compareTitle,
      body: AsyncView<List<ListingDetails>>(
        value: value,
        onRetry: () => ref.invalidate(compareProvider(ids)),
        builder: (items) {
          final rows = <(String, String Function(ListingDetails))>[
            (l.rent, (d) => rentLine(context, d.preview)),
            (l.deposit, (d) => money(d.moveInCost.items[MoveInItem.deposit])),
            (l.moveInTitle, (d) => '${BmFormat.inr(d.moveInCost.totalPaise)}${d.moveInCost.isComplete ? '' : ' +'}'),
            (
              l.factType,
              (d) => d.content.specs.bhk == null
                  ? core.categoryLabel(d.preview.category.name)
                  : core.bhkLabel(d.content.specs.bhk!.name),
            ),
            (l.factFurnishing, (d) => core.furnishingLabel(d.content.furnishing?.name ?? '')),
            (
              l.factArea,
              (d) => d.content.specs.areaSqft == null
                  ? core.notStated
                  : l.areaSqft(BmFormat.indianGroup(d.content.specs.areaSqft!)),
            ),
            (l.availability, (d) => BmFormat.availability(core, d.content.terms.availableFrom)),
            (
              l.electricity,
              (d) => d.content.rent.electricityIncluded == null
                  ? core.notStated
                  : (d.content.rent.electricityIncluded! ? l.included : l.paidSeparately),
            ),
            (l.ruleVisitors, (d) => yesNo(d.content.rules.visitors)),
            (l.rulePets, (d) => yesNo(d.content.rules.pets)),
            (l.ruleNonVeg, (d) => yesNo(d.content.rules.nonVegCooking)),
            (
              l.gate,
              (d) => d.content.gate.access24h == true
                  ? core.hours24
                  : (d.content.gate.isAnswered
                        ? l.gateHours(
                            BmFormat.minutesOfDay(d.content.gate.opensAtMinutes!),
                            BmFormat.minutesOfDay(d.content.gate.closesAtMinutes!),
                          )
                        : core.notStated),
            ),
          ];
          return LayoutBuilder(
            builder: (context, constraints) {
              const labelWidth = 124.0;
              final column = ((constraints.maxWidth - labelWidth - BmSpace.page * 2) / items.length).clamp(
                148.0,
                320.0,
              );
              return SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: BmSpace.x8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: BmSpace.page),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(width: labelWidth),
                          for (final d in items)
                            SizedBox(
                              width: column,
                              child: Padding(
                                padding: const EdgeInsets.all(BmSpace.x1),
                                child: Pressable(
                                  onTap: () => context.push(BmRoutes.listing(d.id)),
                                  shape: BmShape.rounded(BmRadius.photo),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      AspectRatio(
                                        aspectRatio: 4 / 3,
                                        child: BmPhoto(
                                          url: d.preview.coverUrl,
                                          thumbUrl: d.preview.coverThumbUrl,
                                          blurHash: d.preview.coverBlurHash,
                                          persist: true,
                                        ),
                                      ),
                                      const Gap.x2(),
                                      Text(
                                        d.preview.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.text.titleSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Gap.x3(),
                      for (final (label, valueOf) in rows)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(top: BorderSide(color: context.bm.hairline)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: BmSpace.x3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: labelWidth,
                                  child: Text(label, style: context.text.labelMedium),
                                ),
                                for (final d in items)
                                  SizedBox(
                                    width: column,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: BmSpace.x1),
                                      child: Text(
                                        valueOf(d),
                                        style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Tagged tab: every home the tenant Tagged, what was shared, Withdraw and
/// Rate (section 3.3). After the plan ends the contact stays hidden until
/// the tenant subscribes again (J8).
class TaggedScreen extends ConsumerWidget {
  const TaggedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ListingL10n.of(context);
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return BmPage(
        title: l.taggedTitle,
        body: _SignedOut(title: l.taggedTitle, art: BmEmptyArt.leads),
      );
    }
    final value = ref.watch(taggedProvider);
    final hasPlan = ref.watch(hasTenantPlanProvider);
    final reviewsOn = ref.watch(appConfigProvider).reviewsEnabled;
    return BmPage(
      title: l.taggedTitle,
      automaticallyImplyLeading: false,
      body: AsyncView<List<TaggedListing>>(
        value: value,
        onRetry: () => ref.invalidate(taggedProvider),
        builder: (items) {
          if (items.isEmpty) {
            return BmEmptyState(
              art: BmEmptyArt.leads,
              title: l.taggedEmptyTitle,
              message: l.taggedEmptyBody,
              actionLabel: l.startSearching,
              onAction: () => context.go(BmRoutes.home),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(taggedProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(BmSpace.page, BmSpace.x2, BmSpace.page, _tabBarClearance),
              itemCount: items.length + (hasPlan ? 0 : 1),
              separatorBuilder: (_, _) => const Gap.x4(),
              itemBuilder: (context, index) {
                if (!hasPlan && index == 0) {
                  return BmContent(
                    padding: EdgeInsets.zero,
                    child: BmBanner(
                      message: l.contactHidden,
                      tone: BmTone.gold,
                      action: BmLink(
                        label: l.unlockButtonPlain,
                        onTap: () => context.push(BmRoutes.plans(PlanAudience.tenant)),
                      ),
                    ),
                  );
                }
                final item = items[index - (hasPlan ? 0 : 1)];
                final tag = item.tag;
                final methods = [if (tag.shareCall) l.call, if (tag.shareWhatsApp) l.whatsapp].join(', ');
                return BmContent(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListingListTile(
                        preview: item.preview,
                        heroScope: 'tagged',
                        trailing: tag.isActive ? null : BmBadge(label: l.withdrawnOn, tone: BmTone.neutral),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(BmSpace.x1, BmSpace.x2, 0, 0),
                        child: Text(
                          '${l.taggedOn(BmFormat.date(tag.taggedAt))}  ·  ${l.taggedShared(methods)}',
                          style: context.text.bodySmall,
                        ),
                      ),
                      if (tag.isActive)
                        Wrap(
                          spacing: BmSpace.x4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Reviews need an active plan and an active Tag (BR-23).
                            if (reviewsOn && hasPlan)
                              BmLink(
                                label: item.myRating == null ? l.rate : l.yourRating(item.myRating!),
                                onTap: () => context.push(BmRoutes.listing(item.preview.id)),
                              ),
                            BmLink(label: l.tagWithdraw, onTap: () => withdrawTag(context, ref, item.preview.id)),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
