import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../tokens/colors.dart';
import '../tokens/foundations.dart';
import '../tokens/theme.dart';
import 'feedback.dart';

enum BmButtonVariant { primary, secondary, outline, ghost, danger }

enum BmButtonSize { large, medium, small }

/// The BricksMela button. Primary uses the sunset gradient with deep-navy text
/// (7.0:1) and is reserved for the main action of a screen: Unlock, Post, Pay.
///
/// While [loading] the label morphs into a progress ring and taps are ignored,
/// so an action can never be submitted twice.
///
/// A label that is only slightly too wide for its button is drawn a little
/// smaller on one line (never below 85%); a longer one wraps to two lines at
/// full size, so large text settings are honoured.
class BmButton extends StatelessWidget {
  const BmButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = BmButtonVariant.primary,
    this.size = BmButtonSize.large,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final BmButtonVariant variant;
  final BmButtonSize size;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final enabled = onPressed != null && !loading;
    final (Color? fill, Gradient? gradient, Color fg, BorderSide side) = switch (variant) {
      BmButtonVariant.primary => (null, BmColors.sunsetGradient, c.onAction, BorderSide.none),
      BmButtonVariant.secondary => (c.brandFill, null, c.onBrand, BorderSide.none),
      BmButtonVariant.outline => (Colors.transparent, null, c.link, BorderSide(color: c.brandPrimary)),
      BmButtonVariant.ghost => (Colors.transparent, null, c.link, BorderSide.none),
      BmButtonVariant.danger => (Colors.transparent, null, c.error, BorderSide(color: c.error)),
    };
    final (double minHeight, double ownPad, TextStyle textStyle) = switch (size) {
      BmButtonSize.large => (52, BmSpace.x5, BmType.headline17),
      BmButtonSize.medium => (48, BmSpace.x4, BmType.body15.copyWith(fontWeight: FontWeight.w600)),
      BmButtonSize.small => (40, BmSpace.x3, BmType.label13.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.1)),
    };
    // A button that fills its slot already has room around a short label;
    // a smaller minimum padding gives a long label the width instead.
    final hPad = expand ? BmSpace.x3 : ownPad;
    final shape = BmShape.button(side: side);

    final content = AnimatedSwitcher(
      duration: BmMotion.of(context, BmMotion.micro),
      child: loading
          ? SizedBox.square(
              key: const ValueKey('loading'),
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
            )
          : Row(
              key: const ValueKey('label'),
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[Icon(icon, size: 20, color: fg), const SizedBox(width: BmSpace.x2)],
                Flexible(
                  child: _FitLabel(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: textStyle.copyWith(color: fg, height: 1.2),
                    ),
                  ),
                ),
              ],
            ),
    );

    Widget visual = AnimatedOpacity(
      opacity: onPressed == null ? 0.45 : 1,
      duration: BmMotion.micro,
      child: Pressable(
        onTap: enabled ? onPressed : null,
        shape: shape,
        decoration: ShapeDecoration(
          color: fill,
          gradient: gradient,
          shape: shape,
          shadows: variant == BmButtonVariant.primary && enabled
              ? [BoxShadow(color: BmColors.ember.withValues(alpha: 0.28), blurRadius: 16, offset: const Offset(0, 6))]
              : null,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight, minWidth: 64),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: BmSpace.x2),
            child: Center(widthFactor: 1, heightFactor: 1, child: content),
          ),
        ),
      ),
    );
    // A small button is drawn 40 dp high but can be touched over 48 dp.
    if (minHeight < kBmMinTouch) {
      visual = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onPressed : null,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: (kBmMinTouch - minHeight) / 2),
          child: visual,
        ),
      );
    }
    // The label replaces the button's inner semantics, so the tap action is
    // stated here: without it a screen reader could read the button but
    // not press it.
    final button = Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? onPressed : null,
      excludeSemantics: true,
      child: visual,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Lays a label out on one line when it fits, shrinks it by up to 15% when it
/// nearly fits, and otherwise lets it wrap at full size.
class _FitLabel extends SingleChildRenderObjectWidget {
  const _FitLabel({required Text super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFitLabel();
}

class _RenderFitLabel extends RenderBox with RenderObjectWithChildMixin<RenderBox> {
  static const double _minScale = 0.85;

  double _scale = 1;

  @override
  double computeMinIntrinsicWidth(double height) => child?.getMinIntrinsicWidth(height) ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) => child?.getMaxIntrinsicWidth(height) ?? 0;

  @override
  double computeMinIntrinsicHeight(double width) => child?.getMinIntrinsicHeight(width) ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) => child?.getMaxIntrinsicHeight(width) ?? 0;

  /// The scale to draw at and the size taken, for a label whose one-line
  /// size is [natural]. A null scale means the label has to wrap.
  (double?, Size) _fit(Size natural, double maxWidth) {
    if (natural.width <= maxWidth) return (1, natural);
    if (natural.width * _minScale <= maxWidth) {
      final scale = maxWidth / natural.width;
      return (scale, Size(maxWidth, natural.height * scale));
    }
    return (null, Size.zero);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final c = child;
    if (c == null) return constraints.smallest;
    final (scale, size) = _fit(c.getDryLayout(const BoxConstraints()), constraints.maxWidth);
    return constraints.constrain(scale == null ? c.getDryLayout(constraints.loosen()) : size);
  }

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    c.layout(const BoxConstraints(), parentUsesSize: true);
    final (scale, fitted) = _fit(c.size, constraints.maxWidth);
    if (scale == null) {
      c.layout(constraints.loosen(), parentUsesSize: true);
      _scale = 1;
      size = constraints.constrain(c.size);
    } else {
      _scale = scale;
      size = constraints.constrain(fitted);
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    if (_scale == 1) {
      context.paintChild(c, offset);
    } else {
      context.pushTransform(
        needsCompositing,
        offset,
        Matrix4.diagonal3Values(_scale, _scale, 1),
        (context, offset) => context.paintChild(c, offset),
      );
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (_scale != 1) transform.scaleByDouble(_scale, _scale, 1, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final c = child;
    if (c == null) return false;
    return result.addWithPaintTransform(
      transform: Matrix4.diagonal3Values(_scale, _scale, 1),
      position: position,
      hitTest: (result, position) => c.hitTest(result, position: position),
    );
  }
}

/// Round icon button with a 48 dp touch target.
class BmIconButton extends StatelessWidget {
  const BmIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Filled buttons sit on photos: a glass disc keeps the icon legible.
  final bool filled;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    return Pressable(
      onTap: onPressed,
      tooltip: tooltip,
      semanticLabel: tooltip,
      shape: const CircleBorder(),
      pressedScale: 0.92,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? c.surfaceCard.withValues(alpha: 0.9) : Colors.transparent,
              boxShadow: filled ? BmShadow.level1(c) : null,
            ),
            child: Padding(
              padding: const EdgeInsets.all(BmSpace.x2),
              child: Icon(icon, size: 22, color: color ?? c.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

/// Inline text link (terms, resend code, "see all").
class BmLink extends StatelessWidget {
  const BmLink({super.key, required this.label, required this.onTap, this.style});

  final String label;
  final VoidCallback? onTap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    return Pressable(
      onTap: onTap,
      shape: BmShape.rounded(8),
      // At least 48 dp to touch, however short the word is.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: kBmMinTouch, minHeight: kBmMinTouch),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: BmSpace.x1),
            child: Text(
              label,
              style: (style ?? BmType.label13).copyWith(
                color: onTap == null ? c.textSecondary : c.link,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
