import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Reusable numeric input field with >=48dp tap target, decimal keypad,
/// tabular numeral styling, and an inline clear button.
class CalculatorInputField extends StatelessWidget {
  const CalculatorInputField({
    super.key,
    required this.controller,
    required this.label,
    required this.onChanged,
    this.hintText,
    this.prefixText,
    this.suffixText,
    this.helperText,
    this.allowSigned = false,
    this.textInputAction = TextInputAction.next,
    this.onClear,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;
  final String? hintText;
  final String? prefixText;
  final String? suffixText;
  final String? helperText;
  final bool allowSigned;
  final TextInputAction textInputAction;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final regex = allowSigned
        ? RegExp(r'^-?\d*\.?\d*$')
        : RegExp(r'^\d*\.?\d*$');

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            keyboardType: TextInputType.numberWithOptions(
              decimal: true,
              signed: allowSigned,
            ),
            textInputAction: textInputAction,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(regex),
            ],
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              labelText: label,
              hintText: hintText,
              prefixText: prefixText,
              suffixText: suffixText,
              helperText: helperText,
              helperMaxLines: 2,
              prefixStyle: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
              suffixStyle: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              suffixIcon: value.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear $label',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        controller.clear();
                        if (onClear != null) {
                          onClear!();
                        } else {
                          onChanged('');
                        }
                      },
                    )
                  : null,
            ),
          ),
        );
      },
    );
  }
}
