import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const yellow = Color(0xFFFFD43B);
  static const ink = Color(0xFF191919);

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: yellow,
          brightness: Brightness.light,
        ).copyWith(
          primary: yellow,
          onPrimary: ink,
          secondary: ink,
          onSecondary: Colors.white,
          primaryContainer: const Color(0xFFFFE79A),
          onPrimaryContainer: ink,
          secondaryContainer: const Color(0xFFFFF1BE),
          onSecondaryContainer: ink,
          tertiary: const Color(0xFF856300),
          onTertiary: Colors.white,
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFFFFDF6),
      inputDecorationTheme: InputDecorationThemeData(
        labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        helperStyle: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        height: 78,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
    );
  }

  static ThemeData get dark {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: yellow,
          brightness: Brightness.dark,
        ).copyWith(
          primary: yellow,
          onPrimary: ink,
          secondary: yellow,
          onSecondary: ink,
          surface: const Color(0xFF1D1D1B),
          onSurface: const Color(0xFFFFF9E8),
          primaryContainer: const Color(0xFF4A3B00),
          onPrimaryContainer: const Color(0xFFFFE79A),
          secondaryContainer: const Color(0xFF393118),
          onSecondaryContainer: const Color(0xFFFFE79A),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF141414),
      inputDecorationTheme: const InputDecorationThemeData(
        labelStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        helperStyle: TextStyle(fontSize: 14),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        height: 78,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
    );
  }
}
