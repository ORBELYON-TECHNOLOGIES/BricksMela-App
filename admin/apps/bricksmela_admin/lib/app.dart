import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart' show CoreL10n, CoreL10nContext, LicenceScreen, LicencesScreen;
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'api.dart';
import 'l10n/gen/admin_l10n.dart';
import 'routes.dart';
import 'screens_config.dart';
import 'screens_content.dart';
import 'screens_costs.dart';
import 'screens_ops.dart';
import 'screens_trust.dart';

export 'routes.dart';

final adminApiProvider = Provider<AdminApi>((ref) => throw UnimplementedError('adminApiProvider must be overridden'));

final staffSessionExpiredProvider = Provider<Stream<void>>((ref) => const Stream<void>.empty());

/// The signed-in staff member. Disabling a staff account revokes its
/// sessions at once; the app then returns to sign-in.
class StaffSession extends AsyncNotifier<StaffUser?> {
  @override
  Future<StaffUser?> build() async {
    final sub = ref.watch(staffSessionExpiredProvider).listen((_) => state = const AsyncData(null));
    ref.onDispose(sub.cancel);
    return ref.watch(adminApiProvider).restoreSession();
  }

  void set(StaffUser? user) => state = AsyncData(user);

  Future<void> signOut() async {
    await ref.read(adminApiProvider).signOut();
    state = const AsyncData(null);
  }
}

final staffSessionProvider = AsyncNotifierProvider<StaffSession, StaffUser?>(StaffSession.new);
final staffProvider = Provider<StaffUser?>((ref) => ref.watch(staffSessionProvider).valueOrNull);

String adminErrorMessage(AdminL10n l, Object error) {
  if (error is! ApiException) return l.errServer;
  return switch (error.code) {
    ApiErrorCode.network => l.errNetwork,
    ApiErrorCode.unauthorized => l.errUnauthorized,
    ApiErrorCode.forbidden => l.errForbidden,
    ApiErrorCode.invalidCode => l.errInvalidCode,
    ApiErrorCode.validation => l.errValidation,
    ApiErrorCode.rateLimited => l.errRateLimited,
    ApiErrorCode.notFound => l.errNotFound,
    ApiErrorCode.conflict => l.errConflict,
    _ => l.errServer,
  };
}

/// Runs a staff action; shows the failure and returns false if it failed.
Future<bool> runAction(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } on ApiException catch (e) {
    if (context.mounted) BmToast.show(context, adminErrorMessage(AdminL10n.of(context), e), tone: BmTone.error);
    return false;
  } catch (error, stack) {
    // Unexpected failures are reported, never swallowed.
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack, library: 'bricksmela_admin'));
    if (context.mounted) BmToast.show(context, AdminL10n.of(context).errServer, tone: BmTone.error);
    return false;
  }
}

/// Asks for the authenticator code again before a sensitive action
/// (ADMIN-02). Returns null if the staff member cancelled.
Future<String?> askTotp(BuildContext context) {
  final l = AdminL10n.of(context);
  return BmSheet.show<String>(
    context,
    title: l.totpTitle,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.totpConfirmBody, style: ctx.text.bodyLarge),
        const Gap.x6(),
        BmOtpField(semanticLabel: l.totpLabel, onChanged: (_) {}, onCompleted: (code) => Navigator.of(ctx).pop(code)),
      ],
    ),
  );
}

/// Loading, error and data for one request, with retry.
class Loaded<T> extends StatelessWidget {
  const Loaded({super.key, required this.value, required this.builder, required this.onRetry});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    if (value.hasValue) return builder(value.requireValue);
    if (value.hasError) {
      return BmEmptyState(
        art: BmEmptyArt.error,
        title: l.errTitle,
        message: adminErrorMessage(l, value.error!),
        actionLabel: l.retry,
        onAction: onRetry,
      );
    }
    return const Center(child: CircularProgressIndicator());
  }
}

/// The sections of the panel, in navigation order, with their routes.
const List<(AdminFeature, String, IconData)> adminSections = [
  (AdminFeature.dashboard, AdminRoutes.dashboard, Icons.space_dashboard_outlined),
  (AdminFeature.moderation, AdminRoutes.moderation, Icons.fact_check_outlined),
  (AdminFeature.users, AdminRoutes.users, Icons.people_outline_rounded),
  (AdminFeature.tickets, AdminRoutes.tickets, Icons.support_agent_rounded),
  (AdminFeature.refunds, AdminRoutes.refunds, Icons.currency_rupee_rounded),
  (AdminFeature.prices, AdminRoutes.prices, Icons.sell_outlined),
  (AdminFeature.promoCodes, AdminRoutes.promoCodes, Icons.local_offer_outlined),
  (AdminFeature.settings, AdminRoutes.settings, Icons.tune_rounded),
  (AdminFeature.staff, AdminRoutes.staff, Icons.admin_panel_settings_outlined),
  (AdminFeature.audit, AdminRoutes.audit, Icons.history_rounded),
  (AdminFeature.content, AdminRoutes.content, Icons.article_outlined),
];

/// Route guard: staff must be signed in, and an Admin can open only the
/// sections they were granted (the API refuses the rest anyway). Where they
/// were going ([uri], with its query) is kept through the session restore
/// and the sign-in, so a browser refresh or a bookmarked case opens again.
String? adminRedirect({
  required String location,
  required bool loading,
  required StaffUser? staff,
  String? uri,
  String? from,
}) {
  const boot = AdminRoutes.boot;
  const login = AdminRoutes.login;
  final entry = location == boot || location == login;
  // On the splash or sign-in page the destination is already in `from`.
  final back = entry ? from : (uri ?? location);
  String to(String path) => back == null ? path : Uri(path: path, queryParameters: {'from': back}).toString();
  if (loading) return location == boot ? null : to(boot);
  if (staff == null) return location == login ? null : to(login);
  // A temporary password is changed before anything else.
  if (staff.mustChangePassword) return location == AdminRoutes.password ? null : AdminRoutes.password;
  if (location == AdminRoutes.password) return null;
  final allowed = [
    for (final s in adminSections)
      if (staff.can(s.$1)) s.$2,
  ];
  final first = allowed.firstOrNull ?? AdminRoutes.noAccess;
  if (entry) return _safeReturn(from, allowed) ?? first;
  if (location == AdminRoutes.noAccess) return allowed.isEmpty ? null : first;
  for (final section in adminSections) {
    if (AdminRoutes.within(location, section.$2)) return staff.can(section.$1) ? null : first;
  }
  return null;
}

/// A return path is honoured only inside the panel and inside a section this
/// staff member may open, so a crafted link can never send them elsewhere.
String? _safeReturn(String? from, List<String> allowed) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) return null;
  final path = Uri.tryParse(from)?.path;
  if (path == null) return null;
  return allowed.any((section) => AdminRoutes.within(path, section)) ? from : null;
}

final adminRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref
    ..onDispose(refresh.dispose)
    ..listen(staffSessionProvider, (_, _) => refresh.value++);
  Widget screen(AdminFeature feature) => switch (feature) {
    AdminFeature.dashboard => const DashboardScreen(),
    AdminFeature.moderation => const ModerationScreen(),
    AdminFeature.users => const UsersScreen(),
    AdminFeature.tickets => const TicketsScreen(),
    AdminFeature.refunds => const RefundsScreen(),
    AdminFeature.prices => const PricesScreen(),
    AdminFeature.promoCodes => const PromoCodesScreen(),
    AdminFeature.settings => const SettingsScreen(),
    AdminFeature.staff => const StaffScreen(),
    AdminFeature.audit => const AuditScreen(),
    AdminFeature.content => const ContentScreen(),
  };
  final router = GoRouter(
    initialLocation: AdminRoutes.boot,
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(staffSessionProvider);
      return adminRedirect(
        location: state.matchedLocation,
        loading: session.isLoading && !session.hasValue,
        staff: session.valueOrNull,
        uri: state.uri.toString(),
        from: state.uri.queryParameters['from'],
      );
    },
    // An address that is not part of the panel: a clear page, never the
    // router's own error screen.
    errorBuilder: (context, state) => const _NotFound(),
    routes: [
      GoRoute(
        path: AdminRoutes.boot,
        builder: (_, _) => const Scaffold(body: Center(child: BmLogoMark(size: 120))),
      ),
      GoRoute(path: AdminRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: AdminRoutes.password, builder: (_, _) => const ChangePasswordScreen()),
      GoRoute(
        path: AdminRoutes.licences,
        builder: (_, _) => LicencesScreen(onOpen: (context, package) => context.push(AdminRoutes.licence(package))),
        routes: [
          GoRoute(
            path: AdminRoutes.licenceSegment,
            builder: (_, s) => LicenceScreen(package: s.pathParameters['package']!),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => _AdminShell(location: state.matchedLocation, child: child),
        routes: [
          for (final section in adminSections)
            GoRoute(
              path: section.$2,
              pageBuilder: (_, state) => NoTransitionPage<void>(key: state.pageKey, child: screen(section.$1)),
              routes: [
                if (section.$1 == AdminFeature.moderation)
                  GoRoute(
                    path: AdminRoutes.caseSegment,
                    builder: (_, s) => ModerationCaseScreen(id: s.pathParameters['id']!),
                  ),
                if (section.$1 == AdminFeature.dashboard) ...[
                  GoRoute(path: AdminRoutes.costsSegment, builder: (_, _) => const CostsScreen()),
                  GoRoute(path: AdminRoutes.searchGapsSegment, builder: (_, _) => const SearchGapsScreen()),
                  GoRoute(path: AdminRoutes.trafficSegment, builder: (_, _) => const TrafficScreen()),
                ],
              ],
            ),
          GoRoute(
            path: AdminRoutes.noAccess,
            builder: (context, _) {
              final l = AdminL10n.of(context);
              return BmEmptyState(art: BmEmptyArt.lock, title: l.noAccessTitle, message: l.noAccessBody);
            },
          ),
        ],
      ),
    ],
  );
  // The router listens to the platform for links; release that with it.
  ref.onDispose(router.dispose);
  return router;
});

/// Navigation shows only the sections this staff member may open. A side
/// rail on wide screens (the web panel); a bottom bar plus a 'more' sheet on
/// phones.
class _AdminShell extends ConsumerWidget {
  const _AdminShell({required this.location, required this.child});

  final String location;
  final Widget child;

  static const int _phoneTabs = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final staff = ref.watch(staffProvider);
    if (staff == null) return const SizedBox.shrink();
    final sections = [
      for (final s in adminSections)
        if (staff.can(s.$1)) s,
    ];
    if (sections.isEmpty) return Scaffold(body: SafeArea(child: child));
    final compact = BmBreakpoints.of(context) == BmWindow.compact;
    // A phone always has the 'more' tab: besides the sections that do not
    // fit, it holds the password, licences and sign-out rows.
    final visible = compact && sections.length >= _phoneTabs ? sections.take(_phoneTabs - 1).toList() : sections;
    final hasMore = compact || visible.length < sections.length;
    var index = visible.indexWhere((s) => AdminRoutes.within(location, s.$2));
    if (index < 0) index = hasMore ? visible.length : 0;

    void more() => BmSheet.show<void>(
      context,
      title: l.appName,
      builder: (ctx) => Column(
        children: [
          for (final s in sections.skip(visible.length))
            BmListRow(
              icon: s.$3,
              title: l.featureLabel(s.$1.name),
              onTap: () {
                Navigator.of(ctx).pop();
                context.go(s.$2);
              },
            ),
          const Divider(),
          BmListRow(
            icon: Icons.password_rounded,
            title: l.changePasswordAction,
            onTap: () {
              Navigator.of(ctx).pop();
              context.push(AdminRoutes.password);
            },
          ),
          BmListRow(
            icon: Icons.code_rounded,
            title: context.core.licencesTitle,
            onTap: () {
              Navigator.of(ctx).pop();
              context.push(AdminRoutes.licences);
            },
          ),
          BmListRow(
            icon: Icons.logout_rounded,
            title: l.signOut,
            onTap: () => ref.read(staffSessionProvider.notifier).signOut(),
          ),
        ],
      ),
    );

    final nav = BmAdaptiveNav(
      currentIndex: index,
      destinations: [
        for (final s in visible) BmNavDestination(icon: s.$3, selectedIcon: s.$3, label: l.featureLabel(s.$1.name)),
        if (hasMore) BmNavDestination(icon: Icons.menu_rounded, selectedIcon: Icons.menu_rounded, label: l.more),
      ],
      onSelect: (i) => i < visible.length ? context.go(visible[i].$2) : more(),
      railHeader: Column(
        children: [
          const BmLogoMark(size: 44),
          const Gap.x2(),
          BmAvatar(initials: staff.initials, size: 40),
          const Gap.x1(),
          BmBadge(
            label: staff.isSuperAdmin ? l.superAdmin : l.admin,
            tone: staff.isSuperAdmin ? BmTone.gold : BmTone.brand,
          ),
        ],
      ),
      railFooter: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BmIconButton(
            icon: Icons.password_rounded,
            tooltip: l.changePasswordAction,
            onPressed: () => context.push(AdminRoutes.password),
          ),
          BmIconButton(
            icon: Icons.code_rounded,
            tooltip: context.core.licencesTitle,
            onPressed: () => context.push(AdminRoutes.licences),
          ),
          BmIconButton(
            icon: Icons.logout_rounded,
            tooltip: l.signOut,
            onPressed: () => ref.read(staffSessionProvider.notifier).signOut(),
          ),
        ],
      ),
      child: SafeArea(bottom: false, child: child),
    );

    // Android Back on any other section returns to the first one (the
    // dashboard for most staff); from there it leaves the app. Screens inside
    // a section (a moderation case, costs) close first, as usual.
    final first = sections.first.$2;
    final atFirst = AdminRoutes.within(location, first);
    return PopScope(
      canPop: atFirst,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !atFirst) context.go(first);
      },
      // The section navigator tells Android it has nothing to close; off the
      // first section the shell does handle Back, so it corrects that, or
      // predictive back would leave the app.
      child: NotificationListener<NavigationNotification>(
        onNotification: (notification) {
          if (atFirst || notification.canHandlePop) return false;
          const NavigationNotification(canHandlePop: true).dispatch(context);
          return true;
        },
        child: nav,
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    return Scaffold(
      body: SafeArea(
        child: BmEmptyState(
          art: BmEmptyArt.search,
          title: l.notFoundTitle,
          message: l.notFoundBody,
          actionLabel: l.openPanel,
          onAction: () => context.go(AdminRoutes.boot),
        ),
      ),
    );
  }
}

/// Staff sign-in: email and password, then the mandatory authenticator code
/// (ADMIN-02).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  TotpChallenge? _challenge;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    final l = AdminL10n.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = adminErrorMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signIn() async {
    if (!_form.currentState!.validate()) return;
    final api = ref.read(adminApiProvider);
    await _run(() async {
      final challenge = await api.signIn(_email.text, _password.text);
      // The password is not kept once the first step has passed.
      _password.clear();
      if (mounted) setState(() => _challenge = challenge);
    });
  }

  Future<void> _verify(String code) async {
    final challenge = _challenge;
    if (challenge == null) return;
    final api = ref.read(adminApiProvider);
    await _run(() async => ref.read(staffSessionProvider.notifier).set(await api.verifyTotp(challenge, code)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final totp = _challenge != null;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(BmSpace.x6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BmLogoMark(size: 88)),
                  const Gap.x6(),
                  Text(
                    totp ? l.totpTitle : l.loginTitle,
                    textAlign: TextAlign.center,
                    style: context.text.displayMedium,
                  ),
                  const Gap.x2(),
                  Text(
                    totp ? l.totpBody : l.loginSubtitle,
                    textAlign: TextAlign.center,
                    style: context.text.bodyLarge?.copyWith(color: context.bm.textSecondary),
                  ),
                  const Gap.x6(),
                  if (_error != null) ...[BmBanner(message: _error!, tone: BmTone.error), const Gap.x4()],
                  if (totp) ...[
                    BmOtpField(
                      semanticLabel: l.totpLabel,
                      enabled: !_busy,
                      hasError: _error != null,
                      onChanged: (_) {},
                      onCompleted: _verify,
                    ),
                    const Gap.x4(),
                    if (_busy) const Center(child: CircularProgressIndicator()),
                    BmButton(
                      label: l.cancel,
                      variant: BmButtonVariant.ghost,
                      onPressed: _busy ? null : () => setState(() => _challenge = null),
                    ),
                  ] else
                    AutofillGroup(
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BmTextField(
                              label: l.email,
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.username],
                              textInputAction: TextInputAction.next,
                              validator: (v) => Validators.email(v ?? '') ? null : l.emailError,
                            ),
                            const Gap.x4(),
                            BmTextField(
                              label: l.password,
                              controller: _password,
                              obscure: true,
                              visibilityLabel: l.showPassword,
                              autofillHints: const [AutofillHints.password],
                              validator: (v) => (v ?? '').isEmpty ? l.passwordError : null,
                              onSubmitted: (_) => _signIn(),
                            ),
                            const Gap.x6(),
                            BmButton(
                              label: l.signIn,
                              variant: BmButtonVariant.secondary,
                              loading: _busy,
                              onPressed: _signIn,
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Gap.x6(),
                  Text(l.sessionNote, textAlign: TextAlign.center, style: context.text.bodySmall),
                  const Gap.x4(),
                  Center(child: PoweredByOrbelyon(width: 160, semanticLabel: l.poweredBy)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminApp extends ConsumerWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AdminL10n.of(context).appName,
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(adminRouterProvider),
      theme: BmTheme.light(),
      darkTheme: BmTheme.dark(),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        AdminL10n.delegate,
        CoreL10n.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}

/// Shown when a build was produced without its API address.
class AdminConfigMissing extends StatelessWidget {
  const AdminConfigMissing({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: BmTheme.light(),
    localizationsDelegates: const [
      AdminL10n.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    home: Builder(
      builder: (context) {
        final l = AdminL10n.of(context);
        return Scaffold(
          body: SafeArea(
            child: BmEmptyState(art: BmEmptyArt.error, title: l.configMissingTitle, message: l.configMissingBody),
          ),
        );
      },
    ),
  );
}

/// Copies text (a hash, an ID) with a confirmation.
Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) BmToast.show(context, text);
}
