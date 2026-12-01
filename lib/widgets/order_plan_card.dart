import 'package:material_ui/material_ui.dart';

import '../models/order_plan.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Expandable card showing one order plan: its date, total vs target, and its items.
class OrderPlanCard extends StatelessWidget {
  const OrderPlanCard({
    super.key,
    required this.plan,
    this.initiallyExpanded = false,
  });

  final OrderPlan plan;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: const Icon(Icons.receipt_long, color: AppTheme.popeyesOrange),
        title: Text(
          formatDisplayDate(plan.date),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${plan.items.length} items  |  ${formatCost(plan.totalCost)} of '
              '${formatCost(plan.targetCost)} target',
        ),
        children: [
          for (final OrderPlanItem item in plan.items)
            ListTile(
              dense: true,
              title: Text(item.name),
              trailing: Text(
                formatCost(item.cost),
                style: const TextStyle(color: AppTheme.popeyesRed),
              ),
            ),
        ],
      ),
    );
  }
}