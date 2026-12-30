import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/fare_check.dart';
import 'models/fare_tariff.dart';
import 'screens/calculator_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/tariff_screen.dart';
import 'theme/app_theme.dart';

class FairAutoApp extends StatefulWidget {
  const FairAutoApp({super.key});

  @override
  State<FairAutoApp> createState() => _FairAutoAppState();
}

class _FairAutoAppState extends State<FairAutoApp> {
  int _selectedIndex = 0;
  final List<FareCheck> _history = [];
  FareTariff _tariff = const FareTariff();
  bool _isLoadingData = true;
  Object? _savedDataError;

  @override
  void initState() {
    super.initState();
    _loadSavedData();
  }

  Future<void> _loadSavedData() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedTariff = preferences.getString('fair_auto_tariff');
      final tariffData = savedTariff == null ? null : jsonDecode(savedTariff);
      if (tariffData != null && tariffData is! Map<String, dynamic>) {
        throw const FormatException('Saved tariff settings are invalid');
      }
      final tariff = savedTariff == null
          ? const FareTariff()
          : FareTariff.fromJson(tariffData);
      final savedHistory = preferences.getString('fair_auto_history');
      final historyData = savedHistory == null
          ? null
          : jsonDecode(savedHistory);
      if (historyData != null && historyData is! List<dynamic>) {
        throw const FormatException('Saved trip history is invalid.');
      }
      final List<FareCheck> history = historyData == null
          ? []
          : historyData.map<FareCheck>((item) {
              if (item is! Map<String, dynamic>) {
                throw const FormatException('Saved trip record is invalid.');
              }
              return FareCheck.fromJson(item);
            }).toList();
      if (!mounted) return;
      setState(() {
        _tariff = tariff;
        _history
          ..clear()
          ..addAll(history);
        _savedDataError = null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _savedDataError = error);
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  Future<void> _saveTariff(FareTariff tariff) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      'fair_auto_tariff',
      jsonEncode(tariff.toJson()),
    );
    if (!saved) throw Exception('Tariff settings could not be stored');
    if (mounted) setState(() => _tariff = tariff);
  }

  Future<void> _saveCheck(FareCheck check) async {
    final updatedHistory = [check, ..._history];
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      'fair_auto_history',
      jsonEncode(updatedHistory.map((record) => record.toJson()).toList()),
    );
    if (!saved) throw Exception('The trip record could not be saved.');
    if (mounted) {
      setState(() {
        _history
          ..clear()
          ..addAll(updatedHistory);
      });
    }
  }

  Future<void> _deleteCheck(FareCheck check) async {
    final updatedHistory = List<FareCheck>.from(_history);
    final index = updatedHistory.indexOf(check);
    if (index < 0) throw Exception('That trip record no longer exists.');
    updatedHistory.removeAt(index);

    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      'fair_auto_history',
      jsonEncode(updatedHistory.map((record) => record.toJson()).toList()),
    );
    if (!saved) throw Exception('The trip record could not be deleted.');
    if (mounted) {
      setState(() {
        _history
          ..clear()
          ..addAll(updatedHistory);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      DashboardScreen(
        onCalculate: () => setState(() => _selectedIndex = 1),
        onTariffSettings: () => setState(() => _selectedIndex = 2),
        onHistory: () => setState(() => _selectedIndex = 3),
        onHelp: () => setState(() => _selectedIndex = 4),
        latestCheck: _history.isEmpty ? null : _history.first,
      ),
      CalculatorScreen(
        tariff: _tariff,
        onTariffSettings: () => setState(() => _selectedIndex = 2),
        onCheckSaved: _saveCheck,
      ),
      TariffScreen(tariff: _tariff, onTariffChanged: _saveTariff),
      HistoryScreen(checks: _history, onDeleteCheck: _deleteCheck),
      const GuideScreen(),
    ];

    return MaterialApp(
      title: 'fair auto',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: Scaffold(
        body: _isLoadingData
            ? const Center(child: Text('Loading saved app data...'))
            : _savedDataError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 40),
                      const SizedBox(height: 12),
                      const Text(
                        'Could not load saved app data.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text('$_savedDataError', textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () {
                          setState(() => _isLoadingData = true);
                          _loadSavedData();
                        },
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              )
            : IndexedStack(index: _selectedIndex, children: destinations),
        bottomNavigationBar: _isLoadingData || _savedDataError != null
            ? null
            : NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) =>
                    setState(() => _selectedIndex = index),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.calculate_outlined),
                    selectedIcon: Icon(Icons.calculate),
                    label: 'Calculate',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.tune_outlined),
                    selectedIcon: Icon(Icons.tune),
                    label: 'Tariff',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.history_outlined),
                    selectedIcon: Icon(Icons.history),
                    label: 'History',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.help_outline),
                    selectedIcon: Icon(Icons.help),
                    label: 'Help',
                  ),
                ],
              ),
      ),
    );
  }
}
