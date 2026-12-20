import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/account_l10n.dart';

/// DigiLocker e-KYC for publishers (MOD-05, code ready). The consent happens
/// in DigiLocker; the server reads only the result, keeps the minimal record
/// and ends its access at once. Back in the app, the user confirms they have
/// finished and the server checks with DigiLocker itself.
abstract final class KycVerification {
  static Future<void> show(BuildContext context) =>
      BmSheet.show<void>(context, title: AccountL10n.of(context).kycTitle, builder: (_) => const _KycFlow());
}

class _KycFlow extends ConsumerStatefulWidget {
  const _KycFlow();

  @override
  ConsumerState<_KycFlow> createState() => _KycFlowState();
}

class _KycFlowState extends ConsumerState<_KycFlow> {
  Uri? _consent;
  String? _problem;
  bool _busy = false;

  Future<void> _open(Uri url) async {
    final opened = await ref.read(contactLauncherProvider).open(url);
    if (!opened && mounted) BmToast.show(context, AccountL10n.of(context).kycCannotOpen, tone: BmTone.error);
  }

  Future<void> _start() async {
    setState(() => _busy = true);
    final state = await guarded(context, () => ref.read(apiProvider).auth.startKyc());
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = null;
      _consent = state?.url;
    });
    final url = state?.url;
    if (url != null) await _open(url);
  }

  Future<void> _finished() async {
    final l = AccountL10n.of(context);
    final auth = ref.read(apiProvider).auth;
    setState(() => _busy = true);
    final state = await guarded(context, auth.checkKyc);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (state?.status) {
      case KycStatus.verified:
        final user = await guarded(context, auth.restoreSession);
        if (!mounted) return;
        if (user != null) ref.read(sessionProvider.notifier).setUser(user);
        BmToast.show(context, l.kycVerified, tone: BmTone.success);
        Navigator.of(context).pop();
      case KycStatus.pending:
        BmToast.show(context, l.kycPending);
      case KycStatus.nameMismatch:
        setState(() {
          _problem = l.kycNameMismatch;
          _consent = null;
        });
      case KycStatus.failed || KycStatus.none:
        setState(() {
          _problem = l.kycFailed;
          _consent = null;
        });
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AccountL10n.of(context);
    final consent = _consent;
    final problem = _problem;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.kycBody, style: context.text.bodyLarge?.copyWith(color: context.bm.textSecondary)),
        if (problem != null) ...[const Gap.x4(), BmBanner(message: problem, tone: BmTone.error)],
        const Gap.x6(),
        if (consent == null)
          BmButton(label: l.kycOpen, icon: Icons.verified_user_outlined, loading: _busy, onPressed: _start)
        else ...[
          BmButton(label: l.kycDone, loading: _busy, onPressed: _finished),
          const Gap.x2(),
          BmButton(
            label: l.kycOpenAgain,
            variant: BmButtonVariant.ghost,
            onPressed: _busy ? null : () => _open(consent),
          ),
        ],
      ],
    );
  }
}
