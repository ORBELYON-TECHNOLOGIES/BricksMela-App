import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/auth_l10n.dart';
import 'code_sheet.dart';

String? _emailError(AuthL10n l, String? v) => Validators.email(v ?? '') ? null : l.emailError;
String? _passwordError(AuthL10n l, String? v) => Validators.passwordLength(v ?? '') ? null : l.passwordError;

/// Shared frame for the account forms: the brand header of the home screen
/// (royal gradient, logo, serif title), the form on the page surface, and the
/// ORBELYON mark resting at the foot. Scrolls above the keyboard and keeps a
/// comfortable reading width on tablets and in landscape.
class _AuthFrame extends StatelessWidget {
  const _AuthFrame({required this.title, required this.subtitle, required this.children});

  final String title;
  final String subtitle;
  final List<Widget> children;

  static const double _formWidth = 480;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: _AuthHeader(title: title, subtitle: subtitle),
          ),
          SliverToBoxAdapter(
            child: BmContent(
              maxWidth: _formWidth,
              child: Padding(
                padding: const EdgeInsets.only(top: BmSpace.x6),
                child: AutofillGroup(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                ),
              ),
            ),
          ),
          // Rests at the bottom of a short form; follows a long one.
          SliverFillRemaining(
            hasScrollBody: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.only(top: BmSpace.x8, bottom: BmSpace.x6),
                child: PoweredByOrbelyon(width: 150, semanticLabel: context.core.poweredBy),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthHeader extends StatelessWidget {
  const _AuthHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final canGoBack = context.canPop();
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: BmColors.royalGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(BmRadius.sheet)),
      ),
      child: SafeArea(
        bottom: false,
        child: BmContent(
          maxWidth: _AuthFrame._formWidth,
          child: Padding(
            padding: EdgeInsets.only(top: canGoBack ? BmSpace.x1 : BmSpace.x6, bottom: BmSpace.x8),
            // Full width, so the title lines up with the form below.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canGoBack)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: BmSpace.x2),
                      child: Transform.translate(
                        // Align the arrow's glyph, not its touch area, with the logo.
                        offset: const Offset(-BmSpace.x3, 0),
                        child: const BackButton(color: Colors.white),
                      ),
                    ),
                  ),
                const Align(alignment: AlignmentDirectional.centerStart, child: BmLogoMark(size: 48, onDark: true)),
                const Gap.x4(),
                Semantics(
                  header: true,
                  child: Text(title, style: BmType.display34.copyWith(color: Colors.white)),
                ),
                const Gap.x2(),
                Text(subtitle, style: context.text.bodyLarge?.copyWith(color: Colors.white.withValues(alpha: 0.86))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: BmSpace.x4),
    child: Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: BmSpace.x3),
          child: Text(AuthL10n.of(context).orDivider, style: context.text.labelMedium),
        ),
        const Expanded(child: Divider()),
      ],
    ),
  );
}

enum _SignInMode { code, password }

/// Sign in with an email code, a password or Google (AUTH-01 to AUTH-03), or
/// an SMS code to a verified number while SMS is switched on (AUTH-04).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  _SignInMode _mode = _SignInMode.code;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  AuthApi get _auth => ref.read(apiProvider).auth;
  void _signedIn(AppUser user) => ref.read(sessionProvider.notifier).setUser(user);

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final l = AuthL10n.of(context);
    final email = _email.text.trim();
    setState(() => _busy = true);
    await guarded(context, () async {
      if (_mode == _SignInMode.password) {
        _signedIn(await _auth.signInWithPassword(email, _password.text));
        return;
      }
      await _auth.requestSignInCode(email);
      if (!mounted) return;
      await CodeSheet.show(
        context,
        message: l.codeSentEmail(email),
        onResend: () => _auth.requestSignInCode(email),
        onVerify: (code) async => _signedIn(await _auth.signInWithCode(email, code)),
      );
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _google(GoogleIdTokenProvider provider) async {
    if (_busy) return;
    final l = AuthL10n.of(context);
    setState(() => _busy = true);
    await guarded(context, () async {
      final token = await provider();
      if (token == null) return;
      final user = await _auth.signInWithGoogle(token);
      if (user != null) return _signedIn(user);
      // A new Google user still chooses a role.
      if (!mounted) return;
      BmToast.show(context, l.googleNoAccount);
      unawaited(context.push(BmRoutes.role));
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AuthL10n.of(context);
    final google = ref.watch(googleIdTokenProvider);
    return _AuthFrame(
      title: l.signInTitle,
      subtitle: l.signInSubtitle,
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BmTextField(
                label: l.email,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: _mode == _SignInMode.code ? TextInputAction.done : TextInputAction.next,
                validator: (v) => _emailError(l, v),
                onSubmitted: (_) => _mode == _SignInMode.code ? _submit() : null,
              ),
              const Gap.x4(),
              BmSegmented<_SignInMode>(
                value: _mode,
                options: {_SignInMode.code: l.signInWithCode, _SignInMode.password: l.signInWithPassword},
                onChanged: (m) => setState(() => _mode = m),
              ),
              if (_mode == _SignInMode.password) ...[
                const Gap.x4(),
                BmTextField(
                  label: l.password,
                  controller: _password,
                  obscure: true,
                  visibilityLabel: context.core.showPassword,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  validator: (v) => (v ?? '').isEmpty ? l.passwordError : null,
                  onSubmitted: (_) => _submit(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: BmLink(label: l.forgotPassword, onTap: () => context.push(BmRoutes.forgotPassword)),
                ),
              ],
            ],
          ),
        ),
        const Gap.x6(),
        BmButton(label: context.core.actionSignIn, loading: _busy, onPressed: _submit),
        if (google != null) ...[
          const _OrDivider(),
          BmButton(
            label: l.continueWithGoogle,
            variant: BmButtonVariant.outline,
            icon: Icons.g_mobiledata_rounded,
            onPressed: _busy ? null : () => _google(google),
          ),
        ],
        if (ref.watch(appConfigProvider).smsOtpEnabled) ...[
          const Gap.x2(),
          BmButton(
            label: l.phoneSignInAction,
            variant: BmButtonVariant.ghost,
            icon: Icons.sms_outlined,
            onPressed: _busy ? null : () => PhoneSignIn.show(context),
          ),
        ],
        const Gap.x4(),
        Center(
          child: BmLink(label: l.noAccount, onTap: () => context.push(BmRoutes.role)),
        ),
      ],
    );
  }
}

/// Sign-up (J1): full name for signatures, email, optional password, the
/// 18+ confirmation and terms. Promotional consent is separate and unticked.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key, required this.role});

  final UserRole role;

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _withPassword = false;
  bool _age = false;
  bool _terms = false;
  bool _promo = false;
  bool _consentError = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  AuthApi get _auth => ref.read(apiProvider).auth;
  void _signedIn(AppUser user) => ref.read(sessionProvider.notifier).setUser(user);

  SignUpRequest get _request => SignUpRequest(
    role: widget.role,
    email: _email.text.trim(),
    fullName: _name.text.trim(),
    ageConfirmed: _age,
    termsAccepted: _terms,
    promoConsent: _promo,
    password: _withPassword ? _password.text : null,
  );

  bool _consentsGiven() {
    setState(() => _consentError = !(_age && _terms));
    return !_consentError;
  }

  Future<void> _submit() async {
    final valid = _form.currentState!.validate();
    if (_busy || !_consentsGiven() || !valid) return;
    final l = AuthL10n.of(context);
    final request = _request;
    setState(() => _busy = true);
    await guarded(context, () async {
      await _auth.startSignUp(request);
      if (!mounted) return;
      await CodeSheet.show(
        context,
        message: l.codeSentEmail(request.email),
        onResend: () => _auth.startSignUp(request),
        onVerify: (code) async => _signedIn(await _auth.completeSignUp(request, code)),
      );
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _google(GoogleIdTokenProvider provider) async {
    if (_busy || !_consentsGiven()) return;
    setState(() => _busy = true);
    await guarded(context, () async {
      final token = await provider();
      if (token != null) _signedIn(await _auth.signUpWithGoogle(_request, token));
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AuthL10n.of(context);
    final c = context.bm;
    final google = ref.watch(googleIdTokenProvider);
    return _AuthFrame(
      title: l.signUpTitle,
      subtitle: l.signUpSubtitle(context.core.roleLabel(widget.role.name)),
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BmTextField(
                label: l.fullName,
                hint: l.fullNameHint,
                controller: _name,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                maxLength: 80,
                validator: (v) => (v ?? '').trim().split(RegExp(r'\s+')).length >= 2 ? null : l.fullNameError,
              ),
              BmTextField(
                label: l.email,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: (v) => _emailError(l, v),
              ),
              const Gap.x2(),
              BmSwitchTile(
                title: l.usePassword,
                subtitle: l.usePasswordHint,
                value: _withPassword,
                onChanged: (v) => setState(() => _withPassword = v),
              ),
              if (_withPassword) ...[
                const Gap.x2(),
                BmTextField(
                  label: l.password,
                  helper: l.passwordHelper,
                  controller: _password,
                  obscure: true,
                  visibilityLabel: context.core.showPassword,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (v) => _passwordError(l, v),
                ),
              ],
            ],
          ),
        ),
        const Gap.x4(),
        BmCheckTile(
          value: _age,
          hasError: _consentError && !_age,
          onChanged: (v) => setState(() => _age = v),
          child: Text(l.ageConfirm),
        ),
        BmCheckTile(
          value: _terms,
          hasError: _consentError && !_terms,
          onChanged: (v) => setState(() => _terms = v),
          child: Text(l.termsAccept),
        ),
        Wrap(
          spacing: BmSpace.x4,
          children: [
            BmLink(label: l.viewTerms, onTap: () => context.push(BmRoutes.legal(LegalDocType.terms))),
            BmLink(label: l.viewPrivacy, onTap: () => context.push(BmRoutes.legal(LegalDocType.privacy))),
          ],
        ),
        BmCheckTile(value: _promo, onChanged: (v) => setState(() => _promo = v), child: Text(l.promoOptIn)),
        if (_consentError)
          Padding(
            padding: const EdgeInsets.only(top: BmSpace.x2),
            child: Text(l.consentRequired, style: context.text.bodySmall?.copyWith(color: c.error)),
          ),
        const Gap.x6(),
        BmButton(label: context.core.actionContinue, loading: _busy, onPressed: _submit),
        if (google != null) ...[
          const _OrDivider(),
          BmButton(
            label: l.continueWithGoogle,
            variant: BmButtonVariant.outline,
            icon: Icons.g_mobiledata_rounded,
            onPressed: _busy ? null : () => _google(google),
          ),
        ],
      ],
    );
  }
}

/// Password reset by email code. Resetting signs out other sessions (AUTH-02).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final l = AuthL10n.of(context);
    final auth = ref.read(apiProvider).auth;
    final email = _email.text.trim();
    final password = _password.text;
    setState(() => _busy = true);
    await guarded(context, () async {
      await auth.requestPasswordReset(email);
      if (!mounted) return;
      final done = await CodeSheet.show(
        context,
        message: l.codeSentEmail(email),
        onResend: () => auth.requestPasswordReset(email),
        onVerify: (code) => auth.resetPassword(email, code, password),
      );
      if (!done || !mounted) return;
      BmToast.show(context, l.resetDone, tone: BmTone.success);
      context.go(BmRoutes.signIn);
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AuthL10n.of(context);
    return _AuthFrame(
      title: l.resetTitle,
      subtitle: l.resetBody,
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BmTextField(
                label: l.email,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: (v) => _emailError(l, v),
              ),
              const Gap.x4(),
              BmTextField(
                label: l.newPassword,
                helper: l.passwordHelper,
                controller: _password,
                obscure: true,
                visibilityLabel: context.core.showPassword,
                autofillHints: const [AutofillHints.newPassword],
                validator: (v) => _passwordError(l, v),
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        const Gap.x6(),
        BmButton(label: l.resetSend, loading: _busy, onPressed: _submit),
      ],
    );
  }
}

/// A material change to the legal documents must be accepted before the
/// user can continue (WEB-03).
class LegalUpdateScreen extends ConsumerStatefulWidget {
  const LegalUpdateScreen({super.key});

  @override
  ConsumerState<LegalUpdateScreen> createState() => _LegalUpdateScreenState();
}

class _LegalUpdateScreenState extends ConsumerState<LegalUpdateScreen> {
  bool _busy = false;

  Future<void> _accept(int version) async {
    setState(() => _busy = true);
    final user = await guarded(context, () => ref.read(apiProvider).auth.acceptLegal(version));
    if (!mounted) return;
    setState(() => _busy = false);
    if (user != null) ref.read(sessionProvider.notifier).setUser(user);
  }

  @override
  Widget build(BuildContext context) {
    final l = AuthL10n.of(context);
    final version = ref.watch(currentUserProvider)?.pendingLegalVersion;
    return BmPage(
      body: BmEmptyState(
        art: BmEmptyArt.done,
        title: l.legalUpdateTitle,
        message: l.legalUpdateBody,
        actionLabel: l.legalAccept,
        onAction: version == null || _busy ? null : () => _accept(version),
        secondaryLabel: l.legalRead,
        onSecondary: () => context.push(BmRoutes.legal(LegalDocType.terms)),
      ),
      bottomBar: BmButton(
        label: l.signOut,
        variant: BmButtonVariant.ghost,
        onPressed: () => ref.read(sessionProvider.notifier).signOut(),
      ),
    );
  }
}
