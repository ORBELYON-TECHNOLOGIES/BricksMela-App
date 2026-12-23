import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/foundations.dart';
import '../tokens/theme.dart';
import 'buttons.dart';
import 'feedback.dart';

/// Read-only star rating with the average and review count.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.size = 16, this.trailing, this.semanticLabel});

  final double rating;
  final double size;

  /// Text after the stars, e.g. '4.6 (12)'.
  final String? trailing;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              rating >= i
                  ? Icons.star_rounded
                  : rating >= i - 0.5
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
              size: size,
              color: rating >= i - 0.5 ? c.actionPrimary : c.hairline.withValues(alpha: 0.5),
            ),
          if (trailing != null) ...[
            const SizedBox(width: 6),
            Flexible(
              child: Text(trailing!, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.labelMedium),
            ),
          ],
        ],
      ),
    );
  }
}

/// Star picker for writing a review (1 to 5 stars).
class RatingInput extends StatelessWidget {
  const RatingInput({super.key, required this.value, required this.onChanged, required this.starLabel});

  final int value;
  final ValueChanged<int> onChanged;

  /// Accessible name for a star, given its position (1..5).
  final String Function(int star) starLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 1; i <= 5; i++)
          Pressable(
            onTap: () {
              BmHaptics.selection();
              onChanged(i);
            },
            shape: const CircleBorder(),
            pressedScale: 0.86,
            semanticLabel: starLabel(i),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 40,
                color: i <= value ? c.actionPrimary : c.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

/// Animated progress bar: form progress and the Listing strength meter.
class BmProgressBar extends StatelessWidget {
  const BmProgressBar({super.key, required this.value, this.height = 8, this.gradient, this.semanticLabel});

  /// 0..1.
  final double value;
  final double height;
  final Gradient? gradient;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final clamped = value.clamp(0.0, 1.0);
    return Semantics(
      label: semanticLabel,
      value: '${(clamped * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: c.hairline),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: clamped),
                duration: BmMotion.of(context, BmMotion.standard),
                curve: BmMotion.emphasizedDecelerate,
                builder: (context, v, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: v,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: gradient ?? LinearGradient(colors: [c.brandPrimary, c.brandPrimary]),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A number that rolls smoothly to its new value ('Show 248 homes').
class RollingNumber extends StatelessWidget {
  const RollingNumber({super.key, required this.value, required this.format, this.style});

  final int value;
  final String Function(int value) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.toDouble()),
      duration: BmMotion.of(context, BmMotion.standard),
      curve: BmMotion.emphasizedDecelerate,
      builder: (context, v, _) => Text(format(v.round()), style: style),
    );
  }
}

/// Label on the left, value on the right; wraps cleanly at large text sizes.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow({super.key, required this.label, required this.value, this.emphasised = false, this.valueColor});

  final String label;
  final String value;
  final bool emphasised;
  final Color? valueColor;

  /// A value this long reads as a sentence, not a figure: it goes under its
  /// label and is read from the start edge instead of a ragged end-aligned column.
  static const int _stackFrom = 36;

  @override
  Widget build(BuildContext context) {
    final valueStyle = emphasised ? BmType.price18 : BmType.body15.copyWith(fontWeight: FontWeight.w600);
    final labelStyle = context.text.bodyMedium?.copyWith(color: context.bm.textSecondary);
    if (value.length > _stackFrom || value.contains('\n')) {
      return MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(label, style: labelStyle),
              const SizedBox(height: 2),
              Text(value, style: valueStyle.copyWith(color: valueColor ?? context.bm.textPrimary)),
            ],
          ),
        ),
      );
    }
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 5, child: Text(label, style: labelStyle)),
            const SizedBox(width: BmSpace.x3),
            Expanded(
              flex: 6,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: valueStyle.copyWith(color: valueColor ?? context.bm.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton block with a warm ivory shimmer (wine in dark). Callers compose
/// these to match the final layout exactly so nothing jumps when data arrives.
class BmSkeleton extends StatefulWidget {
  const BmSkeleton({super.key, this.width, this.height = 16, this.radius = 8});

  /// Null fills the width the parent offers, as a photo or a card does.
  final double? width;
  final double height;
  final double radius;

  @override
  State<BmSkeleton> createState() => _BmSkeletonState();
}

class _BmSkeletonState extends State<BmSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: BmMotion.shimmer);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // No shimmer ticker under reduced motion: the block is drawn flat.
    BmMotion.reduced(context) ? _controller.stop() : _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final box = SizedBox(width: widget.width ?? double.infinity, height: widget.height);
    if (BmMotion.reduced(context)) {
      return ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(color: c.shimmerBase, borderRadius: BorderRadius.circular(widget.radius)),
          child: box,
        ),
      );
    }
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        child: box,
        builder: (context, child) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.6 + _controller.value * 3.2, 0),
              end: Alignment(-0.6 + _controller.value * 3.2, 0),
              colors: [c.shimmerBase, c.shimmerHighlight, c.shimmerBase],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// The artwork style of an empty or error state.
enum BmEmptyArt { search, home, heart, leads, offline, error, done, lock }

/// Empty, error and offline states: an illustration in brand colours, a clear
/// message and a next step. Never a dead end (SRS 28.1).
class BmEmptyState extends StatelessWidget {
  const BmEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.art = BmEmptyArt.home,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String message;
  final BmEmptyArt art;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final icon = switch (art) {
      BmEmptyArt.search => Icons.travel_explore_rounded,
      BmEmptyArt.home => Icons.cottage_rounded,
      BmEmptyArt.heart => Icons.favorite_rounded,
      BmEmptyArt.leads => Icons.groups_rounded,
      BmEmptyArt.offline => Icons.cloud_off_rounded,
      BmEmptyArt.error => Icons.sentiment_dissatisfied_rounded,
      BmEmptyArt.done => Icons.verified_rounded,
      BmEmptyArt.lock => Icons.lock_rounded,
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(BmSpace.x8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [c.actionPrimary.withValues(alpha: 0.22), c.actionPrimary.withValues(alpha: 0.02)],
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: BmColors.royalGradient,
                        border: Border.all(color: BmColors.champagne, width: 2),
                      ),
                      child: Icon(icon, color: BmColors.lightGold, size: 34),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: BmSpace.x6),
              Semantics(
                header: true,
                child: Text(title, textAlign: TextAlign.center, style: context.text.displaySmall),
              ),
              const SizedBox(height: BmSpace.x2),
              Text(
                message,
                textAlign: TextAlign.center,
                style: context.text.bodyLarge?.copyWith(color: c.textSecondary),
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: BmSpace.x6),
                BmButton(label: actionLabel!, onPressed: onAction),
              ],
              if (secondaryLabel != null) ...[
                const SizedBox(height: BmSpace.x2),
                BmButton(label: secondaryLabel!, onPressed: onSecondary, variant: BmButtonVariant.ghost),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A navigable row (account menu, settings, admin lists).
class BmListRow extends StatelessWidget {
  const BmListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
    this.destructive = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final color = destructive ? c.error : c.textPrimary;
    return Pressable(
      onTap: onTap,
      shape: BmShape.rounded(BmRadius.chip),
      pressedScale: 0.99,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: BmSpace.x2, horizontal: BmSpace.x1),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: BmSpace.x3)],
              if (icon != null) ...[
                Icon(icon, color: destructive ? c.error : c.brandPrimary),
                const SizedBox(width: BmSpace.x4),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: context.text.bodyLarge?.copyWith(color: color, fontWeight: FontWeight.w500),
                    ),
                    if (subtitle != null) Text(subtitle!, style: context.text.bodySmall),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: BmSpace.x2), trailing!],
              if (trailing == null && onTap != null) Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Section title with an optional trailing action.
class BmSectionHeader extends StatelessWidget {
  const BmSectionHeader({super.key, required this.title, this.actionLabel, this.onAction, this.serif = false});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool serif;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: serif ? context.text.displaySmall : context.text.titleMedium),
          ),
        ),
        if (actionLabel != null) BmLink(label: actionLabel!, onTap: onAction),
      ],
    );
  }
}

/// A headline number with a caption (dashboard overview tiles).
class BmStatTile extends StatelessWidget {
  const BmStatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.highlight = false,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData? icon;

  /// Gold highlight, used for new leads.
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      button: onTap != null,
      onTap: onTap,
      child: _StatCard(
        onTap: onTap,
        highlight: highlight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Padding(
                padding: const EdgeInsets.only(bottom: BmSpace.x2),
                child: Icon(icon, size: 20, color: highlight ? c.goldText : c.brandPrimary),
              ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: BmType.price22.copyWith(color: c.textPrimary)),
            ),
            const SizedBox(height: 2),
            Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.text.labelMedium),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.child, required this.highlight, this.onTap});

  final Widget child;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final shape = BmShape.card(side: BorderSide(color: highlight ? c.goldOrnament : c.hairline));
    final decoration = ShapeDecoration(color: c.surfaceCard, shape: shape, shadows: BmShadow.level1(c));
    final body = Padding(padding: const EdgeInsets.all(BmSpace.x4), child: child);
    return onTap == null
        ? DecoratedBox(decoration: decoration, child: body)
        : Pressable(onTap: onTap, shape: shape, decoration: decoration, child: body);
  }
}
