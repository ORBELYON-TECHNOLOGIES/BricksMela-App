import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/foundations.dart';
import '../tokens/theme.dart';
import 'feedback.dart';
import 'media.dart';
import 'surfaces.dart';

/// Centres content and caps its width so pages read well on tablets, in
/// landscape and in the web panel, while filling the screen on phones.
///
/// The child always gets the whole column width. A child that only took the
/// width of its own text would be centred as a narrow block, so a page title
/// or a short card would start at a different edge from the content under it.
class BmContent extends StatelessWidget {
  const BmContent({
    super.key,
    required this.child,
    this.maxWidth = BmBreakpoints.contentMax,
    this.padding = const EdgeInsets.symmetric(horizontal: BmSpace.page),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Standard page frame: top bar, safe areas, keyboard-aware body and an
/// optional sticky bottom bar (frosted glass).
class BmPage extends StatefulWidget {
  const BmPage({
    super.key,
    required this.body,
    this.title,
    this.actions,
    this.bottomBar,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.floatingActionButton,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final String? title;
  final List<Widget>? actions;
  final Widget? bottomBar;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final Widget? floatingActionButton;
  final bool resizeToAvoidBottomInset;

  @override
  State<BmPage> createState() => _BmPageState();
}

class _BmPageState extends State<BmPage> {
  /// True while the page's own scroll view has content under the top bar.
  /// Only the hairline listens, so scrolling never rebuilds the page.
  final ValueNotifier<bool> _scrolledUnder = ValueNotifier(false);

  @override
  void dispose() {
    _scrolledUnder.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) _scrolledUnder.value = n.metrics.extentBefore > 0;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final BmPage(:title, :actions, :leading, :bottomBar, :body) = widget;
    final c = context.bm;
    final hasBar = title != null || actions != null || leading != null;
    return Scaffold(
      resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
      appBar: hasBar
          ? AppBar(
              title: title == null ? null : Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              actions: actions == null ? null : [...actions, const SizedBox(width: BmSpace.x2)],
              leading: leading,
              automaticallyImplyLeading: widget.automaticallyImplyLeading,
              backgroundColor: c.surfaceBase,
              // A hairline appears once content scrolls under the bar, so the
              // bar reads as a layer above the page without a heavy shadow.
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: ValueListenableBuilder<bool>(
                  valueListenable: _scrolledUnder,
                  builder: (context, scrolled, _) => AnimatedOpacity(
                    opacity: scrolled ? 1 : 0,
                    duration: BmMotion.of(context, BmMotion.micro),
                    child: ColoredBox(
                      color: c.hairline,
                      child: const SizedBox(height: 1, width: double.infinity),
                    ),
                  ),
                ),
              ),
            )
          : null,
      body: NotificationListener<ScrollNotification>(
        onNotification: hasBar ? _onScroll : null,
        child: SafeArea(top: !hasBar, bottom: bottomBar == null, child: body),
      ),
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: bottomBar == null
          ? null
          : GlassBar(
              borderTop: true,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(BmSpace.page, BmSpace.x3, BmSpace.page, BmSpace.x3),
                child: Align(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: BmBreakpoints.contentMax),
                    child: bottomBar,
                  ),
                ),
              ),
            ),
    );
  }
}

/// One destination of the role's main navigation.
@immutable
class BmNavDestination {
  const BmNavDestination({required this.icon, required this.selectedIcon, required this.label, this.badgeCount = 0});

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badgeCount;
}

/// The role's main navigation: a frosted bottom bar on phones, a side rail on
/// tablets and landscape, an extended sidebar on large screens.
class BmAdaptiveNav extends StatelessWidget {
  const BmAdaptiveNav({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
    required this.child,
    this.railHeader,
    this.railFooter,
  });

  final List<BmNavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final Widget child;
  final Widget? railHeader;
  final Widget? railFooter;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final window = BmBreakpoints.forWidth(size.width);
    final landscapePhone = window == BmWindow.compact && size.width > size.height;
    if (window == BmWindow.compact && !landscapePhone) {
      return Scaffold(
        extendBody: true,
        body: child,
        bottomNavigationBar: GlassBar(
          borderTop: true,
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Row(
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    Expanded(
                      child: _NavItem(
                        destination: destinations[i],
                        selected: i == currentIndex,
                        onTap: () => onSelect(i),
                        extended: false,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final extended = window == BmWindow.expanded;
    final c = context.bm;
    return Scaffold(
      body: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surfaceCard,
              border: Border(right: BorderSide(color: c.hairline)),
            ),
            child: SafeArea(
              right: false,
              child: SizedBox(
                width: extended ? 248 : 88,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: BmSpace.x4, horizontal: BmSpace.x3),
                      child: railHeader ?? const Center(child: BmLogoMark(size: 44)),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: BmSpace.x2),
                        children: [
                          for (var i = 0; i < destinations.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: BmSpace.x1),
                              child: _NavItem(
                                destination: destinations[i],
                                selected: i == currentIndex,
                                onTap: () => onSelect(i),
                                extended: extended,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (railFooter != null) Padding(padding: const EdgeInsets.all(BmSpace.x3), child: railFooter),
                  ],
                ),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.destination, required this.selected, required this.onTap, required this.extended});

  final BmNavDestination destination;
  final bool selected;
  final VoidCallback onTap;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final color = selected ? c.link : c.textSecondary;
    final icon = Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedSwitcher(
          duration: BmMotion.of(context, BmMotion.micro),
          child: Icon(
            selected ? destination.selectedIcon : destination.icon,
            key: ValueKey(selected),
            color: color,
            size: 24,
          ),
        ),
        if (destination.badgeCount > 0)
          Positioned(
            right: -8,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              constraints: const BoxConstraints(minWidth: 16),
              decoration: BoxDecoration(color: c.actionPrimary, borderRadius: BorderRadius.circular(8)),
              child: Text(
                destination.badgeCount > 99 ? '99+' : '${destination.badgeCount}',
                textAlign: TextAlign.center,
                textScaler: TextScaler.noScaling,
                style: BmType.label12.copyWith(color: BmColors.deepNavy, fontSize: 10, fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
    final label = Text(
      destination.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      // Navigation labels stay compact; the screens themselves scale fully.
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      style: BmType.label12.copyWith(color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        shape: BmShape.rounded(BmRadius.button),
        pressedScale: 0.96,
        child: extended
            ? AnimatedContainer(
                duration: BmMotion.of(context, BmMotion.micro),
                padding: const EdgeInsets.symmetric(horizontal: BmSpace.x4, vertical: BmSpace.x3),
                decoration: ShapeDecoration(
                  color: selected ? c.brandPrimary.withValues(alpha: 0.1) : Colors.transparent,
                  shape: BmShape.rounded(BmRadius.button),
                ),
                child: Row(
                  children: [
                    icon,
                    const SizedBox(width: BmSpace.x4),
                    Expanded(
                      child: DefaultTextStyle.merge(style: const TextStyle(fontSize: 14), child: label),
                    ),
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(vertical: BmSpace.x2),
                child: Column(mainAxisSize: MainAxisSize.min, children: [icon, const SizedBox(height: 4), label]),
              ),
      ),
    );
  }
}

/// A collapsible form section with a completion tick. The property form is 14
/// of these, opened one at a time (SRS 5.1).
class BmSection extends StatelessWidget {
  const BmSection({
    super.key,
    required this.title,
    required this.expanded,
    required this.onToggle,
    required this.child,
    this.index,
    this.subtitle,
    this.complete = false,
    this.hasError = false,
  });

  final String title;
  final String? subtitle;
  final int? index;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;
  final bool complete;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final badgeColor = hasError
        ? c.error
        : complete
        ? c.success
        : c.brandPrimary;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: c.surfaceCard,
        shape: BmShape.card(side: BorderSide(color: hasError ? c.error : c.hairline)),
        shadows: expanded ? BmShadow.level1(c) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            child: Pressable(
              onTap: onToggle,
              shape: BmShape.card(),
              pressedScale: 0.99,
              child: Padding(
                padding: const EdgeInsets.all(BmSpace.x4),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: badgeColor.withValues(alpha: 0.12)),
                      child: complete || hasError
                          ? Icon(
                              hasError ? Icons.priority_high_rounded : Icons.check_rounded,
                              size: 18,
                              color: badgeColor,
                            )
                          : Text(
                              index == null ? '' : '$index',
                              textScaler: TextScaler.noScaling,
                              style: BmType.label13.copyWith(color: c.link, fontWeight: FontWeight.w700),
                            ),
                    ),
                    const SizedBox(width: BmSpace.x3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: context.text.titleMedium),
                          if (subtitle != null) Text(subtitle!, style: context.text.bodySmall),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: BmMotion.of(context, BmMotion.standard),
                      child: Icon(Icons.expand_more_rounded, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _Reveal(
            child: expanded
                ? Padding(padding: const EdgeInsets.fromLTRB(BmSpace.x4, 0, BmSpace.x4, BmSpace.x4), child: child)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Animates its child's size on a soft curve. Under reduced motion the
/// child is shown at once: a size animation of zero length would re-dirty
/// layout from inside layout.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (BmMotion.reduced(context)) return child;
    return AnimatedSize(
      duration: BmMotion.standard,
      curve: BmMotion.emphasizedDecelerate,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}

/// Vertical gap helpers on the 4-point grid.
class Gap extends StatelessWidget {
  const Gap(this.size, {super.key});
  const Gap.x1({super.key}) : size = BmSpace.x1;
  const Gap.x2({super.key}) : size = BmSpace.x2;
  const Gap.x3({super.key}) : size = BmSpace.x3;
  const Gap.x4({super.key}) : size = BmSpace.x4;
  const Gap.x6({super.key}) : size = BmSpace.x6;
  const Gap.x8({super.key}) : size = BmSpace.x8;

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size);
}
