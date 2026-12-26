import 'package:enshaal_khata/core/di/injection.dart';
import 'package:enshaal_khata/core/localization/app_localizations.dart';
import 'package:enshaal_khata/core/storage/local_storage_service.dart';
import 'package:enshaal_khata/core/update/app_update_service.dart';
import 'package:enshaal_khata/core/update/app_update_watcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _check({int latest = 20, int min = 0}) => {
      'platform': 'android',
      'latest': {
        'version_name': '1.2.0',
        'build_number': latest,
        'sha256': 'abc',
        'download_url': '/api/v1/app/android/builds/$latest.apk',
      },
      'min_build_number': min,
    };

class _FakeService extends AppUpdateService {
  _FakeService(this.update);

  AppUpdate? update;
  int checks = 0;
  int installs = 0;

  @override
  Future<AppUpdate?> check() async {
    checks++;
    return update;
  }

  @override
  Future<void> downloadAndInstall(
    AppUpdate update, {
    required ValueChanged<double> onProgress,
  }) async {
    installs++;
    onProgress(1);
  }
}

Future<void> _pump(WidgetTester tester, _FakeService service) async {
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigatorKey,
      localizationsDelegates: const [AppLocalizations.delegate],
      builder: (context, child) => AppUpdateWatcher(
        navigatorKey: navigatorKey,
        service: service,
        recheckAfter: Duration.zero,
        child: child!,
      ),
      home: const Scaffold(body: Text('Home')),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('version check', () {
    test('nothing to do when the running build is the latest', () {
      expect(AppUpdate.fromVersionCheck(_check(), currentBuild: 20), isNull);
      expect(AppUpdate.fromVersionCheck(_check(), currentBuild: 21), isNull);
      expect(
        AppUpdate.fromVersionCheck({'latest': null}, currentBuild: 1),
        isNull,
      );
    });

    test('a newer build is optional until the minimum passes the running one',
        () {
      final optional =
          AppUpdate.fromVersionCheck(_check(min: 10), currentBuild: 10)!;
      expect(optional.urgency, UpdateUrgency.optional);
      expect(optional.buildNumber, 20);
      expect(optional.downloadPath, '/api/v1/app/android/builds/20.apk');

      final required =
          AppUpdate.fromVersionCheck(_check(min: 11), currentBuild: 10)!;
      expect(required.urgency, UpdateUrgency.required);
    });
  });

  group('update prompt', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await getIt.reset();
      getIt.registerSingleton<LocalStorageService>(
        LocalStorageService(await SharedPreferences.getInstance()),
      );
    });

    testWidgets('an optional update can be put off and stays quiet',
        (tester) async {
      final service = _FakeService(
        AppUpdate.fromVersionCheck(_check(), currentBuild: 10),
      );
      await _pump(tester, service);

      expect(find.text('Update available'), findsOneWidget);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.text('Update available'), findsNothing);

      // Coming back to the app does not nag about the same build again.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(service.checks, 2);
      expect(find.text('Update available'), findsNothing);
    });

    testWidgets('a required update cannot be dismissed', (tester) async {
      final service = _FakeService(
        AppUpdate.fromVersionCheck(_check(min: 20), currentBuild: 10),
      );
      await _pump(tester, service);

      expect(find.text('Update required'), findsOneWidget);
      expect(find.text('Later'), findsNothing);

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      await navigator.maybePop();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Update required'), findsOneWidget);

      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();
      expect(service.installs, 1);
      // Still shown, in case the user backs out of Android's installer.
      expect(find.text('Update required'), findsOneWidget);
    });

    testWidgets('no prompt when the app is up to date', (tester) async {
      final service = _FakeService(null);
      await _pump(tester, service);
      expect(service.checks, 1);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });
}
