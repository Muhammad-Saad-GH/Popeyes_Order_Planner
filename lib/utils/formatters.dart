/// Formats a cost as a dollar amount, e.g. 7.5 -> "$7.50".
String formatCost(double cost) => '\$${cost.toStringAsFixed(2)}';