import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Rupee amount field. Reports paise, or null when blank ('not stated').
class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.label,
    required this.paise,
    required this.onChanged,
    this.helper,
    this.errorText,
    this.optional = true,
  });

  final String label;
  final int? paise;
  final ValueChanged<int?> onChanged;
  final String? helper;
  final String? errorText;
  final bool optional;

  @override
  Widget build(BuildContext context) => BmTextField(
    label: label,
    helper: helper,
    errorText: errorText,
    initialValue: BmFormat.rupeesInput(paise),
    prefixText: '${BmFormat.rupee} ',
    optional: optional,
    optionalLabel: context.core.optional,
    keyboardType: TextInputType.number,
    textInputAction: TextInputAction.next,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
    onChanged: (v) => onChanged(BmFormat.parseRupees(v)),
  );
}

/// Whole-number field; null when blank.
class IntField extends StatelessWidget {
  const IntField({super.key, required this.label, required this.value, required this.onChanged, this.maxDigits = 4});

  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;
  final int maxDigits;

  @override
  Widget build(BuildContext context) => BmTextField(
    label: label,
    initialValue: value?.toString() ?? '',
    optional: true,
    optionalLabel: context.core.optional,
    keyboardType: TextInputType.number,
    textInputAction: TextInputAction.next,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(maxDigits)],
    onChanged: (v) => onChanged(int.tryParse(v)),
  );
}

/// Free-text field bound to the draft.
class DraftText extends StatelessWidget {
  const DraftText({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    this.helper,
    this.maxLength,
    this.maxLines = 1,
    this.optional = true,
    this.capitalization = TextCapitalization.sentences,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? hint;
  final String? helper;
  final int? maxLength;
  final int maxLines;
  final bool optional;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) => BmTextField(
    label: label,
    hint: hint,
    helper: helper,
    initialValue: value,
    maxLength: maxLength,
    maxLines: maxLines,
    minLines: maxLines > 1 ? 2 : null,
    optional: optional,
    optionalLabel: context.core.optional,
    textCapitalization: capitalization,
    textInputAction: maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
    onChanged: onChanged,
  );
}

/// A Yes / No answer that can also be left unanswered ('not stated').
/// Tapping the selected answer clears it.
class YesNoField extends StatelessWidget {
  const YesNoField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.required = false,
  });

  final String label;
  final bool? value;
  final ValueChanged<bool?> onChanged;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final core = context.core;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BmSpace.x1),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.text.bodyLarge)),
          const Gap.x2(),
          BmChip(
            label: core.yes,
            selected: value == true,
            showCheck: false,
            onTap: () => onChanged(value == true ? null : true),
          ),
          const Gap.x2(),
          BmChip(
            label: core.no,
            selected: value == false,
            showCheck: false,
            onTap: () => onChanged(value == false ? null : false),
          ),
        ],
      ),
    );
  }
}

/// Labelled group of chips: single-select when [single] is given,
/// multi-select otherwise.
class ChipField<T> extends StatelessWidget {
  const ChipField({
    super.key,
    required this.label,
    required this.options,
    required this.labelOf,
    this.single,
    this.onSingle,
    this.multi,
    this.onMulti,
    this.clearable = true,
  });

  final String label;
  final List<T> options;
  final String Function(T) labelOf;
  final T? single;
  final ValueChanged<T?>? onSingle;
  final Set<T>? multi;
  final ValueChanged<Set<T>>? onMulti;
  final bool clearable;

  @override
  Widget build(BuildContext context) {
    final selectedMany = multi;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.labelLarge),
        const Gap.x2(),
        BmChipWrap(
          children: [
            for (final option in options)
              BmChip(
                label: labelOf(option),
                selected: selectedMany != null ? selectedMany.contains(option) : option == single,
                onTap: () {
                  if (selectedMany != null) {
                    onMulti?.call(
                      selectedMany.contains(option) ? ({...selectedMany}..remove(option)) : {...selectedMany, option},
                    );
                  } else {
                    onSingle?.call(option == single && clearable ? null : option);
                  }
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// Standard vertical rhythm between form fields.
List<Widget> spaced(List<Widget> children) => [
  for (final (i, child) in children.indexed) ...[if (i > 0) const Gap.x4(), child],
];
