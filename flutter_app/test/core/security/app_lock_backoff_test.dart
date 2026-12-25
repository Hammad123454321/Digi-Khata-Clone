import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:enshaal_khata/core/security/app_lock_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  AppLockService build() => AppLockService(
        localAuth: LocalAuthentication(),
        secureStorage: const FlutterSecureStorage(),
        clock: () => now,
      );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    now = DateTime(2026, 12, 26, 10);
  });

  Future<void> missTimes(AppLockService service, int times) async {
    for (var i = 0; i < times; i++) {
      await service.checkPin('0000');
    }
  }

  test('five wrong PINs block entry for 30 seconds, even the right PIN', () async {
    final service = build();
    await service.setPin('4321');

    await missTimes(service, 4);
    expect(await service.pinLockRemaining(), Duration.zero);

    final fifth = await service.checkPin('0000');
    expect(fifth.lockedFor, const Duration(seconds: 30));

    final right = await service.checkPin('4321');
    expect(right.ok, isFalse);
    expect(right.isLocked, isTrue);

    now = now.add(const Duration(seconds: 31));
    expect((await service.checkPin('4321')).ok, isTrue);
  });

  test('each further miss doubles the wait', () async {
    final service = build();
    await service.setPin('4321');
    await missTimes(service, 5);

    now = now.add(const Duration(seconds: 31));
    expect((await service.checkPin('0000')).lockedFor, const Duration(seconds: 60));

    now = now.add(const Duration(seconds: 61));
    expect((await service.checkPin('0000')).lockedFor, const Duration(seconds: 120));
  });

  test('the block survives a restart', () async {
    await build().setPin('4321');
    await missTimes(build(), 5);

    final restarted = build();
    expect(await restarted.pinLockRemaining(), const Duration(seconds: 30));
  });

  test('a correct PIN clears the count', () async {
    final service = build();
    await service.setPin('4321');
    await missTimes(service, 4);
    expect((await service.checkPin('4321')).ok, isTrue);

    await missTimes(service, 4);
    expect(await service.pinLockRemaining(), Duration.zero);
  });
}
