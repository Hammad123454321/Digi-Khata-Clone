import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:enshaal_khata/core/constants/storage_constants.dart';
import 'package:enshaal_khata/core/database/app_database.dart';
import 'package:enshaal_khata/core/network/api_client.dart';
import 'package:enshaal_khata/core/storage/local_storage_service.dart';
import 'package:enshaal_khata/core/storage/secure_storage_service.dart';
import 'package:enshaal_khata/core/sync/sync_queue.dart';
import 'package:enshaal_khata/core/sync/sync_service.dart';
import 'package:enshaal_khata/data/repositories/auth_repository.dart';

Future<(SyncService, AppDatabase)> _build(Map<String, Object> prefs) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues(prefs);
  final localStorage =
      LocalStorageService(await SharedPreferences.getInstance());
  final secureStorage = SecureStorageService();
  final db = AppDatabase(NativeDatabase.memory());
  final apiClient = ApiClient(secureStorage: secureStorage);
  final service = SyncService(
    apiClient: apiClient,
    secureStorage: secureStorage,
    localStorage: localStorage,
    authRepository: AuthRepository(
      apiClient: apiClient,
      secureStorage: secureStorage,
      localStorage: localStorage,
      appDatabase: db,
    ),
    syncQueue: SyncQueue(appDatabase: db),
    appDatabase: db,
  );
  return (service, db);
}

void main() {
  test('sync does nothing before a business is selected', () async {
    final (service, db) = await _build({});

    final result = await service.performFullSync();

    expect(result.isSuccess, isTrue);
    expect(result.dataOrNull?['status'], 'skipped_no_business');
    await db.close();
  });

  test('sync runs once a business is selected', () async {
    final (service, db) = await _build({
      StorageConstants.selectedBusinessId: '65f000000000000000000001',
    });

    final result = await service.performFullSync();

    expect(result.dataOrNull?['status'], isNot('skipped_no_business'));
    await db.close();
  });
}
