import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:enshaal_khata/core/database/app_database.dart';
import 'package:enshaal_khata/core/network/api_client.dart';
import 'package:enshaal_khata/core/storage/secure_storage_service.dart';
import 'package:enshaal_khata/core/sync/sync_queue.dart';
import 'package:enshaal_khata/data/repositories/invoice_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

InvoicesCompanion _invoice(String id, String? customerId) {
  return InvoicesCompanion.insert(
    serverId: id,
    invoiceNumber: id,
    customerId: drift.Value(customerId),
    invoiceType: customerId == null ? 'cash' : 'credit',
    date: DateTime(2026, 12, 26),
    subtotal: '100',
    taxAmount: '0',
    discountAmount: '0',
    totalAmount: '100',
    paidAmount: '0',
  );
}

void main() {
  test('offline invoices take the customer name from cached customers',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    await db.into(db.customers).insert(
          CustomersCompanion.insert(
            serverId: const drift.Value('cust_1'),
            name: 'Bilal Ahmed',
          ),
        );
    await db.into(db.invoices).insert(_invoice('INV-000001', 'cust_1'));
    await db.into(db.invoices).insert(_invoice('INV-000002', null));
    final repository = InvoiceRepository(
      apiClient: ApiClient(secureStorage: SecureStorageService()),
      appDatabase: db,
      syncQueue: SyncQueue(appDatabase: db),
    );

    final result = await repository.getInvoices();

    final names = {
      for (final invoice in result.dataOrNull!)
        invoice.invoiceNumber: invoice.customerName,
    };
    expect(names, {'INV-000001': 'Bilal Ahmed', 'INV-000002': null});
    await db.close();
  });
}
