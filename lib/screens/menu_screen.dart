import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/food_item_dialog.dart';

/// Lists every food item stored in the database along with its cost,
/// and lets the user add, edit and delete items.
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

  /// Re-reads the food items so the list shows the latest database state.
  void _refreshFoodItems() {
    setState(() {
      _foodItemsFuture = DatabaseHelper.instance.getFoodItems();
    });
  }

  /// Shows a short confirmation message at the bottom of the screen.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Opens the add dialog and inserts the new item if the user saves it.
  Future<void> _addFoodItem() async {
    final FoodItem? newItem = await showDialog<FoodItem>(
      context: context,
      builder: (_) => const FoodItemDialog(),
    );
    if (newItem == null) {
      return;
    }
    await DatabaseHelper.instance.insertFoodItem(newItem);
    if (!mounted) {
      return;
    }
    _refreshFoodItems();
    _showMessage('Added ${newItem.name}');
  }

  /// Opens the edit dialog pre-filled with the item and saves any changes.
  Future<void> _editFoodItem(FoodItem item) async {
    final FoodItem? updatedItem = await showDialog<FoodItem>(
      context: context,
      builder: (_) => FoodItemDialog(existingItem: item),
    );
    if (updatedItem == null) {
      return;
    }
    await DatabaseHelper.instance.updateFoodItem(updatedItem);
    if (!mounted) {
      return;
    }
    _refreshFoodItems();
    _showMessage('Updated ${updatedItem.name}');
  }

  /// Asks for confirmation, then deletes the item from the database.
  Future<void> _deleteFoodItem(FoodItem item) async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Delete Food Item',
      message: 'Remove "${item.name}" from the menu?',
    );
    if (!confirmed) {
      return;
    }
    await DatabaseHelper.instance.deleteFoodItem(item.id!);
    if (!mounted) {
      return;
    }
    _refreshFoodItems();
    _showMessage('Deleted ${item.name}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addFoodItem,
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),
      body: FutureBuilder<List<FoodItem>>(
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
            return const Center(child: Text('No food items yet. Tap Add Item to create one.'));
          }

          // Extra bottom padding keeps the last item visible above the Add Item button.
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: foodItems.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final FoodItem item = foodItems[index];
              return Card(
                color: Colors.white,
                child: ListTile(
                  leading: const Icon(Icons.fastfood, color: AppTheme.popeyesOrange),
                  title: Text(item.name),
                  onTap: () => _editFoodItem(item),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatCost(item.cost),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.popeyesRed,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Delete',
                        onPressed: () => _deleteFoodItem(item),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}