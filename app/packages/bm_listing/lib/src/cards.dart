import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/listing_l10n.dart';
import 'state.dart';

/// Heart button: fills with a small spring and a light haptic. Favourites
/// are free and unlimited for signed-in tenants; guests are asked to sign up.
class FavouriteButton extends ConsumerWidget {
  const FavouriteButton({super.key, required this.listingId, this.onPhoto = true});

  final String listingId;
  final bool onPhoto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ListingL10n.of(context);
    final user = ref.watch(currentUserProvider);
    // Owners and brokers have no favourites (BR-05).
    if (user != null && user.role != UserRole.tenant) return const SizedBox.shrink();
    if (!ref.watch(appConfigProvider).favouritesEnabled) return const SizedBox.shrink();
    final saved = ref.watch(favouritesProvider.select((v) => v.valueOrNull?.contains(listingId) ?? false));
    return AnimatedScale(
      scale: saved ? 1.08 : 1,
      duration: BmMotion.of(context, BmMotion.standard),
      curve: Curves.elasticOut,
      child: BmIconButton(
        icon: saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        color: saved ? BmColors.ember : null,
        filled: onPhoto,
        tooltip: saved ? l.removeFavourite : l.saveFavourite,
        onPressed: () async {
          if (user == null) {
            BmToast.show(context, l.signUpToSave);
            return context.push<void>(BmRoutes.signUp(UserRole.tenant));
          }
          BmHaptics.light();
          final ok = await ref.read(favouritesProvider.notifier).toggle(listingId);
          if (!ok && context.mounted) BmToast.show(context, context.core.errNetwork, tone: BmTone.error);
        },
      ),
    );
  }
}

/// Shape of the cover photo on a card.
const double _coverAspect = 16 / 10;

/// Hero tag linking a card's cover photo to the details page it opens.
String coverHeroTag(String listingId, String scope) => 'cover-$listingId@$scope';

/// Large photo card for search results and favourites. Shows only the free
/// preview: cover, name, type, rent, badge, city, rating (BR-10).
class ListingCard extends StatelessWidget {
  const ListingCard({super.key, required this.preview, this.trailing, this.heroScope = 'results'});

  final ListingPreview preview;

  /// Where this card is shown. The same home can appear on several tabs
  /// that are alive at once (results, favourites, tagged), so the photo's
  /// hero tag is unique per place.
  final String heroScope;

  /// Replaces the heart (compare checkbox on the favourites screen).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final core = context.core;
    final l = ListingL10n.of(context);
    final p = preview;
    return BmCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push(BmRoutes.listing(p.id), extra: coverHeroTag(p.id, heroScope)),
      semanticLabel: '${p.name}, ${core.categoryLabel(p.category.name)}, ${p.city}, ${rentLine(context, p)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: _coverAspect,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Hero(
                  tag: coverHeroTag(p.id, heroScope),
                  child: BmPhoto(
                    url: p.coverUrl,
                    thumbUrl: p.coverThumbUrl,
                    blurHash: p.coverBlurHash,
                    radius: BmRadius.card,
                    persist: true,
                  ),
                ),
                Positioned(
                  left: BmSpace.x3,
                  top: BmSpace.x3,
                  child: Row(
                    children: [
                      RoleBadge(role: p.publisherRole, solid: true),
                      if (p.featured) ...[const Gap.x2(), BmGoldBadge(label: l.featured)],
                    ],
                  ),
                ),
                Positioned(
                  right: BmSpace.x1,
                  top: BmSpace.x1,
                  child: trailing ?? FavouriteButton(listingId: p.id),
                ),
                if (p.lockedPhotoCount > 0)
                  Positioned(
                    right: BmSpace.x3,
                    bottom: BmSpace.x3,
                    child: BmBadge(
                      label: core.morePhotos(p.lockedPhotoCount),
                      icon: Icons.photo_library_outlined,
                      tone: BmTone.neutral,
                      solid: true,
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BmSpace.x4),
            child: _PreviewText(preview: p),
          ),
        ],
      ),
    );
  }
}

/// Compact list row: the same free preview at a glance.
class ListingListTile extends StatelessWidget {
  const ListingListTile({super.key, required this.preview, this.trailing, this.heroScope = 'results'});

  final ListingPreview preview;
  final String heroScope;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = preview;
    return BmCard(
      padding: const EdgeInsets.all(BmSpace.x3),
      onTap: () => context.push(BmRoutes.listing(p.id), extra: coverHeroTag(p.id, heroScope)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            height: 104,
            child: BmPhotoSize(
              size: const Size.square(104),
              child: Hero(
                tag: coverHeroTag(p.id, heroScope),
                // 104 px: the 400 px thumbnail is sharp enough (MEDIA-05).
                child: BmPhoto(url: p.coverThumbUrl ?? p.coverUrl, blurHash: p.coverBlurHash, persist: true),
              ),
            ),
          ),
          const Gap.x3(),
          // The heart sits level with the role badge and outside the text
          // column, so the name, place and rent keep the tile's full width.
          // A status badge passed as [trailing] joins the role badge instead.
          Expanded(
            child: trailing != null
                ? _PreviewText(preview: p, compact: true, status: trailing)
                : Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _PreviewText(preview: p, compact: true),
                      PositionedDirectional(
                        top: -BmSpace.x3,
                        end: -BmSpace.x3,
                        child: FavouriteButton(listingId: p.id, onPhoto: false),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _PreviewText extends StatelessWidget {
  const _PreviewText({required this.preview, this.compact = false, this.status});

  final ListingPreview preview;
  final bool compact;

  /// Shown beside the role badge of a compact tile, in place of the heart.
  final Widget? status;

  @override
  Widget build(BuildContext context) {
    final core = context.core;
    final c = context.bm;
    final p = preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (compact)
          Padding(
            // Without a status badge the corner is left free for the heart.
            padding: EdgeInsetsDirectional.only(bottom: 6, end: status == null ? 40 : 0),
            child: Wrap(
              spacing: BmSpace.x2,
              runSpacing: BmSpace.x1,
              children: [
                RoleBadge(role: p.publisherRole),
                ?status,
              ],
            ),
          ),
        Text(
          p.name,
          maxLines: compact ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: compact ? context.text.titleMedium : context.text.displaySmall,
        ),
        const Gap.x1(),
        Text(
          '${core.categoryLabel(p.category.name)}  ·  ${p.city}',
          maxLines: compact ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        const Gap.x2(),
        Wrap(
          spacing: BmSpace.x3,
          runSpacing: BmSpace.x1,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(rentLine(context, p), style: BmType.price18.copyWith(color: c.textPrimary)),
            RatingSummary(average: p.ratingAvg, count: p.ratingCount, size: 14),
          ],
        ),
      ],
    );
  }
}

/// Skeleton with the exact shape of a [ListingCard], so results do not jump
/// when they arrive.
class ListingCardSkeleton extends StatelessWidget {
  const ListingCardSkeleton({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return const BmCard(
        padding: EdgeInsets.all(BmSpace.x3),
        child: Row(
          children: [
            BmSkeleton(width: 104, height: 104, radius: BmRadius.photo),
            Gap.x3(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BmSkeleton(width: 64, height: 18),
                  Gap.x2(),
                  BmSkeleton(height: 18),
                  Gap.x2(),
                  BmSkeleton(width: 120, height: 14),
                  Gap.x2(),
                  BmSkeleton(width: 140, height: 20),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return const BmCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: BmSkeleton(height: double.infinity, radius: BmRadius.card),
          ),
          Padding(
            padding: EdgeInsets.all(BmSpace.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BmSkeleton(width: 200, height: 26),
                Gap.x2(),
                BmSkeleton(width: 140, height: 14),
                Gap.x3(),
                BmSkeleton(width: 160, height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Responsive sliver of listing cards: one column on phones, more on wider
/// windows. Cards take their natural height, so nothing overflows at any
/// width or text size; cards in the same row are stretched to match.
class ListingSliver extends StatelessWidget {
  const ListingSliver({super.key, required this.itemCount, required this.itemBuilder, this.compact = false});

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.crossAxisExtent / (compact ? 560 : 440)).ceil().clamp(1, 6);
        final rows = (itemCount / columns).ceil();
        final cardWidth = (constraints.crossAxisExtent - (columns - 1) * BmSpace.x4) / columns;
        return BmPhotoSize(
          size: Size(cardWidth, cardWidth / _coverAspect),
          child: SliverList.separated(
            itemCount: rows,
            separatorBuilder: (_, _) => const SizedBox(height: BmSpace.x4),
            itemBuilder: (context, row) {
              final first = row * columns;
              if (columns == 1) return itemBuilder(context, first);
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = first; i < first + columns; i++) ...[
                      if (i > first) const SizedBox(width: BmSpace.x4),
                      Expanded(child: i < itemCount ? itemBuilder(context, i) : const SizedBox.shrink()),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// A horizontal rail of free-preview cards at their natural height.
class ListingRail extends StatelessWidget {
  const ListingRail({super.key, required this.items, required this.heroScope, this.cardWidth = 260});

  final List<ListingPreview> items;
  final String heroScope;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    return BmPhotoSize(
      size: Size(cardWidth, cardWidth / _coverAspect),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, item) in items.indexed) ...[
                if (i > 0) const SizedBox(width: BmSpace.x3),
                SizedBox(
                  width: cardWidth,
                  child: ListingCard(preview: item, heroScope: heroScope),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
