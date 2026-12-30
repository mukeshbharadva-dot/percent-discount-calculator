import 'package:flutter_test/flutter_test.dart';

import 'package:percent_discount_calculator/models/calculation_entry.dart';
import 'package:percent_discount_calculator/utils/calculator_math.dart';
import 'package:percent_discount_calculator/utils/currency_formatter.dart';

void main() {
  group('CalculatorMath.calculateDiscount', () {
    test('calculates standard single discount accurately', () {
      final result = CalculatorMath.calculateDiscount(
        originalPrice: 1000,
        discountPercent: 20,
      );

      expect(result.originalPrice, 1000);
      expect(result.firstDiscountPercent, 20);
      expect(result.firstDiscountAmount, closeTo(200, 1e-9));
      expect(result.discountedPrice, closeTo(800, 1e-9));
      expect(result.totalDiscountAmount, closeTo(200, 1e-9));
      expect(result.totalSavings, closeTo(200, 1e-9));
      expect(result.effectiveDiscountPercent, closeTo(20, 1e-9));
      expect(result.taxAmount, 0);
      expect(result.finalPrice, closeTo(800, 1e-9));
    });

    test('applies sequential double (extra) discount after first discount', () {
      // 1000 -> 20% off = 800 -> extra 10% off 800 = 80 -> final = 720 (28% total)
      final result = CalculatorMath.calculateDiscount(
        originalPrice: 1000,
        discountPercent: 20,
        enableExtraDiscount: true,
        extraDiscountPercent: 10,
      );

      expect(result.firstDiscountAmount, closeTo(200, 1e-9));
      expect(result.priceAfterFirstDiscount, closeTo(800, 1e-9));
      expect(result.extraDiscountAmount, closeTo(80, 1e-9));
      expect(result.discountedPrice, closeTo(720, 1e-9));
      expect(result.totalDiscountAmount, closeTo(280, 1e-9));
      expect(result.effectiveDiscountPercent, closeTo(28, 1e-9));
      expect(result.finalPrice, closeTo(720, 1e-9));
    });

    test('ignores extra discount value when toggle is disabled', () {
      final result = CalculatorMath.calculateDiscount(
        originalPrice: 500,
        discountPercent: 10,
        enableExtraDiscount: false,
        extraDiscountPercent: 50,
      );

      expect(result.extraDiscountAmount, 0);
      expect(result.finalPrice, closeTo(450, 1e-9));
    });

    test('applies GST / tax strictly to the discounted price', () {
      // 1000 -> 20% off = 800 -> +18% GST on 800 = 144 -> final = 944
      final result = CalculatorMath.calculateDiscount(
        originalPrice: 1000,
        discountPercent: 20,
        enableTax: true,
        taxPercent: 18,
      );

      expect(result.discountedPrice, closeTo(800, 1e-9));
      expect(result.taxAmount, closeTo(144, 1e-9));
      expect(result.finalPrice, closeTo(944, 1e-9));
      expect(result.totalSavings, closeTo(200, 1e-9));
    });

    test('combines sequential double discount and GST on discounted price', () {
      // 2000 -> 25% off = 1500 -> extra 10% off = 1350 -> +12% GST on 1350 = 162 -> 1512
      final result = CalculatorMath.calculateDiscount(
        originalPrice: 2000,
        discountPercent: 25,
        enableExtraDiscount: true,
        extraDiscountPercent: 10,
        enableTax: true,
        taxPercent: 12,
      );

      expect(result.discountedPrice, closeTo(1350, 1e-9));
      expect(result.totalSavings, closeTo(650, 1e-9));
      expect(result.taxAmount, closeTo(162, 1e-9));
      expect(result.finalPrice, closeTo(1512, 1e-9));
    });

    test('clamps discount percentages safely to 0-100%', () {
      final over = CalculatorMath.calculateDiscount(
        originalPrice: 500,
        discountPercent: 150,
        enableExtraDiscount: true,
        extraDiscountPercent: 200,
      );
      expect(over.firstDiscountPercent, 100);
      expect(over.extraDiscountPercent, 100);
      expect(over.finalPrice, 0);

      final under = CalculatorMath.calculateDiscount(
        originalPrice: 500,
        discountPercent: -25,
      );
      expect(under.firstDiscountPercent, 0);
      expect(under.finalPrice, 500);
    });

    test('handles zero, negative, and non-finite inputs safely', () {
      final zero = CalculatorMath.calculateDiscount(
        originalPrice: 0,
        discountPercent: 25,
        enableTax: true,
        taxPercent: 18,
      );
      expect(zero.finalPrice, 0);
      expect(zero.totalSavings, 0);
      expect(zero.effectiveDiscountPercent, 0);
      expect(zero.finalPrice.isNaN, isFalse);

      final invalid = CalculatorMath.calculateDiscount(
        originalPrice: double.nan,
        discountPercent: double.infinity,
        enableTax: true,
        taxPercent: double.nan,
      );
      expect(invalid.originalPrice, 0);
      expect(invalid.finalPrice, 0);
      expect(invalid.taxAmount, 0);
    });
  });

  group('CalculatorMath input parsing', () {
    test(
      'parseNonNegative handles empty, invalid, negative, and comma strings',
      () {
        expect(CalculatorMath.parseNonNegative(''), 0);
        expect(CalculatorMath.parseNonNegative('   '), 0);
        expect(CalculatorMath.parseNonNegative('abc'), 0);
        expect(CalculatorMath.parseNonNegative('-50'), 0);
        expect(
          CalculatorMath.parseNonNegative('1,234.56'),
          closeTo(1234.56, 1e-9),
        );
      },
    );

    test(
      'parseSignedNullable returns null on blank/invalid and supports signs',
      () {
        expect(CalculatorMath.parseSignedNullable(''), isNull);
        expect(CalculatorMath.parseSignedNullable('xyz'), isNull);
        expect(
          CalculatorMath.parseSignedNullable('-42.5'),
          closeTo(-42.5, 1e-9),
        );
        expect(CalculatorMath.parseSignedNullable('120'), closeTo(120, 1e-9));
      },
    );
  });

  group('CalculatorMath percentage operations', () {
    test('percentOf calculates X% of Y', () {
      expect(
        CalculatorMath.percentOf(percent: 15, baseValue: 200),
        closeTo(30, 1e-9),
      );
      expect(
        CalculatorMath.percentOf(percent: 12.5, baseValue: 80),
        closeTo(10, 1e-9),
      );
      expect(CalculatorMath.percentOf(percent: 0, baseValue: 500), 0);
      expect(CalculatorMath.percentOf(percent: double.nan, baseValue: 100), 0);
    });

    test('whatPercentOf calculates X is what % of Y', () {
      final result = CalculatorMath.whatPercentOf(part: 45, whole: 180);
      expect(result.isValid, isTrue);
      expect(result.isDivisionByZero, isFalse);
      expect(result.percentage, closeTo(25, 1e-9));
      expect(result.errorMessage, isNull);
    });

    test('whatPercentOf guards Y = 0 safely without NaN or Infinity', () {
      final result = CalculatorMath.whatPercentOf(part: 50, whole: 0);
      expect(result.isValid, isFalse);
      expect(result.isDivisionByZero, isTrue);
      expect(result.percentage, isNull);
      expect(result.errorMessage, isNotNull);
      expect(result.errorMessage, isNotEmpty);

      final zeroOverZero = CalculatorMath.whatPercentOf(part: 0, whole: 0);
      expect(zeroOverZero.isDivisionByZero, isTrue);
      expect(zeroOverZero.percentage, isNull);
    });

    test('percentageChange handles increase, decrease, and no change', () {
      final inc = CalculatorMath.percentageChange(
        initialValue: 100,
        newValue: 125,
      );
      expect(inc.direction, PercentageChangeDirection.increase);
      expect(inc.percentChange, closeTo(25, 1e-9));
      expect(inc.absoluteDifference, closeTo(25, 1e-9));

      final dec = CalculatorMath.percentageChange(
        initialValue: 200,
        newValue: 150,
      );
      expect(dec.direction, PercentageChangeDirection.decrease);
      expect(dec.percentChange, closeTo(-25, 1e-9));
      expect(dec.absoluteDifference, closeTo(-50, 1e-9));

      final same = CalculatorMath.percentageChange(
        initialValue: 80,
        newValue: 80,
      );
      expect(same.direction, PercentageChangeDirection.noChange);
      expect(same.percentChange, 0);
      expect(same.absoluteDifference, 0);
    });

    test('percentageChange handles initial value = 0 safely', () {
      final fromZero = CalculatorMath.percentageChange(
        initialValue: 0,
        newValue: 50,
      );
      expect(fromZero.direction, PercentageChangeDirection.undefined);
      expect(fromZero.percentChange, isNull);
      expect(fromZero.absoluteDifference, closeTo(50, 1e-9));
      expect(fromZero.errorMessage, isNotNull);

      final zeroToZero = CalculatorMath.percentageChange(
        initialValue: 0,
        newValue: 0,
      );
      expect(zeroToZero.direction, PercentageChangeDirection.noChange);
      expect(zeroToZero.percentChange, 0);
      expect(zeroToZero.absoluteDifference, 0);
    });
  });

  group('CurrencyFormatter & CalculationEntry serialization', () {
    test('formats INR with en_IN lakh/crore grouping, USD, and EUR', () {
      expect(CurrencyFormatter.format(0, AppCurrency.inr), '₹0.00');
      expect(CurrencyFormatter.format(999.5, AppCurrency.inr), '₹999.50');
      expect(CurrencyFormatter.format(12345.67, AppCurrency.inr), '₹12,345.67');
      expect(
        CurrencyFormatter.format(1234567.89, AppCurrency.inr),
        '₹12,34,567.89',
      );
      expect(
        CurrencyFormatter.format(1234567.89, AppCurrency.usd),
        r'$1,234,567.89',
      );
      expect(
        CurrencyFormatter.format(1234567.89, AppCurrency.eur),
        '€1,234,567.89',
      );
    });

    test('CalculationEntry encodes and decodes JSON lists cleanly', () {
      final now = DateTime.utc(2026, 12, 30, 10, 30);
      final entries = <CalculationEntry>[
        CalculationEntry(
          id: '1',
          timestamp: now,
          type: CalculationType.discount,
          inputsSummary: '₹1,000.00 • -20% • +18% tax',
          resultText: '₹944.00',
          secondaryText: 'Saved ₹200.00 • Tax ₹144.00',
          currencyCode: 'INR',
        ),
      ];

      final raw = CalculationEntry.encodeList(entries);
      final decoded = CalculationEntry.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.id, '1');
      expect(decoded.first.type, CalculationType.discount);
      expect(decoded.first.resultText, '₹944.00');
      expect(decoded.first.currencyCode, 'INR');
      expect(CalculationEntry.decodeList('not-valid-json'), isEmpty);
    });
  });
}
