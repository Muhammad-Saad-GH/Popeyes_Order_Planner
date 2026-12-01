/// A menu item and its price, stored as one row in the food_items table.
class FoodItem {
  final int? id;
  final String name;
  final double cost;

  const FoodItem({this.id, required this.name, required this.cost});

  /// Converts this item into a map for inserting or updating in SQLite.
  /// The id is left out when null so SQLite can auto-generate it.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'cost': cost,
    };
  }

  /// Builds a FoodItem from a row returned by a database query.
  factory FoodItem.fromMap(Map<String, Object?> map) {
    return FoodItem(
      id: map['id'] as int,
      name: map['name'] as String,
      cost: (map['cost'] as num).toDouble(),
    );
  }
}