import 'package:bm_core/bm_core.dart' show BmFormat;
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'api.dart';
import 'app.dart';
import 'l10n/gen/admin_l10n.dart';
import 'screens_ops.dart';

final _costMonthProvider = StateProvider.autoDispose<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});

final _costsProvider = FutureProvider.autoDispose<CostMonth>(
  (ref) => ref.watch(adminApiProvider).costs(ref.watch(_costMonthProvider)),
);

/// Monthly cost dashboard (COST-01): each provider's cost from its invoice,
/// entered by staff who may edit settings, next to what the system measured
/// it doing. Nothing is estimated: a cost not entered says so.
class CostsScreen extends ConsumerWidget {
  const CostsScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, DateTime month, CostLine line) async {
    final l = AdminL10n.of(context);
    final amount = TextEditingController(text: line.amountPaise == null ? '' : '${line.amountPaise! ~/ 100}');
    final note = TextEditingController(text: line.note);
    // null: cancelled; (null, _): clear the line.
    final result = await BmSheet.show<(int?, String)>(
      context,
      owned: [amount, note],
      title: l.costItemLabel(line.item),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(
            label: l.costAmount,
            controller: amount,
            keyboardType: TextInputType.number,
            prefixText: '${BmFormat.rupee} ',
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
          ),
          BmTextField(label: l.costNote, controller: note, maxLength: 200),
          const Gap.x4(),
          BmButton(
            label: l.save,
            variant: BmButtonVariant.secondary,
            onPressed: () {
              final rupees = int.tryParse(amount.text);
              if (rupees == null) return BmToast.show(ctx, l.amountError, tone: BmTone.warning);
              Navigator.of(ctx).pop((rupees * 100, note.text.trim()));
            },
          ),
          if (line.amountPaise != null) ...[
            const Gap.x2(),
            BmButton(
              label: l.costClear,
              variant: BmButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop((null, '')),
            ),
          ],
        ],
      ),
    );
    if (result == null || !context.mounted) return;
    final saved = await runAction(
      context,
      () => ref.read(adminApiProvider).saveCost(month, line.item, amountPaise: result.$1, note: result.$2),
    );
    if (saved && context.mounted) {
      BmToast.show(context, l.costSaved, tone: BmTone.success);
      ref.invalidate(_costsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final month = ref.watch(_costMonthProvider);
    final canEdit = ref.watch(staffSessionProvider).valueOrNull?.can(AdminFeature.settings, AdminAction.edit) ?? false;
    final thisMonth = DateTime(DateTime.now().year, DateTime.now().month);
    void shift(int months) => ref.read(_costMonthProvider.notifier).state = DateTime(month.year, month.month + months);
    return AdminPage(
      feature: AdminFeature.dashboard,
      title: l.costsTitle,
      note: l.costsNote,
      onBack: () => context.go(AdminRoutes.dashboard),
      child: Loaded<CostMonth>(
        value: ref.watch(_costsProvider),
        onRetry: () => ref.invalidate(_costsProvider),
        builder: (c) => AdminList(
          onRefresh: () => ref.refresh(_costsProvider.future),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: l.previousMonth,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => shift(-1),
                ),
                Expanded(
                  child: Text(BmFormat.monthYear(month), textAlign: TextAlign.center, style: context.text.titleLarge),
                ),
                IconButton(
                  tooltip: l.nextMonth,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: month.isBefore(thisMonth) ? () => shift(1) : null,
                ),
              ],
            ),
            Wrap(
              spacing: BmSpace.x3,
              runSpacing: BmSpace.x3,
              children: [
                SizedBox(
                  width: 260,
                  child: BmStatTile(
                    label: l.costTotal,
                    value: BmFormat.inr(c.totalPaise),
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: BmStatTile(
                    label: l.costPrevious,
                    value: BmFormat.inr(c.previousTotalPaise),
                    icon: Icons.history_rounded,
                  ),
                ),
              ],
            ),
            BmCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.costLines, style: context.text.titleMedium),
                  for (final line in c.items)
                    BmListRow(
                      title: l.costItemLabel(line.item),
                      subtitle: [if (line.note.isNotEmpty) line.note, ?_measure(l, c, line.item)].join('  ·  '),
                      trailing: Text(
                        line.amountPaise == null ? l.costNotEntered : BmFormat.inr(line.amountPaise!),
                        style: context.text.titleSmall,
                      ),
                      onTap: canEdit ? () => _edit(context, ref, month, line) : null,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What the system measured for a cost line, in words.
  static String? _measure(AdminL10n l, CostMonth c, String item) {
    int u(String k) => c.usage[k] ?? 0;
    String n(int v) => BmFormat.indianGroup(v);
    return switch (item) {
      'r2' => l.measureStorage(n(c.photos), _gb(c.privateBytes + c.publicBytes)),
      'zeptomail' => l.measureEmails(n(u('email'))),
      'firebase' => l.measurePushes(n(u('push'))),
      'metaWhatsapp' => l.measureWhatsApp(n(u('whatsappOtp')), n(u('whatsappText'))),
      'msg91' => l.measureSms(n(u('smsOtp')), n(u('smsText'))),
      'setu' => l.measureKyc(n(u('kyc'))),
      'razorpayFees' => _payments(l, c, 'razorpay'),
      'cashfreeFees' => _payments(l, c, 'cashfree'),
      'googleFees' => _payments(l, c, 'googlePlay'),
      _ => null,
    };
  }

  static String? _payments(AdminL10n l, CostMonth c, String provider) {
    final p = c.payments[provider];
    return p == null ? null : l.measurePayments(BmFormat.indianGroup(p.count), BmFormat.inr(p.amountPaise));
  }

  static String _gb(int bytes) => (bytes / (1024 * 1024 * 1024)).toStringAsFixed(2);
}
