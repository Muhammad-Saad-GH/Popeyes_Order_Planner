import 'package:material_ui/material_ui.dart';

import 'menu_screen.dart'; // Menu tab content
import 'orders_screen.dart'; // Orders tab content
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
      body: switch (_selectedIndex) { 0 => const MenuScreen(), 1 => const PlannerScreen(), _ => const OrdersScreen() }, // Picks the screen for the selected tab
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