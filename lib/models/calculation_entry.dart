import 'dart:convert';

/// Types of calculations saved to history.
enum CalculationType {
  discount(label: 'Discount'),
  percentOf(label: 'X% of Y'),
  whatPercent(label: 'X is what % of Y'),
  percentChange(label: '% Change');

  const CalculationType({required this.label});

  final String label;

  static CalculationType fromName(String? value) {
    for (final type in CalculationType.values) {
      if (type.name == value) {
        return type;
      }
    }
    return CalculationType.discount;
  }
}

/// Immutable saved calculation entry persisted in local storage.
class CalculationEntry {
  const CalculationEntry({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.inputsSummary,
    required this.resultText,
    this.secondaryText,
    this.currencyCode,
  });

  final String id;
  final DateTime timestamp;
  final CalculationType type;

  /// Human-readable description of the inputs (e.g. "₹1,000.00 - 20% + 18% GST").
  final String inputsSummary;

  /// Primary final result copied to clipboard when tapped (e.g. "₹944.00").
  final String resultText;

  /// Optional extra breakdown line (e.g. "Saved ₹200.00 • Tax ₹144.00").
  final String? secondaryText;

  /// Currency code if applicable (e.g. "INR", "USD", "EUR").
  final String? currencyCode;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'type': type.name,
      'inputsSummary': inputsSummary,
      'resultText': resultText,
      if (secondaryText != null) 'secondaryText': secondaryText,
      if (currencyCode != null) 'currencyCode': currencyCode,
    };
  }

  factory CalculationEntry.fromJson(Map<String, dynamic> json) {
    final parsedDate = DateTime.tryParse(json['timestamp'] as String? ?? '');
    return CalculationEntry(
      id: json['id'] as String? ?? '',
      timestamp: parsedDate ?? DateTime.fromMillisecondsSinceEpoch(0),
      type: CalculationType.fromName(json['type'] as String?),
      inputsSummary: json['inputsSummary'] as String? ?? '',
      resultText: json['resultText'] as String? ?? '',
      secondaryText: json['secondaryText'] as String?,
      currencyCode: json['currencyCode'] as String?,
    );
  }

  static String encodeList(List<CalculationEntry> entries) {
    final list = entries.map((e) => e.toJson()).toList(growable: false);
    return jsonEncode(list);
  }

  static List<CalculationEntry> decodeList(String rawJson) {
    if (rawJson.trim().isEmpty) {
      return <CalculationEntry>[];
    }
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) {
        return <CalculationEntry>[];
      }
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(CalculationEntry.fromJson)
          .where((e) => e.id.isNotEmpty)
          .toList();
    } catch (_) {
      return <CalculationEntry>[];
    }
  }
}
