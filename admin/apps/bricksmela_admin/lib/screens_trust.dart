import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart' show BmFormat, CoreL10n;
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'api.dart';
import 'app.dart';
import 'l10n/gen/admin_l10n.dart';
import 'screens_ops.dart';

// Trust and safety for staff: user reports (REPORT-01), review moderation
// (REVIEW-02), searches with no results (SEARCH-17) and scraping blocks
// (ACCESS-04).

final _reportsProvider = FutureProvider.autoDispose<List<ReportItem>>((ref) => ref.watch(adminApiProvider).reports());
final _rejectCodesProvider = FutureProvider.autoDispose<List<ReasonCode>>((ref) async {
  final codes = await ref.watch(adminApiProvider).reasonCodes();
  return [
    for (final c in codes)
      if (c.active && c.decision == ModerationDecision.reject) c,
  ];
});
final _reviewsProvider = FutureProvider.autoDispose.family<List<StaffReview>, (ReviewFilter, String)>(
  (ref, q) => ref.watch(adminApiProvider).staffReviews(filter: q.$1, query: q.$2),
);
final _gapsProvider = FutureProvider.autoDispose.family<List<ZeroResultPlace>, int>(
  (ref, days) => ref.watch(adminApiProvider).zeroResults(days),
);
final _flagsProvider = FutureProvider.autoDispose<List<AbuseFlag>>((ref) => ref.watch(adminApiProvider).abuseFlags());

// ---------------------------------------------------------------- reports

/// Reported listings and reviews. Items hidden automatically by several
/// reports come first: they stay hidden until a decision.
class ReportsTab extends ConsumerWidget {
  const ReportsTab({super.key});

  Future<void> _dismiss(BuildContext context, WidgetRef ref, ReportItem item) async {
    final l = AdminL10n.of(context);
    final yes = await BmSheet.confirm(
      context,
      title: l.reportDismiss,
      message: l.reportDismissConfirm,
      confirmLabel: l.reportDismiss,
      cancelLabel: l.cancel,
    );
    if (!yes || !context.mounted) return;
    await _decide(context, ref, item, ReportDecision.dismissed);
  }

  Future<void> _act(BuildContext context, WidgetRef ref, ReportItem item) async {
    final l = AdminL10n.of(context);
    if (item.target == ReportTarget.review) {
      final yes = await BmSheet.confirm(
        context,
        title: l.reportTakeAction,
        message: l.reportActionReviewConfirm,
        confirmLabel: l.reportTakeAction,
        cancelLabel: l.cancel,
        destructive: true,
      );
      if (!yes || !context.mounted) return;
      return _decide(context, ref, item, ReportDecision.actionTaken);
    }
    final result = await BmSheet.show<({String code, String message})>(
      context,
      title: l.reportActionListingTitle,
      builder: (_) => const _RejectForm(),
    );
    if (result == null || !context.mounted) return;
    await _decide(context, ref, item, ReportDecision.actionTaken, reasonCode: result.code, message: result.message);
  }

  Future<void> _decide(
    BuildContext context,
    WidgetRef ref,
    ReportItem item,
    ReportDecision decision, {
    String? reasonCode,
    String message = '',
  }) async {
    final api = ref.read(adminApiProvider);
    final ok = await runAction(
      context,
      () => api.decideReport(item.target, item.targetId, decision, reasonCode: reasonCode, message: message),
    );
    if (!ok || !context.mounted) return;
    ref.invalidate(_reportsProvider);
    BmToast.show(context, AdminL10n.of(context).reportDecided, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final canDecide = ref.watch(staffProvider)?.can(AdminFeature.moderation, AdminAction.approve) ?? false;
    return Loaded<List<ReportItem>>(
      value: ref.watch(_reportsProvider),
      onRetry: () => ref.invalidate(_reportsProvider),
      builder: (items) => items.isEmpty
          ? BmEmptyState(art: BmEmptyArt.done, title: l.reportsEmptyTitle, message: l.reportsEmptyBody)
          : AdminList(
              onRefresh: () => ref.refresh(_reportsProvider.future),
              children: [
                for (final item in items)
                  BmCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: BmSpace.x2,
                          runSpacing: BmSpace.x2,
                          children: [
                            BmBadge(
                              label: item.target == ReportTarget.listing ? l.reportTargetListing : l.reportTargetReview,
                              tone: BmTone.neutral,
                            ),
                            if (item.underReview)
                              BmBadge(
                                label: l.reportUnderReview,
                                tone: BmTone.warning,
                                icon: Icons.visibility_off_outlined,
                              ),
                            BmBadge(label: l.reportReporters(item.reporters), tone: BmTone.info),
                          ],
                        ),
                        const Gap.x2(),
                        Text(item.listingName, style: context.text.titleMedium),
                        if (item.reviewText != null) ...[
                          const Gap.x1(),
                          Text('“${item.reviewText}”', style: context.text.bodyMedium),
                        ],
                        const Gap.x2(),
                        Text(
                          [
                            for (final e in item.reasons.entries) '${l.reportReasonLabel(e.key)} × ${e.value}',
                          ].join('  ·  '),
                          style: context.text.labelMedium,
                        ),
                        for (final n in item.notes) Text('• $n', style: context.text.bodySmall),
                        Text(BmFormat.date(item.lastAt), style: context.text.bodySmall),
                        if (canDecide) ...[
                          const Gap.x3(),
                          Wrap(
                            spacing: BmSpace.x3,
                            runSpacing: BmSpace.x2,
                            children: [
                              BmButton(
                                label: l.reportTakeAction,
                                size: BmButtonSize.small,
                                expand: false,
                                variant: BmButtonVariant.secondary,
                                onPressed: () => _act(context, ref, item),
                              ),
                              BmButton(
                                label: l.reportDismiss,
                                size: BmButtonSize.small,
                                expand: false,
                                variant: BmButtonVariant.outline,
                                onPressed: () => _dismiss(context, ref, item),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Rejecting a reported listing: a reason code (MOD-03) and an optional
/// message to the publisher.
class _RejectForm extends ConsumerStatefulWidget {
  const _RejectForm();

  @override
  ConsumerState<_RejectForm> createState() => _RejectFormState();
}

class _RejectFormState extends ConsumerState<_RejectForm> {
  final TextEditingController _message = TextEditingController();
  String? _code;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    return Loaded<List<ReasonCode>>(
      value: ref.watch(_rejectCodesProvider),
      onRetry: () => ref.invalidate(_rejectCodesProvider),
      builder: (codes) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.reasonCode, style: context.text.labelLarge),
          const Gap.x2(),
          Wrap(
            spacing: BmSpace.x2,
            runSpacing: BmSpace.x2,
            children: [
              for (final c in codes)
                BmChip(label: c.label, selected: _code == c.code, onTap: () => setState(() => _code = c.code)),
            ],
          ),
          const Gap.x3(),
          BmTextField(label: l.reportMessage, controller: _message, maxLength: 1000, maxLines: 4, minLines: 2),
          const Gap.x4(),
          BmButton(
            label: l.reportTakeAction,
            variant: BmButtonVariant.secondary,
            onPressed: _code == null
                ? null
                : () => Navigator.of(context).pop((code: _code!, message: _message.text.trim())),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- reviews

/// Reviews for moderators: those flagged for abusive words first; hide or
/// restore a review or its reply (the rating follows at once).
class ReviewsTab extends ConsumerStatefulWidget {
  const ReviewsTab({super.key});

  @override
  ConsumerState<ReviewsTab> createState() => _ReviewsTabState();
}

class _ReviewsTabState extends ConsumerState<ReviewsTab> {
  ReviewFilter _filter = ReviewFilter.attention;
  String _query = '';
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _set(StaffReview r, {ReviewState? review, ReviewState? reply}) async {
    final l = AdminL10n.of(context);
    final reason = TextEditingController();
    final ok = await BmSheet.show<bool>(
      context,
      owned: [reason],
      title: review != null
          ? (review == ReviewState.hidden ? l.reviewHide : l.reviewShow)
          : (reply == ReviewState.hidden ? l.replyHide : l.replyShow),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(label: l.reviewReason, controller: reason, maxLength: 300),
          const Gap.x4(),
          BmButton(label: l.save, variant: BmButtonVariant.secondary, onPressed: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final api = ref.read(adminApiProvider);
    final text = reason.text.trim();
    if (!await runAction(context, () => api.setReviewVisibility(r.id, review: review, reply: reply, reason: text)) ||
        !mounted) {
      return;
    }
    ref.invalidate(_reviewsProvider);
    BmToast.show(context, l.reviewUpdated, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final canEdit = ref.watch(staffProvider)?.can(AdminFeature.moderation, AdminAction.approve) ?? false;
    final key = (_filter, _query);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BmContent(
          maxWidth: BmBreakpoints.wideContentMax,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionChips<ReviewFilter>(
                values: ReviewFilter.values,
                selected: _filter,
                label: (f) => l.reviewsFilterLabel(f.name),
                onSelect: (f) => setState(() => _filter = f),
              ),
              BmTextField(
                label: l.reviewsSearch,
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) => setState(() => _query = v.trim()),
              ),
            ],
          ),
        ),
        Expanded(
          child: Loaded<List<StaffReview>>(
            value: ref.watch(_reviewsProvider(key)),
            onRetry: () => ref.invalidate(_reviewsProvider(key)),
            builder: (reviews) => reviews.isEmpty
                ? Center(child: Text(l.reviewsEmpty, style: context.text.bodyLarge))
                : AdminList(
                    onRefresh: () => ref.refresh(_reviewsProvider(key).future),
                    children: [
                      for (final r in reviews)
                        BmCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(r.listingName, style: context.text.titleMedium)),
                                  BmBadge(
                                    label: l.reviewStateLabel(r.status.name),
                                    tone: switch (r.status) {
                                      ReviewState.visible => BmTone.success,
                                      ReviewState.flagged => BmTone.warning,
                                      ReviewState.hidden => BmTone.neutral,
                                    },
                                  ),
                                ],
                              ),
                              Text(
                                '${'★' * r.stars}${'☆' * (5 - r.stars)}  ·  ${r.author}  ·  ${BmFormat.date(r.createdAt)}',
                                style: context.text.labelMedium,
                              ),
                              if (r.text.isNotEmpty) ...[const Gap.x1(), Text(r.text, style: context.text.bodyMedium)],
                              if (r.reply != null) ...[
                                const Gap.x2(),
                                Text(
                                  '${l.reviewReplyLabel} (${l.reviewStateLabel(r.replyStatus?.name ?? 'visible')}): ${r.reply}',
                                  style: context.text.bodySmall,
                                ),
                              ],
                              if (canEdit)
                                Wrap(
                                  spacing: BmSpace.x4,
                                  children: [
                                    if (r.status == ReviewState.hidden)
                                      BmLink(
                                        label: l.reviewShow,
                                        onTap: () => _set(r, review: ReviewState.visible),
                                      )
                                    else ...[
                                      BmLink(
                                        label: l.reviewHide,
                                        onTap: () => _set(r, review: ReviewState.hidden),
                                      ),
                                      if (r.status == ReviewState.flagged)
                                        BmLink(
                                          label: l.reviewShow,
                                          onTap: () => _set(r, review: ReviewState.visible),
                                        ),
                                    ],
                                    if (r.reply != null)
                                      r.replyStatus == ReviewState.hidden
                                          ? BmLink(
                                              label: l.replyShow,
                                              onTap: () => _set(r, reply: ReviewState.visible),
                                            )
                                          : BmLink(
                                              label: l.replyHide,
                                              onTap: () => _set(r, reply: ReviewState.hidden),
                                            ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- searches with no results

/// Places where searches found nothing, to add localities and aliases for.
class SearchGapsScreen extends ConsumerStatefulWidget {
  const SearchGapsScreen({super.key});

  @override
  ConsumerState<SearchGapsScreen> createState() => _SearchGapsScreenState();
}

class _SearchGapsScreenState extends ConsumerState<SearchGapsScreen> {
  static const List<int> _periods = [1, 7, 30];
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final core = CoreL10n.of(context);
    return AdminPage(
      feature: AdminFeature.dashboard,
      title: l.gapsTitle,
      note: l.gapsNote,
      onBack: () => context.go(AdminRoutes.dashboard),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionChips<int>(
            values: _periods,
            selected: _days,
            label: l.gapsDays,
            onSelect: (d) => setState(() => _days = d),
          ),
          Expanded(
            child: Loaded<List<ZeroResultPlace>>(
              value: ref.watch(_gapsProvider(_days)),
              onRetry: () => ref.invalidate(_gapsProvider(_days)),
              builder: (places) => places.isEmpty
                  ? BmEmptyState(art: BmEmptyArt.search, title: l.gapsEmptyTitle, message: l.gapsEmptyBody)
                  : AdminList(
                      onRefresh: () => ref.refresh(_gapsProvider(_days).future),
                      children: [
                        for (final p in places)
                          BmCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name, style: context.text.titleMedium),
                                Text(
                                  [
                                    core.placeKindLabel(p.kind),
                                    if (p.city.isNotEmpty) p.city,
                                    if (p.state.isNotEmpty) p.state,
                                  ].join('  ·  '),
                                  style: context.text.labelMedium,
                                ),
                                const Gap.x1(),
                                Text(l.gapsLine(p.zeroResults, p.searches), style: context.text.bodyMedium),
                                if (p.withFilters > 0)
                                  Text(l.gapsFiltered(p.withFilters), style: context.text.bodySmall),
                              ],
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

// ---------------------------------------------------------------- scraping blocks

/// Accounts, devices and networks blocked for reading listings too fast in
/// the last 30 days. Devices and networks are anonymous.
class TrafficScreen extends ConsumerWidget {
  const TrafficScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    return AdminPage(
      feature: AdminFeature.dashboard,
      title: l.trafficTitle,
      note: l.trafficNote,
      onBack: () => context.go(AdminRoutes.dashboard),
      child: Loaded<List<AbuseFlag>>(
        value: ref.watch(_flagsProvider),
        onRetry: () => ref.invalidate(_flagsProvider),
        builder: (flags) => flags.isEmpty
            ? BmEmptyState(art: BmEmptyArt.done, title: l.trafficEmptyTitle, message: l.trafficEmptyBody)
            : AdminList(
                onRefresh: () => ref.refresh(_flagsProvider.future),
                children: [
                  for (final f in flags)
                    BmCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(f.userName ?? l.trafficKind(f.kind), style: context.text.titleMedium),
                              ),
                              BmBadge(label: l.trafficKind(f.kind), tone: BmTone.neutral),
                            ],
                          ),
                          if (f.email != null) Text(f.email!, style: context.text.labelMedium),
                          const Gap.x1(),
                          Text(
                            '${l.trafficEndpoint(f.endpoint)}  ·  ${l.trafficBlocks(f.blocks)}  ·  '
                            '${l.trafficLast(BmFormat.date(f.lastAt))}',
                            style: context.text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
