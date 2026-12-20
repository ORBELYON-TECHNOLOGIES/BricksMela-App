import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_auth/bm_auth.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/account_l10n.dart';

final _faqProvider = FutureProvider.autoDispose.family<List<FaqArticle>, String>(
  (ref, query) => ref.watch(apiProvider).account.faq(query: query),
);

final ticketsProvider = FutureProvider.autoDispose<List<SupportTicket>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(apiProvider).account.tickets();
});

/// Ticket categories come from the server: staff edit them without a release.
final _ticketCategoriesProvider = FutureProvider.autoDispose<List<TicketCategory>>(
  (ref) => ref.watch(apiProvider).account.ticketCategories(),
);

final _legalProvider = FutureProvider.autoDispose.family<LegalDocument, LegalDocType>(
  (ref, type) => ref.watch(apiProvider).account.legal(type),
);

/// Help centre (J14): search the FAQ, open a ticket, see the grievance
/// officer. The first reply target is 24 hours, every day.
class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key});

  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  static const Duration _debounce = Duration(milliseconds: 300);
  Timer? _timer;
  String _query = '';

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _newTicket() async {
    final l = AccountL10n.of(context);
    final ticket = await BmSheet.show<SupportTicket>(context, title: l.newTicket, builder: (_) => const _TicketForm());
    if (ticket == null || !mounted) return;
    ref.invalidate(ticketsProvider);
    BmToast.show(context, l.ticketSent(ticket.id), tone: BmTone.success);
    unawaited(context.push(BmRoutes.ticket(ticket.id)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AccountL10n.of(context);
    final c = context.bm;
    final config = ref.watch(appConfigProvider);
    final faq = ref.watch(_faqProvider(_query));
    final launcher = ref.read(contactLauncherProvider);
    return BmPage(
      title: l.helpTitle,
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.only(bottom: BmSpace.x8),
        children: [
          BmContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l.faqSearch,
                    prefixIcon: Icon(Icons.search_rounded, color: c.brandPrimary),
                  ),
                  onChanged: (v) {
                    _timer?.cancel();
                    _timer = Timer(_debounce, () {
                      if (mounted) setState(() => _query = v.trim());
                    });
                  },
                ),
                const Gap.x4(),
                AsyncView<List<FaqArticle>>(
                  value: faq,
                  onRetry: () => ref.invalidate(_faqProvider(_query)),
                  loading: const BmSkeleton(height: 240, radius: BmRadius.card),
                  builder: (articles) => articles.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(BmSpace.x6),
                          child: Text(l.faqEmpty, textAlign: TextAlign.center, style: context.text.bodyLarge),
                        )
                      : BmCard(
                          padding: const EdgeInsets.symmetric(vertical: BmSpace.x1),
                          child: Column(
                            children: [
                              for (final (i, a) in articles.indexed) ...[
                                if (i > 0) const Divider(),
                                Theme(
                                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                  child: ExpansionTile(
                                    title: Text(
                                      a.question,
                                      style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                                    ),
                                    subtitle: Text(a.category, style: context.text.labelMedium),
                                    childrenPadding: const EdgeInsets.fromLTRB(BmSpace.x4, 0, BmSpace.x4, BmSpace.x4),
                                    expandedAlignment: Alignment.topLeft,
                                    children: [Text(a.answer, style: context.text.bodyMedium)],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                ),
                const Gap.x6(),
                Text(l.contactSupport, style: context.text.titleMedium),
                const Gap.x1(),
                Text(l.firstReply, style: context.text.bodySmall),
                const Gap.x3(),
                BmButton(label: l.newTicket, icon: Icons.add_comment_outlined, onPressed: _newTicket),
                const Gap.x2(),
                BmButton(
                  label: l.myTickets,
                  variant: BmButtonVariant.outline,
                  onPressed: () => context.push(BmRoutes.tickets),
                ),
                BmButton(
                  label: l.emailSupport(config.supportEmail),
                  variant: BmButtonVariant.ghost,
                  size: BmButtonSize.medium,
                  onPressed: () => launcher.email(config.supportEmail),
                ),
                if (config.grievanceOfficerName.isNotEmpty) ...[
                  const Gap.x4(),
                  BmCard(
                    elevated: false,
                    child: BmListRow(
                      icon: Icons.gavel_rounded,
                      title: l.grievance,
                      subtitle: '${config.grievanceOfficerName}\n${config.grievanceOfficerEmail}',
                      onTap: config.grievanceOfficerEmail.isEmpty
                          ? null
                          : () => launcher.email(config.grievanceOfficerEmail),
                    ),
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

class _TicketForm extends ConsumerStatefulWidget {
  const _TicketForm();

  @override
  ConsumerState<_TicketForm> createState() => _TicketFormState();
}

class _TicketFormState extends ConsumerState<_TicketForm> {
  final TextEditingController _message = TextEditingController();
  TicketCategory? _category;
  bool _busy = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final category = _category;
    if (_busy || category == null || _message.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final ticket = await guarded(
      context,
      () => ref.read(apiProvider).account.createTicket(category, _message.text.trim()),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ticket != null) Navigator.of(context).pop(ticket);
  }

  @override
  Widget build(BuildContext context) {
    final l = AccountL10n.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.ticketCategory, style: context.text.labelLarge),
        const Gap.x2(),
        AsyncView<List<TicketCategory>>(
          value: ref.watch(_ticketCategoriesProvider),
          onRetry: () => ref.invalidate(_ticketCategoriesProvider),
          loading: const BmSkeleton(height: 40, radius: BmRadius.card),
          builder: (categories) => BmChipWrap(
            children: [
              for (final c in categories)
                BmChip(label: c.label, selected: _category == c, onTap: () => setState(() => _category = c)),
            ],
          ),
        ),
        const Gap.x4(),
        BmTextField(
          label: l.ticketMessage,
          hint: l.ticketMessageHint,
          controller: _message,
          maxLength: 2000,
          maxLines: 6,
          minLines: 3,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
        ),
        const Gap.x4(),
        BmButton(
          label: l.ticketSend,
          loading: _busy,
          onPressed: _category == null || _message.text.trim().isEmpty ? null : _send,
        ),
      ],
    );
  }
}

BmTone _ticketTone(TicketStatus status) => switch (status) {
  TicketStatus.open || TicketStatus.inProgress => BmTone.info,
  TicketStatus.waitingForUser => BmTone.warning,
  TicketStatus.resolved => BmTone.success,
  TicketStatus.closed => BmTone.neutral,
};

class TicketsScreen extends ConsumerWidget {
  const TicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AccountL10n.of(context);
    final core = context.core;
    final value = ref.watch(ticketsProvider);
    return BmPage(
      title: l.myTickets,
      body: AsyncView<List<SupportTicket>>(
        value: value,
        onRetry: () => ref.invalidate(ticketsProvider),
        builder: (tickets) => tickets.isEmpty
            ? BmEmptyState(art: BmEmptyArt.done, title: l.ticketsEmptyTitle, message: l.ticketsEmptyBody)
            : RefreshIndicator(
                onRefresh: () => ref.refresh(ticketsProvider.future),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: BmSpace.x4),
                  itemCount: tickets.length,
                  separatorBuilder: (_, _) => const Gap.x3(),
                  itemBuilder: (context, i) {
                    final t = tickets[i];
                    return BmContent(
                      child: BmCard(
                        onTap: () => context.push(BmRoutes.ticket(t.id)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(l.ticketTitle(t.id), style: context.text.titleMedium)),
                                BmBadge(label: core.ticketStatusLabel(t.status.name), tone: _ticketTone(t.status)),
                              ],
                            ),
                            Text(
                              '${t.category.label}  ·  ${l.ticketOpened(BmFormat.date(t.createdAt))}',
                              style: context.text.bodySmall,
                            ),
                            const Gap.x2(),
                            Text(
                              t.messages.lastOrNull?.text ?? '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

/// One ticket's conversation. Replying to a Resolved ticket reopens it;
/// Closed tickets cannot be replied to (SUP-01).
class TicketScreen extends ConsumerStatefulWidget {
  const TicketScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends ConsumerState<TicketScreen> {
  final TextEditingController _reply = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _reply.text.trim();
    if (_busy || text.isEmpty) return;
    setState(() => _busy = true);
    final ticket = await guarded(context, () => ref.read(apiProvider).account.replyToTicket(widget.id, text));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ticket == null) return;
    _reply.clear();
    ref.invalidate(ticketsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l = AccountL10n.of(context);
    final core = context.core;
    final c = context.bm;
    final value = ref.watch(ticketsProvider);
    final ticket = value.valueOrNull?.where((t) => t.id == widget.id).firstOrNull;
    return BmPage(
      title: l.ticketTitle(widget.id),
      bottomBar: ticket == null || !ticket.status.canReply
          ? null
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _reply,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(hintText: l.ticketReply, counterText: ''),
                  ),
                ),
                const Gap.x2(),
                BmIconButton(icon: Icons.send_rounded, tooltip: l.ticketSend, onPressed: _busy ? null : _send),
              ],
            ),
      body: AsyncView<List<SupportTicket>>(
        value: value,
        onRetry: () => ref.invalidate(ticketsProvider),
        builder: (_) {
          if (ticket == null) {
            return BmEmptyState(art: BmEmptyArt.error, title: core.errTitle, message: core.errNotFound);
          }
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: BmSpace.x4),
            children: [
              BmContent(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        BmBadge(label: core.ticketStatusLabel(ticket.status.name), tone: _ticketTone(ticket.status)),
                        const Gap.x2(),
                        Expanded(child: Text(ticket.category.label, style: context.text.labelMedium)),
                      ],
                    ),
                    const Gap.x4(),
                    for (final m in ticket.messages)
                      Align(
                        alignment: m.fromStaff ? Alignment.centerLeft : Alignment.centerRight,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: BmSpace.x3),
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                color: m.fromStaff ? c.surfaceCard : c.brandPrimary.withValues(alpha: 0.1),
                                shape: BmShape.rounded(BmRadius.button, side: BorderSide(color: c.hairline)),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(BmSpace.x3),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${m.fromStaff ? l.fromSupport : l.fromYou}  ·  ${BmFormat.dateTime(m.at)}',
                                      style: context.text.labelMedium,
                                    ),
                                    const Gap.x1(),
                                    Text(m.text, style: context.text.bodyLarge),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (ticket.status == TicketStatus.closed) BmBanner(message: l.ticketClosed),
                    if (ticket.status == TicketStatus.resolved) BmBanner(message: l.ticketReopenNote),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A versioned legal document: terms, privacy notice or refund policy.
class LegalScreen extends ConsumerWidget {
  const LegalScreen({super.key, required this.type});

  final LegalDocType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AccountL10n.of(context);
    final value = ref.watch(_legalProvider(type));
    return BmPage(
      title: value.valueOrNull?.title ?? '',
      body: AsyncView<LegalDocument>(
        value: value,
        onRetry: () => ref.invalidate(_legalProvider(type)),
        builder: (doc) => ListView(
          padding: const EdgeInsets.only(bottom: BmSpace.x8),
          children: [
            BmContent(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(doc.title, style: context.text.displayMedium),
                  Text(l.legalVersion(doc.version, BmFormat.date(doc.publishedAt)), style: context.text.labelMedium),
                  for (final section in doc.sections) ...[
                    const Gap.x6(),
                    Semantics(header: true, child: Text(section.heading, style: context.text.titleMedium)),
                    const Gap.x2(),
                    Text(section.body, style: context.text.bodyLarge),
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

/// Privacy (J15): Download my data, and Delete account with an email code.
class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  bool _exporting = false;

  Future<void> _export() async {
    final l = AccountL10n.of(context);
    setState(() => _exporting = true);
    final done = await guarded(context, () async {
      await ref.read(apiProvider).account.requestDataExport();
      return true;
    });
    if (!mounted) return;
    setState(() => _exporting = false);
    if (done == true) BmToast.show(context, l.downloadRequested, tone: BmTone.success);
  }

  Future<void> _delete() async {
    final l = AccountL10n.of(context);
    final api = ref.read(apiProvider);
    final email = ref.read(currentUserProvider)?.email ?? '';
    final confirmed = await BmSheet.confirm(
      context,
      title: l.deleteConfirmTitle,
      message: l.deleteConfirmBody,
      confirmLabel: l.deleteContinue,
      cancelLabel: context.core.actionCancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final sent = await guarded(context, () async {
      await api.auth.requestEmailCode();
      return true;
    });
    if (sent != true || !mounted) return;
    final deleted = await CodeSheet.show(
      context,
      message: l.codeSent(email),
      onResend: api.auth.requestEmailCode,
      onVerify: api.account.deleteAccount,
    );
    if (!deleted || !mounted) return;
    BmToast.show(context, l.deleted);
    // Clearing the session sends the router back to the welcome screen.
    ref.read(sessionProvider.notifier).setUser(null);
  }

  @override
  Widget build(BuildContext context) {
    final l = AccountL10n.of(context);
    final c = context.bm;
    return BmPage(
      title: l.privacyTitle,
      body: ListView(
        padding: const EdgeInsets.only(bottom: BmSpace.x8),
        children: [
          BmContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BmCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l.downloadData, style: context.text.titleMedium),
                      const Gap.x2(),
                      Text(l.downloadBody, style: context.text.bodyMedium),
                      const Gap.x4(),
                      BmButton(
                        label: l.downloadRequest,
                        icon: Icons.download_rounded,
                        variant: BmButtonVariant.secondary,
                        loading: _exporting,
                        onPressed: _export,
                      ),
                    ],
                  ),
                ),
                const Gap.x4(),
                BmCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l.deleteAccount, style: context.text.titleMedium?.copyWith(color: c.error)),
                      const Gap.x2(),
                      Text(l.deleteBody, style: context.text.bodyMedium),
                      for (final point in [l.deletePoint1, l.deletePoint2, l.deletePoint3, l.deletePoint4])
                        Padding(
                          padding: const EdgeInsets.only(top: BmSpace.x2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Centred on the first line of text at any text size.
                              SizedBox(
                                height:
                                    MediaQuery.textScalerOf(context).scale(BmType.body14.fontSize!) *
                                    BmType.body14.height!,
                                child: Icon(Icons.circle, size: 6, color: c.textSecondary),
                              ),
                              const Gap.x3(),
                              Expanded(child: Text(point, style: context.text.bodyMedium)),
                            ],
                          ),
                        ),
                      const Gap.x4(),
                      BmButton(label: l.deleteAccount, variant: BmButtonVariant.danger, onPressed: _delete),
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
