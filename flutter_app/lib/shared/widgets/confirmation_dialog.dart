import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';

/// Utility widget for showing confirmation dialogs
class ConfirmationDialog {
  /// Show a confirmation dialog
  static Future<bool?> show({
    required BuildContext context,
    required String title,
    required String message,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    Color? confirmColor,
    bool isDestructive = false,
  }) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelText),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDestructive
                  ? (confirmColor ?? Colors.red)
                  : (confirmColor ?? Theme.of(context).colorScheme.primary),
              foregroundColor: Colors.white,
            ),
            child: Text(confirmText),
          ),
        ],
      ),
    );
  }

  /// Show a delete confirmation dialog
  static Future<bool?> showDelete({
    required BuildContext context,
    required String itemName,
    String? additionalMessage,
  }) async {
    final loc = AppLocalizations.of(context)!;
    return show(
      context: context,
      title: loc.deleteItemTitle.replaceAll('{item}', itemName),
      message: additionalMessage ??
          loc.deleteCustomerConfirm.replaceAll('{name}', itemName),
      confirmText: loc.delete,
      cancelText: loc.cancel,
      isDestructive: true,
    );
  }
}
