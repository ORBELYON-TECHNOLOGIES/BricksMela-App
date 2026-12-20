import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/leads_l10n.dart';
import 'dashboard.dart';

BmTone _statusTone(LeadStatus status) => switch (status) {
  LeadStatus.fresh => BmTone.gold,
  LeadStatus.contacted || LeadStatus.negotiation => BmTone.info,
  LeadStatus.visitScheduled => BmTone.warning,
  LeadStatus.converted => BmTone.success,
  LeadStatus.closed => BmTone.neutral,
};

/// One-tap Call and WhatsApp, limited to what the tenant chose to share.
class _ContactButtons extends ConsumerWidget {
  const _ContactButtons({required this.lead, this.size = BmButtonSize.small});

  final Lead lead;
  final BmButtonSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = LeadsL10n.of(context);
    final phone = lead.phone;
    if (phone == null) {
      // Aligned so the badge keeps its own width inside a stretched slot.
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: BmBadge(label: l.withdrawn, tone: BmTone.neutral),
      );
    }
    final launcher = ref.read(contactLauncherProvider);
    Future<void> open(Future<bool> Function() action) async {
      if (!await action() && context.mounted) BmToast.show(context, l.cannotOpen, tone: BmTone.error);
    }

    return Wrap(
      spacing: BmSpace.x2,
      children: [
        if (lead.shareCall)
          BmButton(
            label: l.call,
            icon: Icons.call_rounded,
            size: size,
            expand: false,
            variant: BmButtonVariant.secondary,
            onPressed: () => open(() => launcher.call(phone)),
          ),
        if (lead.shareWhatsApp)
          BmButton(
            label: l.whatsapp,
            icon: Icons.chat_rounded,
            size: size,
            expand: false,
            variant: BmButtonVariant.outline,
            onPressed: () => open(
              () => launcher.whatsApp(
                lead.whatsappNumber ?? phone,
                message: l.whatsappMessage(lead.tenantName.split(' ').first, lead.listingName),
              ),
            ),
          ),
      ],
    );
  }
}

/// Leads tab (J6): every confirmed Tag with search and status filters. The
/// screen is protected from screenshots and leads cannot be exported.
class LeadsScreen extends ConsumerStatefulWidget {
  const LeadsScreen({super.key});

  @override
  ConsumerState<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends ConsumerState<LeadsScreen> {
  String _query = '';
  LeadStatus? _status;

  @override
  Widget build(BuildContext context) {
    final l = LeadsL10n.of(context);
    final core = context.core;
    final c = context.bm;
    final value = ref.watch(leadsProvider);
    return SecureScreenScope(
      child: BmPage(
        title: l.leadsTitle,
        automaticallyImplyLeading: false,
        body: AsyncView<List<Lead>>(
          value: value,
          onRetry: () => ref.invalidate(leadsProvider),
          builder: (all) {
            if (all.isEmpty) {
              return BmEmptyState(art: BmEmptyArt.leads, title: l.leadsEmptyTitle, message: l.leadsEmptyBody);
            }
            final q = _query.trim().toLowerCase();
            final leads = all.where((x) {
              if (_status != null && x.status != _status) return false;
              return q.isEmpty || x.tenantName.toLowerCase().contains(q) || x.listingName.toLowerCase().contains(q);
            }).toList();
            return RefreshIndicator(
              onRefresh: () => ref.refresh(leadsProvider.future),
              child: ListView.builder(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(bottom: 112),
                itemCount: leads.length + 2,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return BmContent(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            onChanged: (v) => setState(() => _query = v),
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: l.leadsSearch,
                              prefixIcon: Icon(Icons.search_rounded, color: c.brandPrimary),
                            ),
                          ),
                          const Gap.x3(),
                          BmChipWrap(
                            children: [
                              BmChip(
                                label: l.leadsAll,
                                selected: _status == null,
                                onTap: () => setState(() => _status = null),
                              ),
                              for (final s in LeadStatus.values)
                                BmChip(
                                  label: core.leadStatusLabel(s.name),
                                  selected: _status == s,
                                  onTap: () => setState(() => _status = _status == s ? null : s),
                                ),
                            ],
                          ),
                          const Gap.x4(),
                        ],
                      ),
                    );
                  }
                  if (index == leads.length + 1) {
                    return BmContent(
                      child: Padding(
                        padding: const EdgeInsets.only(top: BmSpace.x3),
                        child: Text(
                          leads.isEmpty ? l.leadsNoMatch : l.noExport,
                          textAlign: TextAlign.center,
                          style: context.text.bodySmall,
                        ),
                      ),
                    );
                  }
                  final lead = leads[index - 1];
                  return BmContent(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: BmSpace.x3),
                      child: BmCard(
                        // Gold highlight for new leads.
                        premium: lead.isNew && !lead.isWithdrawn,
                        onTap: () => context.push(BmRoutes.lead(lead.id)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(lead.tenantName, style: context.text.titleMedium)),
                                BmBadge(label: core.leadStatusLabel(lead.status.name), tone: _statusTone(lead.status)),
                              ],
                            ),
                            Text(
                              l.leadFor(lead.listingName),
                              style: context.text.bodyMedium?.copyWith(color: c.textSecondary),
                            ),
                            if (lead.message.isNotEmpty) ...[
                              const Gap.x2(),
                              Text(
                                lead.message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.bodyMedium,
                              ),
                            ],
                            const Gap.x3(),
                            Row(
                              children: [
                                Expanded(child: _ContactButtons(lead: lead)),
                                Text(BmFormat.ago(core, lead.createdAt), style: context.text.labelMedium),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Lead details: shared contact, message, room option, status in any order,
/// optional visit time, private notes and the full status history.
class LeadDetailScreen extends ConsumerStatefulWidget {
  const LeadDetailScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<LeadDetailScreen> createState() => _LeadDetailScreenState();
}

class _LeadDetailScreenState extends ConsumerState<LeadDetailScreen> {
  final TextEditingController _notes = TextEditingController();
  String? _notesFor;
  bool _busy = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _update({LeadStatus? status, Opt<DateTime>? visitAt, String? notes, String? done}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final updated = await guarded(
      context,
      () => ref.read(apiProvider).publisher.updateLead(widget.id, status: status, visitAt: visitAt, notes: notes),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (updated == null) return;
    ref
      ..invalidate(leadsProvider)
      ..invalidate(overviewProvider);
    if (done != null) BmToast.show(context, done, tone: BmTone.success);
  }

  Future<void> _pickVisit(DateTime? current) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 180)),
      initialDate: current != null && current.isAfter(now) ? current : now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(current ?? now));
    if (time == null) return;
    await _update(
      status: LeadStatus.visitScheduled,
      visitAt: Opt(DateTime(date.year, date.month, date.day, time.hour, time.minute)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = LeadsL10n.of(context);
    final core = context.core;
    final value = ref.watch(leadsProvider);
    return SecureScreenScope(
      child: BmPage(
        title: l.leadTitle,
        body: AsyncView<List<Lead>>(
          value: value,
          onRetry: () => ref.invalidate(leadsProvider),
          builder: (all) {
            final lead = all.where((x) => x.id == widget.id).firstOrNull;
            if (lead == null) {
              return BmEmptyState(art: BmEmptyArt.error, title: core.errTitle, message: core.errNotFound);
            }
            if (_notesFor != lead.id) {
              _notesFor = lead.id;
              _notes.text = lead.notes;
            }
            return ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: BmSpace.x8),
              children: [
                BmContent(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(lead.tenantName, style: context.text.displayMedium),
                      Text(
                        l.leadFor(lead.listingName),
                        style: context.text.bodyLarge?.copyWith(color: context.bm.textSecondary),
                      ),
                      const Gap.x4(),
                      if (lead.isWithdrawn)
                        BmBanner(title: l.withdrawn, message: l.withdrawnBody, tone: BmTone.warning)
                      else
                        _ContactButtons(lead: lead, size: BmButtonSize.medium),
                      const Gap.x4(),
                      BmCard(
                        elevated: false,
                        child: Column(
                          children: [
                            KeyValueRow(label: l.leadId, value: lead.id),
                            KeyValueRow(label: l.received, value: BmFormat.dateTime(lead.createdAt)),
                            if (!lead.isWithdrawn)
                              KeyValueRow(
                                label: l.sharedContact,
                                value: [if (lead.shareCall) l.call, if (lead.shareWhatsApp) l.whatsapp].join(', '),
                              ),
                            if (lead.roomOptionLabel != null)
                              KeyValueRow(label: l.leadOption, value: core.sharingLabel(lead.roomOptionLabel!)),
                            if (lead.message.isNotEmpty) KeyValueRow(label: l.message, value: lead.message),
                          ],
                        ),
                      ),
                      const Gap.x6(),
                      Text(l.status, style: context.text.titleMedium),
                      Text(l.statusHint, style: context.text.bodySmall),
                      const Gap.x3(),
                      BmChipWrap(
                        children: [
                          for (final s in LeadStatus.values)
                            BmChip(
                              label: core.leadStatusLabel(s.name),
                              selected: lead.status == s,
                              onTap: lead.status == s || _busy ? null : () => _update(status: s),
                            ),
                        ],
                      ),
                      if (lead.status == LeadStatus.converted) ...[
                        const Gap.x3(),
                        BmBanner(
                          message: l.convertedHint,
                          tone: BmTone.success,
                          action: BmLink(label: l.openListings, onTap: () => context.go(BmRoutes.myListings)),
                        ),
                      ],
                      const Gap.x4(),
                      Row(
                        children: [
                          Expanded(
                            child: KeyValueRow(
                              label: l.visitAt,
                              value: lead.visitAt == null ? core.notStated : BmFormat.dateTime(lead.visitAt!),
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: BmSpace.x4,
                        children: [
                          BmLink(label: l.visitSet, onTap: _busy ? null : () => _pickVisit(lead.visitAt)),
                          if (lead.visitAt != null)
                            BmLink(
                              label: l.visitClear,
                              onTap: _busy ? null : () => _update(visitAt: const Opt(null)),
                            ),
                        ],
                      ),
                      const Gap.x4(),
                      BmTextField(
                        label: l.notes,
                        helper: l.notesHint,
                        controller: _notes,
                        maxLength: Lead.maxNotesLength,
                        maxLines: 5,
                        minLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                      const Gap.x2(),
                      BmButton(
                        label: l.notesSave,
                        variant: BmButtonVariant.outline,
                        size: BmButtonSize.medium,
                        loading: _busy,
                        onPressed: () => _update(notes: _notes.text.trim(), done: l.notesSaved),
                      ),
                      const Gap.x6(),
                      Text(l.history, style: context.text.titleMedium),
                      const Gap.x2(),
                      for (final event in lead.history.reversed)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              BmBadge(label: core.leadStatusLabel(event.status.name), tone: _statusTone(event.status)),
                              const Gap.x3(),
                              Expanded(child: Text(BmFormat.dateTime(event.at), style: context.text.bodyMedium)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
