import 'package:bm_api/bm_api.dart';
import 'package:bm_auth/bm_auth.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/listing_l10n.dart';
import 'state.dart';

/// 'Show number' (ACCESS-03): reveals the publisher's verified number with
/// Call and WhatsApp. The sheet is screen-protected and the number is never
/// kept in app state after it closes (AUTH-11).
abstract final class ContactSheet {
  static Future<void> show(BuildContext context, WidgetRef ref, ListingDetails listing) async {
    final contact = await guarded(context, () => ref.read(apiProvider).listings.revealNumber(listing.id));
    if (contact == null || !context.mounted) return;
    final l = ListingL10n.of(context);
    await BmSheet.show<void>(
      context,
      title: l.contactTitle(listing.publisher.displayName),
      builder: (_) => SecureScreenScope(
        child: _ContactBody(listing: listing, contact: contact),
      ),
    );
  }
}

class _ContactBody extends ConsumerWidget {
  const _ContactBody({required this.listing, required this.contact});

  final ListingDetails listing;
  final RevealedContact contact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ListingL10n.of(context);
    final launcher = ref.read(contactLauncherProvider);
    Future<void> open(Future<bool> Function() action) async {
      if (!await action() && context.mounted) BmToast.show(context, l.cannotOpen, tone: BmTone.error);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            RoleBadge(role: listing.publisher.role),
            const Gap.x2(),
            if (listing.publisher.whatsappVerified)
              BmBadge(label: l.whatsappVerified, tone: BmTone.success, icon: Icons.verified_rounded),
          ],
        ),
        const Gap.x4(),
        SelectableText('+91 ${contact.phone}', style: BmType.display28.copyWith(color: context.bm.textPrimary)),
        // A separate calling number: WhatsApp still goes to the verified one.
        if (contact.whatsapp != contact.phone) Text(l.whatsappOn(contact.whatsapp), style: context.text.bodyMedium),
        if (contact.bestTimeToCall.isNotEmpty) Text(l.bestTime(contact.bestTimeToCall), style: context.text.bodyMedium),
        const Gap.x6(),
        Row(
          children: [
            Expanded(
              child: BmButton(
                label: l.call,
                icon: Icons.call_rounded,
                variant: BmButtonVariant.secondary,
                onPressed: () => open(() => launcher.call(contact.phone)),
              ),
            ),
            const Gap.x3(),
            Expanded(
              child: BmButton(
                label: l.whatsapp,
                icon: Icons.chat_rounded,
                onPressed: () =>
                    open(() => launcher.whatsApp(contact.whatsapp, message: l.whatsappMessage(listing.preview.name))),
              ),
            ),
          ],
        ),
        if (contact.tapsLeftToday != null) ...[
          const Gap.x3(),
          Text(l.tapsLeft(contact.tapsLeftToday!), textAlign: TextAlign.center, style: context.text.labelMedium),
        ],
      ],
    );
  }
}

/// Tag confirmation (J4, TAG-01): shows exactly what will be shared and
/// creates the lead only on explicit confirmation. Cancelling shares nothing.
abstract final class TagSheet {
  /// True when a Tag was sent.
  static Future<bool> show(BuildContext context, ListingDetails listing) async {
    final sent = await BmSheet.show<bool>(
      context,
      title: ListingL10n.of(context).tagTitle,
      builder: (_) => _TagBody(listing: listing),
    );
    return sent ?? false;
  }
}

class _TagBody extends ConsumerStatefulWidget {
  const _TagBody({required this.listing});

  final ListingDetails listing;

  @override
  ConsumerState<_TagBody> createState() => _TagBodyState();
}

class _TagBodyState extends ConsumerState<_TagBody> {
  final TextEditingController _message = TextEditingController();
  // One key for one set of details: repeated taps and retries of the same
  // form can never create two leads. The server refuses a key that comes back
  // with different details, so a changed form gets a new key.
  String _idempotencyKey = newIdempotencyKey();
  String? _keyFor;
  bool _call = false;
  bool _whatsApp = false;
  bool _consent = false;
  bool _showErrors = false;
  bool _busy = false;
  String? _optionId;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final valid = (_call || _whatsApp) && _consent;
    setState(() => _showErrors = !valid);
    if (_busy || !valid) return;
    final l = ListingL10n.of(context);
    final core = context.core;
    // A tenant's number is verified before it is first shared (BR-33).
    if (!await WhatsAppVerification.ensure(context, ref) || !mounted) return;
    setState(() => _busy = true);
    final message = _message.text.trim();
    final details = '$_call|$_whatsApp|$_optionId|$message';
    if (_keyFor != null && _keyFor != details) _idempotencyKey = newIdempotencyKey();
    _keyFor = details;
    final listings = ref.read(apiProvider).listings;
    final tag = await guarded<TagInfo?>(context, () async {
      try {
        return await listings.tag(
          TagRequest(
            listingId: widget.listing.id,
            shareCall: _call,
            shareWhatsApp: _whatsApp,
            idempotencyKey: _idempotencyKey,
            message: message,
            roomOptionId: _optionId,
          ),
        );
      } on ApiException catch (e) {
        if (e.code != ApiErrorCode.conflict) rethrow;
        // The server holds this key with other details: say exactly that,
        // and send the next try as a new request.
        _idempotencyKey = newIdempotencyKey();
        if (mounted) BmToast.show(context, core.errSentDifferently, tone: BmTone.error);
        return null;
      }
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (tag == null) return;
    BmHaptics.success();
    ref
      ..invalidate(listingProvider(widget.listing.id))
      ..invalidate(taggedProvider);
    BmToast.show(context, l.tagSent, tone: BmTone.success);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l = ListingL10n.of(context);
    final core = context.core;
    final c = context.bm;
    final user = ref.watch(currentUserProvider);
    final options = widget.listing.content.roomOptions;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.tagIntro, style: context.text.bodyMedium?.copyWith(color: c.textSecondary)),
        const Gap.x4(),
        BmCard(
          elevated: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.person_outline_rounded, color: c.brandPrimary),
                  const Gap.x3(),
                  Expanded(child: Text(l.tagShareName(user?.fullName ?? ''), style: context.text.bodyLarge)),
                ],
              ),
              const Divider(height: BmSpace.x6),
              Text(
                user?.hasVerifiedNumber ?? false ? l.tagShareVia(user!.whatsappNumber!) : l.tagShareNumberPending,
                style: context.text.labelLarge,
              ),
              const Gap.x2(),
              BmChipWrap(
                children: [
                  BmChip(
                    label: l.call,
                    icon: Icons.call_rounded,
                    selected: _call,
                    onTap: () => setState(() => _call = !_call),
                  ),
                  BmChip(
                    label: l.whatsapp,
                    icon: Icons.chat_rounded,
                    selected: _whatsApp,
                    onTap: () => setState(() => _whatsApp = !_whatsApp),
                  ),
                ],
              ),
              if (_showErrors && !(_call || _whatsApp))
                Padding(
                  padding: const EdgeInsets.only(top: BmSpace.x2),
                  child: Text(l.tagNeedMethod, style: context.text.bodySmall?.copyWith(color: c.error)),
                ),
            ],
          ),
        ),
        if (options.isNotEmpty) ...[
          const Gap.x4(),
          Text(l.tagRoomOption, style: context.text.labelLarge),
          const Gap.x2(),
          BmChipWrap(
            children: [
              for (final o in options)
                BmChip(
                  label: '${core.sharingLabel(o.sharing?.name ?? '')}  ·  ${BmFormat.inr(o.rentPaise ?? 0)}',
                  selected: _optionId == o.id,
                  onTap: () => setState(() => _optionId = _optionId == o.id ? null : o.id),
                ),
            ],
          ),
        ],
        const Gap.x4(),
        BmTextField(
          label: l.tagMessage,
          hint: l.tagMessageHint,
          controller: _message,
          optional: true,
          optionalLabel: core.optional,
          maxLength: TagRequest.maxMessageLength,
          maxLines: 3,
          minLines: 2,
          textCapitalization: TextCapitalization.sentences,
        ),
        BmCheckTile(
          value: _consent,
          hasError: _showErrors && !_consent,
          onChanged: (v) => setState(() => _consent = v),
          child: Text(l.tagConsent),
        ),
        const Gap.x4(),
        BmButton(label: l.tagConfirm, loading: _busy, onPressed: _confirm),
        BmButton(
          label: core.actionCancel,
          variant: BmButtonVariant.ghost,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}

/// Withdraws a Tag after confirmation; the publisher then no longer sees
/// the tenant's number.
Future<void> withdrawTag(BuildContext context, WidgetRef ref, String listingId) async {
  final l = ListingL10n.of(context);
  final core = context.core;
  final confirmed = await BmSheet.confirm(
    context,
    title: l.tagWithdrawTitle,
    message: l.tagWithdrawBody,
    confirmLabel: l.tagWithdraw,
    cancelLabel: core.actionCancel,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final done = await guarded(context, () async {
    await ref.read(apiProvider).listings.withdrawTag(listingId);
    return true;
  });
  if (done != true || !context.mounted) return;
  ref
    ..invalidate(listingProvider(listingId))
    ..invalidate(taggedProvider);
  BmToast.show(context, l.tagWithdrawn);
}

/// Write, edit or delete the tenant's own review (J9): 1 to 5 stars and an
/// optional comment of up to 500 characters.
abstract final class ReviewSheet {
  static Future<void> show(BuildContext context, {required String listingId, Review? existing}) => BmSheet.show<void>(
    context,
    title: existing == null ? ListingL10n.of(context).reviewWrite : ListingL10n.of(context).reviewEdit,
    builder: (_) => _ReviewBody(listingId: listingId, existing: existing),
  );
}

class _ReviewBody extends ConsumerStatefulWidget {
  const _ReviewBody({required this.listingId, this.existing});

  final String listingId;
  final Review? existing;

  @override
  ConsumerState<_ReviewBody> createState() => _ReviewBodyState();
}

class _ReviewBodyState extends ConsumerState<_ReviewBody> {
  late final TextEditingController _text = TextEditingController(text: widget.existing?.text ?? '');
  late int _stars = widget.existing?.stars ?? 0;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _refresh() => ref
    ..invalidate(listingProvider(widget.listingId))
    ..invalidate(taggedProvider);

  Future<void> _save() async {
    if (_busy || _stars == 0) return;
    final l = ListingL10n.of(context);
    setState(() => _busy = true);
    final saved = await guarded(
      context,
      () => ref.read(apiProvider).listings.saveReview(widget.listingId, stars: _stars, text: _text.text.trim()),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved == null) return;
    _refresh();
    BmToast.show(context, l.reviewSaved, tone: BmTone.success);
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final l = ListingL10n.of(context);
    setState(() => _busy = true);
    final done = await guarded(context, () async {
      await ref.read(apiProvider).listings.deleteReview(widget.listingId);
      return true;
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (done != true) return;
    _refresh();
    BmToast.show(context, l.reviewDeleted);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = ListingL10n.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RatingInput(value: _stars, onChanged: (v) => setState(() => _stars = v), starLabel: l.reviewStars),
        const Gap.x4(),
        BmTextField(
          label: l.reviewComment,
          hint: l.reviewHint,
          controller: _text,
          optional: true,
          optionalLabel: context.core.optional,
          maxLength: Review.maxLength,
          maxLines: 5,
          minLines: 3,
          textCapitalization: TextCapitalization.sentences,
        ),
        const Gap.x4(),
        BmButton(label: context.core.actionSubmit, loading: _busy, onPressed: _stars == 0 ? null : _save),
        // A tenant can always delete their own review.
        if (widget.existing != null)
          BmButton(label: l.reviewDelete, variant: BmButtonVariant.ghost, onPressed: _busy ? null : _delete),
      ],
    );
  }
}

/// Report a listing or a review with a reason and an optional note (J10).
abstract final class ReportSheet {
  static Future<void> show(BuildContext context, {required ReportTarget target, required String targetId}) {
    final l = ListingL10n.of(context);
    return BmSheet.show<void>(
      context,
      title: target == ReportTarget.listing ? l.reportTitle : l.reportReviewTitle,
      builder: (_) => _ReportBody(target: target, targetId: targetId),
    );
  }
}

class _ReportBody extends ConsumerStatefulWidget {
  const _ReportBody({required this.target, required this.targetId});

  final ReportTarget target;
  final String targetId;

  @override
  ConsumerState<_ReportBody> createState() => _ReportBodyState();
}

class _ReportBodyState extends ConsumerState<_ReportBody> {
  final TextEditingController _note = TextEditingController();
  ReportReason? _reason;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final reason = _reason;
    if (_busy || reason == null) return;
    final l = ListingL10n.of(context);
    setState(() => _busy = true);
    final done = await guarded(context, () async {
      await ref
          .read(apiProvider)
          .listings
          .report(target: widget.target, targetId: widget.targetId, reason: reason, note: _note.text.trim());
      return true;
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (done != true) return;
    BmToast.show(context, l.reportSent, tone: BmTone.success);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = ListingL10n.of(context);
    final core = context.core;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.reportReason, style: context.text.labelLarge),
        const Gap.x2(),
        BmChipWrap(
          children: [
            for (final r in ReportReason.values)
              BmChip(
                label: core.reportReasonLabel(r.name),
                selected: _reason == r,
                onTap: () => setState(() => _reason = r),
              ),
          ],
        ),
        const Gap.x4(),
        BmTextField(
          label: l.reportNote,
          controller: _note,
          optional: true,
          optionalLabel: core.optional,
          maxLength: 500,
          maxLines: 4,
          minLines: 2,
        ),
        const Gap.x4(),
        BmButton(label: l.reportSend, loading: _busy, onPressed: _reason == null ? null : _send),
      ],
    );
  }
}
