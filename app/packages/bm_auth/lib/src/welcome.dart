import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/auth_l10n.dart';

/// Logo reveal (SRS 27.4): the house 'B' builds itself, the roof settles,
/// the pin drops, then 'Powered by ORBELYON TECHNOLOGIES' fades in. Under
/// 1.2 s, and shown in its final state under reduced motion.
class LogoSplash extends StatefulWidget {
  const LogoSplash({super.key});

  static const Duration duration = BmMotion.intro;

  @override
  State<LogoSplash> createState() => _LogoSplashState();
}

class _LogoSplashState extends State<LogoSplash> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: LogoSplash.duration);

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
    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Column(
            children: [
              const Spacer(flex: 3),
              BmLogoMark(size: 148, progress: _controller.value),
              const Spacer(flex: 3),
              Opacity(
                opacity: Curves.easeOut.transform(((_controller.value - 0.7) / 0.3).clamp(0, 1)),
                child: PoweredByOrbelyon(width: 200, semanticLabel: context.core.poweredBy),
              ),
              const Gap.x8(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three intro slides, then sign up, sign in or browse as a guest (J1).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final PageController _pages = PageController();
  int _page = 0;

  static const List<IconData> _icons = [Icons.home_work_rounded, Icons.lock_open_rounded, Icons.verified_user_rounded];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _leave(String route) {
    ref.read(settingsProvider.notifier).markIntroSeen();
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final l = AuthL10n.of(context);
    final c = context.bm;
    final slides = [(l.intro1Title, l.intro1Body), (l.intro2Title, l.intro2Body), (l.intro3Title, l.intro3Body)];
    final last = _page == slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: BmContent(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: BmSpace.x2),
                child: Row(
                  children: [
                    const BmLogoMark(size: 36),
                    const Spacer(),
                    BmLink(label: l.introSkip, onTap: () => _leave(BmRoutes.home)),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  // Each slide sits in the middle of the free space, and still
                  // scrolls when large text makes it taller than the screen.
                  itemBuilder: (context, i) => LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: BmSpace.x4),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight - BmSpace.x8),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ExcludeSemantics(
                                child: Container(
                                  width: 168,
                                  height: 168,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: BmColors.royalGradient,
                                    border: Border.all(color: c.goldOrnament, width: 2),
                                    boxShadow: BmShadow.level2(c),
                                  ),
                                  child: Icon(_icons[i], size: 72, color: BmColors.lightGold),
                                ),
                              ),
                              const Gap.x8(),
                              Semantics(
                                header: true,
                                child: Text(
                                  slides[i].$1,
                                  textAlign: TextAlign.center,
                                  style: context.text.displayMedium,
                                ),
                              ),
                              const Gap.x3(),
                              Text(
                                slides[i].$2,
                                textAlign: TextAlign.center,
                                style: context.text.bodyLarge?.copyWith(color: c.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < slides.length; i++)
                      AnimatedContainer(
                        duration: BmMotion.of(context, BmMotion.standard),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _page ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _page ? c.actionPrimary : c.hairline,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
              const Gap.x6(),
              if (last) ...[
                BmButton(label: l.getStarted, onPressed: () => _leave(BmRoutes.role)),
                const Gap.x2(),
                BmButton(
                  label: l.haveAccount,
                  variant: BmButtonVariant.outline,
                  onPressed: () => _leave(BmRoutes.signIn),
                ),
                BmButton(
                  label: l.browseAsGuest,
                  variant: BmButtonVariant.ghost,
                  onPressed: () => _leave(BmRoutes.home),
                ),
              ] else
                BmButton(
                  label: l.introNext,
                  onPressed: () => _pages.nextPage(
                    duration: BmMotion.of(context, BmMotion.standard),
                    curve: BmMotion.emphasizedDecelerate,
                  ),
                ),
              const Gap.x4(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Role choice: Owner, Broker or Tenant, with a clear note that the role is
/// fixed (BR-04).
class RoleScreen extends StatefulWidget {
  const RoleScreen({super.key});

  @override
  State<RoleScreen> createState() => _RoleScreenState();
}

class _RoleScreenState extends State<RoleScreen> {
  UserRole? _role;

  @override
  Widget build(BuildContext context) {
    final l = AuthL10n.of(context);
    final core = context.core;
    final role = _role;
    final options = [
      (UserRole.tenant, Icons.search_rounded, l.roleTenantBody),
      (UserRole.owner, Icons.key_rounded, l.roleOwnerBody),
      (UserRole.broker, Icons.handshake_rounded, l.roleBrokerBody),
    ];
    return BmPage(
      title: '',
      bottomBar: BmButton(
        label: role == null ? core.actionContinue : l.roleContinueAs(core.roleLabel(role.name)),
        onPressed: role == null ? null : () => context.push(BmRoutes.signUp(role)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: BmSpace.x6),
        child: BmContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(header: true, child: Text(l.roleTitle, style: context.text.displayMedium)),
              const Gap.x2(),
              Text(l.roleSubtitle, style: context.text.bodyLarge?.copyWith(color: context.bm.textSecondary)),
              const Gap.x6(),
              for (final (value, icon, body) in options)
                Padding(
                  padding: const EdgeInsets.only(bottom: BmSpace.x3),
                  child: _RoleCard(
                    title: core.roleLabel(value.name),
                    body: body,
                    icon: icon,
                    selected: value == role,
                    onTap: () {
                      BmHaptics.selection();
                      setState(() => _role = value);
                    },
                  ),
                ),
              const Gap.x2(),
              BmBanner(message: l.roleFixedNote, tone: BmTone.warning, icon: Icons.lock_outline_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.body,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String body;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    // Gold selection ring on the chosen card.
    final shape = BmShape.card(
      side: BorderSide(color: selected ? c.goldOrnament : c.hairline, width: selected ? 2 : 1),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $body',
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        shape: shape,
        decoration: ShapeDecoration(
          color: c.surfaceCard,
          shape: shape,
          shadows: selected ? BmShadow.level2(c) : BmShadow.level1(c),
        ),
        child: Padding(
          padding: const EdgeInsets.all(BmSpace.x4),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: selected ? BmColors.royalGradient : null,
                  color: selected ? null : c.surfaceSunken,
                ),
                child: Icon(icon, color: selected ? BmColors.lightGold : c.brandPrimary),
              ),
              const Gap.x4(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.displaySmall),
                    Text(body, style: context.text.bodyMedium?.copyWith(color: c.textSecondary)),
                  ],
                ),
              ),
              const Gap.x2(),
              AnimatedSwitcher(
                duration: BmMotion.of(context, BmMotion.micro),
                child: Icon(
                  selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  key: ValueKey(selected),
                  color: selected ? c.goldText : c.hairline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
