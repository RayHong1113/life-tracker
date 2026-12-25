import 'package:flutter/material.dart';

/// Reusable confirmation dialog for destructive actions such as deleting
/// activities, categories, labels, or clearing excluded dates.
class ConfirmDeleteDialog extends StatelessWidget {
  final String title;
  final String? message;
  final Widget? content;
  final String cancelText;
  final String confirmText;
  final bool useFilledConfirmButton;

  const ConfirmDeleteDialog({
    super.key,
    required this.title,
    this.message,
    this.content,
    this.cancelText = 'Cancel',
    this.confirmText = 'Delete',
    this.useFilledConfirmButton = false,
  }) : assert(
          message != null || content != null,
          'Either message or content must be provided.',
        );

  /// Displays the confirmation dialog and returns `true` if confirmed.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    String? message,
    Widget? content,
    String cancelText = 'Cancel',
    String confirmText = 'Delete',
    bool useFilledConfirmButton = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmDeleteDialog(
        title: title,
        message: message,
        content: content,
        cancelText: cancelText,
        confirmText: confirmText,
        useFilledConfirmButton: useFilledConfirmButton,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: content ?? Text(message!),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelText),
        ),
        if (useFilledConfirmButton)
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: Text(confirmText),
          )
        else
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              confirmText,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
      ],
    );
  }
}
