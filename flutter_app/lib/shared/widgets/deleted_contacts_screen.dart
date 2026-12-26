import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';
import 'empty_state.dart';
import 'error_widget.dart';

/// A deleted (archived) customer or supplier, as the list shows it.
typedef DeletedContact = ({String id, String name, String? phone});

/// Customers or suppliers that were deleted, each with a Restore button.
///
/// Deleting only archives a contact, so it can come back with its history.
class DeletedContactsScreen extends StatefulWidget {
  const DeletedContactsScreen({
    super.key,
    required this.title,
    required this.load,
    required this.restore,
  });

  final String title;

  /// The deleted contacts, or null when they could not be loaded.
  final Future<List<DeletedContact>?> Function() load;

  /// Restores one contact; returns an error message, or null on success.
  final Future<String?> Function(String id) restore;

  @override
  State<DeletedContactsScreen> createState() => _DeletedContactsScreenState();
}

class _DeletedContactsScreenState extends State<DeletedContactsScreen> {
  List<DeletedContact>? _contacts;
  bool _failed = false;
  final Set<String> _restoring = {};
  bool _restoredAny = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    final contacts = await widget.load();
    if (!mounted) return;
    setState(() {
      _contacts = contacts;
      _failed = contacts == null;
    });
  }

  Future<void> _restore(DeletedContact contact) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _restoring.add(contact.id));
    final error = await widget.restore(contact.id);
    if (!mounted) return;
    setState(() {
      _restoring.remove(contact.id);
      if (error == null) {
        _restoredAny = true;
        _contacts = _contacts?.where((c) => c.id != contact.id).toList();
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? '${loc.restored}: ${contact.name}'),
        backgroundColor:
            error == null ? AppTheme.successColor : AppTheme.errorColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final contacts = _contacts;

    Widget body;
    if (_failed) {
      body = AppErrorWidget(message: loc.somethingWentWrong, onRetry: _load);
    } else if (contacts == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (contacts.isEmpty) {
      body = EmptyState(
        icon: Icons.restore_from_trash_outlined,
        title: loc.archived,
        message: loc.noDeletedContacts,
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: contacts.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final contact = contacts[index];
          final busy = _restoring.contains(contact.id);
          return AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        contact.name,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (contact.phone != null)
                        Text(
                          contact.phone!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: busy ? null : () => _restore(contact),
                  icon: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.restore),
                  label: Text(loc.restore),
                ),
              ],
            ),
          );
        },
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_restoredAny);
      },
      child: Scaffold(
        appBar: AppBar(
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(
            widget.title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
          ),
        ),
        body: body,
      ),
    );
  }
}
