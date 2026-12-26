import 'package:flutter/material.dart';

import '../../core/di/injection.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/sync/sync_service.dart';
import '../theme/app_theme.dart';

/// Sends this device's queued changes before signing out, then asks.
///
/// Signing out wipes the local database, so anything still queued would be
/// lost. The queue is pushed first; if anything is left (offline, or a
/// change the server refused), the confirmation says how many changes will
/// be lost. Returns true when the user confirms.
Future<bool> confirmSignOut(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final unsynced = await _pushAndCount(context);
  if (!context.mounted) return false;
  return showSignOutConfirmation(
    context,
    title: title,
    message: message,
    unsyncedCount: unsynced,
  );
}

Future<int> _pushAndCount(BuildContext context) async {
  final loc = AppLocalizations.of(context)!;
  final sync = getIt<SyncService>();
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      content: Row(
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(loc.syncingBeforeSignOut)),
        ],
      ),
    ),
  );
  try {
    await sync
        .pushQueuedOperations(limit: 500)
        .timeout(const Duration(seconds: 30));
  } catch (_) {
    // Offline or slow: whatever is left is counted below.
  }
  final health = await sync.getLocalSyncQueueHealth();
  if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
  return (health['pending_count'] as int? ?? 0) +
      (health['failed_count'] as int? ?? 0);
}

/// The sign-out question, with a warning when [unsyncedCount] changes would
/// be lost.
Future<bool> showSignOutConfirmation(
  BuildContext context, {
  required String title,
  required String message,
  required int unsyncedCount,
}) async {
  final loc = AppLocalizations.of(context)!;
  final theme = Theme.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          if (unsyncedCount > 0) ...[
            const SizedBox(height: 12),
            Text(
              loc.unsyncedChangesWillBeLost
                  .replaceAll('{count}', '$unsyncedCount'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppTheme.errorColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(loc.cancel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.errorColor,
          ),
          child: Text(unsyncedCount > 0 ? loc.signOutAnyway : loc.logout),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
