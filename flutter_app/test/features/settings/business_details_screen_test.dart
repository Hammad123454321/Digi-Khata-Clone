import 'package:enshaal_khata/core/di/injection.dart';
import 'package:enshaal_khata/core/localization/app_localizations.dart';
import 'package:enshaal_khata/core/utils/result.dart';
import 'package:enshaal_khata/data/repositories/business_repository.dart';
import 'package:enshaal_khata/features/settings/screens/business_details_screen.dart';
import 'package:enshaal_khata/shared/models/business_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const _business = BusinessModel(
  id: 'biz-1',
  name: 'Ali Traders',
  phone: '+923001234567',
  email: 'shop@example.com',
  city: 'Lahore',
);

class _RecordingBusinessRepository implements BusinessRepository {
  final calls = <Map<String, Object?>>[];

  @override
  Future<Result<BusinessModel>> updateBusiness({
    required String businessId,
    String? name,
    String? email,
    String? address,
    String? area,
    String? city,
    String? businessCategory,
    String? languagePreference,
    int? maxDevices,
    String? timezone,
  }) async {
    calls.add({
      'businessId': businessId,
      'name': name,
      'email': email,
      'address': address,
      'area': area,
      'city': city,
      'timezone': timezone,
    });
    return const Result.success(_business);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _RecordingBusinessRepository repository;
  BusinessModel? popped;

  setUp(() async {
    repository = _RecordingBusinessRepository();
    if (getIt.isRegistered<BusinessRepository>()) {
      await getIt.unregister<BusinessRepository>();
    }
    getIt.registerSingleton<BusinessRepository>(repository);
    popped = null;
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              popped = await Navigator.of(context).push<BusinessModel>(
                MaterialPageRoute(
                  builder: (_) =>
                      const BusinessDetailsScreen(business: _business),
                ),
              );
            },
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
  }

  testWidgets('sends only what changed, including the time zone', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Lahore'), '');
    await tester.tap(find.text('Asia/Karachi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Asia/Dubai').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.calls, [
      {
        'businessId': 'biz-1',
        'name': null,
        'email': null,
        'address': null,
        'area': null,
        'city': '',
        'timezone': 'Asia/Dubai',
      },
    ]);
    expect(popped, _business);
    expect(find.text('go'), findsOneWidget);
  });

  testWidgets('nothing changed closes without a request', (tester) async {
    await open(tester);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.calls, isEmpty);
    expect(popped, isNull);
    expect(find.text('go'), findsOneWidget);
  });

  testWidgets('a bad email or empty name is refused', (tester) async {
    await open(tester);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'shop@example.com'),
      'not-an-email',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ali Traders'),
      '  ',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.calls, isEmpty);
    expect(find.textContaining('valid email'), findsOneWidget);
    expect(find.text('Business details'), findsOneWidget);
  });

  testWidgets('the phone is shown but cannot be edited', (tester) async {
    await open(tester);
    final phone = tester.widget<TextFormField>(
      find.widgetWithText(TextFormField, '+923001234567'),
    );
    expect(phone.enabled, isFalse);
  });
}
