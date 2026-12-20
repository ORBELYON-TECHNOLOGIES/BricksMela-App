import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/post_l10n.dart';
import 'documents.dart';
import 'post_state.dart';

/// Listings tab (J6): the status of every listing with availability
/// confirmation, edit, pause, mark rented / relist and beds per room option.
/// Tenants see the same screen for their roommate listings (J7).
class MyListingsScreen extends ConsumerStatefulWidget {
  const MyListingsScreen({super.key, this.roommate = false});

  final bool roommate;

  @override
  ConsumerState<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends ConsumerState<MyListingsScreen> {
  static const String _celebratedKey = 'post.celebrated';
  static const Duration _recentlyLive = Duration(hours: 24);

  /// Listing-live celebration (SRS 27.4), once per listing.
  void _celebrate(List<PublisherListing> listings) {
    final prefs = ref.read(sharedPreferencesProvider);
    final done = prefs.getStringList(_celebratedKey) ?? const <String>[];
    final now = DateTime.now();
    final fresh = listings.where(
      (x) =>
          x.status == ListingStatus.live &&
          x.publishedAt != null &&
          now.difference(x.publishedAt!) < _recentlyLive &&
          !done.contains(x.id),
    );
    final listing = fresh.firstOrNull;
    if (listing == null) return;
    unawaited(prefs.setStringList(_celebratedKey, [...done, listing.id]));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _LiveCelebration.show(context, listing);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    ref.listen(myListingsProvider, (_, next) {
      final items = next.valueOrNull;
      if (items != null) _celebrate(items);
    });
    final value = ref.watch(myListingsProvider);
    return BmPage(
      title: widget.roommate ? l.roommateTitle : l.listingsTitle,
      automaticallyImplyLeading: widget.roommate,
      actions: [
        BmButton(
          label: l.postProperty,
          icon: Icons.add_rounded,
          size: BmButtonSize.small,
          expand: false,
          onPressed: () => context.push(BmRoutes.postNew),
        ),
      ],
      body: AsyncView<List<PublisherListing>>(
        value: value,
        onRetry: () => ref.invalidate(myListingsProvider),
        builder: (items) => items.isEmpty
            ? BmEmptyState(
                art: BmEmptyArt.home,
                title: l.listingsEmptyTitle,
                message: l.listingsEmptyBody,
                actionLabel: l.postProperty,
                onAction: () => context.push(BmRoutes.postNew),
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(myListingsProvider.future),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(0, BmSpace.x2, 0, 112),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Gap.x4(),
                  itemBuilder: (context, i) => BmContent(child: _ListingTile(listing: items[i])),
                ),
              ),
      ),
    );
  }
}

class _ListingTile extends ConsumerStatefulWidget {
  const _ListingTile({required this.listing});

  final PublisherListing listing;

  @override
  ConsumerState<_ListingTile> createState() => _ListingTileState();
}

class _ListingTileState extends ConsumerState<_ListingTile> {
  bool _busy = false;

  Future<void> _run(Future<Object?> Function() action, {String? done}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final result = await guarded(context, () async {
      await action();
      return true;
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (result != true) return;
    ref.invalidate(myListingsProvider);
    if (done != null) BmToast.show(context, done, tone: BmTone.success);
  }

  Future<void> _delete() async {
    final l = PostL10n.of(context);
    final confirmed = await BmSheet.confirm(
      context,
      title: l.deleteTitle,
      message: l.deleteBody,
      confirmLabel: context.core.actionDelete,
      cancelLabel: context.core.actionCancel,
      destructive: true,
    );
    if (confirmed) await _run(() => ref.read(apiProvider).publisher.deleteListing(widget.listing.id), done: l.deleted);
  }

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final core = context.core;
    final c = context.bm;
    final x = widget.listing;
    final api = ref.read(apiProvider).publisher;
    final actions = ListingTransitions.actionsFor(x.status);
    final cover = x.content.cover;
    final needsConfirm = x.status == ListingStatus.liveNotConfirmed || x.status == ListingStatus.pausedNotConfirmed;
    final banner = switch (x.status) {
      ListingStatus.liveNotConfirmed || ListingStatus.pausedNotConfirmed => l.notConfirmedBanner,
      ListingStatus.pausedPlanExpired => l.planExpiredBanner,
      ListingStatus.rejected => x.statusNote ?? l.rejectedBanner,
      ListingStatus.changesRequested || ListingStatus.suspended => x.statusNote,
      _ => null,
    };
    Widget stat(String label, int value) => Expanded(
      child: Column(
        children: [
          Text(BmFormat.indianGroup(value), style: BmType.price18.copyWith(color: c.textPrimary)),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelMedium,
          ),
        ],
      ),
    );
    Widget action(String label, IconData icon, VoidCallback onTap, {bool primary = false, bool destructive = false}) =>
        BmButton(
          label: label,
          icon: icon,
          size: BmButtonSize.small,
          expand: false,
          variant: destructive
              ? BmButtonVariant.danger
              : primary
              ? BmButtonVariant.secondary
              : BmButtonVariant.outline,
          onPressed: _busy ? null : onTap,
        );

    return BmCard(
      padding: const EdgeInsets.all(BmSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 88,
                height: 88,
                child: BmPhoto(url: cover?.url, blurHash: cover?.blurHash),
              ),
              const Gap.x3(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListingStatusBadge(status: x.status),
                    const Gap.x1(),
                    Text(
                      x.content.name.isEmpty ? l.untitled : x.content.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium,
                    ),
                    Text(
                      BmFormat.rent(core, x.content.displayRentPaise, isFrom: x.content.hasRoomOptions),
                      style: context.text.bodyMedium?.copyWith(color: c.textSecondary),
                    ),
                    if (x.ratingCount > 0) RatingSummary(average: x.ratingAvg, count: x.ratingCount, size: 14),
                  ],
                ),
              ),
            ],
          ),
          const Gap.x3(),
          Text(l.strength(x.strengthPct), style: context.text.labelMedium),
          const Gap.x1(),
          BmProgressBar(value: x.strengthPct / 100, height: 6, gradient: BmColors.sunsetGradient),
          if (banner != null) ...[
            const Gap.x3(),
            BmBanner(message: banner, tone: x.status == ListingStatus.rejected ? BmTone.error : BmTone.warning),
          ],
          // A moderator asked for documents: the review waits for them (PRIV-03).
          if (x.documentsRequested) ...[
            const Gap.x3(),
            BmBanner(
              title: l.documentsAsked,
              message: x.documentsNote ?? l.documentsAskedDefault,
              tone: BmTone.warning,
              action: BmButton(
                label: l.documentsSend,
                icon: Icons.upload_file_rounded,
                size: BmButtonSize.small,
                expand: false,
                onPressed: () => DocumentsSheet.show(context, x),
              ),
            ),
          ],
          // Counts only; identities reach the publisher solely through Tags.
          if (x.publishedAt != null) ...[
            const Gap.x3(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stat(l.statViews, x.stats.views),
                stat(l.statSaves, x.stats.favourites),
                stat(l.statTaps, x.stats.numberTaps),
                stat(l.statTags, x.stats.tags),
              ],
            ),
          ],
          if (x.status.isLive || x.status == ListingStatus.full)
            for (final o in x.content.roomOptions)
              Row(
                children: [
                  Expanded(
                    child: Text(l.bedsFor(core.sharingLabel(o.sharing?.name ?? '')), style: context.text.bodyMedium),
                  ),
                  BmStepper(
                    value: o.availableBeds,
                    decreaseLabel: core.decrease,
                    increaseLabel: core.increase,
                    onChanged: (beds) => _run(() => api.setBeds(x.id, o.id, beds)),
                  ),
                ],
              ),
          const Gap.x3(),
          const Divider(),
          const Gap.x3(),
          // Small buttons carry their own 4 dp of touch room above and below.
          Wrap(
            spacing: BmSpace.x2,
            children: [
              if (actions.contains(ListingAction.confirmAvailable))
                action(
                  l.confirmAvailable,
                  Icons.verified_outlined,
                  () => _run(() => api.act(x.id, ListingAction.confirmAvailable), done: l.confirmedToast),
                  primary: needsConfirm,
                ),
              if (x.status == ListingStatus.pausedPlanExpired)
                action(
                  l.renew,
                  Icons.autorenew_rounded,
                  () => context.push(BmRoutes.plans(PlanAudience.publisher)),
                  primary: true,
                ),
              if (ListingTransitions.canEdit(x.status))
                action(core.actionEdit, Icons.edit_outlined, () => context.push(BmRoutes.postEdit(x.id))),
              if (actions.contains(ListingAction.pause))
                action(
                  l.pause,
                  Icons.pause_circle_outline_rounded,
                  () => _run(() => api.act(x.id, ListingAction.pause)),
                ),
              if (actions.contains(ListingAction.resume))
                action(
                  l.resume,
                  Icons.play_circle_outline_rounded,
                  () => _run(() => api.act(x.id, ListingAction.resume)),
                  primary: true,
                ),
              if (actions.contains(ListingAction.markRented))
                action(l.markRented, Icons.key_rounded, () => _run(() => api.act(x.id, ListingAction.markRented))),
              if (actions.contains(ListingAction.relist))
                action(
                  l.relist,
                  Icons.replay_rounded,
                  () => _run(() => api.act(x.id, ListingAction.relist)),
                  primary: true,
                ),
              action(core.actionDelete, Icons.delete_outline_rounded, _delete, destructive: true),
            ],
          ),
        ],
      ),
    );
  }
}

/// A golden key and a share card when a listing goes live.
abstract final class _LiveCelebration {
  static Future<void> show(BuildContext context, PublisherListing listing) {
    final l = PostL10n.of(context);
    BmHaptics.success();
    return BmSheet.show<void>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChampagneSheen(
            child: Container(
              width: 112,
              height: 112,
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: BmColors.champagneGradient),
              child: const Icon(Icons.vpn_key_rounded, size: 52, color: BmColors.deepNavy),
            ),
          ),
          const Gap.x6(),
          Text(l.liveTitle, textAlign: TextAlign.center, style: ctx.text.displayMedium),
          const Gap.x2(),
          Text(
            l.liveBody(listing.content.name),
            textAlign: TextAlign.center,
            style: ctx.text.bodyLarge?.copyWith(color: ctx.bm.textSecondary),
          ),
          const Gap.x6(),
          BmButton(
            label: l.liveShare,
            icon: Icons.ios_share_rounded,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: BmRoutes.shareLink(listing.id)));
              if (!ctx.mounted) return;
              BmToast.show(ctx, l.linkCopied);
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }
}
