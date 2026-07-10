import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/utils/result.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../../shared/models/customer_model.dart';
import 'customer_event.dart';
import 'customer_state.dart';

/// Customer BLoC
class CustomerBloc extends Bloc<CustomerEvent, CustomerState> {
  CustomerBloc({
    required CustomerRepository customerRepository,
  })  : _customerRepository = customerRepository,
        super(const CustomerInitial()) {
    on<CreateCustomerEvent>(_onCreateCustomer);
    on<LoadCustomersEvent>(_onLoadCustomers);
    on<LoadMoreCustomersEvent>(_onLoadMoreCustomers);
    on<RecordCustomerPaymentEvent>(_onRecordPayment);
    on<LoadCustomerTransactionsEvent>(_onLoadTransactions);
  }

  /// Page size for the customer list. Larger than the typical visible area
  /// so the user can scroll a bit before triggering the next fetch.
  static const int _pageSize = 50;

  final CustomerRepository _customerRepository;

  /// Filters from the most recent [LoadCustomersEvent], re-applied for each
  /// [LoadMoreCustomersEvent] so the appended pages match the active query.
  bool? _activeIsActiveFilter;
  String? _activeSearchFilter;

  Future<void> _onCreateCustomer(
    CreateCustomerEvent event,
    Emitter<CustomerState> emit,
  ) async {
    emit(const CustomerLoading());
    final result = await _customerRepository.createCustomer(
      name: event.name,
      phone: event.phone,
      email: event.email,
      address: event.address,
    );

    switch (result) {
      case Success(:final data):
        emit(CustomerCreated(data));
      case FailureResult(:final failure):
        emit(CustomerError(failure.message ?? 'Failed to create customer'));
    }
  }

  Future<void> _onLoadCustomers(
    LoadCustomersEvent event,
    Emitter<CustomerState> emit,
  ) async {
    _activeIsActiveFilter = event.isActive;
    _activeSearchFilter = event.search;

    emit(const CustomerLoading());
    final result = await _customerRepository.getCustomers(
      isActive: event.isActive,
      search: event.search,
      limit: _pageSize,
      offset: 0,
    );

    switch (result) {
      case Success(:final data):
        emit(CustomersLoaded(
          customers: data,
          hasMore: data.length >= _pageSize,
          nextOffset: data.length,
        ));
      case FailureResult(:final failure):
        emit(CustomerError(failure.message ?? 'Failed to load customers'));
    }
  }

  Future<void> _onLoadMoreCustomers(
    LoadMoreCustomersEvent event,
    Emitter<CustomerState> emit,
  ) async {
    final current = state;
    if (current is! CustomersLoaded ||
        !current.hasMore ||
        current.isLoadingMore) {
      return;
    }
    emit(current.copyWith(isLoadingMore: true));

    final result = await _customerRepository.getCustomers(
      isActive: _activeIsActiveFilter,
      search: _activeSearchFilter,
      limit: _pageSize,
      offset: current.nextOffset,
    );

    switch (result) {
      case Success(:final data):
        emit(current.copyWith(
          customers: [...current.customers, ...data],
          hasMore: data.length >= _pageSize,
          nextOffset: current.nextOffset + data.length,
          isLoadingMore: false,
        ));
      case FailureResult():
        // Keep the existing list visible — just stop the spinner.
        emit(current.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _onRecordPayment(
    RecordCustomerPaymentEvent event,
    Emitter<CustomerState> emit,
  ) async {
    emit(const CustomerLoading());
    final result = await _customerRepository.recordPayment(
      customerId: event.customerId,
      amount: event.amount,
      date: event.date,
      remarks: event.remarks,
    );

    switch (result) {
      case Success():
        emit(const CustomerPaymentRecorded());
      case FailureResult(:final failure):
        emit(CustomerError(failure.message ?? 'Failed to record payment'));
    }
  }

  Future<void> _onLoadTransactions(
    LoadCustomerTransactionsEvent event,
    Emitter<CustomerState> emit,
  ) async {
    emit(const CustomerLoading());
    final result = await _customerRepository.getTransactions(event.customerId);

    switch (result) {
      case Success(:final data):
        emit(CustomerTransactionsLoaded(data));
      case FailureResult(:final failure):
        emit(CustomerError(failure.message ?? 'Failed to load transactions'));
    }
  }
}
