import 'package:material_ui/material_ui.dart';

/// Popeyes-inspired colours and the app-wide theme built from them.
class AppTheme {
  AppTheme._();

  static const Color popeyesOrange = Color(0xFFF47B20);
  static const Color popeyesRed = Color(0xFFB71C1C);
  static const Color cream = Color(0xFFFFF5E9);

  /// Returns the light theme passed to MaterialApp.
  static ThemeData get lightTheme {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: popeyesOrange,
      primary: popeyesOrange,
      onPrimary: Colors.white,
      secondary: popeyesRed,
      onSecondary: Colors.white,
      surface: cream,
    );

    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: cream,
      appBarTheme: const AppBarTheme(
        backgroundColor: popeyesOrange,
        foregroundColor: Colors.white,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: popeyesRed,
        foregroundColor: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: popeyesRed,
          foregroundColor: Colors.white,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: popeyesOrange.withValues(alpha: 0.25),
      ),
    );
  }
}