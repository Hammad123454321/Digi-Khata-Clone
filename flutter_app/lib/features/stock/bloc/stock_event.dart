import 'package:equatable/equatable.dart';

/// Stock Events
abstract class StockEvent extends Equatable {
  const StockEvent();

  @override
  List<Object?> get props => [];
}

class CreateStockItemEvent extends StockEvent {
  const CreateStockItemEvent({
    required this.name,
    required this.purchasePrice,
    required this.salePrice,
    required this.unit,
    required this.openingStock,
    this.minStockThreshold,
    this.description,
  });

  final String name;
  final String purchasePrice;
  final String salePrice;
  final String unit;
  final String openingStock;
  final String? minStockThreshold;
  final String? description;

  @override
  List<Object?> get props => [
        name,
        purchasePrice,
        salePrice,
        unit,
        openingStock,
        minStockThreshold,
        description,
      ];
}

/// Saves changes to an item. Null fields are left as they are.
class UpdateStockItemEvent extends StockEvent {
  const UpdateStockItemEvent({
    required this.itemId,
    this.name,
    this.purchasePrice,
    this.salePrice,
    this.unit,
    this.description,
    this.minStockThreshold,
    this.clearMinStockThreshold = false,
  });

  final String itemId;
  final String? name;
  final String? purchasePrice;
  final String? salePrice;
  final String? unit;
  final String? description;
  final String? minStockThreshold;
  final bool clearMinStockThreshold;

  @override
  List<Object?> get props => [
        itemId,
        name,
        purchasePrice,
        salePrice,
        unit,
        description,
        minStockThreshold,
        clearMinStockThreshold,
      ];
}

class LoadStockItemsEvent extends StockEvent {
  const LoadStockItemsEvent({
    this.isActive,
    this.search,
    this.refresh = false,
  });

  final bool? isActive;
  final String? search;
  final bool refresh;

  @override
  List<Object?> get props => [isActive, search, refresh];
}

class CreateInventoryTransactionEvent extends StockEvent {
  const CreateInventoryTransactionEvent({
    required this.itemId,
    required this.transactionType,
    required this.quantity,
    required this.unitPrice,
    required this.date,
    this.remarks,
  });

  final String itemId;
  final String transactionType;
  final String quantity;
  final String unitPrice;
  final DateTime date;
  final String? remarks;

  @override
  List<Object?> get props =>
      [itemId, transactionType, quantity, unitPrice, date, remarks];
}

class LoadInventoryTransactionsEvent extends StockEvent {
  const LoadInventoryTransactionsEvent({
    this.itemId,
    this.limit = 100,
    this.offset = 0,
  });

  final String? itemId;
  final int limit;
  final int offset;

  @override
  List<Object?> get props => [itemId, limit, offset];
}

class LoadStockAlertsEvent extends StockEvent {
  const LoadStockAlertsEvent();
}

class ResolveStockAlertEvent extends StockEvent {
  const ResolveStockAlertEvent(this.alertId);

  final String alertId;

  @override
  List<Object?> get props => [alertId];
}

/// Fetches the next page of stock items using the filters of the most recent
/// [LoadStockItemsEvent]. No-op when there is no next page or a fetch is
/// already in flight.
class LoadMoreStockItemsEvent extends StockEvent {
  const LoadMoreStockItemsEvent();
}
