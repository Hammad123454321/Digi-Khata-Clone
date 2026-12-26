import 'package:flutter/material.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../data/repositories/supplier_repository.dart';
import '../../../shared/widgets/deleted_contacts_screen.dart';

/// Opens the list of deleted suppliers. Resolves to true when at least one
/// supplier was restored, so the caller can reload its list.
Future<bool> openDeletedSuppliers(BuildContext context) async {
  final loc = AppLocalizations.of(context)!;
  final repository = getIt<SupplierRepository>();
  final restored = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => DeletedContactsScreen(
        title: '${loc.suppliers}: ${loc.archived}',
        load: () async {
          final result = await repository.getSuppliers(isActive: false);
          return result.dataOrNull
              ?.map<DeletedContact>(
                (s) => (id: s.id, name: s.name, phone: s.phone),
              )
              .toList();
        },
        restore: (id) async {
          final result = await repository.restoreSupplier(id);
          return result.isSuccess
              ? null
              : (result.failureOrNull?.message ?? loc.somethingWentWrong);
        },
      ),
    ),
  );
  return restored == true;
}
