import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/plans_l10n.dart';
import 'checkout.dart';

/// The plan screen (section 4.3): status, days left, end time in IST, the
/// renewal date and price, and Turn off auto-renew.
class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key, required this.audience});

  final PlanAudience audience;

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  bool _busy = false;

  Future<void> _setAutoRenew(Entitlement plan, bool enabled) async {
    final l = PlansL10n.of(context);
    final end = plan.endsAt == null ? '' : BmFormat.date(plan.endsAt!);
    if (!enabled) {
      final confirmed = await BmSheet.confirm(
        context,
        title: l.turnOffTitle,
        message: l.turnOffBody(end),
        confirmLabel: l.turnOffAutoRenew,
        cancelLabel: context.core.actionCancel,
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => _busy = true);
    final updated = await guarded(
      context,
      () => ref.read(apiProvider).billing.setAutoRenew(widget.audience, enabled: enabled),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (updated == null) return;
    ref.invalidate(entitlementProvider(widget.audience));
    BmToast.show(context, enabled ? l.autoRenewOn : l.autoRenewOff(end), tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final l = PlansL10n.of(context);
    final tenant = widget.audience == PlanAudience.tenant;
    final value = ref.watch(entitlementProvider(widget.audience));
    void choose() => context.push(BmRoutes.plans(widget.audience));
    return BmPage(
      title: l.subscriptionTitle,
      actions: [
        BmIconButton(
          icon: Icons.receipt_long_outlined,
          tooltip: l.invoicesTitle,
          onPressed: () => context.push(BmRoutes.invoices),
        ),
      ],
      body: AsyncView<Entitlement?>(
        value: value,
        onRetry: () => ref.invalidate(entitlementProvider(widget.audience)),
        builder: (plan) {
          if (plan == null || plan.status == EntitlementStatus.ended) {
            return BmEmptyState(
              art: BmEmptyArt.lock,
              title: plan == null ? l.noPlanTitle : l.statusEnded,
              message: tenant ? l.noPlanTenant : l.noPlanPublisher,
              actionLabel: l.choosePlan,
              onAction: choose,
            );
          }
          final end = plan.endsAt;
          final renewal = plan.renewalPricePaise;
          return RefreshIndicator(
            onRefresh: () => ref.refresh(entitlementProvider(widget.audience).future),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: BmSpace.x4),
              children: [
                BmContent(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BmCard(
                        premium: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BmGoldBadge(label: plan.isWaiting ? l.statusWaiting : l.statusActive),
                            const Gap.x3(),
                            Text(
                              plan.isWaiting ? l.planDays(plan.planDays) : l.daysLeft(plan.daysLeft(DateTime.now())),
                              style: context.text.displayLarge,
                            ),
                            if (plan.isWaiting) Text(l.waitingBody, style: context.text.bodyMedium),
                            const Gap.x3(),
                            if (plan.startsAt != null)
                              KeyValueRow(label: l.startedOn, value: BmFormat.date(plan.startsAt!)),
                            // Plans end at 11:59:59 pm IST on the last day.
                            if (end != null)
                              KeyValueRow(
                                label: plan.autoRenew ? l.nextRenewal : l.endsOn,
                                value: BmFormat.dateTime(end),
                              ),
                            // An existing auto-renew keeps the price the user agreed to.
                            if (plan.autoRenew && renewal != null)
                              KeyValueRow(label: l.renewalPrice, value: l.plusGst(BmFormat.inr(renewal))),
                          ],
                        ),
                      ),
                      const Gap.x4(),
                      Text(
                        plan.autoRenew ? l.autoRenewNote : (tenant ? l.payOnceTenantNote : l.payOncePublisherNote),
                        style: context.text.bodySmall,
                      ),
                      const Gap.x6(),
                      BmButton(label: l.buyMore, onPressed: choose),
                      const Gap.x2(),
                      BmButton(
                        label: plan.autoRenew ? l.turnOffAutoRenew : l.turnOnAutoRenew,
                        variant: BmButtonVariant.outline,
                        loading: _busy,
                        onPressed: () => _setAutoRenew(plan, !plan.autoRenew),
                      ),
                    ],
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

/// GST invoices and credit notes for online payments (section 4.5).
class InvoicesScreen extends ConsumerWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = PlansL10n.of(context);
    final value = ref.watch(invoicesProvider);
    return BmPage(
      title: l.invoicesTitle,
      body: AsyncView<List<Invoice>>(
        value: value,
        onRetry: () => ref.invalidate(invoicesProvider),
        builder: (items) => items.isEmpty
            ? BmEmptyState(art: BmEmptyArt.done, title: l.invoicesEmptyTitle, message: l.invoicesEmptyBody)
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: BmSpace.x4),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Gap.x3(),
                itemBuilder: (context, i) {
                  final inv = items[i];
                  return BmContent(
                    child: BmCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(inv.number, style: context.text.titleMedium)),
                              BmBadge(
                                label: inv.isCreditNote ? l.creditNote : l.taxInvoice,
                                tone: inv.isCreditNote ? BmTone.warning : BmTone.brand,
                              ),
                            ],
                          ),
                          Text(
                            '${l.planName(inv.description)}  ·  ${BmFormat.date(inv.issuedAt)}',
                            style: context.text.bodySmall,
                          ),
                          const Gap.x2(),
                          KeyValueRow(label: l.taxable, value: BmFormat.inr(inv.taxablePaise)),
                          // CGST + SGST in the registered state, IGST elsewhere.
                          if (inv.igstPaise > 0)
                            KeyValueRow(label: l.igst, value: BmFormat.inr(inv.igstPaise))
                          else ...[
                            KeyValueRow(label: l.cgst, value: BmFormat.inr(inv.cgstPaise)),
                            KeyValueRow(label: l.sgst, value: BmFormat.inr(inv.sgstPaise)),
                          ],
                          KeyValueRow(label: l.placeOfSupply, value: inv.placeOfSupply),
                          KeyValueRow(label: l.sac, value: inv.sacCode),
                          if (inv.buyerGstin != null) KeyValueRow(label: l.buyerGstin, value: inv.buyerGstin!),
                          const Divider(height: BmSpace.x6),
                          KeyValueRow(label: l.total, value: BmFormat.inr(inv.totalPaise), emphasised: true),
                          const Gap.x2(),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: BmLink(
                              label: l.invoiceOpenPdf,
                              onTap: () async {
                                final link = await guarded(
                                  context,
                                  () => ref.read(apiProvider).billing.invoicePdf(inv.number),
                                );
                                if (link == null) return;
                                final opened = await ref.read(contactLauncherProvider).open(link);
                                if (!opened && context.mounted) {
                                  BmToast.show(context, l.invoiceOpenFailed, tone: BmTone.error);
                                }
                              },
                            ),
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
