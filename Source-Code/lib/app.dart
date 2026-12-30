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
  bool _isLoadingTariff = true;
  Object? _tariffLoadError;

  @override
  void initState() {
    super.initState();
    _loadTariff();
  }

  Future<void> _loadTariff() async {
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
      if (!mounted) return;
      setState(() {
        _tariff = tariff;
        _tariffLoadError = null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _tariffLoadError = error);
    } finally {
      if (mounted) setState(() => _isLoadingTariff = false);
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

  void _saveCheck(FareCheck check) {
    setState(() {
      _history.insert(0, check);
    });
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
      HistoryScreen(checks: _history),
      const GuideScreen(),
    ];

    return MaterialApp(
      title: 'fair auto',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: Scaffold(
        body: _isLoadingTariff
            ? const Center(child: Text('Loading tariff settings...'))
            : _tariffLoadError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 40),
                      const SizedBox(height: 12),
                      const Text(
                        'Could not load saved tariff settings.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text('$_tariffLoadError', textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () {
                          setState(() => _isLoadingTariff = true);
                          _loadTariff();
                        },
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              )
            : IndexedStack(index: _selectedIndex, children: destinations),
        bottomNavigationBar: _isLoadingTariff || _tariffLoadError != null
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
