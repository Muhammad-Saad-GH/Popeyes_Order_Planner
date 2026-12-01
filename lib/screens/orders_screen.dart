import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/order_plan.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/order_plan_card.dart';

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
      for (final OrderPlan plan in plans) OrderPlanCard(key: ValueKey(plan.id), plan: plan),
    ];
  }
}