import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart' show BmFormat, ContactLauncher, CoreL10n;
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'api.dart';
import 'app.dart';
import 'l10n/gen/admin_l10n.dart';
import 'screens_trust.dart';

/// Page frame for every panel section: title, optional actions and a
/// content column that stays readable on phones and wide screens alike.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.feature,
    required this.child,
    this.actions = const [],
    this.note,
    this.title,
    this.onBack,
  });

  final AdminFeature feature;

  /// A page inside a section shows a back arrow before its title.
  final VoidCallback? onBack;

  /// A page inside a section names itself; otherwise the section's name.
  final String? title;
  final Widget child;
  final List<Widget> actions;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BmContent(
          maxWidth: BmBreakpoints.wideContentMax,
          child: Padding(
            padding: const EdgeInsets.only(top: BmSpace.x4, bottom: BmSpace.x2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, box) {
                    final name = Semantics(
                      header: true,
                      child: Text(title ?? l.featureLabel(feature.name), style: context.text.displayMedium),
                    );
                    final heading = onBack == null
                        ? name
                        : Row(
                            children: [
                              // Pulled to the content edge: the arrow's own
                              // touch area is wider than its drawing.
                              Transform.translate(
                                offset: const Offset(-BmSpace.x3, 0),
                                child: BmIconButton(icon: Icons.arrow_back_rounded, tooltip: l.back, onPressed: onBack),
                              ),
                              Expanded(child: name),
                            ],
                          );
                    if (actions.isEmpty) return heading;
                    // On phones the actions go under the title, so a long
                    // button label never squeezes the title.
                    if (box.maxWidth < BmBreakpoints.medium) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          heading,
                          const Gap.x2(),
                          Wrap(spacing: BmSpace.x2, runSpacing: BmSpace.x2, children: actions),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: heading),
                        ...actions,
                      ],
                    );
                  },
                ),
                if (note != null) Text(note!, style: context.text.bodySmall),
              ],
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// A scrolling list of cards with pull-to-refresh, centred at reading width.
class AdminList extends StatelessWidget {
  const AdminList({super.key, required this.children, required this.onRefresh});

  final List<Widget> children;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: ListView.separated(
      padding: const EdgeInsets.only(top: BmSpace.x2, bottom: 112),
      itemCount: children.length,
      separatorBuilder: (_, _) => const Gap.x3(),
      itemBuilder: (_, i) => BmContent(maxWidth: BmBreakpoints.wideContentMax, child: children[i]),
    ),
  );
}

/// Section chips above a screen: one row that scrolls sideways on phones,
/// so the list below keeps the screen; a wrapping row on wider windows.
class SectionChips<T> extends StatelessWidget {
  const SectionChips({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelect,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final chips = [
      for (final v in values)
        BmChip(label: label(v), selected: v == selected, showCheck: false, onTap: () => onSelect(v)),
    ];
    final compact = BmBreakpoints.of(context) == BmWindow.compact;
    return BmContent(
      maxWidth: BmBreakpoints.wideContentMax,
      child: Padding(
        padding: const EdgeInsets.only(bottom: BmSpace.x2),
        child: compact
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (i, chip) in chips.indexed) ...[if (i > 0) const SizedBox(width: BmSpace.x2), chip],
                  ],
                ),
              )
            : Wrap(spacing: BmSpace.x2, children: chips),
      ),
    );
  }
}

final _dashboardProvider = FutureProvider.autoDispose<AdminDashboard>((ref) => ref.watch(adminApiProvider).dashboard());
final queueProvider = FutureProvider.autoDispose<List<QueueItem>>(
  (ref) => ref.watch(adminApiProvider).moderationQueue(),
);
final _caseProvider = FutureProvider.autoDispose.family<ModerationCase, String>(
  (ref, id) => ref.watch(adminApiProvider).moderationCase(id),
);
final _usersProvider = FutureProvider.autoDispose.family<List<AdminUserRow>, String>(
  (ref, query) => ref.watch(adminApiProvider).users(query),
);
final _ticketsProvider = FutureProvider.autoDispose<List<AdminTicket>>((ref) => ref.watch(adminApiProvider).tickets());
final _refundsProvider = FutureProvider.autoDispose<List<RefundCase>>((ref) => ref.watch(adminApiProvider).refunds());

/// Dashboard (ADMIN-05): users by role, listings by status, queue size and
/// age, subscriptions, Tags, revenue, refunds, top cities and errors.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final core = CoreL10n.of(context);
    final value = ref.watch(_dashboardProvider);
    return AdminPage(
      feature: AdminFeature.dashboard,
      child: Loaded<AdminDashboard>(
        value: value,
        onRetry: () => ref.invalidate(_dashboardProvider),
        builder: (d) {
          final queueTone = d.oldestQueueHours >= QueueItem.redHours
              ? BmTone.error
              : (d.oldestQueueHours >= QueueItem.amberHours ? BmTone.warning : BmTone.success);
          Widget bars(String title, Map<String, int> data, String Function(String) label, {bool money = false}) =>
              BmCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(title, style: context.text.titleMedium),
                    const Gap.x2(),
                    BmBarChart(
                      data: [
                        for (final e in data.entries)
                          BmBarDatum(
                            label: label(e.key),
                            value: e.value,
                            valueLabel: money ? BmFormat.inr(e.value) : BmFormat.indianGroup(e.value),
                          ),
                      ],
                    ),
                  ],
                ),
              );
          final tiles = [
            BmStatTile(
              label: l.kpiNewUsers,
              value: '${d.newUsersByRole.values.fold(0, (a, b) => a + b)}',
              icon: Icons.person_add_alt,
            ),
            BmStatTile(
              label: '${l.kpiQueue}  ·  ${l.kpiQueueAge(d.oldestQueueHours)}',
              value: '${d.queueSize}',
              icon: Icons.fact_check_outlined,
              highlight: queueTone != BmTone.success,
              onTap: () => context.go(AdminRoutes.moderation),
            ),
            BmStatTile(
              label: l.kpiSubscriptions,
              value: BmFormat.indianGroup(d.activeSubscriptions),
              icon: Icons.workspace_premium_outlined,
            ),
            BmStatTile(label: l.kpiTags, value: BmFormat.indianGroup(d.tagsToday), icon: Icons.sell_outlined),
            BmStatTile(
              label: l.kpiRevenue,
              value: BmFormat.inr(d.revenuePaiseByPlan.values.fold(0, (a, b) => a + b)),
              icon: Icons.currency_rupee_rounded,
            ),
            BmStatTile(
              label: l.kpiRefunds,
              value: '${d.refundsPending}',
              icon: Icons.undo_rounded,
              highlight: d.refundsPending > 0,
            ),
            BmStatTile(
              label: l.costsTitle,
              value: l.costsOpen,
              icon: Icons.account_balance_wallet_outlined,
              onTap: () => context.go(AdminRoutes.costs),
            ),
            BmStatTile(
              label: l.gapsTitle,
              value: l.costsOpen,
              icon: Icons.travel_explore_rounded,
              onTap: () => context.go(AdminRoutes.searchGaps),
            ),
            if (ref.watch(staffProvider)?.can(AdminFeature.users) ?? false)
              BmStatTile(
                label: l.trafficTitle,
                value: l.costsOpen,
                icon: Icons.shield_outlined,
                onTap: () => context.go(AdminRoutes.traffic),
              ),
            BmStatTile(
              label: l.kpiErrors,
              value: '${d.errorRatePercent.toStringAsFixed(2)}%',
              icon: Icons.error_outline_rounded,
            ),
          ];
          final charts = [
            bars(l.usersByRole, d.newUsersByRole, core.roleLabel),
            bars(l.listingsByStatus, d.listingsByStatus, l.listingStatusLabel),
            bars(l.revenueByPlan, d.revenuePaiseByPlan, (k) => k, money: true),
            bars(l.topCities, d.topCities, (k) => k),
          ];
          return RefreshIndicator(
            onRefresh: () => ref.refresh(_dashboardProvider.future),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 112),
              children: [
                BmContent(
                  maxWidth: BmBreakpoints.wideContentMax,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final kpiColumns = (constraints.maxWidth / 220).floor().clamp(2, 4);
                      final chartColumns = constraints.maxWidth >= 760 ? 2 : 1;
                      double width(int columns) => (constraints.maxWidth - BmSpace.x3 * (columns - 1)) / columns;
                      return Column(
                        children: [
                          Wrap(
                            spacing: BmSpace.x3,
                            runSpacing: BmSpace.x3,
                            children: [for (final t in tiles) SizedBox(width: width(kpiColumns), child: t)],
                          ),
                          const Gap.x4(),
                          Wrap(
                            spacing: BmSpace.x3,
                            runSpacing: BmSpace.x3,
                            children: [for (final c in charts) SizedBox(width: width(chartColumns), child: c)],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Moderation queue (J11): flagged first, then oldest; amber at 12 hours,
/// red at 24.
enum ModerationSection { listings, reports, reviews }

/// Moderation: listings waiting for review, items users reported
/// (REPORT-01) and reviews to hide or restore (REVIEW-02).
class ModerationScreen extends ConsumerStatefulWidget {
  const ModerationScreen({super.key});

  @override
  ConsumerState<ModerationScreen> createState() => _ModerationScreenState();
}

class _ModerationScreenState extends ConsumerState<ModerationScreen> {
  ModerationSection _section = ModerationSection.listings;

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    return AdminPage(
      feature: AdminFeature.moderation,
      note: _section == ModerationSection.listings ? l.queueTarget : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionChips<ModerationSection>(
            values: ModerationSection.values,
            selected: _section,
            label: (s) => switch (s) {
              ModerationSection.listings => l.moderationListings,
              ModerationSection.reports => l.moderationReports,
              ModerationSection.reviews => l.moderationReviews,
            },
            onSelect: (s) => setState(() => _section = s),
          ),
          Expanded(
            child: switch (_section) {
              ModerationSection.listings => const _QueueList(),
              ModerationSection.reports => const ReportsTab(),
              ModerationSection.reviews => const ReviewsTab(),
            },
          ),
        ],
      ),
    );
  }
}

/// Listings waiting for review: flagged first, then oldest.
class _QueueList extends ConsumerWidget {
  const _QueueList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final core = CoreL10n.of(context);
    final value = ref.watch(queueProvider);
    final now = DateTime.now();
    return Loaded<List<QueueItem>>(
      value: value,
      onRetry: () => ref.invalidate(queueProvider),
      builder: (items) {
        if (items.isEmpty) {
          return BmEmptyState(art: BmEmptyArt.done, title: l.queueEmptyTitle, message: l.queueEmptyBody);
        }
        final sorted = [...items]
          ..sort((a, b) {
            final flagged = (b.flags.isEmpty ? 0 : 1) - (a.flags.isEmpty ? 0 : 1);
            return flagged != 0 ? flagged : a.submittedAt.compareTo(b.submittedAt);
          });
        return AdminList(
          onRefresh: () => ref.refresh(queueProvider.future),
          children: [
            for (final item in sorted)
              Builder(
                builder: (context) {
                  final hours = item.waitingHours(now);
                  final tone = hours >= QueueItem.redHours
                      ? BmTone.error
                      : (hours >= QueueItem.amberHours ? BmTone.warning : BmTone.neutral);
                  return BmCard(
                    onTap: () => context.go(AdminRoutes.moderationCase(item.id)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(item.listingName, style: context.text.titleMedium)),
                            BmBadge(label: l.queueAge(hours), tone: tone, icon: Icons.schedule_rounded),
                          ],
                        ),
                        Text(
                          '${core.categoryLabel(item.category.name)}  ·  ${item.city}  ·  '
                          '${l.submittedBy(item.publisherName, core.roleLabel(item.publisherRole.name))}',
                          style: context.text.bodySmall,
                        ),
                        const Gap.x2(),
                        BmChipWrap(
                          children: item.flags.isEmpty
                              ? [BmBadge(label: l.noFlags, tone: BmTone.success)]
                              : [
                                  for (final f in item.flags)
                                    BmBadge(label: flagLabel(f), tone: BmTone.warning, icon: Icons.flag_outlined),
                                ],
                        ),
                      ],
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

/// A moderation flag as words: the server sends a code such as
/// `photoSafetyPending`, which reads "Photo safety pending".
String flagLabel(String code) {
  final words = code
      .replaceAllMapped(RegExp('(?<=[a-z0-9])[A-Z]'), (m) => ' ${m[0]!.toLowerCase()}')
      .replaceAll(RegExp('[_-]+'), ' ')
      .trim();
  return words.isEmpty ? code : words[0].toUpperCase() + words.substring(1);
}

/// One listing under review: details, photos with safety results, flags,
/// duplicates, publisher history and the signed declaration. Every decision
/// needs a reason code and is audited (MOD-03).
class ModerationCaseScreen extends ConsumerStatefulWidget {
  const ModerationCaseScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ModerationCaseScreen> createState() => _ModerationCaseScreenState();
}

class _ModerationCaseScreenState extends ConsumerState<ModerationCaseScreen> {
  final TextEditingController _message = TextEditingController();
  ModerationDecision? _decision;
  String? _reason;
  bool _busy = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AdminL10n.of(context);
    final decision = _decision;
    if (_busy || decision == null) return;
    if (decision.needsReason && _reason == null) return BmToast.show(context, l.reasonRequired, tone: BmTone.warning);
    // A permanent ban is re-confirmed with the authenticator code.
    final ban = decision == ModerationDecision.banPublisher;
    final totp = ban ? await askTotp(context) : null;
    if ((ban && totp == null) || !mounted) return;
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => ref
          .read(adminApiProvider)
          .decide(widget.id, decision, reasonCode: _reason, message: _message.text.trim(), totp: totp),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    ref.invalidate(queueProvider);
    BmToast.show(context, l.decisionSaved, tone: BmTone.success);
    context.go(AdminRoutes.moderation);
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final core = CoreL10n.of(context);
    final c = context.bm;
    final staff = ref.watch(staffProvider);
    final value = ref.watch(_caseProvider(widget.id));
    return Loaded<ModerationCase>(
      value: value,
      onRetry: () => ref.invalidate(_caseProvider(widget.id)),
      builder: (m) {
        final content = m.content;
        final reasons = m.reasonCodes.where((r) => r.decision == _decision).toList();
        Widget section(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(top: BmSpace.x4),
          child: BmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: context.text.titleMedium),
                const Gap.x2(),
                child,
              ],
            ),
          ),
        );
        return ListView(
          padding: const EdgeInsets.only(top: BmSpace.x4, bottom: 112),
          children: [
            BmContent(
              maxWidth: 820,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      BmIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        onPressed: () => context.go(AdminRoutes.moderation),
                      ),
                      Expanded(child: Text(l.reviewTitle, style: context.text.displaySmall)),
                    ],
                  ),
                  Text(content.name, style: context.text.displayMedium),
                  Text(
                    '${core.categoryLabel(content.category?.name ?? '')}  ·  ${content.address.locality}, ${content.address.city} '
                    '${content.address.pincode}  ·  ${BmFormat.rent(core, content.displayRentPaise, isFrom: content.hasRoomOptions)}',
                    style: context.text.bodyMedium?.copyWith(color: c.textSecondary),
                  ),
                  Text(content.address.fullAddress, style: context.text.bodyMedium),
                  section(
                    l.flags,
                    BmChipWrap(
                      children: m.item.flags.isEmpty
                          ? [BmBadge(label: l.noFlags, tone: BmTone.success)]
                          : [
                              for (final f in m.item.flags)
                                BmBadge(label: flagLabel(f), tone: BmTone.warning, icon: Icons.flag_outlined),
                            ],
                    ),
                  ),
                  section(
                    l.photos,
                    Wrap(
                      spacing: BmSpace.x3,
                      runSpacing: BmSpace.x3,
                      children: [
                        for (final p in m.photos)
                          SizedBox(
                            width: 148,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AspectRatio(
                                  aspectRatio: 1,
                                  child: BmPhoto(url: p.photo.url, blurHash: p.photo.blurHash),
                                ),
                                const Gap.x1(),
                                Text(core.photoLabel(p.photo.label.name), style: context.text.labelLarge),
                                // A reason is a sentence: it wraps under the photo
                                // instead of being cut off inside a badge.
                                if (p.flagReason == null)
                                  BmBadge(label: l.photoSafe, tone: BmTone.success)
                                else
                                  Text(
                                    l.photoFlagged(p.flagReason!),
                                    style: context.text.labelMedium?.copyWith(color: BmTone.error.text(context.bm)),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  section(
                    core.categoryLabel(content.category?.name ?? ''),
                    Column(
                      children: [
                        KeyValueRow(label: l.keyword, value: content.keyword),
                        KeyValueRow(label: l.aliases, value: content.aliases.join(', ')),
                        if (content.description.isNotEmpty)
                          KeyValueRow(label: l.description, value: content.description),
                      ],
                    ),
                  ),
                  section(
                    l.publisherHistory,
                    Text(
                      '${l.submittedBy(m.item.publisherName, core.roleLabel(m.item.publisherRole.name))}\n'
                      '${l.historyLine(m.publisherLive, m.publisherRejected, m.publisherReports)}',
                      style: context.text.bodyLarge,
                    ),
                  ),
                  if (m.duplicates.isNotEmpty)
                    section(
                      l.duplicates,
                      _Duplicates(
                        listingId: widget.id,
                        items: m.duplicates,
                        canDecide: staff?.can(AdminFeature.moderation, AdminAction.approve) ?? false,
                        onChanged: () => ref.invalidate(_caseProvider(widget.id)),
                      ),
                    ),
                  if (m.documents.isNotEmpty) section(l.documentsSent, _Documents(items: m.documents)),
                  if (m.declarationName != null && m.declarationSignedAt != null)
                    section(
                      l.declaration,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.declarationLine(
                              m.declarationVersion ?? 1,
                              BmFormat.dateTime(m.declarationSignedAt!),
                              m.declarationName!,
                            ),
                            style: context.text.bodyLarge,
                          ),
                          if (m.declarationHash != null)
                            BmListRow(
                              title: l.declarationHash,
                              subtitle: m.declarationHash,
                              trailing: const Icon(Icons.copy_rounded, size: 18),
                              onTap: () => copyText(context, m.declarationHash!),
                            ),
                          BmButton(
                            label: l.exportPdf,
                            icon: Icons.picture_as_pdf_outlined,
                            variant: BmButtonVariant.outline,
                            size: BmButtonSize.medium,
                            expand: false,
                            onPressed: () async {
                              final api = ref.read(adminApiProvider);
                              String? url;
                              final ok = await runAction(
                                context,
                                () async => url = await api.declarationPdfUrl(widget.id),
                              );
                              if (!ok || url == null || !context.mounted) return;
                              BmToast.show(context, l.exportRequested);
                              unawaited(const ContactLauncher().open(Uri.parse(url!)));
                            },
                          ),
                        ],
                      ),
                    ),
                  if (staff?.can(AdminFeature.moderation, AdminAction.approve) ?? false)
                    section(
                      l.decide,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          BmChipWrap(
                            children: [
                              for (final d in ModerationDecision.values)
                                BmChip(
                                  label: l.decisionLabel(d.name),
                                  selected: _decision == d,
                                  onTap: () => setState(() {
                                    _decision = d;
                                    _reason = null;
                                  }),
                                ),
                            ],
                          ),
                          if (reasons.isNotEmpty) ...[
                            const Gap.x4(),
                            Text(l.reasonCode, style: context.text.labelLarge),
                            const Gap.x2(),
                            BmChipWrap(
                              children: [
                                for (final r in reasons)
                                  BmChip(
                                    label: r.label,
                                    selected: _reason == r.code,
                                    onTap: () => setState(() => _reason = r.code),
                                  ),
                              ],
                            ),
                          ],
                          const Gap.x4(),
                          BmTextField(
                            label: l.messageToPublisher,
                            controller: _message,
                            maxLines: 4,
                            minLines: 2,
                            maxLength: 500,
                          ),
                          const Gap.x2(),
                          BmButton(
                            label: _decision == null ? l.decide : l.decisionLabel(_decision!.name),
                            variant: _decision == ModerationDecision.approve
                                ? BmButtonVariant.primary
                                : BmButtonVariant.secondary,
                            loading: _busy,
                            onPressed: _decision == null ? null : _submit,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// User management (ADMIN-06): search, read-only history, suspend or ban
/// with a reason code, reset sessions and export a user's data.
class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  Timer? _timer;
  String _query = '';

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _sanction(AdminUserRow user, UserSanction sanction) async {
    final l = AdminL10n.of(context);
    final controller = TextEditingController();
    final reason = await BmSheet.show<String>(
      context,
      owned: [controller],
      title: l.userActionTitle,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sanction == UserSanction.ban) ...[BmBanner(message: l.banWarning, tone: BmTone.error), const Gap.x4()],
          BmTextField(
            label: l.reasonCode,
            controller: controller,
            autofocus: true,
            maxLength: 200,
            maxLines: 3,
            minLines: 2,
          ),
          const Gap.x2(),
          BmButton(
            label: l.confirm,
            variant: sanction == UserSanction.ban ? BmButtonVariant.danger : BmButtonVariant.secondary,
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) return BmToast.show(ctx, l.reasonRequired, tone: BmTone.warning);
              Navigator.of(ctx).pop(text);
            },
          ),
        ],
      ),
    );
    if (reason == null || !mounted) return;
    // A permanent ban is re-confirmed with the authenticator code.
    final totp = sanction == UserSanction.ban ? await askTotp(context) : null;
    if ((sanction == UserSanction.ban && totp == null) || !mounted) return;
    final ok = await runAction(
      context,
      () => ref.read(adminApiProvider).sanction(user.id, sanction, reason: reason, totp: totp),
    );
    if (!ok || !mounted) return;
    ref.invalidate(_usersProvider(_query));
    BmToast.show(context, l.userActionSaved, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final core = CoreL10n.of(context);
    final staff = ref.watch(staffProvider);
    final canEdit = staff?.can(AdminFeature.users, AdminAction.edit) ?? false;
    final canBan = staff?.can(AdminFeature.users, AdminAction.delete) ?? false;
    final value = ref.watch(_usersProvider(_query));
    final api = ref.read(adminApiProvider);
    return AdminPage(
      feature: AdminFeature.users,
      note: l.readOnlyNote,
      child: Column(
        children: [
          BmContent(
            maxWidth: BmBreakpoints.wideContentMax,
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(hintText: l.usersSearch, prefixIcon: const Icon(Icons.search_rounded)),
              onChanged: (v) {
                _timer?.cancel();
                _timer = Timer(const Duration(milliseconds: 350), () {
                  if (mounted) setState(() => _query = v.trim());
                });
              },
            ),
          ),
          Expanded(
            child: Loaded<List<AdminUserRow>>(
              value: value,
              onRetry: () => ref.invalidate(_usersProvider(_query)),
              builder: (users) => users.isEmpty
                  ? Center(child: Text(l.usersEmpty, style: context.text.bodyLarge))
                  : AdminList(
                      onRefresh: () => ref.refresh(_usersProvider(_query).future),
                      children: [
                        for (final u in users)
                          BmCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: Text(u.name, style: context.text.titleMedium)),
                                    BmBadge(
                                      label: l.accountStatusLabel(u.status.name),
                                      tone: switch (u.status) {
                                        AccountStatus.active => BmTone.success,
                                        AccountStatus.suspended => BmTone.warning,
                                        AccountStatus.banned => BmTone.error,
                                      },
                                    ),
                                  ],
                                ),
                                Text(
                                  '${u.email}  ·  ${core.roleLabel(u.role.name)}  ·  ${l.joined(BmFormat.date(u.createdAt))}'
                                  '  ·  ${l.userListings(u.listingCount)}',
                                  style: context.text.bodySmall,
                                ),
                                if (u.reason != null) Text(u.reason!, style: context.text.bodyMedium),
                                if (canEdit && u.status != AccountStatus.banned) ...[
                                  const Gap.x2(),
                                  Wrap(
                                    spacing: BmSpace.x3,
                                    children: [
                                      if (u.status == AccountStatus.suspended)
                                        BmLink(label: l.reinstate, onTap: () => _sanction(u, UserSanction.reinstate))
                                      else ...[
                                        BmLink(label: l.suspend7, onTap: () => _sanction(u, UserSanction.suspend7Days)),
                                        BmLink(
                                          label: l.suspend30,
                                          onTap: () => _sanction(u, UserSanction.suspend30Days),
                                        ),
                                        BmLink(
                                          label: l.suspendOpen,
                                          onTap: () => _sanction(u, UserSanction.suspendUntilResolved),
                                        ),
                                      ],
                                      if (canBan) BmLink(label: l.ban, onTap: () => _sanction(u, UserSanction.ban)),
                                      BmLink(
                                        label: l.resetSessions,
                                        onTap: () async {
                                          if (await runAction(context, () => api.resetSessions(u.id)) &&
                                              context.mounted) {
                                            BmToast.show(context, l.userActionSaved, tone: BmTone.success);
                                          }
                                        },
                                      ),
                                      BmLink(
                                        label: l.exportData,
                                        onTap: () async {
                                          if (await runAction(context, () => api.exportUserData(u.id)) &&
                                              context.mounted) {
                                            BmToast.show(context, l.exportRequested, tone: BmTone.success);
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ],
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

/// Support tickets (J14): reply in the panel; the user gets a push and sees
/// the reply in the app. First reply target 24 hours, every day.
class TicketsScreen extends ConsumerWidget {
  const TicketsScreen({super.key});

  Future<void> _reply(BuildContext context, WidgetRef ref, AdminTicket t, {required bool resolve}) async {
    final l = AdminL10n.of(context);
    final controller = TextEditingController();
    final text = await BmSheet.show<String>(
      context,
      owned: [controller],
      title: l.reply,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(
            label: l.replyHint,
            controller: controller,
            autofocus: true,
            maxLength: 2000,
            maxLines: 6,
            minLines: 3,
          ),
          const Gap.x2(),
          BmButton(
            label: resolve ? l.markResolved : l.reply,
            variant: BmButtonVariant.secondary,
            onPressed: () => controller.text.trim().isEmpty ? null : Navigator.of(ctx).pop(controller.text.trim()),
          ),
        ],
      ),
    );
    if (text == null || !context.mounted) return;
    final ok = await runAction(
      context,
      () => ref.read(adminApiProvider).replyToTicket(t.ticket.id, text, resolve: resolve),
    );
    if (!ok || !context.mounted) return;
    ref.invalidate(_ticketsProvider);
    BmToast.show(context, l.replySent, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final value = ref.watch(_ticketsProvider);
    final now = DateTime.now();
    return AdminPage(
      feature: AdminFeature.tickets,
      child: Loaded<List<AdminTicket>>(
        value: value,
        onRetry: () => ref.invalidate(_ticketsProvider),
        builder: (tickets) => tickets.isEmpty
            ? BmEmptyState(
                art: BmEmptyArt.done,
                title: l.featureLabel(AdminFeature.tickets.name),
                message: l.ticketsEmpty,
              )
            : AdminList(
                onRefresh: () => ref.refresh(_ticketsProvider.future),
                children: [
                  for (final t in tickets)
                    Builder(
                      builder: (context) {
                        final hours = now.difference(t.ticket.createdAt).inHours;
                        final late = hours >= 24 && t.ticket.messages.every((m) => !m.fromStaff);
                        return BmCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(t.ticket.id, style: context.text.titleMedium)),
                                  BmBadge(
                                    label: l.ticketStatusLabel(t.ticket.status.name),
                                    tone: late ? BmTone.error : BmTone.info,
                                  ),
                                ],
                              ),
                              Text(
                                '${l.ticketFrom(t.userName, t.ticket.category.label)}  ·  ${l.ticketAge(hours)}',
                                style: context.text.bodySmall,
                              ),
                              const Gap.x2(),
                              for (final m in t.ticket.messages)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: BmSpace.x1),
                                  child: Text(
                                    '${m.fromStaff ? l.appName : t.userName}: ${m.text}',
                                    style: context.text.bodyMedium?.copyWith(
                                      fontWeight: m.fromStaff ? FontWeight.w600 : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              if (t.ticket.status.canReply)
                                Wrap(
                                  spacing: BmSpace.x4,
                                  children: [
                                    BmLink(label: l.reply, onTap: () => _reply(context, ref, t, resolve: false)),
                                    BmLink(label: l.markResolved, onTap: () => _reply(context, ref, t, resolve: true)),
                                  ],
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
      ),
    );
  }
}

/// Refund queue (J12): a publisher plan is refunded in full only if every
/// listing under it was rejected and none went live (BR-17).
class RefundsScreen extends ConsumerWidget {
  const RefundsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final staff = ref.watch(staffProvider);
    final canApprove = staff?.can(AdminFeature.refunds, AdminAction.approve) ?? false;
    final value = ref.watch(_refundsProvider);
    return AdminPage(
      feature: AdminFeature.refunds,
      child: Loaded<List<RefundCase>>(
        value: value,
        onRetry: () => ref.invalidate(_refundsProvider),
        builder: (refunds) => refunds.isEmpty
            ? BmEmptyState(
                art: BmEmptyArt.done,
                title: l.featureLabel(AdminFeature.refunds.name),
                message: l.refundsEmpty,
              )
            : AdminList(
                onRefresh: () => ref.refresh(_refundsProvider.future),
                children: [
                  for (final r in refunds)
                    BmCard(
                      premium: r.needsApproval,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(r.userName, style: context.text.titleMedium)),
                              BmBadge(
                                label: l.refundStatusLabel(r.status),
                                tone: r.needsApproval ? BmTone.gold : BmTone.neutral,
                              ),
                            ],
                          ),
                          Text(l.refundLine(r.planCode, BmFormat.inr(r.amountPaise)), style: context.text.bodyMedium),
                          Text('${l.refundReason}  ·  ${BmFormat.date(r.requestedAt)}', style: context.text.bodySmall),
                          if (r.needsApproval && canApprove) ...[
                            const Gap.x2(),
                            BmButton(
                              label: l.approveRefund,
                              variant: BmButtonVariant.secondary,
                              size: BmButtonSize.medium,
                              expand: false,
                              onPressed: () async {
                                final totp = await askTotp(context);
                                if (totp == null || !context.mounted) return;
                                final ok = await runAction(
                                  context,
                                  () => ref.read(adminApiProvider).approveRefund(r.id, totp: totp),
                                );
                                if (!ok || !context.mounted) return;
                                ref.invalidate(_refundsProvider);
                                BmToast.show(context, l.refundApproved, tone: BmTone.success);
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Possible duplicates with why each was found; a moderator confirms the
/// same property (one card in search, 'Also listed by') or separates it
/// again (BR-34, MOD-04).
class _Duplicates extends ConsumerWidget {
  const _Duplicates({required this.listingId, required this.items, required this.canDecide, required this.onChanged});

  final String listingId;
  final List<DuplicateCandidate> items;
  final bool canDecide;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final core = CoreL10n.of(context);
    final api = ref.read(adminApiProvider);
    Future<void> run(Future<void> Function() action, String done) async {
      if (!await runAction(context, action) || !context.mounted) return;
      BmToast.show(context, done, tone: BmTone.success);
      onChanged();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final d in items)
          Padding(
            padding: const EdgeInsets.only(bottom: BmSpace.x3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.name, style: context.text.titleMedium),
                Text(
                  [
                    core.roleLabel(d.publisherRole.name),
                    core.listingStatusLabel(d.status),
                    if (d.samePublisher) l.duplicateSamePublisher,
                  ].join('  ·  '),
                  style: context.text.bodySmall,
                ),
                const Gap.x1(),
                BmChipWrap(children: [for (final r in d.reasons) BmBadge(label: l.duplicateReason(r))]),
                if (d.confirmed) ...[const Gap.x1(), Text(l.duplicateConfirmed, style: context.text.labelLarge)],
                if (canDecide) ...[
                  const Gap.x2(),
                  d.confirmed
                      ? BmButton(
                          label: l.duplicateSeparate,
                          icon: Icons.call_split_rounded,
                          variant: BmButtonVariant.outline,
                          size: BmButtonSize.small,
                          expand: false,
                          onPressed: () => run(() => api.separateDuplicate(listingId), l.duplicateSeparated),
                        )
                      : BmButton(
                          label: l.duplicateSame,
                          icon: Icons.merge_rounded,
                          variant: BmButtonVariant.secondary,
                          size: BmButtonSize.small,
                          expand: false,
                          onPressed: () => run(() => api.confirmDuplicate(listingId, d.id), l.duplicateConfirmedToast),
                        ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Documents the publisher sent; each opens through a private link valid
/// 10 minutes (SEC-09).
class _Documents extends StatelessWidget {
  const _Documents({required this.items});

  final List<CaseDocument> items;

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, d) in items.indexed)
          BmListRow(
            icon: d.isImage ? Icons.image_outlined : Icons.picture_as_pdf_outlined,
            title: l.documentItem(i + 1),
            subtitle: '${BmFormat.fileSize(d.bytes)}  ·  ${BmFormat.dateTime(d.uploadedAt)}',
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: () => unawaited(const ContactLauncher().open(Uri.parse(d.url))),
          ),
        Text(l.documentsPrivate, style: context.text.bodySmall),
      ],
    );
  }
}
