import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/calculation_entry.dart';
import '../utils/calculator_math.dart';
import '../utils/currency_formatter.dart';
import '../widgets/calculator_input_field.dart';
import '../widgets/section_card.dart';

/// Percentage Calculator view with three live-updating stacked calculator cards:
/// 1. What is X% of Y?
/// 2. X is what % of Y? (with Y = 0 guard)
/// 3. Percentage Increase / Decrease from Initial (X) to New (Y)
class PercentageScreen extends StatefulWidget {
  const PercentageScreen({super.key, required this.onSaveEntry});

  final ValueChanged<CalculationEntry> onSaveEntry;

  @override
  State<PercentageScreen> createState() => _PercentageScreenState();
}

class _PercentageScreenState extends State<PercentageScreen> {
  // Card 1: What is X% of Y?
  final TextEditingController _c1XController = TextEditingController();
  final TextEditingController _c1YController = TextEditingController();

  // Card 2: X is what % of Y?
  final TextEditingController _c2XController = TextEditingController();
  final TextEditingController _c2YController = TextEditingController();

  // Card 3: Percentage Increase / Decrease from X to Y
  final TextEditingController _c3InitialController = TextEditingController();
  final TextEditingController _c3NewController = TextEditingController();

  @override
  void dispose() {
    _c1XController.dispose();
    _c1YController.dispose();
    _c2XController.dispose();
    _c2YController.dispose();
    _c3InitialController.dispose();
    _c3NewController.dispose();
    super.dispose();
  }

  void _copyText(String text) {
    HapticFeedback.selectionClick();
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied $text to clipboard'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _saveEntry({
    required CalculationType type,
    required String inputsSummary,
    required String resultText,
    String? secondaryText,
  }) {
    HapticFeedback.lightImpact();
    widget.onSaveEntry(
      CalculationEntry(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        timestamp: DateTime.now(),
        type: type,
        inputsSummary: inputsSummary,
        resultText: resultText,
        secondaryText: secondaryText,
      ),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Saved $resultText to History'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildPercentOfCard(context),
                const SizedBox(height: 14),
                _buildWhatPercentCard(context),
                const SizedBox(height: 14),
                _buildPercentageChangeCard(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPercentOfCard(BuildContext context) {
    final x = CalculatorMath.parseSignedNullable(_c1XController.text);
    final y = CalculatorMath.parseSignedNullable(_c1YController.text);
    final hasInputs = x != null && y != null;
    final answer = hasInputs
        ? CalculatorMath.percentOf(percent: x, baseValue: y)
        : null;
    final formattedAnswer = answer != null
        ? CurrencyFormatter.formatCompactNumber(answer)
        : '—';

    return _CalculatorCardShell(
      title: 'What is X% of Y?',
      subtitle: 'Find a percentage of any number',
      icon: Icons.calculate_outlined,
      onCopy: hasInputs ? () => _copyText(formattedAnswer) : null,
      onSave: hasInputs
          ? () => _saveEntry(
              type: CalculationType.percentOf,
              inputsSummary:
                  '${CurrencyFormatter.formatPercent(x)} of ${CurrencyFormatter.formatCompactNumber(y)}',
              resultText: formattedAnswer,
            )
          : null,
      inputs: _TwoFieldRow(
        left: CalculatorInputField(
          controller: _c1XController,
          label: 'Percent (X)',
          hintText: '15',
          suffixText: '%',
          allowSigned: true,
          onChanged: (_) => setState(() {}),
        ),
        right: CalculatorInputField(
          controller: _c1YController,
          label: 'Value (Y)',
          hintText: '200',
          allowSigned: true,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
        ),
      ),
      resultWidget: _LiveResultBanner(
        label: 'Result',
        value: formattedAnswer,
        isActive: hasInputs,
      ),
    );
  }

  Widget _buildWhatPercentCard(BuildContext context) {
    final x = CalculatorMath.parseSignedNullable(_c2XController.text);
    final y = CalculatorMath.parseSignedNullable(_c2YController.text);
    final hasInputs = x != null && y != null;
    final res = hasInputs
        ? CalculatorMath.whatPercentOf(part: x, whole: y)
        : null;
    final isValid = res != null && res.isValid;
    final formattedPct = isValid
        ? CurrencyFormatter.formatPercent(res.percentage!)
        : '—';

    return _CalculatorCardShell(
      title: 'X is what % of Y?',
      subtitle: 'Find the ratio between two values',
      icon: Icons.pie_chart_outline_rounded,
      onCopy: isValid ? () => _copyText(formattedPct) : null,
      onSave: isValid
          ? () => _saveEntry(
              type: CalculationType.whatPercent,
              inputsSummary:
                  '${CurrencyFormatter.formatCompactNumber(x!)} out of ${CurrencyFormatter.formatCompactNumber(y!)}',
              resultText: formattedPct,
            )
          : null,
      inputs: _TwoFieldRow(
        left: CalculatorInputField(
          controller: _c2XController,
          label: 'Part (X)',
          hintText: '45',
          allowSigned: true,
          onChanged: (_) => setState(() {}),
        ),
        right: CalculatorInputField(
          controller: _c2YController,
          label: 'Whole (Y)',
          hintText: '180',
          allowSigned: true,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
        ),
      ),
      resultWidget: (res != null && res.isDivisionByZero)
          ? _InlineNoticeBanner(
              message:
                  res.errorMessage ??
                  'Cannot divide by zero — enter a non-zero value for Y.',
            )
          : _LiveResultBanner(
              label: 'Percentage',
              value: formattedPct,
              isActive: isValid,
            ),
    );
  }

  Widget _buildPercentageChangeCard(BuildContext context) {
    final initial = CalculatorMath.parseSignedNullable(
      _c3InitialController.text,
    );
    final updated = CalculatorMath.parseSignedNullable(_c3NewController.text);
    final hasInputs = initial != null && updated != null;
    final res = hasInputs
        ? CalculatorMath.percentageChange(
            initialValue: initial,
            newValue: updated,
          )
        : null;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    String? formattedPct;
    String formattedDiff = '—';
    String directionLabel = 'No change';
    Color accentColor = colorScheme.primary;
    IconData directionIcon = Icons.horizontal_rule_rounded;

    if (res != null) {
      final diffSign = res.absoluteDifference > 0 ? '+' : '';
      formattedDiff =
          '$diffSign${CurrencyFormatter.formatCompactNumber(res.absoluteDifference)}';

      if (res.hasPercentage) {
        formattedPct = CurrencyFormatter.formatPercent(
          res.percentChange!,
          showPlusSign: true,
        );
      }

      switch (res.direction) {
        case PercentageChangeDirection.increase:
          directionLabel = 'Increase';
          accentColor = colorScheme.primary;
          directionIcon = Icons.trending_up_rounded;
        case PercentageChangeDirection.decrease:
          directionLabel = 'Decrease';
          accentColor = colorScheme.error;
          directionIcon = Icons.trending_down_rounded;
        case PercentageChangeDirection.noChange:
          directionLabel = 'No change';
          accentColor = colorScheme.onSurfaceVariant;
          directionIcon = Icons.horizontal_rule_rounded;
        case PercentageChangeDirection.undefined:
          directionLabel = 'Undefined %';
          accentColor = colorScheme.tertiary;
          directionIcon = Icons.info_outline_rounded;
      }
    }

    final canSave = res != null && res.hasPercentage;

    return _CalculatorCardShell(
      title: 'Percentage Increase / Decrease',
      subtitle: 'Compare Initial (X) to New (Y)',
      icon: Icons.show_chart_rounded,
      onCopy: canSave ? () => _copyText(formattedPct!) : null,
      onSave: canSave
          ? () => _saveEntry(
              type: CalculationType.percentChange,
              inputsSummary:
                  'From ${CurrencyFormatter.formatCompactNumber(initial!)} to ${CurrencyFormatter.formatCompactNumber(updated!)}',
              resultText: formattedPct!,
              secondaryText: '$directionLabel • Diff $formattedDiff',
            )
          : null,
      inputs: _TwoFieldRow(
        left: CalculatorInputField(
          controller: _c3InitialController,
          label: 'Initial (X)',
          hintText: '100',
          allowSigned: true,
          onChanged: (_) => setState(() {}),
        ),
        right: CalculatorInputField(
          controller: _c3NewController,
          label: 'New (Y)',
          hintText: '125',
          allowSigned: true,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
        ),
      ),
      resultWidget: res == null
          ? const _LiveResultBanner(
              label: 'Change',
              value: '—',
              isActive: false,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (res.errorMessage != null) ...<Widget>[
                  _InlineNoticeBanner(message: res.errorMessage!),
                  const SizedBox(height: 8),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(directionIcon, size: 22, color: accentColor),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                directionLabel,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                formattedPct ?? 'N/A',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: accentColor,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            'Absolute Difference',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formattedDiff,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _CalculatorCardShell extends StatelessWidget {
  const _CalculatorCardShell({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.inputs,
    required this.resultWidget,
    this.onCopy,
    this.onSave,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget inputs;
  final Widget resultWidget;
  final VoidCallback? onCopy;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: colorScheme.onPrimaryContainer,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (onCopy != null)
                IconButton(
                  tooltip: 'Copy result',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 20),
                  onPressed: onCopy,
                ),
              if (onSave != null)
                IconButton(
                  tooltip: 'Save to history',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(
                    Icons.bookmark_add_outlined,
                    size: 22,
                    color: colorScheme.primary,
                  ),
                  onPressed: onSave,
                ),
            ],
          ),
          const SizedBox(height: 16),
          inputs,
          const SizedBox(height: 14),
          resultWidget,
        ],
      ),
    );
  }
}

class _TwoFieldRow extends StatelessWidget {
  const _TwoFieldRow({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 320) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[left, const SizedBox(height: 12), right],
          );
        }
        return Row(
          children: <Widget>[
            Expanded(child: left),
            const SizedBox(width: 12),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}

class _LiveResultBanner extends StatelessWidget {
  const _LiveResultBanner({
    required this.label,
    required this.value,
    required this.isActive,
  });

  final String label;
  final String value;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isActive
            ? colorScheme.primaryContainer.withValues(alpha: 0.45)
            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: isActive
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineNoticeBanner extends StatelessWidget {
  const _InlineNoticeBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
