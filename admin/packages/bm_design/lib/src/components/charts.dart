import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/foundations.dart';
import '../tokens/theme.dart';
import 'data_display.dart';

/// Smooth area line chart for the analytics dashboard. Draws itself in over
/// the standard duration; under reduced motion it appears at once.
class BmLineChart extends StatelessWidget {
  const BmLineChart({
    super.key,
    required this.values,
    required this.semanticLabel,
    this.height = 160,
    this.startLabel,
    this.endLabel,
    this.color,
  });

  final List<num> values;
  final String semanticLabel;
  final double height;
  final String? startLabel;
  final String? endLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final lineColor = color ?? c.brandPrimary;
    return Semantics(
      label: semanticLabel,
      image: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: height,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: BmMotion.of(context, BmMotion.hero),
              curve: BmMotion.emphasized,
              builder: (context, t, _) => RepaintBoundary(
                child: CustomPaint(
                  painter: _LinePainter(values: values, progress: t, line: lineColor, grid: c.hairline),
                ),
              ),
            ),
          ),
          if (startLabel != null || endLabel != null)
            Padding(
              padding: const EdgeInsets.only(top: BmSpace.x2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(startLabel ?? '', style: context.text.labelMedium),
                  Text(endLabel ?? '', style: context.text.labelMedium),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({required this.values, required this.progress, required this.line, required this.grid});

  final List<num> values;
  final double progress;
  final Color line;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    if (values.length < 2) return;
    // fold, not reduce(math.max): the list may be a List<int> at run time.
    final maxV = values.fold<double>(1, (m, v) => math.max(m, v.toDouble()));
    final dx = size.width / (values.length - 1);
    Offset point(int i) => Offset(dx * i, size.height - (values[i] / maxV) * size.height * 0.9 * progress - 2);

    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      final prev = point(i - 1);
      final cur = point(i);
      final midX = (prev.dx + cur.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, cur.dy, cur.dx, cur.dy);
    }
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [line.withValues(alpha: 0.26), line.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    final last = point(values.length - 1);
    canvas.drawCircle(last, 5, Paint()..color = line);
    canvas.drawCircle(last, 2.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.values != values || oldDelegate.line != line;
}

/// One bar of a [BmBarChart].
@immutable
class BmBarDatum {
  const BmBarDatum({required this.label, required this.value, this.valueLabel});

  final String label;
  final num value;
  final String? valueLabel;
}

/// Horizontal bar list: readable at any width and at large text sizes.
class BmBarChart extends StatelessWidget {
  const BmBarChart({super.key, required this.data, this.color});

  final List<BmBarDatum> data;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final maxV = data.fold<double>(1, (m, d) => math.max(m, d.value.toDouble()));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final d in data)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          d.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodyMedium,
                        ),
                      ),
                      Text(d.valueLabel ?? '${d.value}', style: BmType.label13.copyWith(color: c.textPrimary)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // One bar implementation for the whole design system.
                  BmProgressBar(
                    value: d.value / maxV,
                    gradient: color == null ? null : LinearGradient(colors: [color!, color!]),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
