import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_auth/bm_auth.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:bm_listing/bm_listing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/post_l10n.dart';
import 'post_state.dart';

/// 14. Review: the free preview and the full listing exactly as subscribed
/// tenants will see it, then the declaration.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.listingKey});

  final String? listingKey;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  bool _busy = false;

  Future<void> _continue() async {
    final l = PostL10n.of(context);
    // A publisher's number is verified before the first submission (BR-33).
    if (!await WhatsAppVerification.ensure(context, ref) || !mounted) return;
    setState(() => _busy = true);
    final plan = await guarded(context, () => ref.refresh(entitlementProvider(PlanAudience.publisher).future));
    if (!mounted) return;
    setState(() => _busy = false);
    if (plan == null || plan.status == EntitlementStatus.ended) {
      final choose = await BmSheet.confirm(
        context,
        title: l.needPlanTitle,
        message: l.needPlanBody,
        confirmLabel: l.choosePlan,
        cancelLabel: context.core.actionCancel,
      );
      if (choose && mounted) unawaited(context.push(BmRoutes.plans(PlanAudience.publisher)));
      return;
    }
    unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => DeclarationScreen(listingKey: widget.listingKey))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final core = context.core;
    final state = ref.watch(postProvider(widget.listingKey));
    final role = ref.watch(currentUserProvider)?.role ?? UserRole.owner;
    final content = state.content;
    final cover = content.cover;
    final coverBytes = cover == null ? null : state.localPhotos[cover.id];
    return BmPage(
      title: l.reviewTitle,
      bottomBar: BmButton(label: l.continueToSign, loading: _busy, onPressed: _continue),
      body: ListView(
        padding: const EdgeInsets.only(bottom: BmSpace.x8),
        children: [
          BmContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.freePreviewTitle, style: context.text.displaySmall),
                Text(l.freePreviewBody, style: context.text.bodySmall),
                const Gap.x3(),
                // Exactly the free-preview fields (BR-10).
                BmCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AspectRatio(
                        aspectRatio: 16 / 10,
                        child: coverBytes != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(BmRadius.card),
                                child: Image.memory(coverBytes, fit: BoxFit.cover, gaplessPlayback: true),
                              )
                            : BmPhoto(url: cover?.url, blurHash: cover?.blurHash, radius: BmRadius.card),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(BmSpace.x4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RoleBadge(role: role),
                            const Gap.x2(),
                            Text(content.name, style: context.text.displaySmall),
                            Text(
                              '${core.categoryLabel(content.category?.name ?? '')}  ·  ${content.address.city}',
                              style: context.text.bodyMedium?.copyWith(color: context.bm.textSecondary),
                            ),
                            const Gap.x2(),
                            Text(
                              BmFormat.rent(core, content.displayRentPaise, isFrom: content.hasRoomOptions),
                              style: BmType.price18.copyWith(color: context.bm.textPrimary),
                            ),
                            if (content.photos.length > 1)
                              Text(core.morePhotos(content.photos.length - 1), style: context.text.labelMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Gap.x8(),
                Text(l.fullPreviewTitle, style: context.text.displaySmall),
                DetailSection(
                  title: ListingL10n.of(context).moveInTitle,
                  child: MoveInCard(cost: MoveInCalculator.compute(content, publisherRole: role)),
                ),
                ListingContentView(
                  // Exactly what tenants will see: contact details are removed.
                  content: content.copyWith(description: ContactScrubber.scrub(content.description)),
                  locationExact: content.address.hasExactGps,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The role-specific Property Listing Declaration and signature (section
/// 6.2, DECL-01). Submission is impossible until the typed name matches the
/// account name, a signature is drawn and the agreement is ticked.
class DeclarationScreen extends ConsumerStatefulWidget {
  const DeclarationScreen({super.key, required this.listingKey});

  final String? listingKey;

  @override
  ConsumerState<DeclarationScreen> createState() => _DeclarationScreenState();
}

class _DeclarationScreenState extends ConsumerState<DeclarationScreen> {
  final TextEditingController _name = TextEditingController();
  final SignatureController _signature = SignatureController();
  bool _agreed = false;
  bool _showErrors = false;
  bool _busy = false;
  bool _submitted = false;

  @override
  void dispose() {
    _name.dispose();
    _signature.dispose();
    super.dispose();
  }

  Future<void> _submit(DeclarationText text, String accountName) async {
    final nameOk = NameMatch.matches(_name.text, accountName);
    final valid = nameOk && _signature.isNotEmpty && _agreed;
    setState(() => _showErrors = !valid);
    if (_busy || !valid) return;
    setState(() => _busy = true);
    final png = await _signature.toPng();
    if (!mounted) return;
    final listing = png == null
        ? null
        : await guarded(
            context,
            () => ref
                .read(postProvider(widget.listingKey).notifier)
                .submit(
                  DeclarationSignature(
                    declarationVersion: text.version,
                    typedName: _name.text.trim(),
                    signaturePng: png,
                    agreed: true,
                  ),
                ),
          );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _submitted = listing != null;
    });
    if (listing != null) BmHaptics.success();
  }

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final core = context.core;
    final c = context.bm;
    final user = ref.watch(currentUserProvider);
    final declaration = ref.watch(declarationProvider);

    if (_submitted) {
      return BmPage(
        body: BmEmptyState(
          art: BmEmptyArt.done,
          title: l.submittedTitle,
          message: l.submittedBody,
          actionLabel: l.viewListings,
          onAction: () => context.go(user?.role == UserRole.tenant ? BmRoutes.roommateListings : BmRoutes.myListings),
        ),
      );
    }
    final accountName = user?.fullName ?? '';
    final nameBad = _showErrors && !NameMatch.matches(_name.text, accountName);
    return BmPage(
      title: l.declarationTitle,
      body: AsyncView<DeclarationText>(
        value: declaration,
        onRetry: () => ref.invalidate(declarationProvider),
        builder: (text) => ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(bottom: BmSpace.x8),
          children: [
            BmContent(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.declarationVersion(text.version, core.roleLabel(text.role.name)),
                    style: context.text.labelMedium,
                  ),
                  const Gap.x3(),
                  BmCard(
                    elevated: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(text.roleSpecific, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                        const Gap.x3(),
                        Text(l.declarationCommon, style: context.text.labelLarge),
                        for (final (i, clause) in text.common.indexed)
                          Padding(
                            padding: const EdgeInsets.only(top: BmSpace.x2),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(width: 24, child: Text('${i + 1}.', style: context.text.bodyMedium)),
                                Expanded(child: Text(clause, style: context.text.bodyMedium)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Gap.x6(),
                  BmTextField(
                    label: l.typedName,
                    helper: l.typedNameHelper(accountName),
                    errorText: nameBad ? l.nameMismatch : null,
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    onChanged: (_) => setState(() {}),
                  ),
                  const Gap.x4(),
                  Row(
                    children: [
                      Expanded(child: Text(l.signatureTitle, style: context.text.labelLarge)),
                      BmLink(label: l.signatureClear, onTap: _signature.clear),
                    ],
                  ),
                  const Gap.x2(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(BmRadius.button),
                      border: Border.all(color: _showErrors && _signature.isEmpty ? c.error : c.hairline),
                    ),
                    child: SignaturePad(controller: _signature, hint: l.signatureHint),
                  ),
                  if (_showErrors && _signature.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: BmSpace.x1),
                      child: Text(l.signatureMissing, style: context.text.bodySmall?.copyWith(color: c.error)),
                    ),
                  const Gap.x2(),
                  BmCheckTile(
                    value: _agreed,
                    hasError: _showErrors && !_agreed,
                    onChanged: (v) => setState(() => _agreed = v),
                    child: Text(l.agree),
                  ),
                  if (_showErrors && !_agreed)
                    Text(l.agreeMissing, style: context.text.bodySmall?.copyWith(color: c.error)),
                  const Gap.x2(),
                  Text(l.signatureLegal, style: context.text.bodySmall),
                  const Gap.x6(),
                  BmButton(label: l.submit, loading: _busy, onPressed: () => _submit(text, accountName)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
