import '../utils/formatters.dart';
import 'food_item.dart';

/// One food item inside a saved order plan.
/// Its name and cost are a snapshot taken when the plan was saved.
class OrderPlanItem {
  final int? id;
  final int? foodItemId;
  final String name;
  final double cost;

  const OrderPlanItem({
    this.id,
    this.foodItemId,
    required this.name,
    required this.cost,
  });

  /// Creates a plan item from a menu item, copying its current name and cost.
  factory OrderPlanItem.fromFoodItem(FoodItem foodItem) {
    return OrderPlanItem(
      foodItemId: foodItem.id,
      name: foodItem.name,
      cost: foodItem.cost,
    );
  }

  /// Builds a plan item from a row in the order_plan_items table.
  factory OrderPlanItem.fromMap(Map<String, Object?> map) {
    return OrderPlanItem(
      id: map['id'] as int,
      foodItemId: map['food_item_id'] as int?,
      name: map['item_name'] as String,
      cost: (map['item_cost'] as num).toDouble(),
    );
  }

  /// Converts this item into a row for order_plan_items, linked to its plan.
  Map<String, Object?> toMap(int planId) {
    return {
      'plan_id': planId,
      'food_item_id': foodItemId,
      'item_name': name,
      'item_cost': cost,
    };
  }
}

/// A saved order plan: a date, a target cost and the items chosen for that day.
class OrderPlan {
  final int? id;
  final DateTime date;
  final double targetCost;
  final List<OrderPlanItem> items;

  const OrderPlan({
    this.id,
    required this.date,
    required this.targetCost,
    this.items = const [],
  });

  /// Total cost of every item in the plan.
  double get totalCost => items.fold<double>(0, (sum, item) => sum + item.cost);

  /// Builds a plan from an order_plans row and the item rows that belong to it.
  factory OrderPlan.fromMap(Map<String, Object?> map, List<OrderPlanItem> items) {
    return OrderPlan(
      id: map['id'] as int,
      date: DateTime.parse(map['plan_date'] as String),
      targetCost: (map['target_cost'] as num).toDouble(),
      items: items,
    );
  }

  /// Converts the plan (without its items) into a row for order_plans.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'plan_date': toDatabaseDate(date),
      'target_cost': targetCost,
    };
  }
}