import 'package:material_ui/material_ui.dart';

import '../models/order_plan.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Expandable card showing one order plan: its date, total vs target, and its items.
/// Shows Edit and Delete buttons when [onEdit] and [onDelete] are provided.
class OrderPlanCard extends StatelessWidget {
  const OrderPlanCard({
    super.key,
    required this.plan,
    this.initiallyExpanded = false,
    this.onEdit,
    this.onDelete,
  });

  final OrderPlan plan;
  final bool initiallyExpanded;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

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
          // Action buttons shown under the items when the card is expanded.
          if (onEdit != null || onDelete != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  if (onEdit != null)
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit'),
                    ),
                  if (onDelete != null)
                    TextButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                      style: TextButton.styleFrom(foregroundColor: AppTheme.popeyesRed),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}