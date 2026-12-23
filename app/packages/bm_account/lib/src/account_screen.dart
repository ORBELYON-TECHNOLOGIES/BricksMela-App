import 'package:bm_api/bm_api.dart';
import 'package:bm_auth/bm_auth.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/account_l10n.dart';
import 'kyc.dart';

/// The app's version, injected at start-up from the build.
final appVersionProvider = Provider<String>((ref) => '');

String? _emailError(AccountL10n l, String? v) => Validators.email(v ?? '') ? null : l.emailError;

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: BmSpace.x6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: BmSpace.x1, bottom: BmSpace.x2),
          child: Semantics(header: true, child: Text(title, style: context.text.labelMedium)),
        ),
        BmCard(
          padding: const EdgeInsets.symmetric(horizontal: BmSpace.x3, vertical: BmSpace.x1),
          child: Column(
            children: [
              for (final (i, child) in children.indexed) ...[if (i > 0) const Divider(), child],
            ],
          ),
        ),
      ],
    ),
  );
}

/// Account tab: everything in two taps (SRS 28.1): profile, subscription and
/// invoices, roommate listings, notifications, haptics, theme, help, legal,
/// privacy and sign-out.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref, {required bool all}) async {
    final l = AccountL10n.of(context);
    final confirmed = await BmSheet.confirm(
      context,
      title: l.signOutTitle,
      message: all ? l.signOutAllBody : l.signOutBody,
      confirmLabel: all ? l.signOutAll : l.signOut,
      cancelLabel: context.core.actionCancel,
    );
    if (!confirmed || !context.mounted) return;
    // The router returns to the welcome screen once the session clears.
    await guarded(context, () => ref.read(sessionProvider.notifier).signOut(allDevices: all));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AccountL10n.of(context);
    final core = context.core;
    final user = ref.watch(currentUserProvider);
    final settings = ref.watch(settingsProvider);
    final version = ref.watch(appVersionProvider);

    final legal = _Group(
      title: l.sectionHelp,
      children: [
        if (user != null)
          BmListRow(icon: Icons.support_agent_rounded, title: l.help, onTap: () => context.push(BmRoutes.help)),
        BmListRow(
          icon: Icons.description_outlined,
          title: l.terms,
          onTap: () => context.push(BmRoutes.legal(LegalDocType.terms)),
        ),
        BmListRow(
          icon: Icons.shield_outlined,
          title: l.privacyNotice,
          onTap: () => context.push(BmRoutes.legal(LegalDocType.privacy)),
        ),
        BmListRow(
          icon: Icons.currency_rupee_rounded,
          title: l.refundPolicy,
          onTap: () => context.push(BmRoutes.legal(LegalDocType.refund)),
        ),
        if (user != null)
          BmListRow(icon: Icons.lock_person_outlined, title: l.privacy, onTap: () => context.push(BmRoutes.privacy)),
        BmListRow(icon: Icons.code_rounded, title: core.licencesTitle, onTap: () => context.push(BmRoutes.licences)),
      ],
    );
    final appearance = _Group(
      title: l.sectionSettings,
      children: [
        if (user != null) ...[
          BmListRow(icon: Icons.person_outline_rounded, title: l.profile, onTap: () => context.push(BmRoutes.profile)),
          BmListRow(
            icon: Icons.notifications_none_rounded,
            title: l.notifications,
            onTap: () => context.push(BmRoutes.notifications),
          ),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(vertical: BmSpace.x3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.theme, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
              const Gap.x2(),
              BmSegmented<ThemeMode>(
                value: settings.themeMode,
                options: {ThemeMode.system: l.themeSystem, ThemeMode.light: l.themeLight, ThemeMode.dark: l.themeDark},
                onChanged: ref.read(settingsProvider.notifier).setThemeMode,
              ),
            ],
          ),
        ),
        BmSwitchTile(
          title: l.haptics,
          subtitle: l.hapticsHint,
          value: settings.haptics,
          onChanged: ref.read(settingsProvider.notifier).setHaptics,
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(top: BmSpace.x4, bottom: 112),
          children: [
            BmContent(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (user == null) ...[
                    Text(l.guestTitle, style: context.text.displayMedium),
                    const Gap.x1(),
                    Text(l.guestBody, style: context.text.bodyLarge?.copyWith(color: context.bm.textSecondary)),
                    const Gap.x4(),
                    BmButton(label: core.actionSignUp, onPressed: () => context.push(BmRoutes.role)),
                    const Gap.x2(),
                    BmButton(
                      label: core.actionSignIn,
                      variant: BmButtonVariant.outline,
                      onPressed: () => context.push(BmRoutes.signIn),
                    ),
                  ] else ...[
                    Pressable(
                      onTap: () => context.push(BmRoutes.profile),
                      shape: BmShape.rounded(BmRadius.card),
                      child: Row(
                        children: [
                          BmAvatar(initials: user.initials, size: 64),
                          const Gap.x4(),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.fullName,
                                  style: context.text.displaySmall,
                                  textScaler: BmType.displayScaler(context),
                                ),
                                Text(
                                  user.email,
                                  style: context.text.bodyMedium?.copyWith(color: context.bm.textSecondary),
                                ),
                                const Gap.x1(),
                                RoleBadge(role: user.role),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (user.isSuspended) ...[
                      const Gap.x4(),
                      BmBanner(
                        title: l.suspendedTitle,
                        tone: BmTone.error,
                        message: user.suspendedUntil == null
                            ? l.suspendedOpen(user.suspensionReason ?? '')
                            : l.suspendedUntil(BmFormat.date(user.suspendedUntil!), user.suspensionReason ?? ''),
                        action: BmLink(label: l.appeal, onTap: () => context.push(BmRoutes.help)),
                      ),
                    ],
                    _PlanGroup(user: user),
                  ],
                  appearance,
                  legal,
                  if (user != null) ...[
                    const Gap.x6(),
                    BmButton(
                      label: l.signOut,
                      variant: BmButtonVariant.outline,
                      onPressed: () => _signOut(context, ref, all: false),
                    ),
                    BmButton(
                      label: l.signOutAll,
                      variant: BmButtonVariant.ghost,
                      onPressed: () => _signOut(context, ref, all: true),
                    ),
                  ],
                  const Gap.x4(),
                  Center(child: PoweredByOrbelyon(width: 168, semanticLabel: core.poweredBy)),
                  if (version.isNotEmpty) ...[
                    const Gap.x2(),
                    Text(l.version(version), textAlign: TextAlign.center, style: context.text.labelMedium),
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

class _PlanGroup extends ConsumerWidget {
  const _PlanGroup({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AccountL10n.of(context);
    final tenant = user.role == UserRole.tenant;
    final config = ref.watch(appConfigProvider);
    final audience = tenant ? PlanAudience.tenant : PlanAudience.publisher;
    final plan = ref.watch(entitlementProvider(audience)).valueOrNull;
    final status = switch (plan?.status) {
      EntitlementStatus.active => l.subscriptionActive(plan!.daysLeft(DateTime.now())),
      EntitlementStatus.waiting => l.subscriptionWaiting,
      _ => l.subscriptionNone,
    };
    return _Group(
      title: l.sectionPlan,
      children: [
        BmListRow(
          icon: Icons.workspace_premium_outlined,
          title: l.subscription,
          subtitle: status,
          onTap: () => context.push(BmRoutes.subscription(audience)),
        ),
        BmListRow(icon: Icons.receipt_long_outlined, title: l.invoices, onTap: () => context.push(BmRoutes.invoices)),
        if (tenant && config.roommateListingsEnabled)
          BmListRow(
            icon: Icons.bed_outlined,
            title: l.roommateListings,
            onTap: () => context.push(BmRoutes.roommateListings),
          ),
        if (tenant && config.savedSearchAlertsEnabled)
          BmListRow(
            icon: Icons.bookmark_border_rounded,
            title: l.savedSearches,
            onTap: () => context.push(BmRoutes.savedSearches),
          ),
      ],
    );
  }
}

/// Profile (AUTH-07, AUTH-12): name (email code needed to change), email
/// (codes to both addresses), verified WhatsApp number and the fixed role.
/// There is no profile photo.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _changeName(BuildContext context, WidgetRef ref, AppUser user) async {
    final l = AccountL10n.of(context);
    final auth = ref.read(apiProvider).auth;
    final controller = TextEditingController(text: user.fullName);
    final name = await BmSheet.show<String>(
      context,
      owned: [controller],
      title: l.changeName,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(
            label: l.name,
            helper: l.nameNote,
            controller: controller,
            autofocus: true,
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
          ),
          const Gap.x4(),
          BmButton(
            label: ctx.core.actionContinue,
            onPressed: () {
              final value = controller.text.trim();
              if (value.split(RegExp(r'\s+')).length < 2) return BmToast.show(ctx, l.nameError, tone: BmTone.error);
              Navigator.of(ctx).pop(value);
            },
          ),
        ],
      ),
    );
    if (name == null || name == user.fullName || !context.mounted) return;
    final sent = await guarded(context, () async {
      await auth.requestEmailCode();
      return true;
    });
    if (sent != true || !context.mounted) return;
    final done = await CodeSheet.show(
      context,
      message: l.codeSent(user.email),
      onResend: auth.requestEmailCode,
      onVerify: (code) async => ref.read(sessionProvider.notifier).setUser(await auth.changeName(name, code)),
    );
    if (done && context.mounted) BmToast.show(context, l.nameChanged, tone: BmTone.success);
  }

  Future<void> _changeEmail(BuildContext context, AppUser user) async {
    final l = AccountL10n.of(context);
    final done = await BmSheet.show<bool>(
      context,
      title: l.changeEmail,
      builder: (_) => _EmailChange(user: user),
    );
    if (done == true && context.mounted) BmToast.show(context, l.emailChanged, tone: BmTone.success);
  }

  Future<void> _removeCallingNumber(BuildContext context, WidgetRef ref) async {
    final l = AccountL10n.of(context);
    final ok = await BmSheet.confirm(
      context,
      title: l.callingNumberRemoveTitle,
      message: l.callingNumberRemoveBody,
      confirmLabel: l.callingNumberRemove,
      cancelLabel: context.core.actionCancel,
    );
    if (!ok || !context.mounted) return;
    final user = await guarded(context, () => ref.read(apiProvider).auth.removeCallingNumber());
    if (user != null) ref.read(sessionProvider.notifier).setUser(user);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AccountL10n.of(context);
    final user = ref.watch(currentUserProvider);
    if (user == null) return BmPage(title: l.profileTitle, body: const SizedBox.shrink());
    return BmPage(
      title: l.profileTitle,
      body: ListView(
        padding: const EdgeInsets.only(bottom: BmSpace.x8),
        children: [
          BmContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: BmAvatar(initials: user.initials, size: 96)),
                const Gap.x2(),
                Text(
                  l.memberSince(BmFormat.monthYear(user.createdAt)),
                  textAlign: TextAlign.center,
                  style: context.text.labelMedium,
                ),
                _Group(
                  title: l.profile,
                  children: [
                    BmListRow(
                      title: l.name,
                      subtitle: user.fullName,
                      trailing: BmLink(label: l.changeName, onTap: () => _changeName(context, ref, user)),
                    ),
                    BmListRow(
                      title: l.email,
                      subtitle: user.email,
                      trailing: BmLink(label: l.changeEmail, onTap: () => _changeEmail(context, user)),
                    ),
                    BmListRow(
                      title: l.whatsapp,
                      // Unverified numbers are never shown or shared.
                      subtitle: user.hasVerifiedNumber
                          ? '+91 ${user.whatsappNumber}  ·  ${l.whatsappVerified}'
                          : l.whatsappNone,
                      trailing: BmLink(
                        label: user.hasVerifiedNumber ? l.whatsappChange : l.whatsappVerify,
                        onTap: () => WhatsAppVerification.change(context),
                      ),
                    ),
                    // A separate calling number (AUTH-04): offered while SMS codes
                    // are on; one already added can always be removed.
                    if (ref.watch(appConfigProvider).smsOtpEnabled || user.callingNumber != null)
                      BmListRow(
                        title: l.callingNumber,
                        subtitle: user.callingNumber != null
                            ? '+91 ${user.callingNumber}  ·  ${l.whatsappVerified}'
                            : l.callingNumberNone,
                        trailing: user.callingNumber != null
                            ? BmLink(label: l.callingNumberRemove, onTap: () => _removeCallingNumber(context, ref))
                            : BmLink(label: l.callingNumberAdd, onTap: () => CallingNumberVerification.change(context)),
                      ),
                    // e-KYC for publishers (MOD-05): offered while switched on;
                    // a verified result always shows.
                    if (user.role != UserRole.tenant && (ref.watch(appConfigProvider).ekycEnabled || user.idVerified))
                      BmListRow(
                        title: l.idVerification,
                        subtitle: user.idVerified ? l.idVerifiedStatus : l.idNotVerified,
                        trailing: user.idVerified
                            ? const Icon(Icons.verified_user_rounded)
                            : BmLink(label: l.idVerify, onTap: () => KycVerification.show(context)),
                      ),
                    BmListRow(
                      title: l.role,
                      subtitle: l.roleFixed,
                      trailing: RoleBadge(role: user.role),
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

/// Change email: a code to the old address and a code to the new one.
class _EmailChange extends ConsumerStatefulWidget {
  const _EmailChange({required this.user});

  final AppUser user;

  @override
  ConsumerState<_EmailChange> createState() => _EmailChangeState();
}

class _EmailChangeState extends ConsumerState<_EmailChange> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _oldCode = TextEditingController();
  final TextEditingController _newCode = TextEditingController();
  String? _sentTo;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _oldCode.dispose();
    _newCode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final auth = ref.read(apiProvider).auth;
    final email = _email.text.trim();
    setState(() => _busy = true);
    final sentTo = _sentTo;
    if (sentTo == null) {
      final ok = await guarded(context, () async {
        await auth.requestEmailChange(email);
        return true;
      });
      if (mounted) setState(() => _sentTo = ok == true ? email : null);
    } else {
      final user = await guarded(context, () => auth.confirmEmailChange(sentTo, _oldCode.text, _newCode.text));
      if (user != null && mounted) {
        ref.read(sessionProvider.notifier).setUser(user);
        Navigator.of(context).pop(true);
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AccountL10n.of(context);
    final sentTo = _sentTo;
    String? code(String? v) => Validators.otp(v ?? '') ? null : context.core.errInvalidCode;
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.emailChangeBody, style: context.text.bodyMedium?.copyWith(color: context.bm.textSecondary)),
          const Gap.x4(),
          BmTextField(
            label: l.newEmail,
            controller: _email,
            enabled: sentTo == null,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: (v) => _emailError(l, v),
          ),
          if (sentTo != null) ...[
            const Gap.x4(),
            BmTextField(
              label: l.codeOld(widget.user.email),
              controller: _oldCode,
              keyboardType: TextInputType.number,
              maxLength: Validators.otpLength,
              validator: code,
            ),
            BmTextField(
              label: l.codeNew(sentTo),
              controller: _newCode,
              keyboardType: TextInputType.number,
              maxLength: Validators.otpLength,
              validator: code,
            ),
          ],
          const Gap.x4(),
          BmButton(label: context.core.actionContinue, loading: _busy, onPressed: _submit),
        ],
      ),
    );
  }
}

/// Notification settings (NOTIF-01, NOTIF-03): each push type on or off,
/// and the separate promotional opt-in with recorded consent.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

final _prefsProvider = FutureProvider.autoDispose<NotificationPrefs>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(apiProvider).account.notificationPrefs();
});

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  NotificationPrefs? _local;

  /// Updates the screen at once and rolls back if the server refuses.
  Future<void> _save(NotificationPrefs next, NotificationPrefs before) async {
    setState(() => _local = next);
    final saved = await guarded(context, () => ref.read(apiProvider).account.saveNotificationPrefs(next));
    if (!mounted) return;
    setState(() => _local = saved ?? before);
    if (saved != null && saved.promotional != before.promotional) {
      final user = ref.read(currentUserProvider);
      if (user != null) ref.read(sessionProvider.notifier).setUser(user.copyWith(promoConsent: saved.promotional));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AccountL10n.of(context);
    final core = context.core;
    final role = ref.watch(currentUserProvider)?.role;
    final value = ref.watch(_prefsProvider);
    // Each role sees only the notifications that can reach it.
    final types = NotificationType.values.where(
      (t) => switch (t) {
        NotificationType.leads || NotificationType.reviews || NotificationType.refunds => role != UserRole.tenant,
        NotificationType.savedSearch => role == UserRole.tenant,
        _ => true,
      },
    );
    return BmPage(
      title: l.notificationsTitle,
      body: AsyncView<NotificationPrefs>(
        value: value,
        onRetry: () => ref.invalidate(_prefsProvider),
        builder: (loaded) {
          final prefs = _local ?? loaded;
          return ListView(
            padding: const EdgeInsets.only(bottom: BmSpace.x8),
            children: [
              BmContent(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Group(
                      title: l.pushSection,
                      children: [
                        for (final type in types)
                          BmSwitchTile(
                            title: core.notificationTypeLabel(type.name),
                            value: prefs.enabled.contains(type),
                            onChanged: (_) => _save(prefs.toggle(type), prefs),
                          ),
                      ],
                    ),
                    const Gap.x2(),
                    Text('${l.pushNote} ${l.quietHours}', style: context.text.bodySmall),
                    _Group(
                      title: l.promoSection,
                      children: [
                        BmSwitchTile(
                          title: l.promoTitle,
                          subtitle: l.promoBody,
                          value: prefs.promotional,
                          onChanged: (v) => _save(prefs.withPromotional(v), prefs),
                        ),
                      ],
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
