import 'package:shared_preferences/shared_preferences.dart';

import '../models/calculation_entry.dart';
import '../utils/currency_formatter.dart';

/// Persistence layer backed by `shared_preferences` for calculation history
/// and user preferences (currency and theme mode).
class HistoryService {
  static const String _historyKey = 'percent_discount_history_v1';
  static const String _currencyKey = 'percent_discount_currency_v1';
  static const String _themeModeKey = 'percent_discount_theme_mode_v1';
  static const int maxEntries = 200;

  /// Loads saved calculation entries sorted newest-first.
  Future<List<CalculationEntry>> loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) {
      return <CalculationEntry>[];
    }
    final entries = CalculationEntry.decodeList(raw);
    entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return entries;
  }

  /// Prepends [entry] to persisted history (capped at [maxEntries])
  /// and returns the updated list.
  Future<List<CalculationEntry>> addEntry(CalculationEntry entry) async {
    final current = await loadEntries();
    final updated = <CalculationEntry>[entry, ...current];
    if (updated.length > maxEntries) {
      updated.removeRange(maxEntries, updated.length);
    }
    await _saveEntries(updated);
    return updated;
  }

  /// Deletes the entry with [id] and returns the updated list.
  Future<List<CalculationEntry>> deleteEntry(String id) async {
    final current = await loadEntries();
    final updated = current.where((e) => e.id != id).toList();
    await _saveEntries(updated);
    return updated;
  }

  /// Removes all saved calculation entries.
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  Future<void> _saveEntries(List<CalculationEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, CalculationEntry.encodeList(entries));
  }

  /// Loads the preferred display currency, defaulting to [AppCurrency.inr].
  Future<AppCurrency> loadCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    return AppCurrency.fromCode(prefs.getString(_currencyKey));
  }

  /// Persists the selected display currency.
  Future<void> saveCurrency(AppCurrency currency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currencyKey, currency.code);
  }

  /// Loads the saved theme mode index (`0` = system, `1` = light, `2` = dark).
  Future<int> loadThemeModeIndex() async {
    final prefs = await SharedPreferences.getInstance();
    final idx = prefs.getInt(_themeModeKey) ?? 0;
    if (idx < 0 || idx > 2) {
      return 0;
    }
    return idx;
  }

  /// Persists the selected theme mode index.
  Future<void> saveThemeModeIndex(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeModeKey, index.clamp(0, 2));
  }
}
