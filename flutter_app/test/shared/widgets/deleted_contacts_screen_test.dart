import 'package:enshaal_khata/core/localization/app_localizations.dart';
import 'package:enshaal_khata/shared/widgets/deleted_contacts_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool? popped;

  Future<void> open(
    WidgetTester tester, {
    required List<DeletedContact>? contacts,
    required Future<String?> Function(String id) restore,
  }) async {
    popped = null;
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
              popped = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => DeletedContactsScreen(
                    title: 'Deleted',
                    load: () async => contacts,
                    restore: restore,
                  ),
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

  testWidgets('restoring removes the contact and reports it on close', (
    tester,
  ) async {
    final restoredIds = <String>[];
    await open(
      tester,
      contacts: const [
        (id: 'a', name: 'Ali', phone: '+923001234567'),
        (id: 'b', name: 'Bilal', phone: null),
      ],
      restore: (id) async {
        restoredIds.add(id);
        return null;
      },
    );
    expect(find.text('Ali'), findsOneWidget);
    expect(find.text('Bilal'), findsOneWidget);

    await tester.tap(find.text('Restore').first);
    await tester.pumpAndSettle();

    expect(restoredIds, ['a']);
    expect(find.text('Ali'), findsNothing);
    expect(find.text('Restored: Ali'), findsOneWidget);

    final NavigatorState navigator = tester.state(find.byType(Navigator));
    navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('go'), findsOneWidget);
    expect(popped, isTrue);
  });

  testWidgets('a failed restore keeps the contact and shows the error', (
    tester,
  ) async {
    await open(
      tester,
      contacts: const [(id: 'a', name: 'Ali', phone: null)],
      restore: (_) async => 'No internet connection',
    );
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    expect(find.text('Ali'), findsOneWidget);
    expect(find.text('No internet connection'), findsOneWidget);

    final NavigatorState navigator = tester.state(find.byType(Navigator));
    navigator.maybePop();
    await tester.pumpAndSettle();
    expect(popped, isFalse);
  });

  testWidgets('empty list explains where deleted contacts go', (tester) async {
    await open(tester, contacts: const [], restore: (_) async => null);
    expect(find.textContaining('No deleted contacts'), findsOneWidget);
  });

  testWidgets('a list that cannot load offers a retry', (tester) async {
    await open(tester, contacts: null, restore: (_) async => null);
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('Retry'), findsOneWidget);
  });
}
