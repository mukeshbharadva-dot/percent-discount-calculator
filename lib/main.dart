import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'models/calculation_entry.dart';
import 'screens/discount_screen.dart';
import 'screens/history_screen.dart';
import 'screens/percentage_screen.dart';
import 'services/history_service.dart';
import 'utils/currency_formatter.dart';

const Color _seedTeal = Color(0xFF0F766E);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PercentDiscountApp());
}

/// Root Material 3 application for Percent & Discount Calculator.
class PercentDiscountApp extends StatefulWidget {
  const PercentDiscountApp({super.key, this.historyService});

  final HistoryService? historyService;

  @override
  State<PercentDiscountApp> createState() => _PercentDiscountAppState();
}

class _PercentDiscountAppState extends State<PercentDiscountApp> {
  late final HistoryService _historyService;

  ThemeMode _themeMode = ThemeMode.system;
  AppCurrency _currency = AppCurrency.inr;
  List<CalculationEntry> _historyEntries = <CalculationEntry>[];
  bool _isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    _historyService = widget.historyService ?? HistoryService();
    _loadPersistedState();
  }

  Future<void> _loadPersistedState() async {
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        _historyService.loadEntries(),
        _historyService.loadCurrency(),
        _historyService.loadThemeModeIndex(),
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _historyEntries = results[0] as List<CalculationEntry>;
        _currency = results[1] as AppCurrency;
        _themeMode = _themeModeFromIndex(results[2] as int);
        _isLoadingHistory = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingHistory = false;
      });
    }
  }

  ThemeMode _themeModeFromIndex(int index) {
    switch (index) {
      case 1:
        return ThemeMode.light;
      case 2:
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  int _themeModeToIndex(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 1;
      case ThemeMode.dark:
        return 2;
      case ThemeMode.system:
        return 0;
    }
  }

  Future<void> _cycleThemeMode() async {
    HapticFeedback.selectionClick();
    final ThemeMode nextMode;
    switch (_themeMode) {
      case ThemeMode.system:
        nextMode = ThemeMode.light;
      case ThemeMode.light:
        nextMode = ThemeMode.dark;
      case ThemeMode.dark:
        nextMode = ThemeMode.system;
    }
    setState(() {
      _themeMode = nextMode;
    });
    await _historyService.saveThemeModeIndex(_themeModeToIndex(nextMode));
  }

  Future<void> _handleCurrencyChanged(AppCurrency currency) async {
    setState(() {
      _currency = currency;
    });
    await _historyService.saveCurrency(currency);
  }

  Future<void> _handleSaveEntry(CalculationEntry entry) async {
    final updated = await _historyService.addEntry(entry);
    if (!mounted) {
      return;
    }
    setState(() {
      _historyEntries = updated;
    });
  }

  Future<void> _handleDeleteEntry(String id) async {
    final updated = await _historyService.deleteEntry(id);
    if (!mounted) {
      return;
    }
    setState(() {
      _historyEntries = updated;
    });
  }

  Future<void> _handleClearAll() async {
    await _historyService.clearAll();
    if (!mounted) {
      return;
    }
    setState(() {
      _historyEntries = <CalculationEntry>[];
    });
  }

  ThemeData _buildTheme(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seedTeal,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        indicatorColor: colorScheme.primaryContainer,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Percent & Discount',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: _CalculatorShell(
        themeMode: _themeMode,
        currency: _currency,
        historyEntries: _historyEntries,
        isLoadingHistory: _isLoadingHistory,
        onCycleThemeMode: _cycleThemeMode,
        onCurrencyChanged: _handleCurrencyChanged,
        onSaveEntry: _handleSaveEntry,
        onDeleteEntry: _handleDeleteEntry,
        onClearAll: _handleClearAll,
      ),
    );
  }
}

class _CalculatorShell extends StatefulWidget {
  const _CalculatorShell({
    required this.themeMode,
    required this.currency,
    required this.historyEntries,
    required this.isLoadingHistory,
    required this.onCycleThemeMode,
    required this.onCurrencyChanged,
    required this.onSaveEntry,
    required this.onDeleteEntry,
    required this.onClearAll,
  });

  final ThemeMode themeMode;
  final AppCurrency currency;
  final List<CalculationEntry> historyEntries;
  final bool isLoadingHistory;
  final VoidCallback onCycleThemeMode;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final ValueChanged<CalculationEntry> onSaveEntry;
  final ValueChanged<String> onDeleteEntry;
  final VoidCallback onClearAll;

  @override
  State<_CalculatorShell> createState() => _CalculatorShellState();
}

class _CalculatorShellState extends State<_CalculatorShell> {
  int _selectedIndex = 0;

  static const List<String> _titles = <String>[
    'Discount Calculator',
    'Percentage Calculator',
    'Calculation History',
  ];

  IconData _themeIcon(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return Icons.light_mode_rounded;
      case ThemeMode.dark:
        return Icons.dark_mode_rounded;
      case ThemeMode.system:
        return Icons.brightness_auto_rounded;
    }
  }

  String _themeTooltip(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Theme: Light (tap for Dark)';
      case ThemeMode.dark:
        return 'Theme: Dark (tap for System)';
      case ThemeMode.system:
        return 'Theme: System (tap for Light)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyCount = widget.historyEntries.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: <Widget>[
          IconButton(
            tooltip: _themeTooltip(widget.themeMode),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(_themeIcon(widget.themeMode)),
            onPressed: widget.onCycleThemeMode,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: <Widget>[
            DiscountScreen(
              currency: widget.currency,
              onCurrencyChanged: widget.onCurrencyChanged,
              onSaveEntry: widget.onSaveEntry,
            ),
            PercentageScreen(onSaveEntry: widget.onSaveEntry),
            HistoryScreen(
              entries: widget.historyEntries,
              isLoading: widget.isLoadingHistory,
              onDeleteEntry: widget.onDeleteEntry,
              onClearAll: widget.onClearAll,
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          HapticFeedback.selectionClick();
          FocusScope.of(context).unfocus();
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: <NavigationDestination>[
          const NavigationDestination(
            icon: Icon(Icons.local_offer_outlined),
            selectedIcon: Icon(Icons.local_offer_rounded),
            label: 'Discount',
          ),
          const NavigationDestination(
            icon: Icon(Icons.percent_rounded),
            selectedIcon: Icon(Icons.percent_rounded),
            label: 'Percentage',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: historyCount > 0,
              label: Text(historyCount > 99 ? '99+' : '$historyCount'),
              child: const Icon(Icons.history_rounded),
            ),
            selectedIcon: Badge(
              isLabelVisible: historyCount > 0,
              label: Text(historyCount > 99 ? '99+' : '$historyCount'),
              child: const Icon(Icons.history_rounded),
            ),
            label: 'History',
          ),
        ],
      ),
    );
  }
}
