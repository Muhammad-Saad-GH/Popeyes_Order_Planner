import 'package:intl/intl.dart';

/// Formats a cost as a dollar amount, e.g. 7.5 -> "$7.50".
String formatCost(double cost) => '\$${cost.toStringAsFixed(2)}';

/// Formats a date for display, e.g. "Mon, Nov 30, 2026".
String formatDisplayDate(DateTime date) => DateFormat('EEE, MMM d, yyyy').format(date);

/// Formats a date the way it is stored in the database, e.g. "2026-11-30".
/// This format sorts correctly as text, which the plan list relies on.
String toDatabaseDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);