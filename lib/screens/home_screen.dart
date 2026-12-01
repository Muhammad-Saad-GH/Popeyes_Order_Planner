import 'package:material_ui/material_ui.dart';

import 'menu_screen.dart'; // Menu tab content
import 'planner_screen.dart'; // Planner tab content

/// Main screen with bottom navigation between the Menu, Planner and Orders sections.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const List<String> _titles = ['Menu', 'Plan an Order', 'Order Plans'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: CircleAvatar(
            backgroundColor: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Image.asset('assets/images/logo.png'),
            ),
          ),
        ),
        title: Text(_titles[_selectedIndex]),
      ),
      body: switch (_selectedIndex) { 0 => const MenuScreen(), 1 => const PlannerScreen(), _ => _ComingSoonPage(sectionName: _titles[_selectedIndex]) }, // Picks the screen for the selected tab
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.restaurant_menu), label: 'Menu'),
          NavigationDestination(icon: Icon(Icons.shopping_bag), label: 'Planner'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Orders'),
        ],
      ),
    );
  }
}

/// Temporary branded placeholder shown until each section is built.
class _ComingSoonPage extends StatelessWidget {
  const _ComingSoonPage({required this.sectionName});

  final String sectionName;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/images/logo.png', height: 120),
          const SizedBox(height: 16),
          Text(
            'Popeyes Order Planner',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('$sectionName coming soon', style: textTheme.bodyLarge),
        ],
      ),
    );
  }
}