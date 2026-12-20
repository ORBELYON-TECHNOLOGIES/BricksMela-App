import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/auth_l10n.dart';

/// Six-digit code entry for email and WhatsApp codes: 5 attempts, resend
/// after 60 seconds (AUTH-01, AUTH-09). Limits are enforced by the server;
/// the countdown only spares the user a refused request.
abstract final class CodeSheet {
  static const Duration resendAfter = Duration(seconds: 60);

  /// Resolves to true once [onVerify] has succeeded.
  static Future<bool> show(
    BuildContext context, {
    required String message,
    required Future<void> Function(String code) onVerify,
    required Future<void> Function() onResend,
  }) async {
    final ok = await BmSheet.show<bool>(
      context,
      title: AuthL10n.of(context).codeTitle,
      builder: (_) => CodeEntry(message: message, onVerify: onVerify, onResend: onResend),
    );
    return ok ?? false;
  }
}

/// The body of [CodeSheet], also usable inline as a step of a larger flow.
class CodeEntry extends StatefulWidget {
  const CodeEntry({super.key, required this.message, required this.onVerify, required this.onResend, this.onVerified});

  final String message;
  final Future<void> Function(String code) onVerify;
  final Future<void> Function() onResend;

  /// Called after success; defaults to closing the sheet with `true`.
  final VoidCallback? onVerified;

  @override
  State<CodeEntry> createState() => _CodeEntryState();
}

class _CodeEntryState extends State<CodeEntry> {
  final GlobalKey<BmOtpFieldState> _field = GlobalKey<BmOtpFieldState>();
  Timer? _timer;
  int _secondsLeft = CodeSheet.resendAfter.inSeconds;
  String _code = '';
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _secondsLeft = CodeSheet.resendAfter.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    if (_busy || !Validators.otp(_code)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onVerify(_code);
      if (!mounted) return;
      BmHaptics.success();
      widget.onVerified != null ? widget.onVerified!() : Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      _field.currentState?.clear();
      setState(() {
        _code = '';
        _error = errorMessage(context.core, e);
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    final l = AuthL10n.of(context);
    setState(() => _error = null);
    try {
      await widget.onResend();
      if (!mounted) return;
      _startCountdown();
      setState(() {});
      BmToast.show(context, l.codeResent, tone: BmTone.success);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = errorMessage(context.core, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AuthL10n.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.message, style: context.text.bodyLarge?.copyWith(color: context.bm.textSecondary)),
        const Gap.x6(),
        BmOtpField(
          key: _field,
          semanticLabel: l.codeLabel,
          hasError: _error != null,
          enabled: !_busy,
          onChanged: (v) => setState(() => _code = v),
          onCompleted: (_) => _verify(),
        ),
        if (_error != null) ...[const Gap.x4(), BmBanner(message: _error!, tone: BmTone.error)],
        const Gap.x6(),
        BmButton(label: l.codeVerify, loading: _busy, onPressed: Validators.otp(_code) ? _verify : null),
        const Gap.x2(),
        Center(
          child: BmLink(
            label: _secondsLeft > 0 ? l.codeResendIn(_secondsLeft) : l.codeResend,
            onTap: _secondsLeft > 0 || _busy ? null : _resend,
          ),
        ),
      ],
    );
  }
}

/// WhatsApp number verification (BR-33). A publisher verifies before the
/// first submission, a tenant before the first Tag. Unverified numbers are
/// never shown or shared.
abstract final class WhatsAppVerification {
  /// True when the signed-in user has a verified number, verifying it now
  /// if needed. False if the user backed out.
  static Future<bool> ensure(BuildContext context, WidgetRef ref) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;
    if (user.hasVerifiedNumber) return true;
    return change(context);
  }

  /// Verifies a new or changed number.
  static Future<bool> change(BuildContext context) {
    final l = AuthL10n.of(context);
    return _NumberCodeFlow.show(
      context,
      _NumberCodeSpec(
        title: l.waTitle,
        body: l.waBody,
        label: l.waNumber,
        send: l.waSend,
        icon: Icons.chat_rounded,
        sentMessage: l.codeSentWhatsApp,
        done: l.waVerified,
        request: (auth, number) => auth.requestWhatsAppCode(number),
        confirm: (auth, number, code) => auth.confirmWhatsAppCode(number, code),
      ),
    );
  }
}

/// A separate calling number verified by SMS (AUTH-04, code ready; offered
/// only while SMS codes are switched on). Calls go to it; WhatsApp stays on
/// the WhatsApp-verified number.
abstract final class CallingNumberVerification {
  static Future<bool> change(BuildContext context) {
    final l = AuthL10n.of(context);
    return _NumberCodeFlow.show(
      context,
      _NumberCodeSpec(
        title: l.callTitle,
        body: l.callBody,
        label: l.callNumber,
        send: l.smsSend,
        icon: Icons.sms_outlined,
        sentMessage: l.codeSentSms,
        done: l.callVerified,
        request: (auth, number) => auth.requestCallingNumberCode(number),
        confirm: (auth, number, code) => auth.confirmCallingNumber(number, code),
      ),
    );
  }
}

/// Sign-in with an SMS code to a number already verified on an account
/// (AUTH-04, code ready; offered only while SMS codes are switched on).
abstract final class PhoneSignIn {
  static Future<bool> show(BuildContext context) {
    final l = AuthL10n.of(context);
    return _NumberCodeFlow.show(
      context,
      _NumberCodeSpec(
        title: l.phoneSignInTitle,
        body: l.phoneSignInBody,
        label: l.phoneNumber,
        send: l.smsSend,
        icon: Icons.sms_outlined,
        sentMessage: l.codeSentSmsIfKnown,
        request: (auth, number) => auth.requestPhoneSignInCode(number),
        confirm: (auth, number, code) => auth.signInWithPhone(number, code),
      ),
    );
  }
}

/// What one number-and-code flow says and calls.
class _NumberCodeSpec {
  const _NumberCodeSpec({
    required this.title,
    required this.body,
    required this.label,
    required this.send,
    required this.icon,
    required this.sentMessage,
    required this.request,
    required this.confirm,
    this.done,
  });

  final String title;
  final String body;
  final String label;
  final String send;
  final IconData icon;
  final String Function(String number) sentMessage;

  /// Shown once verified; null when the next screen says it (a sign-in).
  final String? done;
  final Future<void> Function(AuthApi auth, String number) request;
  final Future<AppUser> Function(AuthApi auth, String number, String code) confirm;
}

/// Number entry, then the six-digit code; the confirmed user replaces the
/// session's user.
class _NumberCodeFlow extends ConsumerStatefulWidget {
  const _NumberCodeFlow(this.spec);

  final _NumberCodeSpec spec;

  static Future<bool> show(BuildContext context, _NumberCodeSpec spec) async {
    final ok = await BmSheet.show<bool>(context, title: spec.title, builder: (_) => _NumberCodeFlow(spec));
    return ok ?? false;
  }

  @override
  ConsumerState<_NumberCodeFlow> createState() => _NumberCodeFlowState();
}

class _NumberCodeFlowState extends ConsumerState<_NumberCodeFlow> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _number = TextEditingController();
  String? _sentTo;
  bool _busy = false;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || !_form.currentState!.validate()) return;
    final number = _number.text.trim();
    setState(() => _busy = true);
    final sent = await guarded(context, () async {
      await widget.spec.request(ref.read(apiProvider).auth, number);
      return true;
    });
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (sent == true) _sentTo = number;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AuthL10n.of(context);
    final spec = widget.spec;
    final sentTo = _sentTo;
    if (sentTo != null) {
      final auth = ref.read(apiProvider).auth;
      return CodeEntry(
        message: spec.sentMessage(sentTo),
        onResend: () => spec.request(auth, sentTo),
        onVerify: (code) async {
          final user = await spec.confirm(auth, sentTo, code);
          ref.read(sessionProvider.notifier).setUser(user);
        },
        onVerified: () {
          final done = spec.done;
          if (done != null) BmToast.show(context, done, tone: BmTone.success);
          Navigator.of(context).pop(true);
        },
      );
    }
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(spec.body, style: context.text.bodyLarge?.copyWith(color: context.bm.textSecondary)),
          const Gap.x6(),
          BmTextField(
            label: spec.label,
            controller: _number,
            prefixText: '+91  ',
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
            validator: (v) => Validators.mobile(v ?? '') ? null : l.waNumberError,
            onSubmitted: (_) => _send(),
          ),
          const Gap.x6(),
          BmButton(label: spec.send, icon: spec.icon, loading: _busy, onPressed: _send),
        ],
      ),
    );
  }
}
