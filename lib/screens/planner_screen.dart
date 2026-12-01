import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../models/order_plan.dart'; // Used to build the plan being saved
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Lets the user set a target cost per day, pick a date and select food items.
/// The total of the selected items is never allowed to go over the target cost.
/// When [existingPlan] is given, the screen edits that plan instead of creating a new one.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, this.existingPlan});

  final OrderPlan? existingPlan;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final TextEditingController _targetCostController = TextEditingController();
  final Set<int> _selectedItemIds = {};

  List<FoodItem> _foodItems = [];
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  bool _isLoading = true;
  bool _isSaving = false; // Disables the save button while a save is running

  /// True when this screen was opened to edit a saved plan.
  bool get _isEditing => widget.existingPlan != null;

  @override
  void initState() {
    super.initState();
    _fillFromExistingPlan(); // Edit mode: start with the plan's target cost and date
    _loadFoodItems();
  }

  @override
  void dispose() {
    _targetCostController.dispose();
    super.dispose();
  }

  /// In edit mode, copies the plan's target cost and date into the form.
  void _fillFromExistingPlan() {
    final OrderPlan? plan = widget.existingPlan;
    if (plan == null) {
      return;
    }
    _targetCostController.text = plan.targetCost.toStringAsFixed(2);
    _selectedDate = plan.date;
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
      _preselectExistingPlanItems(items); // Edit mode: tick the plan's current items
    });
  }

  /// In edit mode, ticks the plan's items that are still on the menu.
  /// Items deleted from the menu since the plan was saved can't be re-selected.
  void _preselectExistingPlanItems(List<FoodItem> menuItems) {
    final OrderPlan? plan = widget.existingPlan;
    if (plan == null) {
      return;
    }
    final Set<int?> menuItemIds = menuItems.map((item) => item.id).toSet();
    for (final OrderPlanItem planItem in plan.items) {
      final int? foodItemId = planItem.foodItemId;
      if (foodItemId != null && menuItemIds.contains(foodItemId)) {
        _selectedItemIds.add(foodItemId);
      }
    }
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

  /// A plan can be saved only with a valid target, at least one item, and a total within the target.
  bool get _canSave {
    return _targetCost != null && _selectedItemIds.isNotEmpty && !_isOverTarget && !_isSaving;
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

  /// Saves the selected items with the chosen date and target cost. Creates a new plan,
  /// or in edit mode updates the existing plan and closes the screen.
  /// Only one plan is allowed per date, so an existing date is rejected with a message.
  Future<void> _saveOrderPlan() async {
    final double? target = _targetCost;
    if (target == null) {
      return;
    }

    setState(() => _isSaving = true);

    final bool dateTaken = await DatabaseHelper.instance.isPlanDateTaken(
      _selectedDate,
      excludePlanId: widget.existingPlan?.id,
    );
    if (!mounted) {
      return;
    }
    if (dateTaken) {
      setState(() => _isSaving = false);
      _showMessage(
        'A plan already exists for ${formatDisplayDate(_selectedDate)}. '
            'Pick another date or edit that plan in the Orders tab.',
        isError: true,
      );
      return;
    }

    final OrderPlan plan = OrderPlan(
      id: widget.existingPlan?.id,
      date: _selectedDate,
      targetCost: target,
      items: _foodItems
          .where((item) => _selectedItemIds.contains(item.id))
          .map(OrderPlanItem.fromFoodItem)
          .toList(),
    );

    // Edit mode: update the plan and return true so the Orders screen reloads.
    if (_isEditing) {
      await DatabaseHelper.instance.updateOrderPlan(plan);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
      return;
    }

    await DatabaseHelper.instance.insertOrderPlan(plan);
    if (!mounted) {
      return;
    }

    setState(() {
      _selectedItemIds.clear();
      _isSaving = false;
    });
    _showMessage('Order plan saved for ${formatDisplayDate(plan.date)}.');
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
        _buildSaveBar(), // Save button pinned under the item list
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

  /// Full-width save button, disabled until the plan is valid.
  Widget _buildSaveBar() {
    final String action = _isEditing ? 'Update' : 'Save'; // Button wording depends on mode
    return Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _canSave ? _saveOrderPlan : null,
          icon: const Icon(Icons.save),
          label: Text('$action Order Plan (${_selectedItemIds.length} items)'),
        ),
      ),
    );
  }
}