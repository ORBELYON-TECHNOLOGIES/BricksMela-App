import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/leads_l10n.dart';

final overviewProvider = FutureProvider.autoDispose<DashboardOverview>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(apiProvider).publisher.overview();
});

final leadsProvider = FutureProvider.autoDispose<List<Lead>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(apiProvider).publisher.leads();
});

final publisherReviewsProvider = FutureProvider.autoDispose<List<Review>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(apiProvider).publisher.reviews();
});

final _listingNamesProvider = FutureProvider.autoDispose<List<PublisherListing>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(apiProvider).publisher.myListings();
});

typedef AnalyticsRange = ({int days, String? listingId});

final analyticsProvider = FutureProvider.autoDispose.family<AnalyticsSeries, AnalyticsRange>(
  (ref, range) => ref.watch(apiProvider).publisher.analytics(days: range.days, listingId: range.listingId),
);

/// Number of new leads, for the badge on the Leads tab.
final newLeadCountProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(leadsProvider).valueOrNull?.where((l) => l.isNew && !l.isWithdrawn).length ?? 0,
);

/// Owner / broker dashboard overview (section 3.3): live listings, new
/// leads, views this week, average rating and plan status.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = LeadsL10n.of(context);
    final c = context.bm;
    final user = ref.watch(currentUserProvider);
    final value = ref.watch(overviewProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncView<DashboardOverview>(
          value: value,
          onRetry: () => ref.invalidate(overviewProvider),
          builder: (o) {
            final plan = o.entitlement;
            final planText = switch (plan?.status) {
              EntitlementStatus.active => l.planActive(BmFormat.date(plan!.endsAt ?? DateTime.now())),
              EntitlementStatus.waiting => l.planWaiting,
              EntitlementStatus.ended => l.planEnded,
              null => l.planNone,
            };
            final hasPlan = plan != null && plan.status != EntitlementStatus.ended;
            return RefreshIndicator(
              onRefresh: () => ref.refresh(overviewProvider.future),
              child: ListView(
                padding: const EdgeInsets.only(top: BmSpace.x4, bottom: 112),
                children: [
                  BmContent(
                    maxWidth: BmBreakpoints.wideContentMax,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            BmAvatar(initials: user?.initials ?? '', size: 52),
                            const Gap.x3(),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(l.hello(user?.firstName ?? ''), style: context.text.displayMedium),
                                  ),
                                  if (user != null) RoleBadge(role: user.role),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Gap.x6(),
                        if (o.pendingAvailability > 0) ...[
                          BmBanner(
                            message: l.availabilityBanner(o.pendingAvailability),
                            tone: BmTone.warning,
                            action: BmLink(label: l.review, onTap: () => context.go(BmRoutes.myListings)),
                          ),
                          const Gap.x4(),
                        ],
                        // Two tiles per row on phones, four on wide screens.
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.maxWidth >= 720 ? 4 : 2;
                            final width = (constraints.maxWidth - BmSpace.x3 * (columns - 1)) / columns;
                            final tiles = [
                              BmStatTile(
                                label: l.liveListings,
                                value: '${o.liveListings}',
                                icon: Icons.home_work_outlined,
                                onTap: () => context.go(BmRoutes.myListings),
                              ),
                              BmStatTile(
                                label: l.newLeads,
                                value: '${o.newLeads}',
                                icon: Icons.groups_outlined,
                                highlight: o.newLeads > 0,
                                onTap: () => context.go(BmRoutes.leads),
                              ),
                              BmStatTile(
                                label: l.viewsWeek,
                                value: BmFormat.indianGroup(o.viewsThisWeek),
                                icon: Icons.visibility_outlined,
                                onTap: () => context.push(BmRoutes.analytics),
                              ),
                              BmStatTile(
                                label: l.avgRating,
                                value: o.ratingCount == 0 ? l.noRating : o.ratingAvg.toStringAsFixed(1),
                                icon: Icons.star_outline_rounded,
                                onTap: () => context.push(BmRoutes.reviews),
                              ),
                            ];
                            return Wrap(
                              spacing: BmSpace.x3,
                              runSpacing: BmSpace.x3,
                              children: [for (final t in tiles) SizedBox(width: width, child: t)],
                            );
                          },
                        ),
                        const Gap.x4(),
                        BmCard(
                          premium: true,
                          onTap: () => context.push(
                            hasPlan
                                ? BmRoutes.subscription(PlanAudience.publisher)
                                : BmRoutes.plans(PlanAudience.publisher),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.workspace_premium_rounded, color: c.goldText),
                              const Gap.x3(),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(l.planCard, style: context.text.labelMedium),
                                    Text(planText, style: context.text.titleMedium),
                                  ],
                                ),
                              ),
                              Text(
                                hasPlan ? l.managePlan : l.choosePlan,
                                style: context.text.labelLarge?.copyWith(color: c.link, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const Gap.x4(),
                        if (o.liveListings == 0 && o.newLeads == 0)
                          BmCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(l.postFirst, style: context.text.displaySmall),
                                const Gap.x1(),
                                Text(l.postFirstBody, style: context.text.bodyMedium?.copyWith(color: c.textSecondary)),
                                const Gap.x4(),
                                BmButton(
                                  label: l.postProperty,
                                  icon: Icons.add_home_outlined,
                                  onPressed: () => context.push(BmRoutes.postNew),
                                ),
                              ],
                            ),
                          ),
                        BmCard(
                          padding: const EdgeInsets.symmetric(horizontal: BmSpace.x3, vertical: BmSpace.x1),
                          child: Column(
                            children: [
                              BmListRow(
                                icon: Icons.insights_rounded,
                                title: l.analytics,
                                subtitle: l.analyticsCaption,
                                onTap: () => context.push(BmRoutes.analytics),
                              ),
                              const Divider(),
                              BmListRow(
                                icon: Icons.reviews_outlined,
                                title: l.reviews,
                                subtitle: l.reviewsCaption,
                                onTap: () => context.push(BmRoutes.reviews),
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
          },
        ),
      ),
    );
  }
}

/// Analytics (DASH-01): views, unique viewers, favourites, number taps, Tags
/// and conversion per property for 7, 30 or 90 days or a custom range of up
/// to 12 months. Counts only (BR-30).
class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _days = 30;
  bool _custom = false;
  String? _listingId;

  Future<void> _pickCustom() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: AnalyticsSeries.maxDays - 1)),
      lastDate: now,
    );
    if (range == null) return;
    setState(() {
      _custom = true;
      _days = now.difference(range.start).inDays + 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = LeadsL10n.of(context);
    final range = (days: _days, listingId: _listingId);
    final value = ref.watch(analyticsProvider(range));
    final listings = ref.watch(_listingNamesProvider).valueOrNull ?? const <PublisherListing>[];
    return BmPage(
      title: l.analytics,
      body: ListView(
        padding: const EdgeInsets.only(bottom: BmSpace.x8),
        children: [
          BmContent(
            maxWidth: BmBreakpoints.wideContentMax,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BmChipWrap(
                  children: [
                    for (final (days, label) in [(7, l.range7), (30, l.range30), (90, l.range90)])
                      BmChip(
                        label: label,
                        selected: !_custom && _days == days,
                        showCheck: false,
                        onTap: () => setState(() {
                          _custom = false;
                          _days = days;
                        }),
                      ),
                    BmChip(
                      label: _custom ? l.rangeCustomDays(_days) : l.rangeCustom,
                      icon: Icons.date_range_rounded,
                      selected: _custom,
                      showCheck: false,
                      onTap: _pickCustom,
                    ),
                  ],
                ),
                const Gap.x3(),
                BmChipWrap(
                  children: [
                    BmChip(
                      label: l.allListings,
                      selected: _listingId == null,
                      onTap: () => setState(() => _listingId = null),
                    ),
                    for (final x in listings.where((x) => x.publishedAt != null))
                      BmChip(
                        label: x.content.name,
                        selected: _listingId == x.id,
                        onTap: () => setState(() => _listingId = x.id),
                      ),
                  ],
                ),
                const Gap.x4(),
                AsyncView<AnalyticsSeries>(
                  value: value,
                  onRetry: () => ref.invalidate(analyticsProvider(range)),
                  loading: const BmSkeleton(height: 360, radius: BmRadius.card),
                  builder: (series) {
                    final t = series.totals;
                    final percent = (t.conversion * 100).toStringAsFixed(1);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BmCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(l.viewsChart, style: context.text.titleMedium),
                              const Gap.x4(),
                              BmLineChart(
                                values: series.views,
                                semanticLabel: l.viewsChartSemantics(series.views.length, t.views),
                                startLabel: BmFormat.shortDate(series.from),
                                endLabel: BmFormat.shortDate(DateTime.now()),
                              ),
                            ],
                          ),
                        ),
                        const Gap.x4(),
                        BmCard(
                          child: BmBarChart(
                            data: [
                              BmBarDatum(label: l.views, value: t.views, valueLabel: BmFormat.indianGroup(t.views)),
                              BmBarDatum(
                                label: l.uniqueViewers,
                                value: t.uniqueViewers,
                                valueLabel: BmFormat.indianGroup(t.uniqueViewers),
                              ),
                              BmBarDatum(label: l.favourites, value: t.favourites),
                              BmBarDatum(label: l.numberTaps, value: t.numberTaps),
                              BmBarDatum(label: l.tags, value: t.tags),
                            ],
                          ),
                        ),
                        const Gap.x4(),
                        BmCard(
                          premium: true,
                          child: KeyValueRow(label: l.conversion, value: '$percent%', emphasised: true),
                        ),
                        const Gap.x3(),
                        Text(l.countsOnly, style: context.text.bodySmall),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Reviews of the publisher's listings with one public reply each
/// (REVIEW-03) and a way to report abusive ones.
class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key});

  Future<void> _reply(BuildContext context, WidgetRef ref, Review review) async {
    final l = LeadsL10n.of(context);
    final saved = await BmSheet.show<bool>(
      context,
      title: l.replyTitle,
      builder: (_) => _ReplyForm(review: review),
    );
    if (saved != true || !context.mounted) return;
    ref.invalidate(publisherReviewsProvider);
    BmToast.show(context, l.replySaved, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = LeadsL10n.of(context);
    final c = context.bm;
    final value = ref.watch(publisherReviewsProvider);
    return BmPage(
      title: l.reviews,
      body: AsyncView<List<Review>>(
        value: value,
        onRetry: () => ref.invalidate(publisherReviewsProvider),
        builder: (items) => items.isEmpty
            ? BmEmptyState(art: BmEmptyArt.done, title: l.reviewsEmptyTitle, message: l.reviewsEmptyBody)
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: BmSpace.x4),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Gap.x3(),
                itemBuilder: (context, i) {
                  final r = items[i];
                  return BmContent(
                    child: BmCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.listingName, style: context.text.labelMedium),
                          const Gap.x1(),
                          Row(
                            children: [
                              Expanded(child: Text(r.authorName, style: context.text.titleMedium)),
                              Text(BmFormat.date(r.createdAt), style: context.text.labelMedium),
                            ],
                          ),
                          RatingStars(rating: r.stars.toDouble(), semanticLabel: l.starsCount(r.stars)),
                          if (r.text.isNotEmpty) ...[const Gap.x2(), Text(r.text, style: context.text.bodyLarge)],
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
                                    Text(l.yourReply, style: context.text.labelLarge),
                                    Text(r.reply!.text, style: context.text.bodyMedium),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          Wrap(
                            spacing: BmSpace.x4,
                            children: [
                              BmLink(
                                label: r.reply == null ? l.reply : l.editReply,
                                onTap: () => _reply(context, ref, r),
                              ),
                              BmLink(
                                label: l.reportReview,
                                onTap: () async {
                                  final done = await guarded(context, () async {
                                    await ref
                                        .read(apiProvider)
                                        .listings
                                        .report(
                                          target: ReportTarget.review,
                                          targetId: r.id,
                                          reason: ReportReason.offensive,
                                        );
                                    return true;
                                  });
                                  if (done == true && context.mounted) {
                                    BmToast.show(context, l.reportSent, tone: BmTone.success);
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _ReplyForm extends ConsumerStatefulWidget {
  const _ReplyForm({required this.review});

  final Review review;

  @override
  ConsumerState<_ReplyForm> createState() => _ReplyFormState();
}

class _ReplyFormState extends ConsumerState<_ReplyForm> {
  late final TextEditingController _text = TextEditingController(text: widget.review.reply?.text ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || _text.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final saved = await guarded(
      context,
      () => ref.read(apiProvider).publisher.replyToReview(widget.review.id, _text.text.trim()),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved != null) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l = LeadsL10n.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BmTextField(
          label: l.replyTitle,
          helper: l.replyHint,
          controller: _text,
          autofocus: true,
          maxLength: Review.maxLength,
          maxLines: 5,
          minLines: 3,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
        ),
        const Gap.x4(),
        BmButton(label: context.core.actionSubmit, loading: _busy, onPressed: _text.text.trim().isEmpty ? null : _save),
      ],
    );
  }
}
