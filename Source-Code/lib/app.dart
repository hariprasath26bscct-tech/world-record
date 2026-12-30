import 'package:material_ui/material_ui.dart';

import 'models/fare_check.dart';
import 'screens/calculator_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'theme/app_theme.dart';

class FairAutoApp extends StatefulWidget {
  const FairAutoApp({super.key});

  @override
  State<FairAutoApp> createState() => _FairAutoAppState();
}

class _FairAutoAppState extends State<FairAutoApp> {
  int _selectedIndex = 0;
  final List<FareCheck> _history = [];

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
        latestCheck: _history.isEmpty ? null : _history.first,
      ),
      CalculatorScreen(onCheckSaved: _saveCheck),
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
              label: 'Check fare',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'History',
            ),
            NavigationDestination(
              icon: Icon(Icons.lightbulb_outline),
              selectedIcon: Icon(Icons.lightbulb),
              label: 'Know more',
            ),
          ],
        ),
      ),
    );
  }
}
