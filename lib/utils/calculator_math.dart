/// Pure calculation functions for discount, sequential double discount,
/// GST/tax, and general percentage operations.
///
/// All functions are deterministic, side-effect free, and guard against
/// NaN, Infinity, and division-by-zero errors.
library;

/// Immutable result of a discount (and optional extra discount + tax) calculation.
class DiscountResult {
  const DiscountResult({
    required this.originalPrice,
    required this.firstDiscountPercent,
    required this.firstDiscountAmount,
    required this.priceAfterFirstDiscount,
    required this.extraDiscountEnabled,
    required this.extraDiscountPercent,
    required this.extraDiscountAmount,
    required this.discountedPrice,
    required this.totalDiscountAmount,
    required this.effectiveDiscountPercent,
    required this.taxEnabled,
    required this.taxPercent,
    required this.taxAmount,
    required this.finalPrice,
  });

  final double originalPrice;
  final double firstDiscountPercent;
  final double firstDiscountAmount;
  final double priceAfterFirstDiscount;
  final bool extraDiscountEnabled;
  final double extraDiscountPercent;
  final double extraDiscountAmount;

  /// Price after applying primary (and optional extra) discounts, before tax.
  final double discountedPrice;

  /// Total monetary discount deducted from [originalPrice].
  final double totalDiscountAmount;

  /// Combined effective discount percentage relative to [originalPrice].
  final double effectiveDiscountPercent;

  final bool taxEnabled;
  final double taxPercent;
  final double taxAmount;

  /// Final payable amount ([discountedPrice] + [taxAmount]).
  final double finalPrice;

  /// Alias for [totalDiscountAmount] representing total money saved.
  double get totalSavings => totalDiscountAmount;
}

/// Result of "X is what % of Y?" calculation with division-by-zero protection.
class WhatPercentResult {
  const WhatPercentResult({
    required this.percentage,
    required this.isDivisionByZero,
    this.errorMessage,
  });

  final double? percentage;
  final bool isDivisionByZero;
  final String? errorMessage;

  bool get isValid => percentage != null && !isDivisionByZero;
}

/// Direction of a percentage change from initial value X to new value Y.
enum PercentageChangeDirection { increase, decrease, noChange, undefined }

/// Result of percentage increase/decrease from initial value X to new value Y.
class PercentageChangeResult {
  const PercentageChangeResult({
    required this.percentChange,
    required this.absoluteDifference,
    required this.direction,
    this.errorMessage,
  });

  /// Signed percentage change (positive for increase, negative for decrease),
  /// or `null` when initial value is zero and new value is non-zero.
  final double? percentChange;

  /// Signed absolute difference (`newValue - initialValue`).
  final double absoluteDifference;

  final PercentageChangeDirection direction;
  final String? errorMessage;

  bool get hasPercentage => percentChange != null;
}

/// Pure math utility class containing all calculator formulas.
abstract final class CalculatorMath {
  /// Parses a user-entered non-negative number string (commas and spaces stripped).
  /// Returns `0.0` for empty/blank strings or invalid input.
  static double parseNonNegative(String raw) {
    final cleaned = raw.trim().replaceAll(',', '');
    if (cleaned.isEmpty) {
      return 0.0;
    }
    final parsed = double.tryParse(cleaned);
    if (parsed == null || !parsed.isFinite || parsed < 0) {
      return 0.0;
    }
    return parsed;
  }

  /// Parses a user-entered signed number string.
  /// Returns `null` if empty or invalid.
  static double? parseSignedNullable(String raw) {
    final cleaned = raw.trim().replaceAll(',', '');
    if (cleaned.isEmpty) {
      return null;
    }
    final parsed = double.tryParse(cleaned);
    if (parsed == null || !parsed.isFinite) {
      return null;
    }
    return parsed;
  }

  /// Safely clamps a discount percentage to the inclusive `[0, 100]` range.
  static double clampDiscountPercent(double percent) {
    if (!percent.isFinite) {
      return 0.0;
    }
    if (percent < 0.0) {
      return 0.0;
    }
    if (percent > 100.0) {
      return 100.0;
    }
    return percent;
  }

  /// Safely clamps a tax/GST percentage to `[0, 1000]`.
  static double clampTaxPercent(double percent) {
    if (!percent.isFinite || percent < 0.0) {
      return 0.0;
    }
    if (percent > 1000.0) {
      return 1000.0;
    }
    return percent;
  }

  /// Computes a complete discount breakdown:
  /// 1. Applies primary [discountPercent] (clamped to 0–100%).
  /// 2. Optionally applies [extraDiscountPercent] (clamped to 0–100%)
  ///    sequentially to the price remaining after the first discount.
  /// 3. Optionally applies [taxPercent] (GST/Tax) to the final discounted price.
  static DiscountResult calculateDiscount({
    required double originalPrice,
    required double discountPercent,
    bool enableExtraDiscount = false,
    double extraDiscountPercent = 0.0,
    bool enableTax = false,
    double taxPercent = 0.0,
  }) {
    final safePrice = (!originalPrice.isFinite || originalPrice < 0.0)
        ? 0.0
        : originalPrice;
    final firstPct = clampDiscountPercent(discountPercent);
    final firstDiscountAmt = safePrice * (firstPct / 100.0);
    final afterFirst = safePrice - firstDiscountAmt;

    final extraPct = enableExtraDiscount
        ? clampDiscountPercent(extraDiscountPercent)
        : 0.0;
    final extraDiscountAmt = enableExtraDiscount
        ? afterFirst * (extraPct / 100.0)
        : 0.0;
    final discountedPrice = afterFirst - extraDiscountAmt;

    final totalDiscountAmt = firstDiscountAmt + extraDiscountAmt;
    final effectivePct = safePrice > 0.0
        ? (totalDiscountAmt / safePrice) * 100.0
        : 0.0;

    final appliedTaxPct = enableTax ? clampTaxPercent(taxPercent) : 0.0;
    final taxAmt = enableTax ? discountedPrice * (appliedTaxPct / 100.0) : 0.0;
    final finalPrice = discountedPrice + taxAmt;

    return DiscountResult(
      originalPrice: safePrice,
      firstDiscountPercent: firstPct,
      firstDiscountAmount: firstDiscountAmt,
      priceAfterFirstDiscount: afterFirst,
      extraDiscountEnabled: enableExtraDiscount,
      extraDiscountPercent: extraPct,
      extraDiscountAmount: extraDiscountAmt,
      discountedPrice: discountedPrice,
      totalDiscountAmount: totalDiscountAmt,
      effectiveDiscountPercent: effectivePct,
      taxEnabled: enableTax,
      taxPercent: appliedTaxPct,
      taxAmount: taxAmt,
      finalPrice: finalPrice,
    );
  }

  /// Calculates "What is [percent]% of [baseValue]?".
  static double percentOf({
    required double percent,
    required double baseValue,
  }) {
    if (!percent.isFinite || !baseValue.isFinite) {
      return 0.0;
    }
    return (percent / 100.0) * baseValue;
  }

  /// Calculates "[part] is what % of [whole]?", safely guarding against `whole == 0`.
  static WhatPercentResult whatPercentOf({
    required double part,
    required double whole,
  }) {
    if (!part.isFinite || !whole.isFinite) {
      return const WhatPercentResult(
        percentage: null,
        isDivisionByZero: false,
        errorMessage: 'Enter valid numbers for both X and Y.',
      );
    }
    if (whole == 0.0) {
      return const WhatPercentResult(
        percentage: null,
        isDivisionByZero: true,
        errorMessage: 'Cannot divide by zero — enter a non-zero value for Y.',
      );
    }
    return WhatPercentResult(
      percentage: (part / whole) * 100.0,
      isDivisionByZero: false,
    );
  }

  /// Calculates percentage increase/decrease and absolute difference
  /// from [initialValue] (X) to [newValue] (Y).
  static PercentageChangeResult percentageChange({
    required double initialValue,
    required double newValue,
  }) {
    if (!initialValue.isFinite || !newValue.isFinite) {
      return const PercentageChangeResult(
        percentChange: null,
        absoluteDifference: 0.0,
        direction: PercentageChangeDirection.undefined,
        errorMessage: 'Enter valid numbers for initial and new values.',
      );
    }

    final diff = newValue - initialValue;

    if (initialValue == 0.0) {
      if (newValue == 0.0) {
        return const PercentageChangeResult(
          percentChange: 0.0,
          absoluteDifference: 0.0,
          direction: PercentageChangeDirection.noChange,
        );
      }
      return PercentageChangeResult(
        percentChange: null,
        absoluteDifference: diff,
        direction: PercentageChangeDirection.undefined,
        errorMessage: 'Percentage change is undefined when initial value is 0.',
      );
    }

    final pct = (diff / initialValue.abs()) * 100.0;
    final PercentageChangeDirection direction;
    if (diff > 0.0) {
      direction = PercentageChangeDirection.increase;
    } else if (diff < 0.0) {
      direction = PercentageChangeDirection.decrease;
    } else {
      direction = PercentageChangeDirection.noChange;
    }

    return PercentageChangeResult(
      percentChange: pct,
      absoluteDifference: diff,
      direction: direction,
    );
  }
}
