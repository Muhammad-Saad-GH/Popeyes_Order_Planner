import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';

/// Dialog for adding a new food item or editing an existing one.
/// Pops with the filled-in FoodItem, or null if the user cancels.
class FoodItemDialog extends StatefulWidget {
  const FoodItemDialog({super.key, this.existingItem});

  final FoodItem? existingItem;

  @override
  State<FoodItemDialog> createState() => _FoodItemDialogState();
}

class _FoodItemDialogState extends State<FoodItemDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _costController;

  bool get _isEditing => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existingItem?.name ?? '');
    _costController = TextEditingController(
      text: widget.existingItem?.cost.toStringAsFixed(2) ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _costController.dispose();
    super.dispose();
  }

  /// Requires a non-empty name.
  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter a name';
    }
    return null;
  }

  /// Requires a number greater than zero.
  String? _validateCost(String? value) {
    final double? cost = double.tryParse(value?.trim() ?? '');
    if (cost == null || cost <= 0) {
      return 'Enter a cost greater than 0';
    }
    return null;
  }

  /// Validates the form and closes the dialog with the resulting item.
  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final FoodItem item = FoodItem(
      id: widget.existingItem?.id,
      name: _nameController.text.trim(),
      cost: double.parse(_costController.text.trim()),
    );
    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Food Item' : 'Add Food Item'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name'),
              textCapitalization: TextCapitalization.words,
              validator: _validateName,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _costController,
              decoration: const InputDecoration(labelText: 'Cost', prefixText: '\$ '),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: _validateCost,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(_isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}