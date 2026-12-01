import 'package:material_ui/material_ui.dart';

/// Shows a yes/no confirmation dialog and returns true only if the user confirms.
Future<bool> showConfirmDialog(
    BuildContext context, {
      required String title,
      required String message,
      String confirmLabel = 'Delete',
    }) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}