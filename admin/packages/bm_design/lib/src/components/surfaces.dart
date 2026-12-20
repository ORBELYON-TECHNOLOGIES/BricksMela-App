import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/foundations.dart';
import '../tokens/theme.dart';
import 'buttons.dart';
import 'feedback.dart';

/// Card surface: radius 20, hairline border, one soft warm shadow.
/// [premium] swaps the hairline for gold at 20% (plan and unlock cards).
class BmCard extends StatelessWidget {
  const BmCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(BmSpace.x4),
    this.premium = false,
    this.elevated = true,
    this.color,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool premium;
  final bool elevated;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final shape = BmShape.card(side: BorderSide(color: premium ? c.goldOrnament.withValues(alpha: 0.45) : c.hairline));
    final decoration = ShapeDecoration(
      color: color ?? c.surfaceCard,
      shape: shape,
      shadows: elevated ? BmShadow.level1(c) : null,
    );
    final body = Padding(padding: padding, child: child);
    if (onTap == null) return DecoratedBox(decoration: decoration, child: body);
    return Pressable(onTap: onTap, shape: shape, decoration: decoration, semanticLabel: semanticLabel, child: body);
  }
}

/// Frosted glass for the top bar, bottom navigation and sticky price bar.
/// Blur strength adapts to the device (SRS 27.5).
class GlassBar extends StatelessWidget {
  const GlassBar({super.key, required this.child, this.borderTop = false, this.borderBottom = false});

  final Widget child;
  final bool borderTop;
  final bool borderBottom;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    return ListenableBuilder(
      listenable: BmPerformance.instance,
      builder: (context, _) {
        final sigma = BmPerformance.instance.blurSigma(18);
        final surface = DecoratedBox(
          decoration: BoxDecoration(
            color: sigma == 0 ? c.surfaceBase.withValues(alpha: 0.97) : c.surfaceGlass,
            border: Border(
              top: borderTop ? BorderSide(color: c.hairline) : BorderSide.none,
              bottom: borderBottom ? BorderSide(color: c.hairline) : BorderSide.none,
            ),
          ),
          child: child,
        );
        if (sigma == 0) return surface;
        return ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: surface,
          ),
        );
      },
    );
  }
}

/// Inline message: information, success, warning or error. Never a jarring popup.
class BmBanner extends StatelessWidget {
  const BmBanner({super.key, required this.message, this.tone = BmTone.info, this.icon, this.action, this.title});

  final String message;
  final String? title;
  final BmTone tone;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final color = tone.resolve(c);
    return Semantics(
      container: true,
      liveRegion: tone == BmTone.error,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: color.withValues(alpha: 0.09),
          shape: BmShape.rounded(BmRadius.button, side: BorderSide(color: color.withValues(alpha: 0.28))),
        ),
        child: Padding(
          padding: const EdgeInsets.all(BmSpace.x3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon ?? _defaultIcon, size: 20, color: color),
              const SizedBox(width: BmSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(title!, style: context.text.titleSmall?.copyWith(color: c.textPrimary)),
                      ),
                    Text(message, style: context.text.bodyMedium),
                    if (action != null)
                      Padding(
                        padding: const EdgeInsets.only(top: BmSpace.x1),
                        child: action,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData get _defaultIcon => switch (tone) {
    BmTone.success => Icons.check_circle_outline_rounded,
    BmTone.warning => Icons.error_outline_rounded,
    BmTone.error => Icons.report_gmailerrorred_rounded,
    BmTone.gold => Icons.workspace_premium_outlined,
    _ => Icons.info_outline_rounded,
  };
}

/// Sheets (filters, sort, Tag, OTP). A bottom sheet with a drag handle on
/// phones; a centred dialog on tablets and the web panel.
/// Disposes [owned] when it leaves the tree: for a sheet, when its route is
/// removed after the closing animation.
class _Owned extends StatefulWidget {
  const _Owned({required this.owned, required this.child});

  final List<ChangeNotifier> owned;
  final Widget child;

  @override
  State<_Owned> createState() => _OwnedState();
}

class _OwnedState extends State<_Owned> {
  @override
  void dispose() {
    for (final n in widget.owned) {
      n.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

abstract final class BmSheet {
  /// [owned] are the sheet's controllers (text fields, drafts): they are
  /// disposed when the sheet's route is removed, after its closing
  /// animation, never while its fields can still rebuild.
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    String? title,
    WidgetBuilder? footer,
    bool isDismissible = true,
    double maxWidth = 560,
    List<ChangeNotifier> owned = const [],
  }) {
    Widget frame(BuildContext ctx, {required bool asDialog}) {
      final insets = MediaQuery.viewInsetsOf(ctx);
      final maxHeight = MediaQuery.sizeOf(ctx).height * (asDialog ? 0.86 : 0.92) - insets.bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: asDialog ? 0 : insets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight.clamp(240, double.infinity)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(BmSpace.page, asDialog ? BmSpace.x4 : 0, BmSpace.x2, BmSpace.x2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(header: true, child: Text(title, style: ctx.text.titleLarge)),
                      ),
                      BmIconButton(
                        icon: Icons.close_rounded,
                        tooltip: MaterialLocalizations.of(ctx).closeButtonTooltip,
                        onPressed: () => Navigator.of(ctx).maybePop(),
                      ),
                    ],
                  ),
                ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(BmSpace.page, 0, BmSpace.page, BmSpace.x4),
                  child: builder(ctx),
                ),
              ),
              if (footer != null)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: ctx.bm.hairline)),
                  ),
                  child: SafeArea(
                    top: false,
                    minimum: const EdgeInsets.fromLTRB(BmSpace.page, BmSpace.x3, BmSpace.page, BmSpace.x3),
                    child: footer(ctx),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (BmBreakpoints.of(context) == BmWindow.compact) {
      return showModalBottomSheet<T>(
        context: context,
        // Above the whole app, so a shell's navigation bar never covers the
        // sheet's buttons.
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        isDismissible: isDismissible,
        enableDrag: isDismissible,
        builder: (ctx) => _Owned(owned: owned, child: frame(ctx, asDialog: false)),
      );
    }
    return showDialog<T>(
      context: context,
      barrierDismissible: isDismissible,
      builder: (ctx) => _Owned(
        owned: owned,
        child: Dialog(
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.all(BmSpace.x6),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: frame(ctx, asDialog: true),
          ),
        ),
      ),
    );
  }

  /// Confirmation for destructive or irreversible actions. Resolves to true
  /// only when the user explicitly confirms.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required String cancelLabel,
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actionsPadding: const EdgeInsets.fromLTRB(BmSpace.x4, 0, BmSpace.x4, BmSpace.x4),
        actions: [
          BmButton(
            label: cancelLabel,
            variant: BmButtonVariant.ghost,
            size: BmButtonSize.medium,
            expand: false,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          BmButton(
            label: confirmLabel,
            variant: destructive ? BmButtonVariant.danger : BmButtonVariant.secondary,
            size: BmButtonSize.medium,
            expand: false,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

/// Short, calm confirmation or error message at the bottom of the screen.
abstract final class BmToast {
  static void show(BuildContext context, String message, {BmTone tone = BmTone.neutral}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) showOn(messenger, message, tone: tone);
  }

  /// For callers above any page (app-wide notices), holding the messenger.
  static void showOn(ScaffoldMessengerState messenger, String message, {BmTone tone = BmTone.neutral}) {
    final icon = switch (tone) {
      BmTone.success => Icons.check_circle_rounded,
      BmTone.error => Icons.error_rounded,
      BmTone.warning => Icons.warning_amber_rounded,
      _ => null,
    };
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          content: Row(
            children: [
              if (icon != null) ...[Icon(icon, color: BmColors.lightGold, size: 20), const SizedBox(width: BmSpace.x3)],
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}
