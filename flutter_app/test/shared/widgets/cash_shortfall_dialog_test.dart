import 'package:enshaal_khata/core/di/injection.dart';
import 'package:enshaal_khata/core/localization/app_localizations.dart';
import 'package:enshaal_khata/core/storage/local_storage_service.dart';
import 'package:enshaal_khata/shared/widgets/cash_shortfall_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    if (!getIt.isRegistered<LocalStorageService>()) {
      getIt.registerSingleton(LocalStorageService(prefs));
    }
  });

  Future<bool?> run(
    WidgetTester tester, {
    required double cashInHand,
    required double amount,
    String? tap,
  }) async {
    bool? outcome;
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
              outcome = await confirmCashShortfall(
                context,
                cashInHand: cashInHand,
                amount: amount,
              );
            },
            child: const Text('pay'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('pay'));
    await tester.pumpAndSettle();
    if (tap != null) {
      await tester.tap(find.text(tap));
      await tester.pumpAndSettle();
    }
    return outcome;
  }

  testWidgets('enough cash goes ahead without asking', (tester) async {
    final outcome = await run(tester, cashInHand: 500, amount: 500);
    expect(find.byType(AlertDialog), findsNothing);
    expect(outcome, isTrue);
  });

  testWidgets('a shortfall asks first and shows what is left', (
    tester,
  ) async {
    await run(tester, cashInHand: 100, amount: 250);
    expect(find.text('Not enough cash in hand'), findsOneWidget);
    expect(find.textContaining(RegExp(r'-\D*150\.00')), findsOneWidget);
  });

  testWidgets('record anyway lets the payment through', (tester) async {
    final outcome = await run(
      tester,
      cashInHand: 100,
      amount: 250,
      tap: 'Record anyway',
    );
    expect(outcome, isTrue);
  });

  testWidgets('cancel stops the payment', (tester) async {
    final outcome = await run(
      tester,
      cashInHand: 100,
      amount: 250,
      tap: 'Cancel',
    );
    expect(outcome, isFalse);
  });
}
