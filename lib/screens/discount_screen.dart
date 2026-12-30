import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/calculation_entry.dart';
import '../utils/calculator_math.dart';
import '../utils/currency_formatter.dart';
import '../widgets/calculator_input_field.dart';
import '../widgets/preset_chip_row.dart';
import '../widgets/result_summary_card.dart';
import '../widgets/section_card.dart';

/// Discount Calculator view with stacked extra discount, optional GST/Tax,
/// preset chips, live summary readout, and currency switcher.
class DiscountScreen extends StatefulWidget {
  const DiscountScreen({
    super.key,
    required this.currency,
    required this.onCurrencyChanged,
    required this.onSaveEntry,
  });

  final AppCurrency currency;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final ValueChanged<CalculationEntry> onSaveEntry;

  @override
  State<DiscountScreen> createState() => _DiscountScreenState();
}

class _DiscountScreenState extends State<DiscountScreen> {
  static const List<double> _discountPresets = <double>[5, 10, 20, 25, 30, 50];
  static const List<double> _taxPresets = <double>[5, 12, 18, 28];

  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _extraDiscountController =
      TextEditingController();
  final TextEditingController _taxController = TextEditingController();

  bool _enableExtraDiscount = false;
  bool _enableTax = false;

  @override
  void dispose() {
    _priceController.dispose();
    _discountController.dispose();
    _extraDiscountController.dispose();
    _taxController.dispose();
    super.dispose();
  }

  double get _rawDiscount =>
      CalculatorMath.parseNonNegative(_discountController.text);

  double get _rawExtraDiscount =>
      CalculatorMath.parseNonNegative(_extraDiscountController.text);

  double get _rawTax => CalculatorMath.parseNonNegative(_taxController.text);

  DiscountResult get _result => CalculatorMath.calculateDiscount(
    originalPrice: CalculatorMath.parseNonNegative(_priceController.text),
    discountPercent: _rawDiscount,
    enableExtraDiscount: _enableExtraDiscount,
    extraDiscountPercent: _rawExtraDiscount,
    enableTax: _enableTax,
    taxPercent: _rawTax,
  );

  double? _selectedPreset(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return double.tryParse(trimmed);
  }

  void _setControllerNumber(TextEditingController controller, double value) {
    final formatted = CurrencyFormatter.formatCompactNumber(value);
    controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    setState(() {});
  }

  void _resetAll() {
    HapticFeedback.lightImpact();
    _priceController.clear();
    _discountController.clear();
    _extraDiscountController.clear();
    _taxController.clear();
    setState(() {
      _enableExtraDiscount = false;
      _enableTax = false;
    });
  }

  void _copyFinalPrice(DiscountResult result) {
    final formatted = CurrencyFormatter.format(
      result.finalPrice,
      widget.currency,
    );
    Clipboard.setData(ClipboardData(text: formatted));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied $formatted to clipboard'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _saveToHistory(DiscountResult result) {
    if (result.originalPrice <= 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Enter an original price before saving to history.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    HapticFeedback.lightImpact();

    final originalStr = CurrencyFormatter.format(
      result.originalPrice,
      widget.currency,
    );
    final finalStr = CurrencyFormatter.format(
      result.finalPrice,
      widget.currency,
    );
    final savingsStr = CurrencyFormatter.format(
      result.totalSavings,
      widget.currency,
    );

    final inputParts = <String>[
      originalStr,
      '-${CurrencyFormatter.formatPercent(result.firstDiscountPercent)}',
      if (result.extraDiscountEnabled && result.extraDiscountPercent > 0)
        'extra -${CurrencyFormatter.formatPercent(result.extraDiscountPercent)}',
      if (result.taxEnabled && result.taxPercent > 0)
        '+${CurrencyFormatter.formatPercent(result.taxPercent)} tax',
    ];

    final secondaryParts = <String>[
      'Saved $savingsStr',
      if (result.taxEnabled)
        'Tax ${CurrencyFormatter.format(result.taxAmount, widget.currency)}',
    ];

    final entry = CalculationEntry(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      timestamp: DateTime.now(),
      type: CalculationType.discount,
      inputsSummary: inputParts.join(' • '),
      resultText: finalStr,
      secondaryText: secondaryParts.join(' • '),
      currencyCode: widget.currency.code,
    );

    widget.onSaveEntry(entry);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Saved $finalStr to History'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 840;

        final currencyRow = SectionCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Currency',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: SegmentedButton<AppCurrency>(
                  showSelectedIcon: false,
                  segments: AppCurrency.values
                      .map(
                        (c) => ButtonSegment<AppCurrency>(
                          value: c,
                          label: Text(c.label, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(growable: false),
                  selected: <AppCurrency>{widget.currency},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      HapticFeedback.selectionClick();
                      widget.onCurrencyChanged(selection.first);
                    }
                  },
                ),
              ),
            ],
          ),
        );

        final inputsSection = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            currencyRow,
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  CalculatorInputField(
                    controller: _priceController,
                    label: 'Original Price',
                    hintText: '0.00',
                    prefixText: '${widget.currency.symbol} ',
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  CalculatorInputField(
                    controller: _discountController,
                    label: 'Discount %',
                    hintText: '0',
                    suffixText: '%',
                    helperText: _rawDiscount > 100
                        ? 'Clamped safely to 100% maximum.'
                        : null,
                    textInputAction: _enableExtraDiscount || _enableTax
                        ? TextInputAction.next
                        : TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  PresetChipRow(
                    presets: _discountPresets,
                    selectedValue: _selectedPreset(_discountController.text),
                    semanticsPrefix: 'Discount preset',
                    onSelected: (value) =>
                        _setControllerNumber(_discountController, value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: const Text(
                      'Extra (2nd) Discount %',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Applied sequentially after the first discount',
                    ),
                    value: _enableExtraDiscount,
                    onChanged: (value) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _enableExtraDiscount = value;
                      });
                    },
                  ),
                  if (_enableExtraDiscount)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          CalculatorInputField(
                            controller: _extraDiscountController,
                            label: 'Second Discount %',
                            hintText: '0',
                            suffixText: '%',
                            helperText: _rawExtraDiscount > 100
                                ? 'Clamped safely to 100% maximum.'
                                : null,
                            textInputAction: _enableTax
                                ? TextInputAction.next
                                : TextInputAction.done,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 10),
                          PresetChipRow(
                            presets: _discountPresets,
                            selectedValue: _selectedPreset(
                              _extraDiscountController.text,
                            ),
                            semanticsPrefix: 'Extra discount preset',
                            onSelected: (value) => _setControllerNumber(
                              _extraDiscountController,
                              value,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.6,
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: const Text(
                      'Add GST / Tax %',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text('Applied to the discounted price'),
                    value: _enableTax,
                    onChanged: (value) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _enableTax = value;
                        if (value && _taxController.text.isEmpty) {
                          _taxController.text = '18';
                        }
                      });
                    },
                  ),
                  if (_enableTax)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          CalculatorInputField(
                            controller: _taxController,
                            label: 'GST / Tax %',
                            hintText: '18',
                            suffixText: '%',
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 10),
                          PresetChipRow(
                            presets: _taxPresets,
                            selectedValue: _selectedPreset(_taxController.text),
                            semanticsPrefix: 'Tax preset',
                            onSelected: (value) =>
                                _setControllerNumber(_taxController, value),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );

        final outputAndActions = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            DiscountResultCard(
              result: result,
              currency: widget.currency,
              onCopyFinalPrice: () => _copyFinalPrice(result),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _resetAll,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reset'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: () => _saveToHistory(result),
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: const Text('Save to History'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isWide ? 1040 : 640),
                child: isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 6, child: inputsSection),
                          const SizedBox(width: 20),
                          Expanded(flex: 5, child: outputAndActions),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          outputAndActions,
                          const SizedBox(height: 16),
                          inputsSection,
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
