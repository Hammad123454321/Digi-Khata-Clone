import 'package:equatable/equatable.dart';
import '../../../shared/models/customer_model.dart';

/// Customer States
abstract class CustomerState extends Equatable {
  const CustomerState();

  @override
  List<Object?> get props => [];
}

class CustomerInitial extends CustomerState {
  const CustomerInitial();
}

class CustomerLoading extends CustomerState {
  const CustomerLoading();
}

class CustomersLoaded extends CustomerState {
  const CustomersLoaded({
    required this.customers,
    this.hasMore = false,
    this.nextOffset = 0,
    this.isLoadingMore = false,
  });

  final List<CustomerModel> customers;
  final bool hasMore;
  final int nextOffset;
  final bool isLoadingMore;

  CustomersLoaded copyWith({
    List<CustomerModel>? customers,
    bool? hasMore,
    int? nextOffset,
    bool? isLoadingMore,
  }) {
    return CustomersLoaded(
      customers: customers ?? this.customers,
      hasMore: hasMore ?? this.hasMore,
      nextOffset: nextOffset ?? this.nextOffset,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  List<Object?> get props => [customers, hasMore, nextOffset, isLoadingMore];
}

class CustomerCreated extends CustomerState {
  const CustomerCreated(this.customer);

  final CustomerModel customer;

  @override
  List<Object?> get props => [customer];
}

class CustomerPaymentRecorded extends CustomerState {
  const CustomerPaymentRecorded();
}

class CustomerTransactionsLoaded extends CustomerState {
  const CustomerTransactionsLoaded(this.transactions);

  final List<Map<String, dynamic>> transactions;

  @override
  List<Object?> get props => [transactions];
}

class CustomerError extends CustomerState {
  const CustomerError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
