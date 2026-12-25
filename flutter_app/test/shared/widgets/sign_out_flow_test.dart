import 'package:enshaal_khata/core/localization/app_localizations.dart';
import 'package:enshaal_khata/shared/widgets/sign_out_flow.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester, int unsynced) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showSignOutConfirmation(
              context,
              title: 'Logout',
              message: 'Are you sure?',
              unsyncedCount: unsynced,
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
  }

  testWidgets('says how many changes would be lost', (tester) async {
    await open(tester, 3);
    expect(find.textContaining('3 changes on this device'), findsOneWidget);
    expect(find.text('Sign out anyway'), findsOneWidget);
  });

  testWidgets('no warning when everything reached the server', (
    tester,
  ) async {
    await open(tester, 0);
    expect(find.textContaining('have not reached the server'), findsNothing);
    expect(find.text('Logout'), findsNWidgets(2)); // title and button
  });
}
