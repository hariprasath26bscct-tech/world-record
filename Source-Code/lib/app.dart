import 'package:material_ui/material_ui.dart';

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
      TariffScreen(
        tariff: _tariff,
        onTariffChanged: (tariff) => setState(() => _tariff = tariff),
      ),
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
        body: IndexedStack(index: _selectedIndex, children: destinations),
        bottomNavigationBar: NavigationBar(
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
