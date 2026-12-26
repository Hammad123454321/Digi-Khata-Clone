import 'package:flutter/material.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../../shared/widgets/deleted_contacts_screen.dart';

/// Opens the list of deleted customers. Resolves to true when at least one
/// customer was restored, so the caller can reload its list.
Future<bool> openDeletedCustomers(BuildContext context) async {
  final loc = AppLocalizations.of(context)!;
  final repository = getIt<CustomerRepository>();
  final restored = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => DeletedContactsScreen(
        title: '${loc.customers}: ${loc.archived}',
        load: () async {
          final result = await repository.getCustomers(isActive: false);
          return result.dataOrNull
              ?.map<DeletedContact>(
                (c) => (id: c.id, name: c.name, phone: c.phone),
              )
              .toList();
        },
        restore: (id) async {
          final result = await repository.restoreCustomer(id);
          return result.isSuccess
              ? null
              : (result.failureOrNull?.message ?? loc.somethingWentWrong);
        },
      ),
    ),
  );
  return restored == true;
}
