import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Lets the user set a target cost per day, pick a date and select food items.
/// The total of the selected items is never allowed to go over the target cost.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final TextEditingController _targetCostController = TextEditingController();
  final Set<int> _selectedItemIds = {};

  List<FoodItem> _foodItems = [];
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFoodItems();
  }

  @override
  void dispose() {
    _targetCostController.dispose();
    super.dispose();
  }

  /// Loads the current menu from the database for the selection list.
  Future<void> _loadFoodItems() async {
    final List<FoodItem> items = await DatabaseHelper.instance.getFoodItems();
    if (!mounted) {
      return;
    }
    setState(() {
      _foodItems = items;
      _isLoading = false;
    });
  }

  /// Converts dollars to whole cents so comparisons avoid floating point errors.
  static int _toCents(double amount) => (amount * 100).round();

  /// The target cost typed by the user, or null if it isn't a positive number.
  double? get _targetCost {
    final double? value = double.tryParse(_targetCostController.text.trim());
    if (value == null || value <= 0) {
      return null;
    }
    return value;
  }

  /// Sum of the costs of all currently selected items.
  double get _totalCost {
    return _foodItems
        .where((item) => _selectedItemIds.contains(item.id))
        .fold<double>(0, (sum, item) => sum + item.cost);
  }

  /// True when the selected items cost more than the target, e.g. after the
  /// user lowers the target below an existing selection.
  bool get _isOverTarget {
    final double? target = _targetCost;
    return target != null && _toCents(_totalCost) > _toCents(target);
  }

  /// Shows a message at the bottom of the screen, replacing any current one.
  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppTheme.popeyesRed : null,
        ),
      );
  }

  /// Opens a date picker and stores the chosen date.
  Future<void> _pickDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (pickedDate != null) {
      setState(() => _selectedDate = pickedDate);
    }
  }

  /// Selects or unselects an item. Selecting is blocked when no target is set
  /// or when the item would push the total over the target cost.
  void _toggleItem(FoodItem item) {
    if (_selectedItemIds.contains(item.id)) {
      setState(() => _selectedItemIds.remove(item.id));
      return;
    }

    final double? target = _targetCost;
    if (target == null) {
      _showMessage('Enter a target cost before selecting items.', isError: true);
      return;
    }

    final double newTotal = _totalCost + item.cost;
    if (_toCents(newTotal) > _toCents(target)) {
      _showMessage(
        "Can't add ${item.name}: the total would be ${formatCost(newTotal)}, "
            'which is over your target of ${formatCost(target)}.',
        isError: true,
      );
      return;
    }

    setState(() => _selectedItemIds.add(item.id!));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        _buildPlanInputs(),
        _buildBudgetSummary(),
        const Divider(height: 1),
        Expanded(child: _buildItemList()),
      ],
    );
  }

  /// Target cost field and date picker button.
  Widget _buildPlanInputs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        children: [
          TextField(
            controller: _targetCostController,
            decoration: const InputDecoration(
              labelText: 'Target cost per day',
              prefixText: '\$ ',
              border: OutlineInputBorder(),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.event, color: AppTheme.popeyesOrange),
              const SizedBox(width: 8),
              Expanded(child: Text(formatDisplayDate(_selectedDate))),
              OutlinedButton(
                onPressed: _pickDate,
                child: const Text('Change date'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Running total, remaining budget and a progress bar toward the target.
  Widget _buildBudgetSummary() {
    final double? target = _targetCost;
    final double total = _totalCost;
    final bool isOverTarget = _isOverTarget;
    final Color statusColor = isOverTarget ? AppTheme.popeyesRed : AppTheme.popeyesOrange;
    final double progress = target == null ? 0 : (total / target).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: ${formatCost(total)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                target == null ? 'No target set' : 'Remaining: ${formatCost(target - total)}',
                style: TextStyle(color: statusColor, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            color: statusColor,
            backgroundColor: AppTheme.popeyesOrange.withValues(alpha: 0.2),
          ),
          if (isOverTarget)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Your selection is over the new target. Unselect some items.',
                style: TextStyle(color: AppTheme.popeyesRed),
              ),
            ),
        ],
      ),
    );
  }

  /// Checkbox list of every menu item.
  Widget _buildItemList() {
    if (_foodItems.isEmpty) {
      return const Center(child: Text('No food items on the menu yet.'));
    }
    return ListView.builder(
      itemCount: _foodItems.length,
      itemBuilder: (context, index) {
        final FoodItem item = _foodItems[index];
        return CheckboxListTile(
          value: _selectedItemIds.contains(item.id),
          onChanged: (_) => _toggleItem(item),
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppTheme.popeyesOrange,
          title: Text(item.name),
          secondary: Text(
            formatCost(item.cost),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.popeyesRed,
            ),
          ),
        );
      },
    );
  }
}