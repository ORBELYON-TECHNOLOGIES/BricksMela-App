import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blurhash/flutter_blurhash.dart';

import '../tokens/colors.dart';
import '../tokens/foundations.dart';
import '../tokens/theme.dart';

/// Tells the photos below it how large they are shown, so each is decoded at
/// its display size and no larger (SRS 28.2). Lists and rails set this once
/// for all their cards.
class BmPhotoSize extends InheritedWidget {
  const BmPhotoSize({super.key, required this.size, required super.child});

  /// The box a photo fills, in logical pixels.
  final Size size;

  static Size? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<BmPhotoSize>()?.size;

  @override
  bool updateShouldNotify(BmPhotoSize oldWidget) => size != oldWidget.size;
}

/// A listing photo with the image pipeline of SRS 26.5: the blur-hash
/// placeholder in the photo's own colours, then a 250 ms fade to the
/// thumbnail when there is one, then to the sharp image. Never a grey box or
/// a layout jump. Images are decoded at display size.
class BmPhoto extends StatelessWidget {
  const BmPhoto({
    super.key,
    this.url,
    this.thumbUrl,
    this.blurHash,
    this.radius = BmRadius.photo,
    this.semanticLabel,
    this.persist = false,
  });

  /// CDN URL (cover) or short-lived signed URL (other photos).
  final String? url;

  /// The 400 px thumbnail (about 15 KB), shown until [url] has loaded.
  final String? thumbUrl;
  final String? blurHash;
  final double radius;
  final String? semanticLabel;

  /// Keeps the file on the phone, so it shows instantly next time and
  /// offline. Only for the public cover photo (part of the free preview):
  /// unlocked photos have short-lived signed URLs and stay in memory only.
  final bool persist;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final hash = blurHash;
    final Widget blur = hash != null && hash.length >= 6
        ? BlurHash(hash: hash, imageFit: BoxFit.cover, duration: Duration.zero)
        : DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.shimmerHighlight, c.shimmerBase],
              ),
            ),
            child: Center(child: Icon(Icons.cottage_outlined, color: c.goldOrnament, size: 32)),
          );
    final fade = BmMotion.of(context, BmMotion.imageFade);
    final thumb = thumbUrl;
    final Widget placeholder = thumb == null || thumb == url
        ? blur
        : Stack(fit: StackFit.expand, children: [blur, _fadeIn(thumb, fade, null)]);
    final source = url;
    final Widget content;
    if (source == null) {
      content = placeholder;
    } else {
      final decodeWidth = _decodeWidth(context);
      content = persist
          ? CachedNetworkImage(
              imageUrl: source,
              fit: BoxFit.cover,
              memCacheWidth: decodeWidth,
              fadeInDuration: fade,
              fadeOutDuration: Duration.zero,
              placeholderFadeInDuration: Duration.zero,
              placeholder: (context, url) => placeholder,
              // A failed load keeps the placeholder; never a broken-image box.
              errorWidget: (context, url, error) => placeholder,
            )
          : Stack(fit: StackFit.expand, children: [placeholder, _fadeIn(source, fade, decodeWidth)]);
    }
    return Semantics(
      image: true,
      label: semanticLabel,
      child: ClipRRect(borderRadius: BorderRadius.circular(radius), child: content),
    );
  }

  /// A network image that fades in over what is beneath it; a failed load
  /// leaves what is beneath, never a broken-image box.
  static Widget _fadeIn(String url, Duration fade, int? decodeWidth) => Image.network(
    url,
    fit: BoxFit.cover,
    cacheWidth: decodeWidth,
    gaplessPlayback: true,
    excludeFromSemantics: true,
    frameBuilder: (context, child, frame, sync) =>
        sync ? child : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: fade, child: child),
    errorBuilder: (context, error, stack) => const SizedBox.shrink(),
  );

  /// Pixels to decode: the width that fills the photo's box when cropped to
  /// cover it. A size hint ([BmPhotoSize]) is used rather than LayoutBuilder
  /// so the photo works inside rows that measure their natural height.
  int _decodeWidth(BuildContext context) {
    final box = BmPhotoSize.maybeOf(context) ?? Size(MediaQuery.sizeOf(context).shortestSide, 0);
    // A landscape photo in a taller box is cropped at the sides, so it must
    // be decoded wide enough to fill the box's height.
    final logical = math.max(box.width, box.height * _widestPhotoRatio);
    return (logical * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1, _maxDecodeWidth);
  }

  /// Photos are stored at 1600 px on the long side at most (SRS 5.6).
  static const int _maxDecodeWidth = 1600;
  static const double _widestPhotoRatio = 16 / 9;
}

/// The elegant '+N photos' tile shown to free users. Locked photos are never
/// sent to the phone, not even blurred (BR-10), so this is a pure label.
class LockedPhotosTile extends StatelessWidget {
  const LockedPhotosTile({super.key, required this.label, required this.caption, this.onTap});

  final String label;
  final String caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    return Semantics(
      button: onTap != null,
      label: '$label. $caption',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: ShapeDecoration(
            gradient: BmColors.royalGradient,
            shape: BmShape.rounded(BmRadius.photo, side: BorderSide(color: c.goldOrnament.withValues(alpha: 0.6))),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: BmShape.rounded(BmRadius.photo),
            child: Padding(
              padding: const EdgeInsets.all(BmSpace.x3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_outline_rounded, color: BmColors.lightGold, size: 26),
                  const SizedBox(height: BmSpace.x2),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: BmType.headline17.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    caption,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: BmType.label12.copyWith(color: BmColors.lightGold),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Initials avatar in the BricksMela premium frame: brand gradient with a gold
/// ring. There are no profile photos anywhere in the product (AUTH-07).
class BmAvatar extends StatelessWidget {
  const BmAvatar({super.key, required this.initials, this.size = 44});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.05),
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: BmColors.champagneGradient),
        child: DecoratedBox(
          decoration: const BoxDecoration(shape: BoxShape.circle, gradient: BmColors.royalGradient),
          child: Center(
            child: Text(
              initials,
              textScaler: TextScaler.noScaling,
              style: BmType.headline17.copyWith(color: Colors.white, fontSize: size * 0.36, height: 1),
            ),
          ),
        ),
      ),
    );
  }
}

/// The BricksMela mark: house 'B', orange roof and map pin, drawn from the
/// brand-kit vector paths so it stays crisp at any size.
///
/// [progress] 0..1 drives the logo reveal (SRS 27.4): the B builds itself, the
/// roof settles, the pin drops with a soft bounce. At 1 it is the static mark.
class BmLogoMark extends StatelessWidget {
  const BmLogoMark({super.key, this.size = 96, this.progress = 1, this.onDark});

  final double size;
  final double progress;

  /// Forces the light-on-dark variant, for use on the Royal gradient in
  /// either theme. Defaults to the theme's brightness.
  final bool? onDark;

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _LogoPainter(progress: progress, dark: dark),
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.progress, required this.dark});

  final double progress;
  final bool dark;

  static final Path _b = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(50, 86)
    ..lineTo(124, 86)
    ..quadraticBezierTo(152, 86, 152, 111)
    ..quadraticBezierTo(152, 123, 142, 129)
    ..quadraticBezierTo(162, 137, 162, 157)
    ..quadraticBezierTo(162, 184, 132, 184)
    ..lineTo(50, 184)
    ..close()
    ..moveTo(74, 104)
    ..lineTo(118, 104)
    ..quadraticBezierTo(128, 104, 128, 113)
    ..quadraticBezierTo(128, 122, 118, 122)
    ..lineTo(74, 122)
    ..close()
    ..moveTo(74, 146)
    ..lineTo(128, 146)
    ..quadraticBezierTo(138, 146, 138, 157)
    ..quadraticBezierTo(138, 168, 128, 168)
    ..lineTo(74, 168)
    ..close();

  static final Path _roof = Path()
    ..moveTo(26, 90)
    ..lineTo(100, 28)
    ..lineTo(174, 90);

  static final Path _pin = Path()
    ..moveTo(140, 66.75)
    ..cubicTo(133.25, 56.25, 125, 47.25, 125, 36)
    ..arcToPoint(const Offset(155, 36), radius: const Radius.circular(15), largeArc: true)
    ..cubicTo(155, 47.25, 146.75, 56.25, 140, 66.75)
    ..close();

  double _phase(double start, double end) => ((progress - start) / (end - start)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200);

    // 1. The B builds itself from the ground up.
    final build = Curves.easeOutCubic.transform(_phase(0, 0.5));
    if (build > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(40, 190 - 110 * build, 172, 196));
      canvas.drawPath(
        _b.shift(const Offset(4, 5)),
        Paint()..color = dark ? const Color(0xFF0B1650) : const Color(0xFF050B26),
      );
      canvas.drawPath(
        _b,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [Color(0xFF8FB0FF), Color(0xFF4A72F0), Color(0xFF2546C8)]
                : const [Color(0xFF3D63CC), Color(0xFF1A3790), Color(0xFF0A1A4F)],
            stops: const [0, 0.45, 1],
          ).createShader(const Rect.fromLTRB(50, 86, 162, 184)),
      );
      canvas.restore();
    }

    // 2. The roof settles onto it.
    final settle = Curves.easeOutBack.transform(_phase(0.35, 0.75));
    if (settle > 0) {
      canvas.save();
      canvas.translate(0, -26 * (1 - settle));
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final opacity = _phase(0.35, 0.5);
      canvas.drawPath(
        _roof.shift(const Offset(3, 4)),
        stroke..color = const Color(0xFF8A2A0B).withValues(alpha: opacity),
      );
      canvas.drawPath(
        _roof,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 17
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..shader = LinearGradient(
            colors: [
              const Color(0xFFFFC24D).withValues(alpha: opacity),
              const Color(0xFFFF8A1F).withValues(alpha: opacity),
              const Color(0xFFE8461E).withValues(alpha: opacity),
            ],
            stops: const [0, 0.45, 1],
          ).createShader(const Rect.fromLTRB(20, 20, 190, 110)),
      );
      canvas.drawLine(
        const Offset(40, 86),
        const Offset(100, 37),
        Paint()
          ..color = const Color(0xFFFFF3D6).withValues(alpha: 0.75 * opacity)
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.restore();
    }

    // 3. The pin drops with a soft bounce.
    final drop = Curves.bounceOut.transform(_phase(0.6, 1));
    final pinOpacity = _phase(0.6, 0.7);
    if (pinOpacity > 0) {
      canvas.save();
      canvas.translate(0, -40 * (1 - drop));
      canvas.drawPath(
        _pin,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [const Color(0xFF8FB0FF), const Color(0xFF4A72F0), const Color(0xFF2546C8)]
                : [const Color(0xFF3D63CC), const Color(0xFF1A3790), const Color(0xFF0A1A4F)],
          ).createShader(const Rect.fromLTRB(124, 22, 156, 66))
          ..color = Colors.white.withValues(alpha: pinOpacity),
      );
      canvas.drawCircle(const Offset(140, 36), 8.2, Paint()..color = Colors.white.withValues(alpha: pinOpacity));
      canvas.drawCircle(
        const Offset(140, 36),
        5.6,
        Paint()..color = BmColors.sunsetOrange.withValues(alpha: pinOpacity),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => oldDelegate.progress != progress || oldDelegate.dark != dark;
}

/// 'Powered by ORBELYON TECHNOLOGIES' endorsement from the brand kit.
class PoweredByOrbelyon extends StatelessWidget {
  const PoweredByOrbelyon({super.key, this.width = 200, this.semanticLabel});

  final double width;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      dark ? 'assets/brand/powered_by_dark.png' : 'assets/brand/powered_by_light.png',
      package: 'bm_design',
      width: width,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
