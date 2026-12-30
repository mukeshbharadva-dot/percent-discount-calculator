/// Supported display currencies and deterministic formatting helpers.
///
/// Defaults to INR (₹) using Indian `en_IN` lakh/crore digit grouping
/// (e.g., `₹1,23,456.78`), with support for USD (`$`) and EUR (`€`).
library;

enum AppCurrency {
  inr(code: 'INR', symbol: '₹', label: '₹ INR', useIndianGrouping: true),
  usd(code: 'USD', symbol: r'$', label: r'$ USD', useIndianGrouping: false),
  eur(code: 'EUR', symbol: '€', label: '€ EUR', useIndianGrouping: false);

  const AppCurrency({
    required this.code,
    required this.symbol,
    required this.label,
    required this.useIndianGrouping,
  });

  final String code;
  final String symbol;
  final String label;
  final bool useIndianGrouping;

  static AppCurrency fromCode(String? code) {
    for (final currency in AppCurrency.values) {
      if (currency.code == code) {
        return currency;
      }
    }
    return AppCurrency.inr;
  }
}

abstract final class CurrencyFormatter {
  /// Formats [amount] with currency symbol, proper digit grouping
  /// (`en_IN` for INR, standard 3-digit grouping for USD/EUR), and 2 decimals.
  static String format(double amount, AppCurrency currency) {
    if (!amount.isFinite) {
      return '${currency.symbol}0.00';
    }
    final isNegative = amount < 0 && amount.abs() >= 0.005;
    final absFixed = amount.abs().toStringAsFixed(2);
    final parts = absFixed.split('.');
    final integerPart = parts[0];
    final decimalPart = parts[1];

    final groupedInteger = currency.useIndianGrouping
        ? _groupIndian(integerPart)
        : _groupStandard(integerPart);

    final sign = isNegative ? '-' : '';
    return '$sign${currency.symbol}$groupedInteger.$decimalPart';
  }

  /// Formats a plain number with up to [maxDecimals] decimal places,
  /// trimming trailing zeros (e.g. `25.00` -> `25`, `12.50` -> `12.5`).
  static String formatCompactNumber(double value, {int maxDecimals = 2}) {
    if (!value.isFinite) {
      return '0';
    }
    final normalized = value.abs() < 1e-12 ? 0.0 : value;
    var text = normalized.toStringAsFixed(maxDecimals);
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '');
      text = text.replaceFirst(RegExp(r'\.$'), '');
    }
    if (text == '-0') {
      return '0';
    }
    return text;
  }

  /// Formats a percentage value with `%` suffix and optional leading `+` sign.
  static String formatPercent(
    double value, {
    int maxDecimals = 2,
    bool showPlusSign = false,
  }) {
    final formatted = formatCompactNumber(value, maxDecimals: maxDecimals);
    final prefix = showPlusSign && value > 0 ? '+' : '';
    return '$prefix$formatted%';
  }

  /// Formats a [DateTime] into a readable local timestamp (e.g. `30 Dec 2026, 11:45 AM`).
  static String formatTimestamp(DateTime dateTime) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = months[local.month - 1];
    final year = local.year;
    final rawHour = local.hour;
    final period = rawHour >= 12 ? 'PM' : 'AM';
    final hour12 = rawHour % 12 == 0 ? 12 : rawHour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day $month $year, $hour12:$minute $period';
  }

  static String _groupIndian(String digits) {
    if (digits.length <= 3) {
      return digits;
    }
    final lastThree = digits.substring(digits.length - 3);
    final remaining = digits.substring(0, digits.length - 3);
    final buffer = StringBuffer();
    final leading = remaining.length % 2;
    if (leading > 0) {
      buffer.write(remaining.substring(0, leading));
      if (remaining.length > leading) {
        buffer.write(',');
      }
    }
    for (var i = leading; i < remaining.length; i += 2) {
      buffer.write(remaining.substring(i, i + 2));
      if (i + 2 < remaining.length) {
        buffer.write(',');
      }
    }
    buffer.write(',$lastThree');
    return buffer.toString();
  }

  static String _groupStandard(String digits) {
    if (digits.length <= 3) {
      return digits;
    }
    final buffer = StringBuffer();
    final leading = digits.length % 3;
    if (leading > 0) {
      buffer.write(digits.substring(0, leading));
      if (digits.length > leading) {
        buffer.write(',');
      }
    }
    for (var i = leading; i < digits.length; i += 3) {
      buffer.write(digits.substring(i, i + 3));
      if (i + 3 < digits.length) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }
}
