import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../tokens/foundations.dart';
import '../tokens/theme.dart';

/// Subtle haptics (SRS 27.5): save, filter select, sheet snap, unlock success,
/// listing submitted. Never on every tap. Honours the in-app setting; the
/// phone's own haptic setting is applied by the platform.
abstract final class BmHaptics {
  static bool enabled = true;

  static void light() {
    if (enabled) HapticFeedback.lightImpact();
  }

  static void selection() {
    if (enabled) HapticFeedback.selectionClick();
  }

  static void success() {
    if (enabled) HapticFeedback.mediumImpact();
  }
}

/// Adaptive quality (SRS 27.5): measures real frame times and, on phones that
/// cannot hold the frame budget, turns blur and decorative motion down while
/// keeping the same design and colours.
class BmPerformance extends ChangeNotifier {
  BmPerformance._();
  static final BmPerformance instance = BmPerformance._();

  static const int _window = 120;
  static const double _jankyShare = 0.10;
  static const Duration _budget = Duration(microseconds: 16700);

  bool _started = false;
  bool _reduced = false;
  int _frames = 0;
  int _janky = 0;

  /// True once the device has shown it cannot afford blur and parallax.
  bool get reducedEffects => _reduced;

  void start() {
    if (_started) return;
    _started = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void _onTimings(List<FrameTiming> timings) {
    if (_reduced) return;
    for (final t in timings) {
      _frames++;
      if (t.totalSpan > _budget * 1.5) _janky++;
    }
    if (_frames < _window) return;
    if (_janky / _frames > _jankyShare) {
      _reduced = true;
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
      notifyListeners();
    }
    _frames = 0;
    _janky = 0;
  }

  double blurSigma(double base) => _reduced ? 0 : base;
}

/// Press feedback shared by cards, buttons and tiles: scales to 0.98 within a
/// frame and springs back. Built on [InkWell] so focus, hover, keyboard
/// activation and semantics all work on phone, tablet and the web panel.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.shape,
    this.decoration,
    this.pressedScale = 0.98,
    this.semanticLabel,
    this.tooltip,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final ShapeBorder? shape;
  final Decoration? decoration;
  final double pressedScale;
  final String? semanticLabel;
  final String? tooltip;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    Widget result = Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: widget.decoration,
        child: InkWell(
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          customBorder: widget.shape,
          onHighlightChanged: enabled ? (v) => setState(() => _pressed = v) : null,
          onFocusChange: enabled ? (v) => setState(() => _focused = v) : null,
          child: widget.child,
        ),
      ),
    );
    // Keyboard and switch-access focus gets a clear ring in the control's own
    // shape (WCAG 2.4.7). Touch never shows it.
    if (_focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional) {
      result = CustomPaint(
        foregroundPainter: _FocusRingPainter(
          shape: widget.shape ?? const RoundedRectangleBorder(),
          color: context.bm.link,
          textDirection: Directionality.of(context),
        ),
        child: result,
      );
    }
    if (!BmMotion.reduced(context)) {
      result = AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: BmMotion.micro,
        curve: BmMotion.microCurve,
        child: result,
      );
    }
    if (widget.semanticLabel != null) {
      result = Semantics(label: widget.semanticLabel, button: enabled, child: result);
    }
    if (widget.tooltip != null) result = Tooltip(message: widget.tooltip, child: result);
    return result;
  }
}

class _FocusRingPainter extends CustomPainter {
  const _FocusRingPainter({required this.shape, required this.color, required this.textDirection});

  final ShapeBorder shape;
  final Color color;
  final TextDirection textDirection;

  static const double _width = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final path = shape.getOuterPath(Offset.zero & size, textDirection: textDirection);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _width
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_FocusRingPainter old) =>
      old.shape != shape || old.color != color || old.textDirection != textDirection;
}

/// Result cards and list items enter with a short stagger (30 ms per item,
/// first 8 items only). Under reduced motion the child is shown at once.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: BmMotion.standard);
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: BmMotion.emphasizedDecelerate);

  @override
  void initState() {
    super.initState();
    final step = widget.index.clamp(0, BmMotion.staggerMaxItems);
    if (widget.index >= BmMotion.staggerMaxItems) {
      _controller.value = 1;
    } else {
      Future<void>.delayed(BmMotion.staggerStep * step, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (BmMotion.reduced(context)) return widget.child;
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(_curve),
        child: widget.child,
      ),
    );
  }
}

/// Champagne sheen: a narrow moving highlight reserved for premium moments
/// (unlock reveal, Featured label, plan badges). Off under reduced motion and
/// on devices where adaptive quality has reduced effects.
///
/// The highlight sweeps once and then rests. Between sweeps nothing ticks or
/// repaints, so a visible badge costs no battery while the screen is still.
class ChampagneSheen extends StatefulWidget {
  const ChampagneSheen({
    super.key,
    required this.child,
    this.repeat = true,
    this.sweep = BmMotion.sheen,
    this.rest = const Duration(seconds: 6),
  });

  final Widget child;
  final bool repeat;

  /// How long one pass of the highlight takes.
  final Duration sweep;

  /// The pause before the next pass, when [repeat] is true.
  final Duration rest;

  @override
  State<ChampagneSheen> createState() => _ChampagneSheenState();
}

class _ChampagneSheenState extends State<ChampagneSheen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.sweep);
  Timer? _rest;

  @override
  void initState() {
    super.initState();
    BmPerformance.instance.addListener(_sync);
    _controller.addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !widget.repeat) return;
    _rest = Timer(widget.rest, () {
      if (mounted && !_off) _controller.forward(from: 0);
    });
  }

  bool get _off => BmMotion.reduced(context) || BmPerformance.instance.reducedEffects;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  /// The ticker runs only while the sheen is actually shown, so reduced
  /// motion and low-power devices do no hidden work.
  void _sync() {
    if (_off) {
      _rest?.cancel();
      _controller.stop();
    } else if (!_controller.isAnimating && !_controller.isCompleted) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _rest?.cancel();
    BmPerformance.instance.removeListener(_sync);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_off) return widget.child;
    // Its own layer: a sweep repaints the badge, never the card around it.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          // Resting: no shader, no extra layer.
          if (!_controller.isAnimating) return child!;
          final t = _controller.value * 2.4 - 0.7;
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment(-1 + t * 2 - 0.5, -0.3),
              end: Alignment(-1 + t * 2 + 0.5, 0.3),
              colors: const [Color(0x00FFFFFF), Color(0x66FFFFFF), Color(0x00FFFFFF)],
            ).createShader(rect),
            child: child,
          );
        },
      ),
    );
  }
}
