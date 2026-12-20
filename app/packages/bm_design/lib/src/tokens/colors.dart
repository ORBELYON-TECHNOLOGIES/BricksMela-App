import 'package:flutter/material.dart';

/// BricksMela colour tokens (SRS 26.2). The same tokens drive the public app,
/// the Super Admin app and the web panel, in light and dark.
@immutable
class BmColors extends ThemeExtension<BmColors> {
  const BmColors({
    required this.surfaceBase,
    required this.surfaceCard,
    required this.surfaceGlass,
    required this.surfaceSunken,
    required this.textPrimary,
    required this.textSecondary,
    required this.brandPrimary,
    required this.brandFill,
    required this.onBrand,
    required this.link,
    required this.actionPrimary,
    required this.actionPressed,
    required this.onAction,
    required this.goldOrnament,
    required this.goldText,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.hairline,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.scrim,
    required this.shadow,
  });

  final Color surfaceBase;
  final Color surfaceCard;
  final Color surfaceGlass;
  final Color surfaceSunken;
  final Color textPrimary;
  final Color textSecondary;

  /// Brand accent for icons, rules, focus rings and large display text. In the
  /// dark theme it is 4.4:1 on the wine base (SRS 26.2: icons and large text
  /// only), so body-size brand text uses [link] and filled controls use
  /// [brandFill].
  final Color brandPrimary;

  /// Background of filled brand controls (selected chip, secondary button,
  /// switch, checkbox). [onBrand] on it is at least 4.5:1 in both themes and
  /// it stands 3:1 clear of the card behind it.
  final Color brandFill;
  final Color onBrand;

  /// Brand-coloured text at any size: links, outline and ghost button labels,
  /// the selected navigation label.
  final Color link;
  final Color actionPrimary;
  final Color actionPressed;
  final Color onAction;

  /// Decoration only: never text or essential icons (2.2:1 on ivory).
  final Color goldOrnament;
  final Color goldText;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;
  final Color hairline;
  final Color shimmerBase;
  final Color shimmerHighlight;
  final Color scrim;
  final Color shadow;

  // Brand constants shared by both themes.
  static const Color deepNavy = Color(0xFF0A1A4F);
  static const Color royalNavy = Color(0xFF1A3790);
  static const Color royalBlue = Color(0xFF2B4FC4);
  static const Color brightBlue = Color(0xFF4A72F0);
  static const Color sunsetOrange = Color(0xFFFF8A1F);
  static const Color amber = Color(0xFFFFB13B);
  static const Color ember = Color(0xFFE8461E);
  static const Color champagne = Color(0xFFC9A45C);
  static const Color lightGold = Color(0xFFE6CF9A);
  static const Color antiqueGold = Color(0xFF8A6A2E);
  static const Color ivory = Color(0xFFFFF8EC);
  static const Color royalWine = Color(0xFF2A0712);
  static const Color wineRaised = Color(0xFF3B1520);

  /// Royal: hero areas, splash, premium headers.
  static const LinearGradient royalGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [deepNavy, royalNavy, royalBlue],
  );

  /// Sunset: primary action buttons and the Unlock card.
  static const LinearGradient sunsetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [amber, sunsetOrange, ember],
    stops: [0, 0.55, 1],
  );

  /// Champagne: plan badges, Featured label, avatar ring.
  static const LinearGradient champagneGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [lightGold, champagne, lightGold],
  );

  static const BmColors light = BmColors(
    surfaceBase: ivory,
    surfaceCard: Color(0xFFFFFFFF),
    surfaceGlass: Color(0xB8FFFFFF),
    surfaceSunken: Color(0xFFF7EEDD),
    textPrimary: deepNavy,
    textSecondary: Color(0xFF4B5563),
    brandPrimary: royalNavy,
    brandFill: royalNavy,
    onBrand: Color(0xFFFFFFFF),
    link: royalNavy,
    actionPrimary: sunsetOrange,
    actionPressed: ember,
    onAction: deepNavy,
    goldOrnament: champagne,
    goldText: antiqueGold,
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    error: Color(0xFFB42318),
    info: royalNavy,
    hairline: Color(0x1F0A1A4F),
    shimmerBase: Color(0xFFF3E9D6),
    shimmerHighlight: Color(0xFFFFFBF3),
    scrim: Color(0x730A1A4F),
    shadow: Color(0x1F5A3A12),
  );

  static const BmColors dark = BmColors(
    surfaceBase: royalWine,
    surfaceCard: wineRaised,
    surfaceGlass: Color(0xA32A0712),
    surfaceSunken: Color(0xFF21050E),
    textPrimary: Color(0xFFF5EEE6),
    textSecondary: Color(0xFFC9B8BD),
    brandPrimary: brightBlue,
    brandFill: Color(0xFF3F66E6),
    onBrand: Color(0xFFFFFFFF),
    link: Color(0xFF8FA6FF),
    actionPrimary: sunsetOrange,
    actionPressed: ember,
    onAction: deepNavy,
    goldOrnament: champagne,
    goldText: lightGold,
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFF87171),
    info: Color(0xFF8FA6FF),
    hairline: Color(0x29F5EEE6),
    shimmerBase: Color(0xFF3B1520),
    shimmerHighlight: Color(0xFF52222F),
    scrim: Color(0x99000000),
    shadow: Color(0x66000000),
  );

  @override
  BmColors copyWith() => this;

  @override
  BmColors lerp(ThemeExtension<BmColors>? other, double t) {
    if (other is! BmColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return BmColors(
      surfaceBase: mix(surfaceBase, other.surfaceBase),
      surfaceCard: mix(surfaceCard, other.surfaceCard),
      surfaceGlass: mix(surfaceGlass, other.surfaceGlass),
      surfaceSunken: mix(surfaceSunken, other.surfaceSunken),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      brandPrimary: mix(brandPrimary, other.brandPrimary),
      brandFill: mix(brandFill, other.brandFill),
      onBrand: mix(onBrand, other.onBrand),
      link: mix(link, other.link),
      actionPrimary: mix(actionPrimary, other.actionPrimary),
      actionPressed: mix(actionPressed, other.actionPressed),
      onAction: mix(onAction, other.onAction),
      goldOrnament: mix(goldOrnament, other.goldOrnament),
      goldText: mix(goldText, other.goldText),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      error: mix(error, other.error),
      info: mix(info, other.info),
      hairline: mix(hairline, other.hairline),
      shimmerBase: mix(shimmerBase, other.shimmerBase),
      shimmerHighlight: mix(shimmerHighlight, other.shimmerHighlight),
      scrim: mix(scrim, other.scrim),
      shadow: mix(shadow, other.shadow),
    );
  }
}

/// Semantic tone used by badges, banners and status chips.
enum BmTone { neutral, brand, success, warning, error, info, gold }

extension BmToneColor on BmTone {
  /// Accent colour of the tone: icons, borders and the tint behind a pill.
  Color resolve(BmColors c) => switch (this) {
    BmTone.neutral => c.textSecondary,
    BmTone.brand => c.brandPrimary,
    BmTone.success => c.success,
    BmTone.warning => c.warning,
    BmTone.error => c.error,
    BmTone.info => c.info,
    BmTone.gold => c.goldText,
  };

  /// Text colour of the tone on its own tint (a badge or banner) or on any
  /// surface. The accent is pulled towards the primary text colour so small
  /// labels keep 4.5:1 even on the sunken surface; `test/contrast_test.dart`
  /// in bm_design measures every pair.
  Color text(BmColors c) => switch (this) {
    BmTone.brand || BmTone.info => Color.lerp(c.link, c.textPrimary, onTintBlend)!,
    _ => Color.lerp(resolve(c), c.textPrimary, onTintBlend)!,
  };

  static const double onTintBlend = 0.3;
}
