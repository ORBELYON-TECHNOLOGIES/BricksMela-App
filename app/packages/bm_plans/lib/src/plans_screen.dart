import 'package:bm_api/bm_api.dart';
import 'package:bm_auth/bm_auth.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/plans_l10n.dart';
import 'checkout.dart';

/// Plans and checkout (J3, J5): the price, discount, GST, total, duration,
/// what is unlocked, fair use, renewal and cancellation terms are all shown
/// before payment. No pre-ticked paid options and no hidden costs (26.6).
/// The screen is protected from screenshots (AUTH-11).
class PlansScreen extends ConsumerStatefulWidget {
  const PlansScreen({super.key, required this.audience});

  final PlanAudience audience;

  @override
  ConsumerState<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends ConsumerState<PlansScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _promo = TextEditingController();
  final TextEditingController _pincode = TextEditingController();
  final TextEditingController _gstin = TextEditingController();
  Plan? _plan;
  PaymentChannel? _channel;
  bool _autoRenew = false;
  PriceBreakdown? _quote;
  String? _appliedPromo;
  String? _promoError;
  bool _quoting = false;

  @override
  void dispose() {
    _promo.dispose();
    _pincode.dispose();
    _gstin.dispose();
    super.dispose();
  }

  bool get _isTenant => widget.audience == PlanAudience.tenant;

  Future<void> _loadQuote({String? promo}) async {
    final plan = _plan;
    if (plan == null) return;
    setState(() {
      _quoting = true;
      _promoError = null;
    });
    try {
      final quote = await ref.read(apiProvider).billing.quote(plan.code, promoCode: promo);
      if (!mounted || plan != _plan) return;
      setState(() {
        _quote = quote;
        _appliedPromo = promo;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _promoError = errorMessage(context.core, e));
    } finally {
      if (mounted) setState(() => _quoting = false);
    }
  }

  void _selectPlan(Plan plan) {
    if (plan == _plan) return;
    setState(() {
      _plan = plan;
      _quote = null;
    });
    _loadQuote(promo: _appliedPromo);
  }

  void _selectChannel(PaymentChannel channel) {
    setState(() => _channel = channel);
    // Promo codes apply to online payments only (BR-19).
    if (channel != PaymentChannel.online && _appliedPromo != null) {
      _promo.clear();
      _loadQuote();
    }
  }

  void _applyPromo() {
    final code = _promo.text.trim().toUpperCase();
    if (!Validators.promoCode(code)) return setState(() => _promoError = PlansL10n.of(context).promoFormat);
    FocusScope.of(context).unfocus();
    _loadQuote(promo: code);
  }

  Future<void> _pay({bool retried = false}) async {
    final plan = _plan;
    final channel = _channel;
    if (plan == null || channel == null || !_form.currentState!.validate()) return;
    final online = channel == PaymentChannel.online;
    final promo = online ? _appliedPromo : null;
    final gateways = online ? ref.read(paymentGatewayProvider).onlineGateways : const <String>[];
    final typedGstin = _gstin.text.trim().toUpperCase();
    final pincode = online ? _pincode.text.trim() : null;
    final gstin = online && typedGstin.isNotEmpty ? typedGstin : null;
    await ref
        .read(checkoutProvider.notifier)
        .purchase(
          // Everything the order is made from. The server refuses a key that
          // comes back with different details, so any change here must make
          // a new key: the billing PIN code and GSTIN included.
          fingerprint: '${plan.code}|${plan.priceVersion}|${channel.name}|$_autoRenew|$promo|$pincode|$gstin',
          (key) => CheckoutRequest(
            planCode: plan.code,
            channel: channel,
            gateways: gateways,
            autoRenew: _autoRenew,
            billingPincode: pincode,
            idempotencyKey: key,
            promoCode: promo,
            gstin: gstin,
          ),
        );
    // The payment gateway needs the buyer's WhatsApp number: verify it, then
    // try once more (the refused order was never created).
    if (retried || !mounted) return;
    if (ref.read(checkoutProvider).error case ApiException(code: ApiErrorCode.numberNotVerified)) {
      if (await WhatsAppVerification.change(context) && mounted) await _pay(retried: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(checkoutProvider.select((c) => c.busy));
    // Back on this screen: blocked mid-payment, as the result arrives here.
    // Opened from a link with nothing under it, Back goes home, as the close
    // button does; otherwise it returns to the screen below.
    return PopScope(
      canPop: !busy && (ModalRoute.canPopOf(context) ?? true),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) context.go(BmRoutes.boot);
      },
      child: _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final l = PlansL10n.of(context);
    final core = context.core;
    final plans = ref.watch(plansProvider(widget.audience));
    final checkout = ref.watch(checkoutProvider);
    final gateway = ref.watch(paymentGatewayProvider);
    final quote = _quote;

    // Payment in progress or finished: a calm full-screen state.
    if (checkout.phase != CheckoutPhase.idle || checkout.notice != null) {
      return SecureScreenScope(
        child: _CheckoutStatus(state: checkout, audience: widget.audience),
      );
    }

    // Preselect the first plan once the list has loaded.
    if (_plan == null && plans.hasValue && plans.requireValue.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _plan == null) _selectPlan(plans.requireValue.first);
      });
    }
    _channel ??= gateway.channels.firstOrNull;

    return SecureScreenScope(
      child: BmPage(
        title: '',
        bottomBar: BmButton(
          label: quote == null
              ? core.actionContinue
              : (quote.isFree ? l.startFree : l.pay(BmFormat.inr(quote.totalPaise))),
          loading: _quoting,
          onPressed: quote == null || _channel == null ? null : _pay,
        ),
        body: AsyncView<List<Plan>>(
          value: plans,
          onRetry: () => ref.invalidate(plansProvider(widget.audience)),
          builder: (list) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: BmSpace.x8),
            child: BmContent(
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(_isTenant ? l.tenantTitle : l.publisherTitle, style: context.text.displayMedium),
                    ),
                    const Gap.x2(),
                    Text(
                      _isTenant ? l.tenantSubtitle : l.publisherSubtitle,
                      style: context.text.bodyLarge?.copyWith(color: context.bm.textSecondary),
                    ),
                    if (checkout.error != null) ...[
                      const Gap.x4(),
                      BmBanner(
                        // No order yet and a conflict: the server holds this
                        // request's key with other details. The next Pay is
                        // sent as a new request (see CheckoutController).
                        message: switch (checkout.error) {
                          ApiException(code: ApiErrorCode.conflict) when checkout.order == null =>
                            core.errSentDifferently,
                          final error => errorMessage(core, error!),
                        },
                        tone: BmTone.error,
                      ),
                    ],
                    const Gap.x6(),
                    _PlanPicker(plans: list, selected: _plan, onSelect: _selectPlan),
                    const Gap.x6(),
                    _Includes(audience: widget.audience),
                    const Gap.x6(),
                    BmSegmented<bool>(
                      value: _autoRenew,
                      options: {false: l.payOnce, true: l.autoRenew},
                      onChanged: (v) => setState(() => _autoRenew = v),
                    ),
                    const Gap.x2(),
                    Text(
                      _autoRenew
                          ? '${l.autoRenewNote}${_isTenant ? '' : ' ${l.autoRenewPublisherNote(ref.watch(appConfigProvider).pausedRetentionDays)}'}'
                          : (_isTenant ? l.payOnceTenantNote : l.payOncePublisherNote),
                      style: context.text.bodySmall,
                    ),
                    const Gap.x6(),
                    Text(l.payWith, style: context.text.titleMedium),
                    const Gap.x3(),
                    // Google Play and online payment side by side; the user picks one.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (i, channel) in gateway.channels.indexed) ...[
                          if (i > 0) const Gap.x3(),
                          Expanded(
                            child: _ChannelCard(
                              channel: channel,
                              selected: channel == _channel,
                              onTap: () => _selectChannel(channel),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (gateway.channels.isEmpty) BmBanner(message: l.paymentUnavailable, tone: BmTone.warning),
                    if (_channel == PaymentChannel.online) ...[
                      const Gap.x6(),
                      if (ref.watch(appConfigProvider).promoCodesEnabled) _promoField(l),
                      const Gap.x4(),
                      BmTextField(
                        label: l.billingPincode,
                        helper: l.billingPincodeHelper,
                        controller: _pincode,
                        keyboardType: TextInputType.number,
                        autofillHints: const [AutofillHints.postalCode],
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                        validator: (v) => Validators.pincode(v ?? '') ? null : l.pincodeError,
                      ),
                      const Gap.x4(),
                      BmTextField(
                        label: l.gstin,
                        controller: _gstin,
                        optional: true,
                        optionalLabel: core.optional,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [LengthLimitingTextInputFormatter(15)],
                        validator: (v) => (v ?? '').trim().isEmpty || Validators.gstin(v!) ? null : l.gstinError,
                      ),
                    ] else if (_channel == PaymentChannel.googlePlay)
                      Padding(
                        padding: const EdgeInsets.only(top: BmSpace.x3),
                        child: Text(l.promoOnlineOnly, style: context.text.bodySmall),
                      ),
                    const Gap.x6(),
                    if (quote != null) _Summary(quote: quote),
                    const Gap.x3(),
                    Text(_isTenant ? l.noRefundTenant : l.noRefundPublisher, style: context.text.bodySmall),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _promoField(PlansL10n l) {
    final applied = _appliedPromo;
    if (applied != null) {
      return BmBanner(
        message: l.promoApplied(applied),
        tone: BmTone.success,
        action: BmLink(
          label: l.promoRemove,
          onTap: () {
            _promo.clear();
            _loadQuote();
          },
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: BmTextField(
            label: l.promoCode,
            hint: l.promoHint,
            helper: l.promoOnlineOnly,
            errorText: _promoError,
            controller: _promo,
            optional: true,
            optionalLabel: context.core.optional,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
              LengthLimitingTextInputFormatter(20),
            ],
            onSubmitted: (_) => _applyPromo(),
          ),
        ),
        const Gap.x3(),
        Padding(
          padding: const EdgeInsets.only(bottom: 52),
          child: BmButton(
            label: l.promoApply,
            variant: BmButtonVariant.outline,
            size: BmButtonSize.medium,
            expand: false,
            onPressed: _quoting ? null : _applyPromo,
          ),
        ),
      ],
    );
  }
}

/// Plan cards: the total including GST in large type, the breakdown below
/// and the struck-through reference price including GST (section 4).
class _PlanPicker extends ConsumerWidget {
  const _PlanPicker({required this.plans, required this.selected, required this.onSelect});

  final List<Plan> plans;
  final Plan? selected;
  final ValueChanged<Plan> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = PlansL10n.of(context);
    final c = context.bm;
    final rate = ref.watch(appConfigProvider).gstRateBasisPoints;
    return Column(
      children: [
        for (final plan in plans)
          Padding(
            padding: const EdgeInsets.only(bottom: BmSpace.x3),
            child: Builder(
              builder: (context) {
                final q = Pricing.quote(plan, gstRateBasisPoints: rate);
                final isSelected = plan == selected;
                final shape = BmShape.card(
                  side: BorderSide(color: isSelected ? c.goldOrnament : c.hairline, width: isSelected ? 2 : 1),
                );
                return Semantics(
                  button: true,
                  selected: isSelected,
                  child: Pressable(
                    onTap: () => onSelect(plan),
                    shape: shape,
                    decoration: ShapeDecoration(
                      color: c.surfaceCard,
                      shape: shape,
                      shadows: isSelected ? BmShadow.level2(c) : BmShadow.level1(c),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(BmSpace.x4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                BmGoldBadge(label: l.planDays(plan.days)),
                                const Gap.x2(),
                                _PlanPrice(
                                  total: BmFormat.inr(q.totalPaise),
                                  sentence: l.planTotal(BmFormat.inr(q.totalPaise), plan.days),
                                ),
                                Text(
                                  l.planBreakdown(BmFormat.inr(q.basePaise), BmFormat.inr(q.gstPaise)),
                                  style: context.text.bodyMedium?.copyWith(color: c.textSecondary),
                                ),
                                Text(
                                  l.referencePrice(BmFormat.inr(q.shownTotalPaise)),
                                  style: context.text.bodySmall?.copyWith(decoration: TextDecoration.lineThrough),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
                            color: isSelected ? c.goldText : c.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// The plan's price line with the amount as the figure the eye lands on and
/// the rest of the sentence ("for 7 days, incl. GST") set quieter beside it.
/// It stays one sentence for screen readers and for translation.
class _PlanPrice extends StatelessWidget {
  const _PlanPrice({required this.total, required this.sentence});

  final String total;
  final String sentence;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final at = sentence.indexOf(total);
    final amount = BmType.price22.copyWith(color: c.textPrimary);
    if (at < 0) return Text(sentence, style: amount);
    final rest = BmType.body15.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500);
    return Text.rich(
      TextSpan(
        style: rest,
        children: [
          if (at > 0) TextSpan(text: sentence.substring(0, at)),
          TextSpan(text: total, style: amount),
          TextSpan(text: sentence.substring(at + total.length)),
        ],
      ),
    );
  }
}

class _Includes extends ConsumerWidget {
  const _Includes({required this.audience});

  final PlanAudience audience;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = PlansL10n.of(context);
    final c = context.bm;
    final config = ref.watch(appConfigProvider);
    final tenant = audience == PlanAudience.tenant;
    final items = tenant
        ? [l.tenantUnlock1, l.tenantUnlock2, l.tenantUnlock3, l.tenantUnlock4]
        : [l.publisherUnlock1, l.publisherUnlock2, l.publisherUnlock3];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.includes, style: context.text.titleMedium),
        const Gap.x2(),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check_rounded, size: 20, color: c.success),
                const Gap.x3(),
                Expanded(child: Text(item, style: context.text.bodyLarge)),
              ],
            ),
          ),
        if (tenant) ...[
          const Gap.x2(),
          Text(
            l.fairUse(config.showNumberPerDay, config.tagsPerDay, config.detailViewsPerDay),
            style: context.text.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({required this.channel, required this.selected, required this.onTap});

  final PaymentChannel channel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = PlansL10n.of(context);
    final c = context.bm;
    final play = channel == PaymentChannel.googlePlay;
    final shape = BmShape.card(
      side: BorderSide(color: selected ? c.brandPrimary : c.hairline, width: selected ? 2 : 1),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        onTap: onTap,
        shape: shape,
        decoration: ShapeDecoration(color: c.surfaceCard, shape: shape),
        child: Padding(
          padding: const EdgeInsets.all(BmSpace.x3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(play ? Icons.shop_rounded : Icons.account_balance_wallet_outlined, color: c.brandPrimary),
              const Gap.x2(),
              Text(play ? l.googlePlay : l.payOnline, style: context.text.titleSmall),
              Text(play ? l.googlePlayCaption : l.payOnlineCaption, style: context.text.labelMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.quote});

  final PriceBreakdown quote;

  @override
  Widget build(BuildContext context) {
    final l = PlansL10n.of(context);
    final q = quote;
    final rate = q.gstRateBasisPoints / 100;
    return BmCard(
      premium: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.summary, style: context.text.titleMedium),
          const Gap.x2(),
          KeyValueRow(label: l.price, value: BmFormat.inr(q.basePaise)),
          if (q.discountPaise > 0)
            KeyValueRow(label: l.discount, value: '- ${BmFormat.inr(q.discountPaise)}', valueColor: context.bm.success),
          KeyValueRow(
            label: l.gst(rate == rate.roundToDouble() ? rate.round().toString() : rate.toString()),
            value: BmFormat.inr(q.gstPaise),
          ),
          KeyValueRow(
            label: l.duration,
            value: q.extraDays > 0 ? l.durationExtra(q.days, q.extraDays) : l.planDays(q.days),
          ),
          const Divider(height: BmSpace.x6),
          KeyValueRow(label: l.total, value: BmFormat.inr(q.totalPaise), emphasised: true),
        ],
      ),
    );
  }
}

/// Payment processing, the unlock reveal, and every non-success outcome.
class _CheckoutStatus extends ConsumerWidget {
  const _CheckoutStatus({required this.state, required this.audience});

  final CheckoutState state;
  final PlanAudience audience;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = PlansL10n.of(context);
    final core = context.core;
    final controller = ref.read(checkoutProvider.notifier);
    final entitlement = ref.watch(entitlementProvider(audience)).valueOrNull;
    void leave() => context.canPop() ? context.pop() : context.go(BmRoutes.boot);

    final Widget body = switch (state.phase) {
      CheckoutPhase.success => _UnlockReveal(
        title: audience == PlanAudience.tenant
            ? l.unlockedTitle
            : (entitlement?.isWaiting ?? false ? l.waitingTitle : l.activeTitle),
        message: entitlement?.endsAt == null
            ? (audience == PlanAudience.publisher ? l.waitingBody : '')
            : (audience == PlanAudience.tenant
                  ? l.unlockedBody(BmFormat.dateTime(entitlement!.endsAt!))
                  : l.activeBody(BmFormat.dateTime(entitlement!.endsAt!))),
        onContinue: leave,
      ),
      CheckoutPhase.slow => BmEmptyState(
        art: BmEmptyArt.done,
        title: l.processingTitle,
        message: l.processingSlow,
        actionLabel: core.actionDone,
        onAction: leave,
      ),
      CheckoutPhase.idle => BmEmptyState(
        art: state.notice == PaymentState.pending ? BmEmptyArt.lock : BmEmptyArt.error,
        // A payment the buyer cancelled, or one the bank declined, is not an
        // app fault: say what happened, not "Something went wrong".
        title: switch (state.notice) {
          PaymentState.pending || PaymentState.failed => l.paymentNotCompletedTitle,
          _ => core.errTitle,
        },
        message: switch (state.notice) {
          PaymentState.pending => l.paymentCancelled,
          PaymentState.refundPending || PaymentState.refunded => l.paymentRefundPending,
          PaymentState.duplicateReview || PaymentState.reconciliationRequired => l.paymentUnderReview,
          _ => l.paymentFailed,
        },
        actionLabel: core.actionRetry,
        onAction: controller.reset,
        secondaryLabel: core.actionClose,
        onSecondary: leave,
      ),
      _ => Center(
        child: Padding(
          padding: const EdgeInsets.all(BmSpace.x8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox.square(dimension: 56, child: CircularProgressIndicator(strokeWidth: 3)),
              const Gap.x6(),
              Semantics(
                liveRegion: true,
                child: Text(l.processingTitle, textAlign: TextAlign.center, style: context.text.displaySmall),
              ),
              const Gap.x2(),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Text(
                  l.processingBody,
                  textAlign: TextAlign.center,
                  style: context.text.bodyLarge?.copyWith(color: context.bm.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    };
    // Back is handled by PlansScreen (blocked mid-payment).
    return Scaffold(body: SafeArea(child: body));
  }
}

/// Unlock reveal (SRS 27.4): a champagne sheen sweeps across, the lock
/// opens, with a success haptic. Under reduced motion it shows its final
/// state at once.
class _UnlockReveal extends StatefulWidget {
  const _UnlockReveal({required this.title, required this.message, required this.onContinue});

  final String title;
  final String message;
  final VoidCallback onContinue;

  @override
  State<_UnlockReveal> createState() => _UnlockRevealState();
}

class _UnlockRevealState extends State<_UnlockReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: BmMotion.hero * 2);

  @override
  void initState() {
    super.initState();
    BmHaptics.success();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    BmMotion.reduced(context) ? _controller.value = 1 : _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(BmSpace.x8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final opened = _controller.value > 0.45;
              final rise = BmMotion.emphasizedDecelerate.transform(((_controller.value - 0.4) / 0.6).clamp(0, 1));
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ChampagneSheen(
                    repeat: false,
                    sweep: BmMotion.hero * 2,
                    child: Container(
                      width: 128,
                      height: 128,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: BmColors.champagneGradient,
                        boxShadow: BmShadow.level2(c),
                      ),
                      child: Icon(
                        opened ? Icons.lock_open_rounded : Icons.lock_rounded,
                        size: 56,
                        color: BmColors.deepNavy,
                      ),
                    ),
                  ),
                  const Gap.x8(),
                  Opacity(
                    opacity: rise,
                    child: Transform.translate(
                      offset: Offset(0, 16 * (1 - rise)),
                      child: Column(
                        children: [
                          Semantics(
                            header: true,
                            liveRegion: true,
                            child: Text(widget.title, textAlign: TextAlign.center, style: context.text.displayMedium),
                          ),
                          if (widget.message.isNotEmpty) ...[
                            const Gap.x2(),
                            Text(
                              widget.message,
                              textAlign: TextAlign.center,
                              style: context.text.bodyLarge?.copyWith(color: c.textSecondary),
                            ),
                          ],
                          const Gap.x8(),
                          BmButton(label: context.core.actionContinue, onPressed: widget.onContinue),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
