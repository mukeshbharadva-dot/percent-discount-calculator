import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../utils/calculator_math.dart';
import '../utils/currency_formatter.dart';

/// Live output summary card for the Discount Calculator screen.
class DiscountResultCard extends StatelessWidget {
  const DiscountResultCard({
    super.key,
    required this.result,
    required this.currency,
    this.onCopyFinalPrice,
  });

  final DiscountResult result;
  final AppCurrency currency;
  final VoidCallback? onCopyFinalPrice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final finalPriceFormatted = CurrencyFormatter.format(
      result.finalPrice,
      currency,
    );
    final savingsFormatted = CurrencyFormatter.format(
      result.totalSavings,
      currency,
    );
    final discountFormatted = CurrencyFormatter.format(
      result.totalDiscountAmount,
      currency,
    );
    final taxFormatted = CurrencyFormatter.format(result.taxAmount, currency);
    final effectivePct = CurrencyFormatter.formatPercent(
      result.effectiveDiscountPercent,
    );

    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.28)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Final Price',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                if (result.originalPrice > 0)
                  IconButton(
                    tooltip: 'Copy final price',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onCopyFinalPrice?.call();
                    },
                    icon: Icon(
                      Icons.copy_rounded,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  finalPriceFormatted,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.primary,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.savings_outlined,
                    size: 20,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Total Savings',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        result.originalPrice > 0
                            ? '$savingsFormatted ($effectivePct off)'
                            : savingsFormatted,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.primary,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 14),
            _BreakdownRow(
              label: 'Discount Amount',
              value: '-$discountFormatted',
              valueColor: colorScheme.primary,
            ),
            if (result.extraDiscountEnabled &&
                result.originalPrice > 0) ...<Widget>[
              const SizedBox(height: 6),
              _BreakdownRow(
                label:
                    '  1st (${CurrencyFormatter.formatPercent(result.firstDiscountPercent)}) + Extra (${CurrencyFormatter.formatPercent(result.extraDiscountPercent)})',
                value:
                    '${CurrencyFormatter.format(result.firstDiscountAmount, currency)} + ${CurrencyFormatter.format(result.extraDiscountAmount, currency)}',
                isSubtle: true,
              ),
            ],
            if (result.taxEnabled) ...<Widget>[
              const SizedBox(height: 10),
              _BreakdownRow(
                label: 'Discounted Subtotal',
                value: CurrencyFormatter.format(
                  result.discountedPrice,
                  currency,
                ),
                isSubtle: true,
              ),
              const SizedBox(height: 10),
              _BreakdownRow(
                label:
                    'Tax Amount (GST ${CurrencyFormatter.formatPercent(result.taxPercent)})',
                value: '+$taxFormatted',
                valueColor: colorScheme.tertiary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isSubtle = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isSubtle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style:
                (isSubtle
                        ? theme.textTheme.bodySmall
                        : theme.textTheme.bodyMedium)
                    ?.copyWith(
                      color: isSubtle
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onSurface,
                      fontWeight: isSubtle ? FontWeight.w500 : FontWeight.w600,
                    ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style:
                  (isSubtle
                          ? theme.textTheme.bodySmall
                          : theme.textTheme.titleSmall)
                      ?.copyWith(
                        fontWeight: isSubtle
                            ? FontWeight.w600
                            : FontWeight.w700,
                        color:
                            valueColor ??
                            (isSubtle
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.onSurface),
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
            ),
          ),
        ),
      ],
    );
  }
}
