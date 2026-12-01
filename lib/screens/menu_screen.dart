import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Lists every food item stored in the database along with its cost.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late Future<List<FoodItem>> _foodItemsFuture;

  @override
  void initState() {
    super.initState();
    _foodItemsFuture = DatabaseHelper.instance.getFoodItems();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FoodItem>>(
      future: _foodItemsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Could not load the menu: ${snapshot.error}'));
        }

        final List<FoodItem> foodItems = snapshot.data ?? [];
        if (foodItems.isEmpty) {
          return const Center(child: Text('No food items yet.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: foodItems.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final FoodItem item = foodItems[index];
            return Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.fastfood, color: AppTheme.popeyesOrange),
                title: Text(item.name),
                trailing: Text(
                  formatCost(item.cost),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.popeyesRed,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}