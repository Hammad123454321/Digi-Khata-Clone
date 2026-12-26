import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';
import '../../core/errors/exceptions.dart';
import '../../core/errors/failures.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/result.dart';
import '../../core/utils/server_id.dart';
import '../../core/constants/api_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/sync/sync_queue.dart';
import '../../shared/models/customer_model.dart';

/// Customer Repository
class CustomerRepository {
  CustomerRepository({
    required ApiClient apiClient,
    required AppDatabase appDatabase,
    required SyncQueue syncQueue,
  })  : _apiClient = apiClient,
        _appDatabase = appDatabase,
        _syncQueue = syncQueue;

  final ApiClient _apiClient;
  final AppDatabase _appDatabase;
  final SyncQueue _syncQueue;

  /// Create customer
  Future<Result<CustomerModel>> createCustomer({
    required String name,
    String? phone,
    String? email,
    String? address,
  }) async {
    final payload = <String, dynamic>{
      'name': name,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (address != null) 'address': address,
    };

    try {
      final response = await _apiClient.post(
        ApiConstants.customers,
        data: payload,
      );

      final customer = CustomerModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      await _appDatabase.upsertCustomers([
        _customerCompanionFromModel(customer),
      ]);

      return Result.success(customer);
    } on AppException catch (e) {
      if (e is NetworkException || e is TimeoutException) {
        final customer = await _createCustomerOffline(payload);
        return Result.success(customer);
      }
      return Result.failure(_mapExceptionToFailure(e));
    }
  }

  /// Get customers
  Future<Result<List<CustomerModel>>> getCustomers({
    bool? isActive,
    String? search,
    int limit = 100,
    int offset = 0,
  }) async {
    List<CustomerModel> localCustomers = [];
    try {
      final localRows = await _appDatabase.fetchCustomers(
        isActive: isActive,
        search: search,
        limit: limit,
        offset: offset,
      );
      localCustomers = localRows.map(_customerFromRow).toList();
    } catch (_) {}

    try {
      final queryParams = <String, dynamic>{
        'limit': limit,
        'offset': offset,
      };

      if (isActive != null) {
        queryParams['is_active'] = isActive;
      }
      if (search != null) {
        queryParams['search'] = search;
      }

      final response = await _apiClient.get(
        ApiConstants.customers,
        queryParameters: queryParams,
      );

      final customers = (response.data as List<dynamic>)
          .map((e) => CustomerModel.fromJson(e as Map<String, dynamic>))
          .toList();

      await _appDatabase.upsertCustomers(
        customers.map(_customerCompanionFromModel).toList(),
      );

      return Result.success(customers);
    } on AppException catch (e) {
      if (localCustomers.isNotEmpty ||
          e is NetworkException ||
          e is TimeoutException) {
        return Result.success(localCustomers);
      }
      return Result.failure(_mapExceptionToFailure(e));
    } catch (e) {
      return Result.success(localCustomers);
    }
  }

  /// Record customer payment
  Future<Result<void>> recordPayment({
    required String customerId,
    required String amount,
    required DateTime date,
    String? invoiceId,
    String? remarks,
    String? clientRequestId,
    String paymentMode = 'cash',
    String? bankAccountId,
  }) async {
    final normalizedRequestId = clientRequestId?.trim();
    final effectiveRequestId =
        (normalizedRequestId != null && normalizedRequestId.isNotEmpty)
            ? normalizedRequestId
            : const Uuid().v4();

    try {
      final response = await _apiClient.post(
        '${ApiConstants.customers}/$customerId/payments',
        data: {
          'amount': amount,
          'date': date.toIso8601String(),
          'client_request_id': effectiveRequestId,
          if (invoiceId != null) 'invoice_id': invoiceId,
          if (remarks != null) 'remarks': remarks,
          'payment_mode': paymentMode,
          if (bankAccountId != null) 'bank_account_id': bankAccountId,
        },
      );

      await _cacheCustomerTransactionFromResponse(
        response.data,
        fallback: {
          'customer_id': customerId,
          'transaction_type': 'payment',
          'amount': amount,
          'date': date.toIso8601String(),
          'client_id': effectiveRequestId,
          'client_request_id': effectiveRequestId,
          if (invoiceId != null) 'reference_id': invoiceId,
          if (invoiceId != null) 'reference_type': 'invoice',
          if (remarks != null) 'remarks': remarks,
        },
      );

      return const Result.success(null);
    } on AppException catch (e) {
      if (e is NetworkException || e is TimeoutException) {
        await _createCustomerTransactionOffline(
          customerId: customerId,
          transactionType: 'payment',
          amount: amount,
          date: date,
          clientId: effectiveRequestId,
          referenceId: invoiceId,
          referenceType: invoiceId != null ? 'invoice' : null,
          remarks: remarks,
          extra: {
            'payment_mode': paymentMode,
            if (bankAccountId != null) 'bank_account_id': bankAccountId,
          },
        );
        return const Result.success(null);
      }
      return Result.failure(_mapExceptionToFailure(e));
    }
  }

  Future<Result<void>> updatePaymentTransaction({
    required String customerId,
    required String transactionId,
    required String amount,
    required DateTime date,
    String? remarks,
  }) async {
    final payload = <String, dynamic>{
      'amount': amount,
      'date': date.toIso8601String(),
      if (remarks != null) 'remarks': remarks,
    };

    try {
      final response = await _apiClient.patch(
        '${ApiConstants.customers}/$customerId/payments/$transactionId',
        data: payload,
      );

      await _cacheCustomerTransactionFromResponse(
        response.data,
        fallback: {
          'id': transactionId,
          'customer_id': customerId,
          'transaction_type': 'payment',
          'amount': amount,
          'date': date.toIso8601String(),
          if (remarks != null) 'remarks': remarks,
        },
      );
      return const Result.success(null);
    } on AppException catch (e) {
      if (e is NetworkException || e is TimeoutException) {
        final local = await _findLocalCustomerTransaction(transactionId);
        if (local == null) {
          return Result.failure(_mapExceptionToFailure(e));
        }

        final companion = CustomerTransactionsCompanion(
          amount: Value(amount),
          date: Value(date),
          remarks: Value(remarks),
          isSynced: const Value(false),
          syncStatus: const Value('pending'),
        );

        if (local.serverId != null && local.serverId!.isNotEmpty) {
          await _appDatabase.updateCustomerTransactionByServerId(
            serverId: local.serverId!,
            companion: companion,
          );
          await _syncQueue.enqueue(
            entityType: 'customer_transaction',
            action: 'update',
            entityServerId: local.serverId,
            data: {
              'customer_id': customerId,
              'transaction_id': local.serverId,
              'amount': amount,
              'date': date.toIso8601String(),
              if (remarks != null) 'remarks': remarks,
              'updated_at': DateTime.now().toIso8601String(),
            },
          );
          return const Result.success(null);
        }

        if (local.clientId != null && local.clientId!.isNotEmpty) {
          await _appDatabase.updateCustomerTransactionByClientId(
            clientId: local.clientId!,
            companion: companion,
          );
          await _syncQueue.mergePendingCreatePayload(
            entityType: 'customer_transaction',
            clientId: local.clientId!,
            updates: {
              'amount': amount,
              'date': date.toIso8601String(),
              if (remarks != null) 'remarks': remarks,
              'updated_at': DateTime.now().toIso8601String(),
            },
          );
          return const Result.success(null);
        }
      }
      return Result.failure(_mapExceptionToFailure(e));
    }
  }

  Future<Result<void>> deletePaymentTransaction({
    required String customerId,
    required String transactionId,
  }) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.customers}/$customerId/payments/$transactionId',
      );
      final deleted =
          await _appDatabase.deleteCustomerTransactionByServerId(transactionId);
      if (deleted == 0) {
        await _appDatabase.deleteCustomerTransactionByClientId(transactionId);
      }
      await _syncQueue.removeByEntity(
        entityType: 'customer_transaction',
        entityId: transactionId,
      );
      return const Result.success(null);
    } on AppException catch (e) {
      if (e is NetworkException || e is TimeoutException) {
        final local = await _findLocalCustomerTransaction(transactionId);
        if (local == null) {
          return Result.failure(_mapExceptionToFailure(e));
        }

        if (local.serverId == null && local.clientId != null) {
          await _syncQueue.removePendingCreateByClientIdForEntity(
            entityType: 'customer_transaction',
            clientId: local.clientId!,
          );
          await _appDatabase
              .deleteCustomerTransactionByClientId(local.clientId!);
          return const Result.success(null);
        }

        final serverId = local.serverId ?? transactionId;
        await _appDatabase.deleteCustomerTransactionByServerId(serverId);
        await _syncQueue.enqueue(
          entityType: 'customer_transaction',
          action: 'delete',
          entityServerId: serverId,
          data: {
            'customer_id': customerId,
            'transaction_id': serverId,
            'updated_at': DateTime.now().toIso8601String(),
          },
        );
        return const Result.success(null);
      }
      return Result.failure(_mapExceptionToFailure(e));
    }
  }

  /// Get customer transactions
  Future<Result<List<Map<String, dynamic>>>> getTransactions(
      String customerId) async {
    List<Map<String, dynamic>> localTransactions = [];
    try {
      localTransactions = await _loadLocalTransactions(customerId);
    } catch (_) {}

    try {
      final response = await _apiClient.get(
        '${ApiConstants.customers}/$customerId/transactions',
      );

      final transactions = (response.data as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      await _cacheCustomerTransactions(
        customerId: customerId,
        transactions: transactions,
      );

      final mergedLocal = await _loadLocalTransactions(customerId);
      return Result.success(mergedLocal);
    } on AppException catch (e) {
      if (localTransactions.isNotEmpty ||
          e is NetworkException ||
          e is TimeoutException) {
        return Result.success(localTransactions);
      }
      return Result.failure(_mapExceptionToFailure(e));
    } catch (e) {
      return Result.success(localTransactions);
    }
  }

  /// Edit a customer's details. Edits need a connection: they are not queued,
  /// and a customer saved offline must sync before it can be edited.
  Future<Result<CustomerModel>> updateCustomer(
    String customerId, {
    required String name,
    String? phone,
    String? email,
    String? address,
  }) async {
    if (!isServerId(customerId)) {
      return const Result.failure(ValidationFailure('sync_before_edit'));
    }
    try {
      final response = await _apiClient.patch(
        '${ApiConstants.customers}/$customerId',
        // Empty strings clear a field on the server.
        data: {
          'name': name,
          'phone': phone ?? '',
          'email': email ?? '',
          'address': address ?? '',
        },
      );
      final customer = CustomerModel.fromJson(response.data as Map<String, dynamic>);
      await _appDatabase.upsertCustomers([_customerCompanionFromModel(customer)]);
      return Result.success(customer);
    } on AppException catch (e) {
      return Result.failure(_mapExceptionToFailure(e));
    }
  }

  /// Bring an archived customer back.
  Future<Result<CustomerModel>> restoreCustomer(String customerId) async {
    try {
      final response = await _apiClient.post(
        '${ApiConstants.customers}/$customerId/restore',
      );
      final customer = CustomerModel.fromJson(response.data as Map<String, dynamic>);
      await _appDatabase.upsertCustomers([_customerCompanionFromModel(customer)]);
      return Result.success(customer);
    } on AppException catch (e) {
      return Result.failure(_mapExceptionToFailure(e));
    }
  }

  /// Delete (deactivate) customer
  Future<Result<void>> deleteCustomer(String customerId) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.customers}/$customerId',
      );
      await _markCustomerDeletedSynced(customerId);
      return const Result.success(null);
    } on AppException catch (e) {
      if (e is NetworkException || e is TimeoutException) {
        await _queueCustomerDelete(customerId);
        return const Result.success(null);
      }
      return Result.failure(_mapExceptionToFailure(e));
    }
  }

  Failure _mapExceptionToFailure(AppException exception) {
    return switch (exception) {
      NetworkException() => NetworkFailure(exception.message),
      ServerException() => ServerFailure(exception.message),
      TimeoutException() => TimeoutFailure(exception.message),
      ValidationException() => ValidationFailure(
          exception.message,
          exception.errors,
        ),
      _ => UnknownFailure(exception.message),
    };
  }

  /// Returns the payments recorded against [invoiceId] for [customerId],
  /// newest-first. Each entry is `{'date': DateTime, 'amount': double}`.
  ///
  /// Designed for invoice-PDF rendering — never throws; returns an empty list
  /// on any failure (network/DB) so the PDF still renders.
  ///
  /// Tolerant by design: backends commonly differ on the exact strings used
  /// for `reference_type` and `transaction_type`. We match on the *intent*:
  ///   - the transaction is linked to this invoice (any of the common
  ///     reference-id field names), and
  ///   - it isn't the invoice-creation entry itself (excludes
  ///     `credit` / `invoice` / `sale` / `receivable` transaction types).
  Future<List<Map<String, dynamic>>> getInvoicePayments({
    required String customerId,
    required String invoiceId,
  }) async {
    if (customerId.isEmpty || invoiceId.isEmpty) return const [];
    try {
      final result = await getTransactions(customerId);
      final all = result.dataOrNull ?? const <Map<String, dynamic>>[];
      final payments = <Map<String, dynamic>>[];
      for (final txn in all) {
        if (!_referencesInvoice(txn, invoiceId)) continue;
        if (_isReceivableEntry(txn)) continue;
        final amount = _readAmount(txn);
        if (amount <= 0) continue;
        final date = _readDate(txn);
        if (date == null) continue;
        payments.add({'date': date, 'amount': amount});
      }
      payments.sort(
        (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime),
      );
      return payments;
    } catch (_) {
      return const [];
    }
  }

  /// True when [txn] is linked to [invoiceId] under any of the common shapes.
  static bool _referencesInvoice(Map<String, dynamic> txn, String invoiceId) {
    final refType = (txn['reference_type'] ?? txn['ref_type'] ?? '')
        .toString()
        .toLowerCase();
    if (refType.isNotEmpty &&
        !refType.contains('invoice') &&
        !refType.contains('inv') &&
        refType != 'sale') {
      return false;
    }
    final candidates = <String?>[
      txn['reference_id']?.toString(),
      txn['ref_id']?.toString(),
      txn['invoice_id']?.toString(),
      txn['invoiceId']?.toString(),
    ];
    return candidates.any((c) => c != null && c.isNotEmpty && c == invoiceId);
  }

  /// True when the entry is the original receivable/invoice-creation record
  /// rather than a payment received against it.
  static bool _isReceivableEntry(Map<String, dynamic> txn) {
    final type =
        (txn['transaction_type'] ?? txn['type'] ?? '').toString().toLowerCase();
    if (type.isEmpty) return false;
    const receivableMarkers = {
      'credit',
      'invoice',
      'sale',
      'receivable',
      'you_will_get',
    };
    return receivableMarkers.contains(type);
  }

  /// Reads the payment amount, trying the most common field names + numeric
  /// types. Returns 0 when nothing usable is found.
  static double _readAmount(Map<String, dynamic> txn) {
    const keys = ['amount', 'paid_amount', 'payment_amount', 'value'];
    for (final key in keys) {
      final raw = txn[key];
      if (raw == null) continue;
      if (raw is num) return raw.toDouble().abs();
      final parsed = double.tryParse(raw.toString());
      if (parsed != null) return parsed.abs();
    }
    return 0;
  }

  /// Reads the payment date from the most common field names. Returns null
  /// when no parseable date is found.
  static DateTime? _readDate(Map<String, dynamic> txn) {
    const keys = ['date', 'payment_date', 'paid_at', 'created_at'];
    for (final key in keys) {
      final raw = txn[key]?.toString();
      if (raw == null || raw.isEmpty) continue;
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) return parsed;
    }
    return null;
  }

  /// Looks up a single customer by id from the local cache.
  ///
  /// Returns `null` if not found. Intended for one-shot reads (e.g. enriching
  /// an invoice PDF with the customer's name/phone). For larger lookups, use
  /// [getCustomers] with a search query.
  Future<CustomerModel?> getCustomerById(String id) async {
    try {
      // Pull a reasonable working set — well within typical PK/IN small-shop
      // customer-list sizes — and match by server / client / row id.
      final rows = await _appDatabase.fetchCustomers(limit: 1000);
      for (final row in rows) {
        if (row.serverId == id ||
            row.clientId == id ||
            row.id.toString() == id) {
          return _customerFromRow(row);
        }
      }
    } catch (_) {
      // Swallow: callers treat null as "not found" / "fall back to invoice id".
    }
    return null;
  }

  CustomerModel _customerFromRow(Customer row) {
    return CustomerModel(
      id: row.serverId ?? row.clientId ?? row.id.toString(),
      name: row.name,
      phone: row.phone,
      email: row.email,
      address: row.address,
      isActive: row.isActive,
      balance: row.balance,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  CustomersCompanion _customerCompanionFromModel(CustomerModel model) {
    return CustomersCompanion(
      serverId: Value(model.id),
      name: Value(model.name),
      phone: Value(model.phone),
      email: Value(model.email),
      address: Value(model.address),
      isActive: Value(model.isActive ?? true),
      balance: Value(model.balance),
      createdAt: Value(model.createdAt ?? DateTime.now()),
      updatedAt: Value(model.updatedAt ?? DateTime.now()),
      isSynced: const Value(true),
      syncStatus: const Value('synced'),
    );
  }

  Map<String, dynamic> _customerTransactionFromRow(CustomerTransaction row) {
    return {
      'id': row.serverId ?? row.clientId ?? row.id.toString(),
      if (row.serverId != null) 'server_id': row.serverId,
      if (row.clientId != null) 'client_id': row.clientId,
      if (row.clientId != null) 'client_request_id': row.clientId,
      'customer_id': row.customerId,
      'transaction_type': row.transactionType,
      'amount': row.amount,
      'date': row.date.toIso8601String(),
      if (row.referenceId != null) 'reference_id': row.referenceId,
      if (row.referenceType != null) 'reference_type': row.referenceType,
      if (row.remarks != null) 'remarks': row.remarks,
      if (row.createdAt != null) 'created_at': row.createdAt!.toIso8601String(),
      'is_synced': row.isSynced,
      'sync_status': row.syncStatus,
    };
  }

  Future<CustomerModel> _createCustomerOffline(
    Map<String, dynamic> payload,
  ) async {
    final now = DateTime.now();
    final clientId = const Uuid().v4();

    final localId = await _appDatabase.into(_appDatabase.customers).insert(
          CustomersCompanion.insert(
            name: payload['name'] as String,
            clientId: Value(clientId),
            phone: Value(payload['phone'] as String?),
            email: Value(payload['email'] as String?),
            address: Value(payload['address'] as String?),
            isActive: const Value(true),
            balance: const Value.absent(),
            createdAt: Value(now),
            updatedAt: Value(now),
            isSynced: const Value(false),
            syncStatus: const Value('pending'),
          ),
        );

    await _syncQueue.enqueue(
      entityType: 'customer',
      action: 'create',
      entityId: localId,
      data: {
        ...payload,
        'client_id': clientId,
        'updated_at': now.toIso8601String(),
      },
    );

    return CustomerModel(
      id: clientId,
      name: payload['name'] as String,
      phone: payload['phone'] as String?,
      email: payload['email'] as String?,
      address: payload['address'] as String?,
      isActive: true,
      balance: null,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> _createCustomerTransactionOffline({
    required String customerId,
    required String transactionType,
    required String amount,
    required DateTime date,
    String? clientId,
    String? referenceId,
    String? referenceType,
    String? remarks,
    Map<String, dynamic> extra = const {},
  }) async {
    final now = DateTime.now();
    final normalizedClientId = (clientId != null && clientId.trim().isNotEmpty)
        ? clientId.trim()
        : const Uuid().v4();

    final localId =
        await _appDatabase.into(_appDatabase.customerTransactions).insert(
              CustomerTransactionsCompanion.insert(
                clientId: Value(normalizedClientId),
                customerId: customerId,
                transactionType: transactionType,
                amount: amount,
                date: date,
                referenceId: Value(referenceId),
                referenceType: Value(referenceType),
                remarks: Value(remarks),
                createdAt: Value(now),
                isSynced: const Value(false),
                syncStatus: const Value('pending'),
              ),
            );

    await _syncQueue.enqueue(
      entityType: 'customer_transaction',
      action: 'create',
      entityId: localId,
      data: {
        'customer_id': customerId,
        'transaction_type': transactionType,
        'amount': amount,
        'date': date.toIso8601String(),
        if (referenceId != null) 'reference_id': referenceId,
        if (referenceType != null) 'reference_type': referenceType,
        if (remarks != null) 'remarks': remarks,
        ...extra,
        'client_id': normalizedClientId,
        'updated_at': now.toIso8601String(),
      },
    );
  }

  Future<CustomerTransaction?> _findLocalCustomerTransaction(String id) async {
    final byServerId = await _appDatabase.findCustomerTransactionByServerId(id);
    if (byServerId != null) return byServerId;
    return _appDatabase.findCustomerTransactionByClientId(id);
  }

  Future<List<Map<String, dynamic>>> _loadLocalTransactions(
    String customerId,
  ) async {
    final localRows = await _appDatabase.fetchCustomerTransactions(
      customerId: customerId,
      limit: 1000000,
    );
    final localTransactions =
        localRows.map(_customerTransactionFromRow).toList();

    final invoiceRows = await _appDatabase.fetchInvoices(
      customerId: customerId,
      limit: 1000000,
    );
    final invoicesById = {
      for (final invoice in invoiceRows) invoice.serverId: invoice,
    };

    for (final transaction in localTransactions) {
      final referenceType = transaction['reference_type']?.toString();
      final referenceId = transaction['reference_id']?.toString();
      if (referenceType != 'invoice' ||
          referenceId == null ||
          referenceId.isEmpty) {
        continue;
      }
      final invoice = invoicesById[referenceId];
      if (invoice == null) continue;
      transaction['invoice_number'] = invoice.invoiceNumber;
      transaction['invoice_date'] = invoice.date.toIso8601String();
      transaction['invoice_total'] = invoice.totalAmount;
      transaction['invoice_status'] = _invoiceStatusFromRow(invoice);
    }

    final localInvoiceReferences = localTransactions
        .where(
          (txn) =>
              txn['transaction_type']?.toString() == 'credit' &&
              txn['reference_type']?.toString() == 'invoice' &&
              (txn['reference_id']?.toString().isNotEmpty ?? false),
        )
        .map((txn) => txn['reference_id']!.toString())
        .toSet();

    for (final invoice in invoiceRows) {
      if (invoice.invoiceType != 'credit') continue;
      final invoiceId = invoice.serverId;
      if (localInvoiceReferences.contains(invoiceId)) {
        continue;
      }
      localTransactions.add({
        'id': invoiceId,
        'server_id': invoiceId,
        'customer_id': customerId,
        'transaction_type': 'credit',
        'amount': invoice.totalAmount,
        'date': invoice.date.toIso8601String(),
        'reference_id': invoiceId,
        'reference_type': 'invoice',
        'invoice_number': invoice.invoiceNumber,
        'invoice_date': invoice.date.toIso8601String(),
        'invoice_total': invoice.totalAmount,
        'invoice_status': _invoiceStatusFromRow(invoice),
        if (invoice.remarks != null) 'remarks': invoice.remarks,
        if (invoice.createdAt != null)
          'created_at': invoice.createdAt!.toIso8601String(),
        'is_synced': invoice.isSynced,
        'sync_status': invoice.syncStatus,
      });
    }

    final deduped = _dedupeTransactions(localTransactions);

    deduped.sort((a, b) {
      final aDate = DateTime.tryParse(a['date']?.toString() ?? '');
      final bDate = DateTime.tryParse(b['date']?.toString() ?? '');
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });

    return deduped;
  }

  Future<void> _cacheCustomerTransactions({
    required String customerId,
    required List<Map<String, dynamic>> transactions,
  }) async {
    if (transactions.isEmpty) return;
    final companions = <CustomerTransactionsCompanion>[];
    for (final transaction in transactions) {
      final companion = _customerTransactionCompanionFromMap(
        transaction,
        customerIdFallback: customerId,
      );
      if (companion != null) {
        companions.add(companion);
      }
    }
    await _appDatabase.upsertCustomerTransactions(companions);
  }

  CustomerTransactionsCompanion? _customerTransactionCompanionFromMap(
    Map<String, dynamic> transaction, {
    String? customerIdFallback,
    String? fallbackClientId,
  }) {
    final serverId =
        transaction['id']?.toString() ?? transaction['_id']?.toString();
    final clientId = transaction['client_id']?.toString() ??
        transaction['client_request_id']?.toString() ??
        fallbackClientId;
    if ((serverId == null || serverId.isEmpty) &&
        (clientId == null || clientId.isEmpty)) {
      return null;
    }

    final customerId =
        transaction['customer_id']?.toString() ?? customerIdFallback ?? '';
    if (customerId.isEmpty) return null;

    final transactionType = transaction['transaction_type']?.toString() ?? '';
    if (transactionType.isEmpty) return null;

    return CustomerTransactionsCompanion(
      serverId: Value(serverId),
      clientId: Value(clientId),
      customerId: Value(customerId),
      transactionType: Value(transactionType),
      amount: Value(transaction['amount']?.toString() ?? '0'),
      date: Value(_parseDate(transaction['date']) ?? DateTime.now()),
      referenceId: Value(transaction['reference_id']?.toString()),
      referenceType: Value(transaction['reference_type']?.toString()),
      remarks: Value(transaction['remarks']?.toString()),
      createdAt: Value(_parseDate(transaction['created_at'])),
      isSynced: const Value(true),
      syncStatus: const Value('synced'),
    );
  }

  Future<void> _cacheCustomerTransactionFromResponse(
    dynamic responseData, {
    required Map<String, dynamic> fallback,
  }) async {
    if (responseData is Map<String, dynamic>) {
      final companion = _customerTransactionCompanionFromMap(
        responseData,
        customerIdFallback: fallback['customer_id']?.toString(),
      );
      if (companion != null) {
        await _appDatabase.upsertCustomerTransactions([companion]);
        return;
      }
    }

    final companion = _customerTransactionCompanionFromMap(
      fallback,
      fallbackClientId: fallback['client_request_id']?.toString() ??
          fallback['client_id']?.toString() ??
          const Uuid().v4(),
    );
    if (companion != null) {
      await _appDatabase.upsertCustomerTransactions([companion]);
    }
  }

  DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  String _invoiceStatusFromRow(Invoice invoice) {
    if (invoice.invoiceType == 'cash') return 'paid';
    final total = double.tryParse(invoice.totalAmount) ?? 0;
    final paid = double.tryParse(invoice.paidAmount) ?? 0;
    if (paid >= total) return 'paid';
    if (paid > 0) return 'partially_paid';
    return 'unpaid';
  }

  List<Map<String, dynamic>> _dedupeTransactions(
    List<Map<String, dynamic>> transactions,
  ) {
    final bestByKey = <String, Map<String, dynamic>>{};
    for (final transaction in transactions) {
      final key = _transactionDedupeKey(transaction);
      final existing = bestByKey[key];
      if (existing == null || _shouldPreferTransaction(transaction, existing)) {
        bestByKey[key] = transaction;
      }
    }
    return bestByKey.values.toList();
  }

  String _transactionDedupeKey(Map<String, dynamic> transaction) {
    final type = transaction['transaction_type']?.toString() ?? 'unknown';
    final referenceType = transaction['reference_type']?.toString() ?? '';
    final referenceId = transaction['reference_id']?.toString() ?? '';
    if (referenceType == 'invoice' && referenceId.isNotEmpty) {
      return '$type|invoice|$referenceId';
    }

    final requestId = transaction['client_request_id']?.toString() ??
        transaction['client_id']?.toString();
    if (requestId != null && requestId.isNotEmpty) {
      return '$type|request|$requestId';
    }

    final amount = transaction['amount']?.toString() ?? '0';
    final date = transaction['date']?.toString() ?? '';
    final remarks = transaction['remarks']?.toString() ?? '';
    return '$type|$amount|$date|$remarks';
  }

  bool _shouldPreferTransaction(
    Map<String, dynamic> candidate,
    Map<String, dynamic> current,
  ) {
    final candidateHasServerId =
        candidate['server_id']?.toString().isNotEmpty ?? false;
    final currentHasServerId =
        current['server_id']?.toString().isNotEmpty ?? false;

    if (candidateHasServerId != currentHasServerId) {
      return candidateHasServerId;
    }

    final candidateSynced =
        candidate['is_synced'] == true || candidate['sync_status'] == 'synced';
    final currentSynced =
        current['is_synced'] == true || current['sync_status'] == 'synced';
    if (candidateSynced != currentSynced) {
      return candidateSynced;
    }

    final candidateCreated = _parseDate(candidate['created_at']);
    final currentCreated = _parseDate(current['created_at']);
    if (candidateCreated != null && currentCreated != null) {
      return candidateCreated.isAfter(currentCreated);
    }
    if (candidateCreated != null) return true;
    if (currentCreated != null) return false;
    return false;
  }

  Future<void> _queueCustomerDelete(String customerId) async {
    final local = await _appDatabase.findCustomerByAnyId(customerId);
    if (local != null) {
      if (local.serverId == null && local.clientId != null) {
        await _syncQueue.removePendingCreateByClientId(local.clientId!);
        await _appDatabase.deleteCustomerByClientId(local.clientId!);
        return;
      }

      final pendingUpdate = CustomersCompanion(
        isActive: const Value(false),
        isSynced: const Value(false),
        syncStatus: const Value('pending'),
        updatedAt: Value(DateTime.now()),
      );

      if (local.serverId != null) {
        await _appDatabase.updateCustomerByServerId(
          serverId: local.serverId!,
          companion: pendingUpdate,
        );
      } else if (local.clientId != null) {
        await _appDatabase.updateCustomerByClientId(
          clientId: local.clientId!,
          companion: pendingUpdate,
        );
      }

      await _syncQueue.enqueue(
        entityType: 'customer',
        action: 'delete',
        entityServerId: local.serverId,
        data: {
          'server_id': local.serverId,
          'client_id': local.clientId,
          'updated_at': DateTime.now().toIso8601String(),
        },
      );
      return;
    }

    await _syncQueue.enqueue(
      entityType: 'customer',
      action: 'delete',
      entityServerId: customerId,
      data: {
        'server_id': customerId,
        'updated_at': DateTime.now().toIso8601String(),
      },
    );
  }

  Future<void> _markCustomerDeletedSynced(String customerId) async {
    final syncedUpdate = CustomersCompanion(
      isActive: const Value(false),
      isSynced: const Value(true),
      syncStatus: const Value('synced'),
      updatedAt: Value(DateTime.now()),
    );

    final updated = await _appDatabase.updateCustomerByServerId(
      serverId: customerId,
      companion: syncedUpdate,
    );

    if (updated == 0) {
      final local = await _appDatabase.findCustomerByAnyId(customerId);
      if (local?.clientId != null) {
        await _appDatabase.updateCustomerByClientId(
          clientId: local!.clientId!,
          companion: syncedUpdate,
        );
      }
    }
  }
}
