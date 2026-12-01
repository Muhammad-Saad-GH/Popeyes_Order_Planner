import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/order_plan.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/confirm_dialog.dart'; // Delete confirmation
import '../widgets/order_plan_card.dart';
import 'planner_screen.dart'; // Reused in edit mode

/// Shows saved order plans: a search for the plan on a given date,
/// and a list of every plan ordered by date, newest first.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<OrderPlan>> _plansFuture;

  DateTime? _searchDate;
  OrderPlan? _searchResult;

  @override
  void initState() {
    super.initState();
    _plansFuture = DatabaseHelper.instance.getOrderPlans();
  }

  /// Reloads every plan from the database. Used by pull-to-refresh.
  Future<void> _refreshPlans() async {
    final Future<List<OrderPlan>> plansFuture = DatabaseHelper.instance.getOrderPlans();
    setState(() => _plansFuture = plansFuture);
    await plansFuture;
  }

  /// Reloads the plan list and re-runs the current date search, if any,
  /// so both show the latest data after a plan is edited or deleted.
  Future<void> _reloadAfterChange() async {
    final DateTime? searchDate = _searchDate;
    final OrderPlan? updatedResult = searchDate == null
        ? null
        : await DatabaseHelper.instance.getOrderPlanByDate(searchDate);
    if (!mounted) {
      return;
    }
    setState(() {
      _plansFuture = DatabaseHelper.instance.getOrderPlans();
      _searchResult = updatedResult;
    });
  }

  /// Shows a short message at the bottom of the screen.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Opens the planner in edit mode for this plan and reloads if it was updated.
  Future<void> _editPlan(OrderPlan plan) async {
    final bool? updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Edit Order Plan')),
          body: PlannerScreen(existingPlan: plan),
        ),
      ),
    );
    if (updated != true || !mounted) {
      return;
    }
    await _reloadAfterChange();
    _showMessage('Order plan updated.');
  }

  /// Asks for confirmation, then deletes the plan and reloads the list.
  Future<void> _deletePlan(OrderPlan plan) async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Delete Order Plan',
      message: 'Delete the order plan for ${formatDisplayDate(plan.date)}?',
    );
    if (!confirmed) {
      return;
    }
    await DatabaseHelper.instance.deleteOrderPlan(plan.id!);
    if (!mounted) {
      return;
    }
    await _reloadAfterChange();
    _showMessage('Order plan deleted.');
  }

  /// Lets the user pick a date, then looks up the plan saved for that date.
  Future<void> _searchByDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _searchDate ?? DateUtils.dateOnly(DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Find plan for date',
    );
    if (pickedDate == null) {
      return;
    }
    final OrderPlan? plan = await DatabaseHelper.instance.getOrderPlanByDate(pickedDate);
    if (!mounted) {
      return;
    }
    setState(() {
      _searchDate = pickedDate;
      _searchResult = plan;
    });
  }

  /// Hides the current search result.
  void _clearSearch() {
    setState(() {
      _searchDate = null;
      _searchResult = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refreshPlans,
      child: FutureBuilder<List<OrderPlan>>(
        future: _plansFuture,
        builder: (context, snapshot) {
          // Always scrollable so pull-to-refresh works even when the list is short.
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            children: [
              _buildSearchSection(),
              const SizedBox(height: 16),
              _buildSectionTitle('All order plans (newest first)'),
              const SizedBox(height: 8),
              ..._buildPlanList(snapshot),
            ],
          );
        },
      ),
    );
  }

  /// Bold heading used above each section.
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
    );
  }

  /// Date search button plus the result: the found plan or a not-found message.
  Widget _buildSearchSection() {
    final DateTime? searchDate = _searchDate;
    final OrderPlan? searchResult = _searchResult;

    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle('Find a plan by date'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _searchByDate,
                    icon: const Icon(Icons.search),
                    label: Text(searchDate == null ? 'Pick a date' : formatDisplayDate(searchDate)),
                  ),
                ),
                if (searchDate != null)
                  IconButton(
                    onPressed: _clearSearch,
                    icon: const Icon(Icons.close),
                    tooltip: 'Clear search',
                  ),
              ],
            ),
            if (searchDate != null) ...[
              const SizedBox(height: 8),
              if (searchResult != null)
                OrderPlanCard(
                  key: ValueKey('search-${searchResult.id}'),
                  plan: searchResult,
                  initiallyExpanded: true,
                  onEdit: () => _editPlan(searchResult), // Edit from the search result
                  onDelete: () => _deletePlan(searchResult), // Delete from the search result
                )
              else
                Text(
                  'No order plan found for ${formatDisplayDate(searchDate)}.',
                  style: const TextStyle(color: AppTheme.popeyesRed),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// One card per saved plan, or a loading, error or empty message.
  List<Widget> _buildPlanList(AsyncSnapshot<List<OrderPlan>> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (snapshot.hasError) {
      return [Text('Could not load order plans: ${snapshot.error}')];
    }

    final List<OrderPlan> plans = snapshot.data ?? [];
    if (plans.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('No order plans saved yet. Create one in the Planner tab.')),
        ),
      ];
    }
    // Keys keep each card's expanded state tied to its plan when the list reloads.
    return [
      for (final OrderPlan plan in plans)
        OrderPlanCard(
          key: ValueKey(plan.id),
          plan: plan,
          onEdit: () => _editPlan(plan), // Opens the planner in edit mode
          onDelete: () => _deletePlan(plan), // Confirms, then deletes
        ),
    ];
  }
}