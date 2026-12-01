import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const PopeyesOrderPlannerApp());
}

/// Root widget that applies the Popeyes theme and opens the home screen.
class PopeyesOrderPlannerApp extends StatelessWidget {
  const PopeyesOrderPlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Popeyes Order Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const HomeScreen(),
    );
  }
}