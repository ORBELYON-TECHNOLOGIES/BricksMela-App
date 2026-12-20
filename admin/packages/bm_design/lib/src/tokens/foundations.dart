import 'package:flutter/material.dart';

import 'colors.dart';

/// 4-point spacing grid (SRS 26.4).
abstract final class BmSpace {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x12 = 48;

  /// Horizontal page gutter.
  static const double page = 20;
}

/// Smallest touch target (Android's 48 dp guideline, above the 24 dp of
/// WCAG 2.2 AA). A control drawn smaller keeps this much room to be touched.
const double kBmMinTouch = 48;

/// Corner radii (SRS 26.4).
abstract final class BmRadius {
  static const double chip = 12;
  static const double button = 16;
  static const double photo = 16;
  static const double card = 20;
  static const double sheet = 28;
  static const double pill = 999;
}

/// Continuous ("squircle") shapes for a softer, premium outline.
abstract final class BmShape {
  static ShapeBorder rounded(double radius, {BorderSide side = BorderSide.none}) =>
      RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius), side: side);

  static ShapeBorder card({BorderSide side = BorderSide.none}) => rounded(BmRadius.card, side: side);
  static ShapeBorder button({BorderSide side = BorderSide.none}) => rounded(BmRadius.button, side: side);
  static ShapeBorder chip({BorderSide side = BorderSide.none}) => rounded(BmRadius.chip, side: side);
}

/// Two soft, warm-tinted shadow levels (SRS 26.4).
abstract final class BmShadow {
  static List<BoxShadow> level1(BmColors c) => [
    BoxShadow(
      color: c.shadow.withValues(alpha: c.shadow.a * 0.6),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> level2(BmColors c) => [
    BoxShadow(color: c.shadow, blurRadius: 28, offset: const Offset(0, 12)),
    BoxShadow(
      color: c.shadow.withValues(alpha: c.shadow.a * 0.4),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];
}

/// Motion values (SRS 27.2). Durations collapse to fades under reduced motion.
abstract final class BmMotion {
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration hero = Duration(milliseconds: 420);
  static const Duration imageFade = Duration(milliseconds: 250);
  static const Duration staggerStep = Duration(milliseconds: 30);
  static const int staggerMaxItems = 8;

  /// The error shake of a text field.
  static const Duration shake = Duration(milliseconds: 320);

  /// One pass of the loading shimmer across a skeleton.
  static const Duration shimmer = Duration(milliseconds: 1400);

  /// One sweep of the champagne sheen across a gold badge or card.
  static const Duration sheen = Duration(milliseconds: 1200);

  /// The logo building itself once on the welcome screen.
  static const Duration intro = Duration(milliseconds: 1100);

  static const Curve microCurve = Curves.easeOut;
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1);
  static const Curve emphasized = Cubic(0.2, 0, 0, 1);

  static bool reduced(BuildContext context) => MediaQuery.disableAnimationsOf(context);

  /// Duration to use for [base], honouring the phone's reduced-motion setting.
  static Duration of(BuildContext context, Duration base) => reduced(context) ? Duration.zero : base;
}

/// Layout breakpoints. The phone is the primary canvas; tablets, the web panel
/// and large screens adapt from the same widgets.
enum BmWindow { compact, medium, expanded }

abstract final class BmBreakpoints {
  static const double medium = 600;
  static const double expanded = 1024;

  /// Reading width for forms, sheets and detail pages on wide windows.
  static const double contentMax = 640;
  static const double wideContentMax = 1120;

  static BmWindow of(BuildContext context) => forWidth(MediaQuery.sizeOf(context).width);

  static BmWindow forWidth(double width) {
    if (width >= expanded) return BmWindow.expanded;
    if (width >= medium) return BmWindow.medium;
    return BmWindow.compact;
  }
}

/// Typography (SRS 26.3). Serif for display moments only; Inter everywhere else.
///
/// Every style states its own letter spacing. A style that leaves it out is
/// merged with Material's defaults (0.5 on body text, 0.15 on titles), which
/// sets Inter visibly loose; Inter is drawn to sit at zero from 14 to 16 px
/// and slightly tight above that. Labels carry the +2% the SRS asks for.
abstract final class BmType {
  static const String inter = 'packages/bm_design/Inter';
  static const String cormorant = 'packages/bm_design/CormorantGaramond';

  static const List<FontVariation> _serifSemiBold = [FontVariation('wght', 600)];
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  static const TextStyle display34 = TextStyle(
    fontFamily: cormorant,
    fontVariations: _serifSemiBold,
    fontWeight: FontWeight.w600,
    fontSize: 34,
    height: 1.2,
    letterSpacing: -0.2,
  );
  static const TextStyle display28 = TextStyle(
    fontFamily: cormorant,
    fontVariations: _serifSemiBold,
    fontWeight: FontWeight.w600,
    fontSize: 28,
    height: 1.25,
    letterSpacing: -0.1,
  );
  static const TextStyle display24 = TextStyle(
    fontFamily: cormorant,
    fontVariations: _serifSemiBold,
    fontWeight: FontWeight.w600,
    fontSize: 24,
    height: 1.3,
    letterSpacing: 0,
  );
  static const TextStyle price22 = TextStyle(
    fontFamily: inter,
    fontWeight: FontWeight.w600,
    fontSize: 22,
    height: 1.3,
    letterSpacing: -0.3,
    fontFeatures: _tabular,
  );
  static const TextStyle price18 = TextStyle(
    fontFamily: inter,
    fontWeight: FontWeight.w600,
    fontSize: 18,
    height: 1.3,
    letterSpacing: -0.2,
    fontFeatures: _tabular,
  );
  static const TextStyle headline20 = TextStyle(
    fontFamily: inter,
    fontWeight: FontWeight.w600,
    fontSize: 20,
    height: 1.3,
    letterSpacing: -0.3,
  );
  static const TextStyle headline17 = TextStyle(
    fontFamily: inter,
    fontWeight: FontWeight.w600,
    fontSize: 17,
    height: 1.3,
    letterSpacing: -0.2,
  );
  static const TextStyle body15 = TextStyle(
    fontFamily: inter,
    fontWeight: FontWeight.w400,
    fontSize: 15,
    height: 1.5,
    letterSpacing: 0,
  );
  static const TextStyle body14 = TextStyle(
    fontFamily: inter,
    fontWeight: FontWeight.w400,
    fontSize: 14,
    height: 1.5,
    letterSpacing: 0,
  );
  static const TextStyle label13 = TextStyle(
    fontFamily: inter,
    fontWeight: FontWeight.w500,
    fontSize: 13,
    height: 1.35,
    letterSpacing: 0.26,
  );
  static const TextStyle label12 = TextStyle(
    fontFamily: inter,
    fontWeight: FontWeight.w500,
    fontSize: 12,
    height: 1.35,
    letterSpacing: 0.24,
  );

  /// Text scaling for a display-size line that shares a row with something
  /// else (a name beside an avatar). Display text starts at 24 px; past 140%
  /// it stops growing, so a long word is not broken in the middle on a phone.
  /// It still ends up larger than body text at 200%.
  static TextScaler displayScaler(BuildContext context) => MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);

  static TextTheme textTheme(BmColors c) {
    TextStyle p(TextStyle s) => s.copyWith(color: c.textPrimary);
    TextStyle s2(TextStyle s) => s.copyWith(color: c.textSecondary);
    return TextTheme(
      displayLarge: p(display34),
      displayMedium: p(display28),
      displaySmall: p(display24),
      headlineLarge: p(price22),
      headlineMedium: p(price22),
      headlineSmall: p(price18),
      titleLarge: p(headline20),
      titleMedium: p(headline17),
      titleSmall: p(label13.copyWith(fontWeight: FontWeight.w600)),
      bodyLarge: p(body15),
      bodyMedium: p(body14),
      bodySmall: s2(label13.copyWith(fontWeight: FontWeight.w400, letterSpacing: 0)),
      labelLarge: p(label13),
      labelMedium: s2(label12),
      labelSmall: s2(label12),
    );
  }
}
