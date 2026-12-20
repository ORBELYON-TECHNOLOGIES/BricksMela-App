import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/foundations.dart';
import '../tokens/theme.dart';
import 'buttons.dart';
import 'feedback.dart';

/// Text field with a persistent label above it. On a validation error the
/// field shakes gently and fades to the error colour (SRS 27.3).
class BmTextField extends StatefulWidget {
  const BmTextField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.helper,
    this.errorText,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.autofillHints,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.obscure = false,
    this.enabled = true,
    this.readOnly = false,
    this.prefixIcon,
    this.prefixText,
    this.suffix,
    this.focusNode,
    this.autofocus = false,
    this.onTap,
    this.optional = false,
    this.optionalLabel,
    this.visibilityLabel,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final String? helper;
  final String? errorText;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final int? maxLength;
  final int? maxLines;
  final int? minLines;
  final bool obscure;
  final bool enabled;
  final bool readOnly;
  final IconData? prefixIcon;
  final String? prefixText;
  final Widget? suffix;
  final FocusNode? focusNode;
  final bool autofocus;
  final VoidCallback? onTap;
  final bool optional;
  final String? optionalLabel;

  /// Accessible name of the show / hide toggle on an [obscure] field.
  final String? visibilityLabel;

  @override
  State<BmTextField> createState() => _BmTextFieldState();
}

class _BmTextFieldState extends State<BmTextField> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(vsync: this, duration: BmMotion.shake);
  bool _hidden = true;

  @override
  void didUpdateWidget(BmTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.errorText != null && widget.errorText != oldWidget.errorText) _triggerShake();
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _triggerShake() {
    // Validators can run during build; start the animation after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !BmMotion.reduced(context)) _shake.forward(from: 0);
    });
  }

  String? _validate(String? value) {
    final result = widget.validator?.call(value);
    if (result != null) _triggerShake();
    return result;
  }

  /// A one-line field shows its character count only once the limit is
  /// near: an empty "0/80" under every field is noise. Long answers (several
  /// lines) always show it, because their limit shapes what the person writes.
  Widget? _counter(BuildContext context, {required int currentLength, required bool isFocused, int? maxLength}) {
    if (maxLength == null) return null;
    final singleLine = widget.obscure || widget.maxLines == 1;
    if (singleLine && currentLength * 5 < maxLength * 4) return null;
    return Text('$currentLength/$maxLength', style: context.text.bodySmall);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final field = TextFormField(
      controller: widget.controller,
      initialValue: widget.controller == null ? widget.initialValue : null,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      onTap: widget.onTap,
      validator: widget.validator == null ? null : _validate,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      inputFormatters: widget.inputFormatters,
      autofillHints: widget.autofillHints,
      maxLength: widget.maxLength,
      maxLines: widget.obscure ? 1 : widget.maxLines,
      minLines: widget.minLines,
      obscureText: widget.obscure && _hidden,
      style: context.text.bodyLarge,
      scrollPadding: const EdgeInsets.only(bottom: 120),
      buildCounter: _counter,
      decoration: InputDecoration(
        hintText: widget.hint,
        helperText: widget.helper,
        errorText: widget.errorText,
        prefixText: widget.prefixText,
        prefixStyle: context.text.bodyLarge,
        prefixIcon: widget.prefixIcon == null ? null : Icon(widget.prefixIcon, size: 20, color: c.textSecondary),
        suffixIcon: widget.obscure
            ? BmIconButton(
                icon: _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                tooltip: widget.visibilityLabel ?? widget.label,
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : widget.suffix,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Flexible(child: Text(widget.label, style: context.text.labelLarge)),
              if (widget.optional && widget.optionalLabel != null)
                Text('  ${widget.optionalLabel}', style: context.text.labelMedium),
            ],
          ),
        ),
        AnimatedBuilder(
          animation: _shake,
          child: field,
          builder: (context, child) => Transform.translate(
            offset: Offset(math.sin(_shake.value * math.pi * 4) * 6 * (1 - _shake.value), 0),
            child: child,
          ),
        ),
      ],
    );
  }
}

/// Six-digit one-time code entry. One real text field receives the input
/// (so paste and SMS / WhatsApp autofill work); six boxes display it.
class BmOtpField extends StatefulWidget {
  const BmOtpField({
    super.key,
    required this.onChanged,
    this.onCompleted,
    this.length = 6,
    this.hasError = false,
    this.enabled = true,
    this.semanticLabel,
  });

  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onCompleted;
  final int length;
  final bool hasError;
  final bool enabled;
  final String? semanticLabel;

  @override
  State<BmOtpField> createState() => BmOtpFieldState();
}

class BmOtpFieldState extends State<BmOtpField> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() => setState(() {});

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Clears the entered code (after a wrong or expired code).
  void clear() {
    _controller.clear();
    widget.onChanged('');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    final value = _controller.text;
    return Semantics(
      label: widget.semanticLabel,
      textField: true,
      child: Stack(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.length; i++)
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: AnimatedContainer(
                      duration: BmMotion.of(context, BmMotion.micro),
                      height: 56,
                      constraints: const BoxConstraints(maxWidth: 52),
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        color: c.surfaceCard,
                        shape: BmShape.rounded(
                          BmRadius.chip,
                          side: BorderSide(
                            color: widget.hasError
                                ? c.error
                                : _focus.hasFocus && i == math.min(value.length, widget.length - 1)
                                ? c.brandPrimary
                                : c.hairline,
                            width: _focus.hasFocus && i == math.min(value.length, widget.length - 1) ? 1.6 : 1,
                          ),
                        ),
                      ),
                      child: Text(
                        i < value.length ? value[i] : '',
                        style: BmType.price22.copyWith(color: c.textPrimary),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                enabled: widget.enabled,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                enableInteractiveSelection: false,
                showCursor: false,
                maxLength: widget.length,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(counterText: '', border: InputBorder.none, filled: false),
                onChanged: (v) {
                  setState(() {});
                  widget.onChanged(v);
                  if (v.length == widget.length) widget.onCompleted?.call(v);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Settings-style row with a switch. The whole row is the touch target.
class BmSwitchTile extends StatelessWidget {
  const BmSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.bm;
    return MergeSemantics(
      child: Pressable(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        shape: BmShape.rounded(BmRadius.chip),
        pressedScale: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: BmSpace.x2),
          child: Row(
            children: [
              if (icon != null) ...[Icon(icon, color: c.brandPrimary), const SizedBox(width: BmSpace.x3)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.bodyLarge),
                    if (subtitle != null) Text(subtitle!, style: context.text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: BmSpace.x3),
              IgnorePointer(
                child: Switch(value: value, onChanged: onChanged == null ? null : (_) {}),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Checkbox row for explicit consents. Never pre-ticked for paid or
/// promotional options (SRS 26.6).
class BmCheckTile extends StatelessWidget {
  const BmCheckTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.child,
    this.hasError = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget child;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Pressable(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        shape: BmShape.rounded(BmRadius.chip),
        pressedScale: 1,
        child: Padding(
          // 24 dp box + 12 above and below: a 48 dp row to touch.
          padding: const EdgeInsets.symmetric(vertical: BmSpace.x3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox.square(
                dimension: 24,
                child: IgnorePointer(
                  child: Checkbox(
                    value: value,
                    isError: hasError,
                    onChanged: onChanged == null ? null : (_) {},
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
              const SizedBox(width: BmSpace.x3),
              Expanded(
                child: DefaultTextStyle.merge(style: context.text.bodyMedium, child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Whole-number stepper (available beds, advance-rent months). Never goes
/// below [min]: beds can never be negative.
class BmStepper extends StatelessWidget {
  const BmStepper({
    super.key,
    required this.value,
    required this.onChanged,
    required this.decreaseLabel,
    required this.increaseLabel,
    this.min = 0,
    this.max = 99,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String decreaseLabel;
  final String increaseLabel;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BmIconButton(
          icon: Icons.remove_circle_outline_rounded,
          tooltip: decreaseLabel,
          onPressed: value > min ? () => onChanged(value - 1) : null,
          color: value > min ? context.bm.brandPrimary : context.bm.textSecondary.withValues(alpha: 0.4),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 32),
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: BmType.price18.copyWith(color: context.bm.textPrimary),
          ),
        ),
        BmIconButton(
          icon: Icons.add_circle_outline_rounded,
          tooltip: increaseLabel,
          onPressed: value < max ? () => onChanged(value + 1) : null,
          color: value < max ? context.bm.brandPrimary : context.bm.textSecondary.withValues(alpha: 0.4),
        ),
      ],
    );
  }
}
