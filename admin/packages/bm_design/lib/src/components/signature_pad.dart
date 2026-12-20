import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/foundations.dart';

/// Holds the strokes of a drawn signature and exports them as a PNG.
class SignatureController extends ChangeNotifier {
  final List<List<Offset>> _strokes = [];
  Size _canvasSize = Size.zero;

  bool get isEmpty => _strokes.every((s) => s.length < 2);
  bool get isNotEmpty => !isEmpty;

  void _begin(Offset point) {
    _strokes.add([point]);
    notifyListeners();
  }

  void _extend(Offset point) {
    if (_strokes.isEmpty) return;
    _strokes.last.add(point);
    notifyListeners();
  }

  void clear() {
    _strokes.clear();
    notifyListeners();
  }

  /// Renders the signature on a white background (SRS 6.2) at 2x for clarity.
  /// Returns null when nothing has been drawn.
  Future<Uint8List?> toPng() async {
    if (isEmpty || _canvasSize.isEmpty) return null;
    const scale = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(scale);
    canvas.drawRect(Offset.zero & _canvasSize, Paint()..color = Colors.white);
    _paintStrokes(canvas, _strokes);
    final picture = recorder.endRecording();
    final image = await picture.toImage((_canvasSize.width * scale).round(), (_canvasSize.height * scale).round());
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
      picture.dispose();
    }
  }
}

void _paintStrokes(Canvas canvas, List<List<Offset>> strokes) {
  final paint = Paint()
    ..color = BmColors.deepNavy
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  for (final stroke in strokes) {
    if (stroke.length < 2) continue;
    final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
    for (var i = 1; i < stroke.length; i++) {
      final mid = (stroke[i - 1] + stroke[i]) / 2;
      path.quadraticBezierTo(stroke[i - 1].dx, stroke[i - 1].dy, mid.dx, mid.dy);
    }
    path.lineTo(stroke.last.dx, stroke.last.dy);
    canvas.drawPath(path, paint);
  }
}

/// The signature area: always a white canvas with a clear signing line, in
/// both themes, so the stored record looks the same as what was drawn.
class SignaturePad extends StatelessWidget {
  const SignaturePad({super.key, required this.controller, required this.hint, this.height = 200});

  final SignatureController controller;
  final String hint;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: hint,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(BmRadius.button),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              controller._canvasSize = constraints.biggest;
              bool inside(Offset p) =>
                  p.dx >= 0 && p.dy >= 0 && p.dx <= constraints.maxWidth && p.dy <= constraints.maxHeight;
              // Raw pointer events draw the stroke; the eager recogniser wins
              // the gesture arena at once so a surrounding scroll view never
              // scrolls while the user is signing.
              return Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => controller._begin(e.localPosition),
                onPointerMove: (e) {
                  if (inside(e.localPosition)) {
                    controller._extend(e.localPosition);
                  }
                },
                child: RawGestureDetector(
                  behavior: HitTestBehavior.opaque,
                  gestures: <Type, GestureRecognizerFactory>{
                    EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                      EagerGestureRecognizer.new,
                      (EagerGestureRecognizer instance) {},
                    ),
                  },
                  child: ListenableBuilder(
                    listenable: controller,
                    builder: (context, _) => CustomPaint(
                      painter: _PadPainter(List.of(controller._strokes), controller.isEmpty ? hint : null),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PadPainter extends CustomPainter {
  _PadPainter(this.strokes, this.hint);

  final List<List<Offset>> strokes;
  final String? hint;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final baseline = size.height * 0.74;
    canvas.drawLine(
      Offset(BmSpace.x6, baseline),
      Offset(size.width - BmSpace.x6, baseline),
      Paint()
        ..color = BmColors.champagne
        ..strokeWidth = 1.2,
    );
    if (hint != null) {
      final painter = TextPainter(
        text: TextSpan(
          text: hint,
          style: BmType.body14.copyWith(color: const Color(0xFF6B7280)),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 2,
        textAlign: TextAlign.center,
      )..layout(maxWidth: size.width - BmSpace.x12);
      painter.paint(canvas, Offset((size.width - painter.width) / 2, baseline + BmSpace.x2));
      painter.dispose();
    }
    _paintStrokes(canvas, strokes);
  }

  @override
  bool shouldRepaint(_PadPainter oldDelegate) => true;
}
