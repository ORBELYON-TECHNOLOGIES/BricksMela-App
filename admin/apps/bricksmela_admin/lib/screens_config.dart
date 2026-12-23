import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart' show BmFormat;
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api.dart';
import 'app.dart';
import 'l10n/gen/admin_l10n.dart';
import 'screens_content.dart';
import 'screens_ops.dart';

final _pricesProvider = FutureProvider.autoDispose<List<PricedPlan>>((ref) => ref.watch(adminApiProvider).prices());
final _promosProvider = FutureProvider.autoDispose<List<AdminPromo>>((ref) => ref.watch(adminApiProvider).promos());
final _settingsProvider = FutureProvider.autoDispose<List<SystemSetting>>(
  (ref) => ref.watch(adminApiProvider).settings(),
);
final _staffListProvider = FutureProvider.autoDispose<List<StaffUser>>((ref) => ref.watch(adminApiProvider).staff());
final _auditProvider = FutureProvider.autoDispose.family<List<AuditEntry>, String>(
  (ref, query) => ref.watch(adminApiProvider).audit(query),
);
final _faqProvider = FutureProvider.autoDispose<List<FaqDraft>>((ref) => ref.watch(adminApiProvider).faq());

List<TextInputFormatter> get _digits => [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)];

/// Runs a sensitive change: asks for the authenticator code, performs it,
/// then refreshes and confirms. Returns true when it succeeded.
Future<bool> _sensitive(BuildContext context, Future<void> Function(String totp) change, {required String done}) async {
  final totp = await askTotp(context);
  if (totp == null || !context.mounted) return false;
  final ok = await runAction(context, () => change(totp));
  if (ok && context.mounted) BmToast.show(context, done, tone: BmTone.success);
  return ok;
}

/// Plan prices (PLAN-01): versioned; a change never alters a past order and
/// existing auto-renew subscriptions keep their agreed price.
class PricesScreen extends ConsumerWidget {
  const PricesScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, Plan plan) async {
    final l = AdminL10n.of(context);
    final price = TextEditingController(text: '${plan.pricePaise ~/ 100}');
    final shown = TextEditingController(text: '${plan.shownPaise ~/ 100}');
    final values = await BmSheet.show<(int, int)>(
      context,
      owned: [price, shown],
      title: l.editPrice,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(
            label: l.price,
            controller: price,
            keyboardType: TextInputType.number,
            prefixText: '${BmFormat.rupee} ',
            inputFormatters: _digits,
          ),
          const Gap.x4(),
          BmTextField(
            label: l.shownPrice,
            controller: shown,
            keyboardType: TextInputType.number,
            prefixText: '${BmFormat.rupee} ',
            inputFormatters: _digits,
          ),
          const Gap.x4(),
          BmButton(
            label: l.save,
            variant: BmButtonVariant.secondary,
            onPressed: () {
              final p = int.tryParse(price.text);
              final s = int.tryParse(shown.text);
              if (p == null || s == null || p <= 0 || s < p) {
                return BmToast.show(ctx, l.amountError, tone: BmTone.warning);
              }
              Navigator.of(ctx).pop((p * 100, s * 100));
            },
          ),
        ],
      ),
    );
    if (values == null || !context.mounted) return;
    final ok = await _sensitive(
      context,
      (totp) =>
          ref.read(adminApiProvider).setPrice(plan.code, pricePaise: values.$1, shownPaise: values.$2, totp: totp),
      done: l.priceSaved,
    );
    if (ok) ref.invalidate(_pricesProvider);
  }

  Future<void> _providers(BuildContext context, WidgetRef ref, PricedPlan p) async {
    final l = AdminL10n.of(context);
    final play = TextEditingController(text: p.playProductId);
    final rzp = TextEditingController(text: p.razorpayPlanId);
    final valid = RegExp(r'^[A-Za-z0-9._-]{0,100}$');
    final values = await BmSheet.show<(String, String)>(
      context,
      owned: [play, rzp],
      title: l.storeProducts,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(label: l.playProductId, controller: play, maxLength: 100),
          BmTextField(label: l.razorpayPlanId, controller: rzp, maxLength: 100),
          const Gap.x4(),
          BmButton(
            label: l.save,
            variant: BmButtonVariant.secondary,
            onPressed: () {
              if (!valid.hasMatch(play.text.trim()) || !valid.hasMatch(rzp.text.trim())) {
                return BmToast.show(ctx, l.providerIdError, tone: BmTone.warning);
              }
              Navigator.of(ctx).pop((play.text.trim(), rzp.text.trim()));
            },
          ),
        ],
      ),
    );
    if (values == null || !context.mounted) return;
    final ok = await _sensitive(
      context,
      (totp) => ref
          .read(adminApiProvider)
          .setPlanProviders(p.plan.code, playProductId: values.$1, razorpayPlanId: values.$2, totp: totp),
      done: l.providersSaved,
    );
    if (ok) ref.invalidate(_pricesProvider);
  }

  Future<void> _playSynced(BuildContext context, WidgetRef ref, PricedPlan p) async {
    final l = AdminL10n.of(context);
    final ok = await _sensitive(
      context,
      (totp) => ref.read(adminApiProvider).markPlaySynced(p.plan.code, totp: totp),
      done: l.playSyncedSaved,
    );
    if (ok) ref.invalidate(_pricesProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final canEdit = ref.watch(staffProvider)?.can(AdminFeature.prices, AdminAction.edit) ?? false;
    final value = ref.watch(_pricesProvider);
    return AdminPage(
      feature: AdminFeature.prices,
      note: l.pricesNote,
      child: Loaded<List<PricedPlan>>(
        value: value,
        onRetry: () => ref.invalidate(_pricesProvider),
        builder: (plans) => AdminList(
          onRefresh: () => ref.refresh(_pricesProvider.future),
          children: [
            for (final p in plans)
              BmCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.planLine(l.audienceLabel(p.plan.audience.name), p.plan.days),
                            style: context.text.titleMedium,
                          ),
                        ),
                        if (!p.active)
                          BmBadge(label: l.planInactive, tone: BmTone.warning)
                        else
                          BmBadge(label: l.priceVersion(p.plan.priceVersion), tone: BmTone.neutral),
                      ],
                    ),
                    KeyValueRow(label: l.price, value: BmFormat.inr(p.plan.pricePaise), emphasised: true),
                    KeyValueRow(label: l.shownPrice, value: BmFormat.inr(p.plan.shownPaise)),
                    Row(
                      children: [
                        // The admin screen shows when Google Play matches.
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: BmBadge(
                              label: p.playSynced ? l.playSynced : l.playPending,
                              tone: p.playSynced ? BmTone.success : BmTone.warning,
                              icon: p.playSynced ? Icons.check_circle_outline_rounded : Icons.sync_rounded,
                            ),
                          ),
                        ),
                        if (canEdit) BmLink(label: l.editPrice, onTap: () => _edit(context, ref, p.plan)),
                      ],
                    ),
                    const Gap.x2(),
                    KeyValueRow(label: l.playProductId, value: p.playProductId.isEmpty ? l.notSetUp : p.playProductId),
                    KeyValueRow(
                      label: l.razorpayPlanId,
                      value: p.razorpayPlanId.isEmpty ? l.notSetUp : p.razorpayPlanId,
                    ),
                    if (canEdit)
                      Wrap(
                        spacing: BmSpace.x4,
                        children: [
                          BmLink(label: l.storeProducts, onTap: () => _providers(context, ref, p)),
                          if (!p.playSynced && p.playProductId.isNotEmpty)
                            BmLink(label: l.markPlaySynced, onTap: () => _playSynced(context, ref, p)),
                        ],
                      ),
                    if (canEdit && !p.playSynced && p.playProductId.isNotEmpty)
                      Text(l.markPlaySyncedNote, style: context.text.bodySmall),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Promo codes (section 4.4): create, pause and see usage. Online payments only.
class PromoCodesScreen extends ConsumerWidget {
  const PromoCodesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final staff = ref.watch(staffProvider);
    final canCreate = staff?.can(AdminFeature.promoCodes, AdminAction.create) ?? false;
    final canEdit = staff?.can(AdminFeature.promoCodes, AdminAction.edit) ?? false;
    final value = ref.watch(_promosProvider);
    final api = ref.read(adminApiProvider);
    return AdminPage(
      feature: AdminFeature.promoCodes,
      note: l.promoRazorpayNote,
      actions: [
        if (canCreate)
          BmButton(
            label: l.promoNew,
            icon: Icons.add_rounded,
            size: BmButtonSize.small,
            expand: false,
            variant: BmButtonVariant.secondary,
            onPressed: () async {
              final promo = await BmSheet.show<AdminPromo>(
                context,
                title: l.promoNew,
                builder: (_) => const _PromoForm(),
              );
              if (promo == null || !context.mounted) return;
              final ok = await _sensitive(context, (totp) => api.savePromo(promo, totp: totp), done: l.promoSaved);
              if (ok) ref.invalidate(_promosProvider);
            },
          ),
      ],
      child: Loaded<List<AdminPromo>>(
        value: value,
        onRetry: () => ref.invalidate(_promosProvider),
        builder: (promos) => promos.isEmpty
            ? Center(child: Text(l.promosEmpty, style: context.text.bodyLarge))
            : AdminList(
                onRefresh: () => ref.refresh(_promosProvider.future),
                children: [
                  for (final p in promos)
                    BmCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(p.code, style: BmType.price18.copyWith(color: context.bm.textPrimary)),
                              ),
                              BmBadge(
                                label: p.paused ? l.promoPaused : l.promoActive,
                                tone: p.paused ? BmTone.neutral : BmTone.success,
                              ),
                            ],
                          ),
                          Text(
                            '${l.promoKindLabel(p.kind.name)}: ${p.kind == PromoKind.flatOff ? BmFormat.inr(p.value) : p.value}'
                            '${p.firstPurchaseOnly ? '  ·  ${l.promoFirstOnly}' : ''}',
                            style: context.text.bodyMedium,
                          ),
                          Text(l.promoUsage(p.used, p.totalLimit?.toString() ?? '∞'), style: context.text.bodySmall),
                          if (canEdit)
                            BmLink(
                              label: p.paused ? l.promoResume : l.promoPause,
                              onTap: () async {
                                // Giving a discount out again is confirmed
                                // with the authenticator code.
                                final totp = p.paused ? await askTotp(context) : null;
                                if ((p.paused && totp == null) || !context.mounted) return;
                                if (await runAction(
                                  context,
                                  () => api.setPromoPaused(p.code, paused: !p.paused, totp: totp),
                                )) {
                                  ref.invalidate(_promosProvider);
                                }
                              },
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

class _PromoForm extends StatefulWidget {
  const _PromoForm();

  @override
  State<_PromoForm> createState() => _PromoFormState();
}

class _PromoFormState extends State<_PromoForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _value = TextEditingController();
  final TextEditingController _total = TextEditingController();
  final TextEditingController _perUser = TextEditingController();
  PromoKind _kind = PromoKind.percentOff;
  bool _firstOnly = false;

  @override
  void dispose() {
    _code.dispose();
    _value.dispose();
    _total.dispose();
    _perUser.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(
            label: l.promoCode,
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
              LengthLimitingTextInputFormatter(20),
            ],
            validator: (v) => Validators.promoCode(v ?? '') ? null : l.promoCodeError,
          ),
          const Gap.x4(),
          Text(l.promoKind, style: context.text.labelLarge),
          const Gap.x2(),
          BmChipWrap(
            children: [
              for (final k in PromoKind.values)
                BmChip(label: l.promoKindLabel(k.name), selected: _kind == k, onTap: () => setState(() => _kind = k)),
            ],
          ),
          if (_kind != PromoKind.freeTrial) ...[
            const Gap.x4(),
            BmTextField(
              label: l.promoValue,
              controller: _value,
              keyboardType: TextInputType.number,
              inputFormatters: _digits,
              validator: (v) {
                final n = int.tryParse(v ?? '');
                final ok = n != null && n > 0 && (_kind != PromoKind.percentOff || n <= 100);
                return ok ? null : l.amountError;
              },
            ),
          ],
          const Gap.x4(),
          BmTextField(
            label: l.promoTotalLimit,
            controller: _total,
            keyboardType: TextInputType.number,
            inputFormatters: _digits,
          ),
          const Gap.x4(),
          BmTextField(
            label: l.promoPerUser,
            controller: _perUser,
            keyboardType: TextInputType.number,
            inputFormatters: _digits,
          ),
          BmSwitchTile(title: l.promoFirstOnly, value: _firstOnly, onChanged: (v) => setState(() => _firstOnly = v)),
          const Gap.x4(),
          BmButton(
            label: l.save,
            variant: BmButtonVariant.secondary,
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              final raw = int.tryParse(_value.text) ?? 0;
              Navigator.of(context).pop(
                AdminPromo(
                  code: _code.text.trim().toUpperCase(),
                  kind: _kind,
                  // Flat discounts are entered in rupees and sent in paise.
                  value: _kind == PromoKind.flatOff ? raw * 100 : raw,
                  used: 0,
                  totalLimit: int.tryParse(_total.text),
                  perUserLimit: int.tryParse(_perUser.text),
                  firstPurchaseOnly: _firstOnly,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// System settings (section 7, ADMIN-04). The server supplies the list, so
/// every feature has a control and a new one needs no app release.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _save(BuildContext context, WidgetRef ref, SystemSetting s, Object value) async {
    final ok = await _sensitive(
      context,
      (totp) => ref.read(adminApiProvider).setSetting(s.key, value, totp: totp),
      done: AdminL10n.of(context).settingSaved,
    );
    if (ok) ref.invalidate(_settingsProvider);
  }

  Future<void> _editValue(BuildContext context, WidgetRef ref, SystemSetting s) async {
    final l = AdminL10n.of(context);
    final controller = TextEditingController(text: '${s.value}');
    final number = s.kind == SettingKind.number;
    final value = await BmSheet.show<Object>(
      context,
      owned: [controller],
      title: s.label,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s.description.isNotEmpty) ...[Text(s.description, style: ctx.text.bodyMedium), const Gap.x4()],
          if (s.kind == SettingKind.choice)
            BmChipWrap(
              children: [
                for (final o in s.options)
                  BmChip(label: o, selected: o == s.value, onTap: () => Navigator.of(ctx).pop(o)),
              ],
            )
          else ...[
            BmTextField(
              label: s.label,
              controller: controller,
              autofocus: true,
              keyboardType: number ? TextInputType.number : TextInputType.text,
              inputFormatters: number ? _digits : null,
            ),
            const Gap.x4(),
            BmButton(
              label: l.save,
              variant: BmButtonVariant.secondary,
              onPressed: () {
                if (!number) return Navigator.of(ctx).pop(controller.text.trim());
                final n = int.tryParse(controller.text);
                final min = s.min ?? 0;
                final max = s.max ?? 1 << 31;
                if (n == null || n < min || n > max) {
                  return BmToast.show(ctx, l.numberError(min, max), tone: BmTone.warning);
                }
                Navigator.of(ctx).pop(n);
              },
            ),
          ],
        ],
      ),
    );
    if (value != null && value != s.value && context.mounted) await _save(context, ref, s, value);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final canEdit = ref.watch(staffProvider)?.can(AdminFeature.settings, AdminAction.edit) ?? false;
    final value = ref.watch(_settingsProvider);
    return AdminPage(
      feature: AdminFeature.settings,
      note: l.settingsNote,
      child: Loaded<List<SystemSetting>>(
        value: value,
        onRetry: () => ref.invalidate(_settingsProvider),
        builder: (settings) {
          final groups = <String, List<SystemSetting>>{};
          for (final s in settings) {
            groups.putIfAbsent(s.group, () => []).add(s);
          }
          return AdminList(
            onRefresh: () => ref.refresh(_settingsProvider.future),
            children: [
              for (final group in groups.entries)
                BmCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(group.key, style: context.text.titleMedium),
                      for (final s in group.value)
                        if (s.kind == SettingKind.toggle)
                          BmSwitchTile(
                            title: s.label,
                            subtitle: s.description.isEmpty ? null : s.description,
                            value: s.value == true,
                            onChanged: canEdit ? (v) => _save(context, ref, s, v) : null,
                          )
                        else
                          BmListRow(
                            title: s.label,
                            subtitle: s.description.isEmpty ? null : s.description,
                            trailing: Text('${s.value}', style: BmType.price18.copyWith(color: context.bm.textPrimary)),
                            onTap: canEdit ? () => _editValue(context, ref, s) : null,
                          ),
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

/// Staff and permissions (ADMIN-02, ADMIN-03): create Admins, grant exact
/// permissions per feature and action, disable accounts.
class StaffScreen extends ConsumerWidget {
  const StaffScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, StaffUser? existing) async {
    final l = AdminL10n.of(context);
    final staff = await BmSheet.show<StaffUser>(
      context,
      title: existing?.name ?? l.staffNew,
      maxWidth: 720,
      builder: (_) => _StaffForm(existing: existing),
    );
    if (staff == null || !context.mounted) return;
    final ok = await _sensitive(
      context,
      (totp) => ref.read(adminApiProvider).saveStaff(staff, totp: totp),
      done: l.staffSaved,
    );
    if (ok) ref.invalidate(_staffListProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final me = ref.watch(staffProvider);
    final canManage = me?.isSuperAdmin ?? false;
    final value = ref.watch(_staffListProvider);
    return AdminPage(
      feature: AdminFeature.staff,
      note: l.superAdminNote,
      actions: [
        if (canManage)
          BmButton(
            label: l.staffNew,
            icon: Icons.person_add_alt_rounded,
            size: BmButtonSize.small,
            expand: false,
            variant: BmButtonVariant.secondary,
            onPressed: () => _edit(context, ref, null),
          ),
      ],
      child: Loaded<List<StaffUser>>(
        value: value,
        onRetry: () => ref.invalidate(_staffListProvider),
        builder: (people) => AdminList(
          onRefresh: () => ref.refresh(_staffListProvider.future),
          children: [
            for (final s in people)
              BmCard(
                // Super Admin accounts are fixed and are not edited here.
                onTap: canManage && !s.isSuperAdmin ? () => _edit(context, ref, s) : null,
                child: Row(
                  children: [
                    BmAvatar(initials: s.initials),
                    const Gap.x3(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name, style: context.text.titleMedium),
                          Text(s.email, style: context.text.bodySmall),
                          if (!s.isSuperAdmin)
                            Text(
                              [for (final f in s.permissions.keys) l.featureLabel(f.name)].join(', '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    if (s.disabled)
                      BmBadge(label: l.staffDisabled, tone: BmTone.error)
                    else
                      BmBadge(
                        label: s.isSuperAdmin ? l.superAdmin : l.admin,
                        tone: s.isSuperAdmin ? BmTone.gold : BmTone.brand,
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

class _StaffForm extends StatefulWidget {
  const _StaffForm({this.existing});

  final StaffUser? existing;

  @override
  State<_StaffForm> createState() => _StaffFormState();
}

class _StaffFormState extends State<_StaffForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.existing?.name ?? '');
  late final TextEditingController _email = TextEditingController(text: widget.existing?.email ?? '');
  late Permissions _permissions = {
    for (final e in (widget.existing?.permissions ?? const <AdminFeature, Set<AdminAction>>{}).entries)
      e.key: {...e.value},
  };
  late bool _disabled = widget.existing?.disabled ?? false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _toggle(AdminFeature feature, AdminAction action) => setState(() {
    final actions = {...?_permissions[feature]};
    actions.contains(action) ? actions.remove(action) : actions.add(action);
    // Any other action implies being able to view the section.
    if (actions.isNotEmpty) actions.add(AdminAction.view);
    _permissions = {..._permissions, feature: actions}..removeWhere((_, a) => a.isEmpty);
  });

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(
            label: l.staffName,
            controller: _name,
            textCapitalization: TextCapitalization.words,
            validator: (v) => (v ?? '').trim().isEmpty ? l.staffNameError : null,
          ),
          const Gap.x4(),
          BmTextField(
            label: l.email,
            controller: _email,
            enabled: widget.existing == null,
            keyboardType: TextInputType.emailAddress,
            validator: (v) => Validators.email(v ?? '') ? null : l.emailError,
          ),
          const Gap.x4(),
          Text(l.staffTemplate, style: context.text.labelLarge),
          const Gap.x2(),
          BmChipWrap(
            children: [
              for (final t in PermissionTemplate.values)
                BmChip(
                  label: l.templateLabel(t.name),
                  showCheck: false,
                  onTap: () => setState(() => _permissions = StaffUser.template(t)),
                ),
            ],
          ),
          const Gap.x4(),
          Text(l.permissions, style: context.text.titleMedium),
          Text(l.permissionsNote, style: context.text.bodySmall),
          const Gap.x2(),
          for (final feature in AdminFeature.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: BmSpace.x1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.featureLabel(feature.name), style: context.text.labelLarge),
                  const Gap.x1(),
                  BmChipWrap(
                    children: [
                      for (final action in AdminAction.values)
                        BmChip(
                          label: l.actionLabel(action.name),
                          selected: _permissions[feature]?.contains(action) ?? false,
                          onTap: () => _toggle(feature, action),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          if (widget.existing != null)
            BmSwitchTile(
              title: l.staffDisable,
              subtitle: l.staffDisableNote,
              value: _disabled,
              onChanged: (v) => setState(() => _disabled = v),
            ),
          const Gap.x4(),
          BmButton(
            label: l.save,
            variant: BmButtonVariant.secondary,
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              Navigator.of(context).pop(
                StaffUser(
                  id: widget.existing?.id ?? '',
                  name: _name.text.trim(),
                  email: _email.text.trim().toLowerCase(),
                  isSuperAdmin: false,
                  permissions: _permissions,
                  disabled: _disabled,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Audit log (ADMIN-07): every staff action with who, what, before / after,
/// reason and time. Searchable; it cannot be edited or deleted.
class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  Timer? _timer;
  String _query = '';

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final value = ref.watch(_auditProvider(_query));
    return AdminPage(
      feature: AdminFeature.audit,
      note: l.auditNote,
      child: Column(
        children: [
          BmContent(
            maxWidth: BmBreakpoints.wideContentMax,
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(hintText: l.auditSearch, prefixIcon: const Icon(Icons.search_rounded)),
              onChanged: (v) {
                _timer?.cancel();
                _timer = Timer(const Duration(milliseconds: 350), () {
                  if (mounted) setState(() => _query = v.trim());
                });
              },
            ),
          ),
          Expanded(
            child: Loaded<List<AuditEntry>>(
              value: value,
              onRetry: () => ref.invalidate(_auditProvider(_query)),
              builder: (entries) => entries.isEmpty
                  ? Center(child: Text(l.auditEmpty, style: context.text.bodyLarge))
                  : AdminList(
                      onRefresh: () => ref.refresh(_auditProvider(_query).future),
                      children: [
                        for (final e in entries)
                          BmCard(
                            elevated: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${e.action}  →  ${e.target}', style: context.text.titleSmall),
                                Text(l.auditLine(e.staffName, BmFormat.dateTime(e.at)), style: context.text.bodySmall),
                                if (e.reason.isNotEmpty) Text(l.auditReason(e.reason), style: context.text.bodyMedium),
                                // A new record has no "before" and a deleted one no "after":
                                // show only the side that exists, not a label with nothing beside it.
                                if (e.before.isNotEmpty) KeyValueRow(label: l.auditBefore, value: e.before),
                                if (e.after.isNotEmpty) KeyValueRow(label: l.auditAfter, value: e.after),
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

/// Content management without a release (ADMIN-09): FAQ articles, legal
/// documents, moderation word lists, reason codes, ticket categories and the
/// locality database.
class ContentScreen extends ConsumerStatefulWidget {
  const ContentScreen({super.key});

  @override
  ConsumerState<ContentScreen> createState() => _ContentScreenState();
}

class _ContentScreenState extends ConsumerState<ContentScreen> {
  ContentSection _section = ContentSection.faq;

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final staff = ref.watch(staffProvider);
    return AdminPage(
      feature: AdminFeature.content,
      actions: [
        if (_section == ContentSection.faq && (staff?.can(AdminFeature.content, AdminAction.create) ?? false))
          BmButton(
            label: l.faqNew,
            icon: Icons.add_rounded,
            size: BmButtonSize.small,
            expand: false,
            variant: BmButtonVariant.secondary,
            onPressed: () => _FaqList.edit(context, ref, null),
          ),
        if (_section == ContentSection.reasonCodes && (staff?.can(AdminFeature.content, AdminAction.edit) ?? false))
          BmButton(
            label: l.reasonNew,
            icon: Icons.add_rounded,
            size: BmButtonSize.small,
            expand: false,
            variant: BmButtonVariant.secondary,
            onPressed: () => ReasonCodesTab.edit(context, ref, null),
          ),
        if (_section == ContentSection.ticketCategories &&
            (staff?.can(AdminFeature.content, AdminAction.edit) ?? false))
          BmButton(
            label: l.ticketCatNew,
            icon: Icons.add_rounded,
            size: BmButtonSize.small,
            expand: false,
            variant: BmButtonVariant.secondary,
            onPressed: () => TicketCategoriesTab.edit(context, ref, null),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ContentSections(selected: _section, onSelect: (s) => setState(() => _section = s)),
          Expanded(
            child: switch (_section) {
              ContentSection.faq => const _FaqList(),
              ContentSection.legal => const LegalTab(),
              ContentSection.words => const WordListsTab(),
              ContentSection.reasonCodes => const ReasonCodesTab(),
              ContentSection.ticketCategories => const TicketCategoriesTab(),
              ContentSection.localities => const LocalitiesTab(),
              ContentSection.places => const PlaceRequestsTab(),
            },
          ),
        ],
      ),
    );
  }
}

/// FAQ articles: create, edit, publish, delete.
class _FaqList extends ConsumerWidget {
  const _FaqList();

  static Future<void> edit(BuildContext context, WidgetRef ref, FaqDraft? existing) async {
    final l = AdminL10n.of(context);
    final article = await BmSheet.show<FaqDraft>(
      context,
      title: existing == null ? l.faqNew : l.edit,
      builder: (_) => _FaqForm(existing: existing),
    );
    if (article == null || !context.mounted) return;
    if (!await runAction(context, () => ref.read(adminApiProvider).saveFaq(article)) || !context.mounted) return;
    ref.invalidate(_faqProvider);
    BmToast.show(context, l.faqSaved, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final staff = ref.watch(staffProvider);
    final canEdit = staff?.can(AdminFeature.content, AdminAction.edit) ?? false;
    final canDelete = staff?.can(AdminFeature.content, AdminAction.delete) ?? false;
    final value = ref.watch(_faqProvider);
    return Loaded<List<FaqDraft>>(
      value: value,
      onRetry: () => ref.invalidate(_faqProvider),
      builder: (articles) => articles.isEmpty
          ? Center(child: Text(l.faqEmpty, style: context.text.bodyLarge))
          : AdminList(
              onRefresh: () => ref.refresh(_faqProvider.future),
              children: [
                for (final a in articles)
                  BmCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(a.question, style: context.text.titleMedium)),
                            BmBadge(
                              label: a.published ? l.faqPublished : l.faqDraft,
                              tone: a.published ? BmTone.success : BmTone.neutral,
                            ),
                          ],
                        ),
                        Text(a.category, style: context.text.labelMedium),
                        const Gap.x1(),
                        Text(a.answer, maxLines: 3, overflow: TextOverflow.ellipsis, style: context.text.bodyMedium),
                        Wrap(
                          spacing: BmSpace.x4,
                          children: [
                            if (canEdit) BmLink(label: l.edit, onTap: () => edit(context, ref, a)),
                            if (canDelete && a.id != null)
                              BmLink(
                                label: l.delete,
                                onTap: () async {
                                  final yes = await BmSheet.confirm(
                                    context,
                                    title: l.delete,
                                    message: l.deleteConfirm,
                                    confirmLabel: l.delete,
                                    cancelLabel: l.cancel,
                                    destructive: true,
                                  );
                                  if (!yes || !context.mounted) return;
                                  if (!await runAction(context, () => ref.read(adminApiProvider).deleteFaq(a.id!))) {
                                    return;
                                  }
                                  ref.invalidate(_faqProvider);
                                  if (context.mounted) BmToast.show(context, l.deleted);
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _FaqForm extends StatefulWidget {
  const _FaqForm({this.existing});

  final FaqDraft? existing;

  @override
  State<_FaqForm> createState() => _FaqFormState();
}

class _FaqFormState extends State<_FaqForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _category = TextEditingController(text: widget.existing?.category ?? '');
  late final TextEditingController _question = TextEditingController(text: widget.existing?.question ?? '');
  late final TextEditingController _answer = TextEditingController(text: widget.existing?.answer ?? '');
  late bool _published = widget.existing?.published ?? false;

  @override
  void dispose() {
    _category.dispose();
    _question.dispose();
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    String? required(String? v) => (v ?? '').trim().isEmpty ? l.fieldRequired : null;
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(label: l.faqCategory, controller: _category, maxLength: 40, validator: required),
          BmTextField(label: l.faqQuestion, controller: _question, maxLength: 160, validator: required),
          BmTextField(
            label: l.faqAnswer,
            controller: _answer,
            maxLength: 2000,
            maxLines: 8,
            minLines: 4,
            validator: required,
          ),
          BmSwitchTile(title: l.faqPublished, value: _published, onChanged: (v) => setState(() => _published = v)),
          const Gap.x4(),
          BmButton(
            label: l.save,
            variant: BmButtonVariant.secondary,
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              Navigator.of(context).pop(
                FaqDraft(
                  id: widget.existing?.id,
                  category: _category.text.trim(),
                  question: _question.text.trim(),
                  answer: _answer.text.trim(),
                  published: _published,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
