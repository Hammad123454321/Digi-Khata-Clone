import 'package:enshaal_khata/core/di/injection.dart';
import 'package:enshaal_khata/core/localization/app_localizations.dart';
import 'package:enshaal_khata/core/storage/local_storage_service.dart';
import 'package:enshaal_khata/data/repositories/stock_repository.dart';
import 'package:enshaal_khata/features/stock/bloc/stock_bloc.dart';
import 'package:enshaal_khata/features/stock/bloc/stock_event.dart';
import 'package:enshaal_khata/features/stock/screens/add_stock_item_screen.dart';
import 'package:enshaal_khata/shared/models/stock_item_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _UnusedRepository implements StockRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records events instead of running them.
class _RecordingStockBloc extends StockBloc {
  _RecordingStockBloc() : super(stockRepository: _UnusedRepository());

  final events = <StockEvent>[];

  @override
  void add(StockEvent event) => events.add(event);
}

const _item = StockItemModel(
  id: '64b000000000000000000001',
  name: 'Rice',
  purchasePrice: '100.00',
  salePrice: '130.00',
  unit: 'kg',
  currentStock: '5',
  minStockThreshold: '3',
);

void main() {
  const businessId = 'biz-1';

  Future<void> grant(Map<String, dynamic> permissions) async {
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStorageService(await SharedPreferences.getInstance());
    await storage.saveSelectedBusinessId(businessId);
    await storage.saveBusinessPermissions(businessId, permissions);
    if (getIt.isRegistered<LocalStorageService>()) {
      await getIt.unregister<LocalStorageService>();
    }
    getIt.registerSingleton(storage);
  }

  Future<_RecordingStockBloc> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final bloc = _RecordingStockBloc();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: BlocProvider<StockBloc>.value(
          value: bloc,
          child: const AddStockItemScreen(item: _item),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return bloc;
  }

  testWidgets('edit mode is prefilled and hides opening stock', (tester) async {
    await grant({'stock': 'edit', 'purchase_price': 'view'});
    await open(tester);

    expect(find.text('Edit item'), findsOneWidget);
    expect(find.text('Rice'), findsOneWidget);
    expect(find.text('100.00'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Opening Stock'), findsNothing);
    expect(find.textContaining('Stock In or Stock Out'), findsOneWidget);
  });

  testWidgets('only changed fields are sent; clearing the level clears it', (
    tester,
  ) async {
    await grant({'stock': 'edit', 'purchase_price': 'view'});
    final bloc = await open(tester);

    await tester.enterText(find.widgetWithText(TextField, '130.00'), '140');
    await tester.enterText(find.widgetWithText(TextField, '3'), '');
    await tester.tap(find.text('Save'));
    await tester.pump();

    final event = bloc.events.single as UpdateStockItemEvent;
    expect(event.itemId, _item.id);
    expect(event.salePrice, '140');
    expect(event.name, isNull);
    expect(event.purchasePrice, isNull);
    expect(event.unit, isNull);
    expect(event.minStockThreshold, isNull);
    expect(event.clearMinStockThreshold, isTrue);
  });

  testWidgets('a member who cannot see costs never sends one', (tester) async {
    await grant({'stock': 'edit'});
    final bloc = await open(tester);

    expect(find.text('100.00'), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, 'Rice'), 'Basmati');
    await tester.tap(find.text('Save'));
    await tester.pump();

    final event = bloc.events.single as UpdateStockItemEvent;
    expect(event.name, 'Basmati');
    expect(event.purchasePrice, isNull);
    expect(event.clearMinStockThreshold, isFalse);
  });
}
