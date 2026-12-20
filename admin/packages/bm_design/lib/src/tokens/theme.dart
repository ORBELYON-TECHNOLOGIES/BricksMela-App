import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';
import 'foundations.dart';

/// Builds the Material theme from BricksMela tokens.
abstract final class BmTheme {
  static ThemeData light() => _build(BmColors.light, Brightness.light);
  static ThemeData dark() => _build(BmColors.dark, Brightness.dark);

  static ThemeData _build(BmColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.brandPrimary,
      onPrimary: c.onBrand,
      secondary: c.actionPrimary,
      onSecondary: c.onAction,
      tertiary: c.goldText,
      onTertiary: c.surfaceCard,
      error: c.error,
      onError: brightness == Brightness.light ? Colors.white : BmColors.royalWine,
      surface: c.surfaceCard,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      outline: c.hairline,
      outlineVariant: c.hairline,
      surfaceContainerHighest: c.surfaceSunken,
      scrim: c.scrim,
      shadow: c.shadow,
    );
    final text = BmType.textTheme(c);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(BmRadius.button),
      borderSide: BorderSide(color: c.hairline),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [c],
      scaffoldBackgroundColor: c.surfaceBase,
      canvasColor: c.surfaceBase,
      fontFamily: BmType.inter,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: DividerThemeData(color: c.hairline, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: c.textPrimary, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: c.textPrimary,
        titleTextStyle: text.titleMedium,
        systemOverlayStyle: brightness == Brightness.light
            ? SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent)
            : SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceCard,
        contentPadding: const EdgeInsets.symmetric(horizontal: BmSpace.x4, vertical: 14),
        hintStyle: text.bodyLarge?.copyWith(color: c.textSecondary),
        labelStyle: text.bodyLarge?.copyWith(color: c.textSecondary),
        floatingLabelStyle: text.labelLarge?.copyWith(color: c.link),
        helperStyle: text.bodySmall,
        errorStyle: text.bodySmall?.copyWith(color: c.error),
        errorMaxLines: 3,
        helperMaxLines: 3,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        disabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(borderSide: BorderSide(color: c.brandPrimary, width: 1.6)),
        errorBorder: fieldBorder.copyWith(borderSide: BorderSide(color: c.error)),
        focusedErrorBorder: fieldBorder.copyWith(borderSide: BorderSide(color: c.error, width: 1.6)),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.brandPrimary,
        selectionColor: c.brandPrimary.withValues(alpha: 0.22),
        selectionHandleColor: c.brandPrimary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : c.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.brandFill : c.surfaceSunken,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.transparent : c.hairline,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: c.textSecondary, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.brandFill : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(c.onBrand),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.brandPrimary,
        inactiveTrackColor: c.hairline,
        thumbColor: c.brandPrimary,
        overlayColor: c.brandPrimary.withValues(alpha: 0.12),
        trackHeight: 4,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.brandPrimary,
        linearTrackColor: c.hairline,
        circularTrackColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: brightness == Brightness.light ? BmColors.deepNavy : c.surfaceCard,
        contentTextStyle: BmType.body14.copyWith(color: BmColors.ivory),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(BmRadius.button)),
        insetPadding: const EdgeInsets.all(BmSpace.x4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(BmRadius.sheet)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surfaceCard,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: c.scrim,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(BmRadius.sheet))),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: BmColors.deepNavy, borderRadius: BorderRadius.circular(8)),
        textStyle: BmType.label12.copyWith(color: BmColors.ivory),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(c.textSecondary.withValues(alpha: 0.35)),
        radius: const Radius.circular(8),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}

extension BmThemeContext on BuildContext {
  /// BricksMela colour tokens for the active theme.
  BmColors get bm => Theme.of(this).extension<BmColors>()!;
  TextTheme get text => Theme.of(this).textTheme;
  BmWindow get window => BmBreakpoints.of(this);
}
