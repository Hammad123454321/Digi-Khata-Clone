import 'package:enshaal_khata/core/di/injection.dart';
import 'package:enshaal_khata/core/storage/local_storage_service.dart';
import 'package:enshaal_khata/shared/theme/app_theme.dart';
import 'package:enshaal_khata/shared/widgets/balance_amount.dart';
import 'package:flutter/material.dart';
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

  Future<void> show(WidgetTester tester, double? balance, bool youGet) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BalanceAmount(balance: balance, positiveMeansYouGet: youGet),
        ),
      ),
    );
  }

  Color? colorOf(WidgetTester tester) =>
      tester.widget<Text>(find.byType(Text)).style?.color;

  testWidgets('unknown balance shows a placeholder, not zero', (tester) async {
    await show(tester, null, true);
    expect(find.byKey(const ValueKey('balance-placeholder')), findsOneWidget);
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('a settled balance is neutral for customers and suppliers', (
    tester,
  ) async {
    for (final youGet in [true, false]) {
      await show(tester, 0.001, youGet);
      expect(colorOf(tester), isNot(AppTheme.errorColor));
      expect(colorOf(tester), isNot(AppTheme.successColor));
      expect(find.textContaining('-'), findsNothing);
    }
  });

  testWidgets('money owed to you is red, money you owe is green', (
    tester,
  ) async {
    await show(tester, 150, true); // customer owes you
    expect(colorOf(tester), AppTheme.errorColor);
    await show(tester, 150, false); // you owe the supplier
    expect(colorOf(tester), AppTheme.successColor);
    await show(tester, -20, false); // supplier owes you
    expect(colorOf(tester), AppTheme.errorColor);
  });
}
