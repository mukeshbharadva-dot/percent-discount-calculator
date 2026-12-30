import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Quick-select percentage chip row with >=48dp tap height and subtle haptics.
class PresetChipRow extends StatelessWidget {
  const PresetChipRow({
    super.key,
    required this.presets,
    required this.selectedValue,
    required this.onSelected,
    this.semanticsPrefix = 'Select',
  });

  final List<double> presets;
  final double? selectedValue;
  final ValueChanged<double> onSelected;
  final String semanticsPrefix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: presets
          .map((preset) {
            final isSelected =
                selectedValue != null &&
                (selectedValue! - preset).abs() < 0.001;
            final label = preset == preset.roundToDouble()
                ? '${preset.toInt()}%'
                : '$preset%';

            return Semantics(
              button: true,
              label: '$semanticsPrefix $label',
              selected: isSelected,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: ChoiceChip(
                  label: Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                      color: isSelected
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                    ),
                  ),
                  selected: isSelected,
                  showCheckmark: false,
                  visualDensity: VisualDensity.standard,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  selectedColor: colorScheme.primaryContainer,
                  side: BorderSide(
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.outlineVariant,
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    onSelected(preset);
                  },
                ),
              ),
            );
          })
          .toList(growable: false),
    );
  }
}
