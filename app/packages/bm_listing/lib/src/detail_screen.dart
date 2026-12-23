import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/listing_l10n.dart';
import 'cards.dart';
import 'content_view.dart';
import 'sheets.dart';
import 'state.dart';

class _Gone extends ConsumerWidget {
  const _Gone();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ListingL10n.of(context);
    final role = ref.watch(currentUserProvider)?.role;
    return BmEmptyState(
      art: BmEmptyArt.home,
      title: l.listingGone,
      message: l.listingGoneBody,
      actionLabel: context.core.actionClose,
      onAction: () =>
          context.canPop() ? context.pop() : context.go(role == null ? BmRoutes.home : BmRoutes.homeFor(role)),
    );
  }
}

/// Listing details (J2, J3): the free preview with an Unlock card, or the
/// full listing for a tenant with an active plan and for its publisher.
class ListingDetailScreen extends ConsumerWidget {
  const ListingDetailScreen({super.key, required this.id, this.heroTag});

  final String id;

  /// Tag of the card photo that opened this page, for the card-to-details
  /// morph. Null when opened by link.
  final String? heroTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(listingProvider(id));
    final view = value.valueOrNull;
    // Removed, rented out or paused: say so plainly. Trying again cannot help.
    final error = value.hasValue ? null : value.error;
    if (error is ApiException && error.code == ApiErrorCode.notFound) {
      return const Scaffold(body: SafeArea(child: _Gone()));
    }
    final page = AsyncView<ListingView>(
      value: value,
      onRetry: () => ref.invalidate(listingProvider(id)),
      loading: const _DetailSkeleton(),
      builder: (view) => switch (view) {
        LockedListing(:final preview) => _Locked(preview: preview, heroTag: heroTag ?? 'cover-$id'),
        UnlockedListing(:final details) => _Unlocked(details: details, heroTag: heroTag ?? 'cover-$id'),
      },
    );
    return Scaffold(
      // While the listing loads, or could not be loaded, Back stays where the
      // loaded page has it.
      body: view != null
          ? page
          : Stack(
              children: [
                Positioned.fill(child: page),
                const Positioned(
                  left: BmSpace.x1,
                  top: 0,
                  child: SafeArea(bottom: false, child: _BackDisc()),
                ),
              ],
            ),
      bottomNavigationBar: view == null ? null : _ActionBar(view: view),
    );
  }
}

class _BackDisc extends StatelessWidget {
  const _BackDisc();

  @override
  Widget build(BuildContext context) => BmIconButton(
    icon: Icons.arrow_back_rounded,
    filled: true,
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: () => context.canPop() ? context.pop() : context.go(BmRoutes.boot),
  );
}

/// Top photo area with back, share and save controls on glass discs.
class _Header extends StatelessWidget {
  const _Header({required this.preview, required this.child});

  final ListingPreview preview;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = ListingL10n.of(context);
    return Stack(
      children: [
        child,
        Positioned(
          left: BmSpace.x1,
          right: BmSpace.x1,
          top: 0,
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                const _BackDisc(),
                const Spacer(),
                BmIconButton(
                  icon: Icons.ios_share_rounded,
                  filled: true,
                  tooltip: l.share,
                  onPressed: () async {
                    // The share page shows exactly the free preview (WEB-02).
                    await Clipboard.setData(ClipboardData(text: BmRoutes.shareLink(preview.id)));
                    if (context.mounted) BmToast.show(context, l.linkCopied);
                  },
                ),
                FavouriteButton(listingId: preview.id),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.preview});

  final ListingPreview preview;

  @override
  Widget build(BuildContext context) {
    final core = context.core;
    final c = context.bm;
    final p = preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RoleBadge(role: p.publisherRole),
        const Gap.x2(),
        Semantics(header: true, child: Text(p.name, style: context.text.displayLarge)),
        const Gap.x1(),
        Text(
          '${core.categoryLabel(p.category.name)}  ·  ${p.city}',
          style: context.text.bodyLarge?.copyWith(color: c.textSecondary),
        ),
        const Gap.x3(),
        Text(rentLine(context, p), style: BmType.price22.copyWith(color: c.textPrimary)),
        const Gap.x2(),
        RatingSummary(average: p.ratingAvg, count: p.ratingCount),
      ],
    );
  }
}

double _photoHeight(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  // Photos are the hero, but never push the title off a landscape phone.
  return (size.width * 0.72).clamp(200.0, size.height * 0.56);
}

class _Locked extends ConsumerWidget {
  const _Locked({required this.preview, required this.heroTag});

  final ListingPreview preview;
  final String heroTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ListingL10n.of(context);
    final c = context.bm;
    final role = ref.watch(currentUserProvider)?.role;
    final unlocks = [
      (Icons.photo_library_outlined, l.unlockPhotos),
      (Icons.fact_check_outlined, l.unlockDetails),
      (Icons.location_on_outlined, l.unlockAddress),
      (Icons.call_outlined, l.unlockContact),
      (Icons.reviews_outlined, l.unlockReviews),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: BmSpace.x8),
      child: Column(
        children: [
          _Header(
            preview: preview,
            child: SizedBox(
              height: _photoHeight(context),
              width: double.infinity,
              child: Hero(
                tag: heroTag,
                child: BmPhoto(url: preview.coverUrl, blurHash: preview.coverBlurHash, radius: 0, persist: true),
              ),
            ),
          ),
          BmContent(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Gap.x4(),
                _TitleBlock(preview: preview),
                if (preview.lockedPhotoCount > 0) ...[
                  const Gap.x4(),
                  // At least this tall; taller when the text is larger.
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 132),
                    child: LockedPhotosTile(
                      label: context.core.morePhotos(preview.lockedPhotoCount),
                      caption: l.unlockCaption,
                      onTap: role == null || role == UserRole.tenant ? () => _unlock(context, ref) : null,
                    ),
                  ),
                ],
                const Gap.x6(),
                if (role != null && role != UserRole.tenant)
                  // Shared links open the free preview only for owners and brokers.
                  BmBanner(message: l.previewOnlyPublisher)
                else
                  BmCard(
                    premium: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.workspace_premium_rounded, color: c.goldText),
                            const Gap.x2(),
                            Expanded(child: Text(l.unlockTitle, style: context.text.displaySmall)),
                          ],
                        ),
                        const Gap.x2(),
                        Text(l.unlockBody, style: context.text.bodyMedium?.copyWith(color: c.textSecondary)),
                        const Gap.x3(),
                        for (final (icon, text) in unlocks)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Icon(icon, size: 20, color: c.brandPrimary),
                                const Gap.x3(),
                                Expanded(child: Text(text, style: context.text.bodyLarge)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tenants go to the plans; guests are asked to sign up as a tenant first.
void _unlock(BuildContext context, WidgetRef ref) {
  final user = ref.read(currentUserProvider);
  context.push(user == null ? BmRoutes.signUp(UserRole.tenant) : BmRoutes.plans(PlanAudience.tenant));
}

/// The swipeable photos of an unlocked listing. It owns the current page, so
/// swiping repaints the photo area only, never the page below it.
class _Gallery extends StatefulWidget {
  const _Gallery({required this.photos, required this.coverUrl, required this.heroTag});

  final List<ListingPhoto> photos;
  final String? coverUrl;
  final String heroTag;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _photo = 0;

  @override
  Widget build(BuildContext context) {
    final l = ListingL10n.of(context);
    final core = context.core;
    final photos = widget.photos;
    final current = _photo.clamp(0, photos.isEmpty ? 0 : photos.length - 1);
    return SizedBox(
      height: _photoHeight(context),
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            itemCount: photos.length,
            onPageChanged: (i) => setState(() => _photo = i),
            itemBuilder: (context, i) {
              final photo = BmPhoto(
                url: photos[i].url,
                thumbUrl: photos[i].thumbUrl,
                blurHash: photos[i].blurHash,
                radius: 0,
                semanticLabel: core.photoLabel(photos[i].label.name),
                // The cover is public and already on the phone from the card.
                persist: photos[i].url != null && photos[i].url == widget.coverUrl,
              );
              return i == 0 ? Hero(tag: widget.heroTag, child: photo) : photo;
            },
          ),
          if (photos.isNotEmpty)
            Positioned(
              left: BmSpace.x3,
              bottom: BmSpace.x3,
              child: BmBadge(
                label:
                    '${core.photoLabel(photos[current].label.name)}  ·  ${l.photoCounter(current + 1, photos.length)}',
                tone: BmTone.neutral,
                solid: true,
              ),
            ),
        ],
      ),
    );
  }
}

class _Unlocked extends ConsumerStatefulWidget {
  const _Unlocked({required this.details, required this.heroTag});

  final ListingDetails details;
  final String heroTag;

  @override
  ConsumerState<_Unlocked> createState() => _UnlockedState();
}

class _UnlockedState extends ConsumerState<_Unlocked> {
  @override
  Widget build(BuildContext context) {
    final l = ListingL10n.of(context);
    final core = context.core;
    final d = widget.details;
    final photos = d.content.photos;
    final config = ref.watch(appConfigProvider);
    final s = d.signals;
    final newToday = PlanClock.istDate(s.publishedAt) == PlanClock.istDate(DateTime.now());
    // Honest signals: only what the server computed from real data (26.6).
    final signals = [
      if (newToday)
        (l.signalNewToday, BmTone.success)
      else
        (l.signalUpdated(BmFormat.ago(core, s.updatedAt)), BmTone.neutral),
      (BmFormat.availability(core, d.content.terms.availableFrom), BmTone.neutral),
      if (s.recentlyConfirmed == true) (l.signalConfirmed, BmTone.success),
      if (s.recentlyConfirmed == false) (l.signalNotConfirmed, BmTone.warning),
      if (config.honestSignalsEnabled && s.viewedToday != null) (l.signalViewed(s.viewedToday!), BmTone.info),
      if (config.honestSignalsEnabled && s.savedBy != null) (l.signalSaved(s.savedBy!), BmTone.info),
      if (config.honestSignalsEnabled && s.belowTypicalRent) (l.signalBelowTypical, BmTone.success),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: BmSpace.x8),
      child: Column(
        children: [
          _Header(
            preview: d.preview,
            child: _Gallery(photos: photos, coverUrl: d.preview.coverUrl, heroTag: widget.heroTag),
          ),
          BmContent(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Gap.x4(),
                _TitleBlock(preview: d.preview),
                const Gap.x3(),
                BmChipWrap(
                  children: [for (final (label, tone) in signals) BmBadge(label: label, tone: tone)],
                ),
                DetailSection(
                  title: l.moveInTitle,
                  child: MoveInCard(cost: d.moveInCost),
                ),
                DetailSection(
                  title: core.roleLabel(d.publisher.role.name),
                  child: BmCard(
                    child: Row(
                      children: [
                        BmAvatar(initials: _initial(d.publisher.displayName)),
                        const Gap.x3(),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.publisher.displayName, style: context.text.titleMedium),
                              Text(
                                l.publisherSince(BmFormat.monthYear(d.publisher.memberSince)),
                                style: context.text.bodySmall,
                              ),
                              if (d.publisher.whatsappVerified || d.publisher.idVerified)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Wrap(
                                    spacing: BmSpace.x2,
                                    runSpacing: BmSpace.x1,
                                    children: [
                                      if (d.publisher.idVerified)
                                        BmBadge(
                                          label: l.idVerified,
                                          tone: BmTone.success,
                                          icon: Icons.verified_user_rounded,
                                        ),
                                      if (d.publisher.whatsappVerified)
                                        BmBadge(
                                          label: l.whatsappVerified,
                                          tone: BmTone.success,
                                          icon: Icons.verified_rounded,
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ListingContentView(content: d.content, locationExact: d.locationExact, distanceKm: d.distanceKm),
                if (config.reviewsEnabled) _Reviews(details: d),
                if (d.alsoListedBy.isNotEmpty)
                  DetailSection(
                    title: l.alsoListedBy,
                    child: Column(
                      children: [
                        for (final other in d.alsoListedBy)
                          Padding(
                            padding: const EdgeInsets.only(bottom: BmSpace.x3),
                            child: ListingListTile(preview: other, heroScope: 'also-listed'),
                          ),
                      ],
                    ),
                  ),
                const Gap.x6(),
                Center(
                  child: BmLink(
                    label: l.reportTitle,
                    onTap: () => ReportSheet.show(context, target: ReportTarget.listing, targetId: d.id),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Reviews extends StatelessWidget {
  const _Reviews({required this.details});

  final ListingDetails details;

  @override
  Widget build(BuildContext context) {
    final l = ListingL10n.of(context);
    final c = context.bm;
    final d = details;
    return DetailSection(
      title: l.reviews,
      trailing: d.canReview
          ? BmLink(
              label: d.myReview == null ? l.reviewWrite : l.reviewEdit,
              onTap: () => ReviewSheet.show(context, listingId: d.id, existing: d.myReview),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (d.reviews.isEmpty) Text(context.core.noReviewsYet, style: context.text.bodyMedium),
          if (!d.canReview) Text(l.reviewNeedsTag, style: context.text.bodySmall),
          for (final r in d.reviews)
            Padding(
              padding: const EdgeInsets.only(top: BmSpace.x3),
              child: BmCard(
                elevated: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(r.authorName, style: context.text.titleSmall)),
                        Text(BmFormat.date(r.createdAt), style: context.text.labelMedium),
                      ],
                    ),
                    const Gap.x1(),
                    RatingStars(rating: r.stars.toDouble(), semanticLabel: l.reviewStars(r.stars)),
                    if (r.text.isNotEmpty) ...[const Gap.x2(), Text(r.text, style: context.text.bodyMedium)],
                    if (r.reply != null) ...[
                      const Gap.x3(),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(left: BorderSide(color: c.goldOrnament, width: 2)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(left: BmSpace.x3),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.ownerReply, style: context.text.labelLarge),
                              Text(r.reply!.text, style: context.text.bodyMedium),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (!r.isMine)
                      Align(
                        alignment: Alignment.centerRight,
                        child: BmLink(
                          label: context.core.actionReport,
                          onTap: () => ReportSheet.show(context, target: ReportTarget.review, targetId: r.id),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sticky bar: Unlock for the free preview; Tag and Show number once
/// unlocked. A publisher viewing their own listing has no actions here.
/// First letter of a publisher's name for the avatar. A blank name (the API
/// allows it while a profile is incomplete) gives an empty avatar, not a crash.
String _initial(String name) {
  final trimmed = name.trim();
  return trimmed.isEmpty ? '' : trimmed.characters.first.toUpperCase();
}

class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.view});

  final ListingView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ListingL10n.of(context);
    final user = ref.watch(currentUserProvider);
    final isTenant = user?.role == UserRole.tenant;
    final Widget? content = switch (view) {
      LockedListing() =>
        user == null || isTenant
            ? BmButton(
                label: l.unlockButtonPlain,
                icon: Icons.lock_open_rounded,
                onPressed: () => _unlock(context, ref),
              )
            : null,
      // Publishers manage their own listing from the Listings tab; they
      // cannot Tag it or reveal their own number.
      UnlockedListing(:final details) =>
        !isTenant || details.viewerIsPublisher
            ? null
            : _TagAndCall(
                tag: !ref.watch(appConfigProvider).tagEnabled
                    ? null
                    : details.myTag?.isActive ?? false
                    ? BmButton(
                        label: l.tagged,
                        icon: Icons.check_circle_rounded,
                        variant: BmButtonVariant.outline,
                        onPressed: () => withdrawTag(context, ref, details.id),
                      )
                    : BmButton(
                        label: l.tag,
                        variant: BmButtonVariant.outline,
                        onPressed: () => TagSheet.show(context, details),
                      ),
                call: BmButton(
                  label: l.showNumber,
                  icon: Icons.call_rounded,
                  onPressed: () => ContactSheet.show(context, ref, details),
                ),
              ),
    };
    if (content == null) return const SizedBox.shrink();
    return GlassBar(
      borderTop: true,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.symmetric(horizontal: BmSpace.page, vertical: BmSpace.x3),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: content),
        ),
      ),
    );
  }
}

/// The two actions of an unlocked listing: side by side, or one above the
/// other when the phone's text size is large enough that two labels no
/// longer fit across a phone.
class _TagAndCall extends StatelessWidget {
  const _TagAndCall({required this.tag, required this.call});

  final Widget? tag;
  final Widget call;

  @override
  Widget build(BuildContext context) {
    final tag = this.tag;
    if (tag == null) return call;
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(mainAxisSize: MainAxisSize.min, children: [call, const Gap.x2(), tag]);
    }
    return Row(
      children: [
        Expanded(child: tag),
        const Gap.x2(),
        Expanded(child: call),
      ],
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    child: Column(
      children: [
        BmSkeleton(height: _photoHeight(context), radius: 0),
        const BmContent(
          maxWidth: 720,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Gap.x4(),
              BmSkeleton(width: 72, height: 22),
              Gap.x3(),
              BmSkeleton(width: 260, height: 38),
              Gap.x2(),
              BmSkeleton(width: 180, height: 18),
              Gap.x4(),
              BmSkeleton(width: 200, height: 28),
              Gap.x6(),
              BmSkeleton(height: 132, radius: BmRadius.card),
            ],
          ),
        ),
      ],
    ),
  );
}
