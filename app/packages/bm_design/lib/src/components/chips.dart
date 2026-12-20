import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/foundations.dart';
import '../tokens/theme.dart';
import 'feedback.dart';

/// Selectable chip (filters, quick chips, multi-select answers). Selecting
/// fills the chip, morphs a check icon in and gives a light haptic.
class BmChip extends StatelessWidget {
  const BmChip({super.key, required this.label, this.selected = false, this.onTap, this.icon, this.showCheck = true});

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool showCheck;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final fg = selected ? c.onBrand : c.textPrimary;
    final shape = BmShape.chip(side: BorderSide(color: selected ? c.brandFill : c.hairline));
    final tap = onTap == null
        ? null
        : () {
            BmHaptics.selection();
            onTap!();
          };
    // Drawn 40 dp high, touchable over 48 dp: the 4 dp above and below the
    // chip belong to it, so [BmChipWrap] adds no run spacing of its own.
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: tap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: (kBmMinTouch - _height) / 2),
          child: _chip(context, c, fg, shape, tap),
        ),
      ),
    );
  }

  static const double _height = 40;

  Widget _chip(BuildContext context, BmColors c, Color fg, ShapeBorder shape, VoidCallback? tap) {
    return Pressable(
      onTap: tap,
      shape: shape,
      pressedScale: 0.96,
      child: AnimatedContainer(
        duration: BmMotion.of(context, BmMotion.micro),
        curve: BmMotion.microCurve,
        constraints: const BoxConstraints(minHeight: _height, minWidth: kBmMinTouch),
        padding: const EdgeInsets.symmetric(horizontal: BmSpace.x3, vertical: BmSpace.x2),
        decoration: ShapeDecoration(color: selected ? c.brandFill : c.surfaceCard, shape: shape),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (selected && showCheck)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(Icons.check_rounded, size: 16, color: fg),
              )
            else if (icon != null)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(icon, size: 16, color: fg),
              ),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BmType.label13.copyWith(color: fg, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wrapping group of chips with consistent spacing. Each chip carries its own
/// 4 dp of touch room above and below, which makes the 8 dp between rows.
class BmChipWrap extends StatelessWidget {
  const BmChipWrap({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // A chip carries its own 4 dp of touch room above and below, so rows of
    // chips are already 8 dp apart. Badges and other small pills do not.
    final chips = children.any((w) => w is BmChip);
    return Wrap(
      spacing: BmSpace.x2,
      runSpacing: chips ? 0 : BmSpace.x2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }
}

/// Small status or role pill: Owner / Broker / Tenant badge, listing status,
/// 'Recently confirmed', 'WhatsApp verified'.
class BmBadge extends StatelessWidget {
  const BmBadge({super.key, required this.label, this.tone = BmTone.brand, this.icon, this.solid = false});

  final String label;
  final BmTone tone;
  final IconData? icon;

  /// Solid badges sit on photos and need their own opaque background.
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final brand = tone == BmTone.brand;
    final color = solid && brand ? c.brandFill : tone.resolve(c);
    final fg = solid ? (brand ? c.onBrand : c.surfaceCard) : tone.text(c);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: solid ? color : color.withValues(alpha: 0.11),
        shape: BmShape.rounded(8, side: solid ? BorderSide.none : BorderSide(color: color.withValues(alpha: 0.3))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: BmSpace.x2, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BmType.label12.copyWith(color: fg, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Champagne badge for premium moments: plan badges and the 'Featured' label.
/// Always visually distinct from organic content (SRS 4.7).
class BmGoldBadge extends StatelessWidget {
  const BmGoldBadge({super.key, required this.label, this.icon = Icons.workspace_premium_rounded});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ChampagneSheen(
      child: DecoratedBox(
        decoration: ShapeDecoration(gradient: BmColors.champagneGradient, shape: BmShape.rounded(8)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: BmSpace.x2, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: BmColors.deepNavy),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BmType.label12.copyWith(color: BmColors.deepNavy, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Segmented choice (one-time / auto-renew, cards / list, light / dark / system).
class BmSegmented<T> extends StatelessWidget {
  const BmSegmented({super.key, required this.options, required this.value, required this.onChanged});

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    return DecoratedBox(
      decoration: ShapeDecoration(color: c.surfaceSunken, shape: BmShape.rounded(BmRadius.button)),
      // Each segment is touchable over the control's full 48 dp height; the
      // selected pill is drawn 4 dp inside it.
      child: Row(
        children: [
          for (final entry in options.entries)
            Expanded(
              child: _segment(context, c, entry.value, entry.key == value, () {
                BmHaptics.selection();
                onChanged(entry.key);
              }),
            ),
        ],
      ),
    );
  }

  Widget _segment(BuildContext context, BmColors c, String label, bool selected, VoidCallback select) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: selected ? null : select,
      excludeSemantics: true,
      child: Pressable(
        onTap: selected ? null : select,
        shape: BmShape.rounded(BmRadius.button),
        child: Padding(
          padding: const EdgeInsets.all(BmSpace.x1),
          child: AnimatedContainer(
            duration: BmMotion.of(context, BmMotion.micro),
            constraints: const BoxConstraints(minHeight: kBmMinTouch - 2 * BmSpace.x1),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: BmSpace.x2, vertical: BmSpace.x2),
            decoration: ShapeDecoration(
              color: selected ? c.surfaceCard : Colors.transparent,
              shape: BmShape.rounded(BmRadius.chip),
              shadows: selected ? BmShadow.level1(c) : null,
            ),
            child: Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: BmType.label13.copyWith(
                color: selected ? c.textPrimary : c.textSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
