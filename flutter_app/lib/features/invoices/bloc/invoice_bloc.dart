import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/analytics/analytics_service.dart';
import '../../../core/di/injection.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/result.dart';
import '../../../data/repositories/invoice_repository.dart';
import 'invoice_event.dart';
import 'invoice_state.dart';

/// Invoice BLoC
class InvoiceBloc extends Bloc<InvoiceEvent, InvoiceState> {
  InvoiceBloc({
    required InvoiceRepository invoiceRepository,
  })  : _invoiceRepository = invoiceRepository,
        super(const InvoiceInitial()) {
    on<CreateInvoiceEvent>(_onCreateInvoice);
    on<LoadInvoicesEvent>(_onLoadInvoices);
    on<LoadMoreInvoicesEvent>(_onLoadMoreInvoices);
    on<DownloadInvoicePdfEvent>(_onDownloadPdf);
  }

  static const int _pageSize = 50;

  final InvoiceRepository _invoiceRepository;

  /// Filters from the most recent [LoadInvoicesEvent], re-applied for each
  /// [LoadMoreInvoicesEvent].
  DateTime? _activeStartDate;
  DateTime? _activeEndDate;
  String? _activeCustomerId;
  String? _activeInvoiceType;

  Future<void> _onCreateInvoice(
    CreateInvoiceEvent event,
    Emitter<InvoiceState> emit,
  ) async {
    try {
      emit(const InvoiceLoading());
      final result = await _invoiceRepository.createInvoice(
        customerId: event.customerId,
        invoiceType: event.invoiceType,
        date: event.date,
        items: event.items,
        taxAmount: event.taxAmount,
        discountAmount: event.discountAmount,
        clientRequestId: event.clientRequestId,
        remarks: event.remarks,
      );

      switch (result) {
        case Success(:final data):
          emit(InvoiceCreated(data));
        case FailureResult(:final failure):
          emit(_errorFor(
            'invoice.create',
            failure,
            defaultMessage: 'Unable to create invoice. Please try again.',
            defaultKey: 'failed_to_create_invoice',
          ));
      }
    } catch (e, st) {
      getIt<AnalyticsService>().trackError('invoice.create', e, st);
      emit(const InvoiceError(
        'Something went wrong. Please try again.',
        errorKey: 'unexpected_error_occurred',
      ));
    }
  }

  Future<void> _onLoadInvoices(
    LoadInvoicesEvent event,
    Emitter<InvoiceState> emit,
  ) async {
    _activeStartDate = event.startDate;
    _activeEndDate = event.endDate;
    _activeCustomerId = event.customerId;
    _activeInvoiceType = event.invoiceType;

    emit(const InvoiceLoading());
    final result = await _invoiceRepository.getInvoices(
      startDate: event.startDate,
      endDate: event.endDate,
      customerId: event.customerId,
      invoiceType: event.invoiceType,
      limit: _pageSize,
      offset: 0,
    );

    switch (result) {
      case Success(:final data):
        emit(InvoicesLoaded(
          invoices: data,
          hasMore: data.length >= _pageSize,
          nextOffset: data.length,
        ));
      case FailureResult(:final failure):
        emit(_errorFor(
          'invoice.load',
          failure,
          defaultMessage: 'Unable to load invoices. Please try again.',
          defaultKey: 'failed_to_load_invoices',
        ));
    }
  }

  Future<void> _onLoadMoreInvoices(
    LoadMoreInvoicesEvent event,
    Emitter<InvoiceState> emit,
  ) async {
    final current = state;
    if (current is! InvoicesLoaded ||
        !current.hasMore ||
        current.isLoadingMore) {
      return;
    }
    emit(current.copyWith(isLoadingMore: true));

    final result = await _invoiceRepository.getInvoices(
      startDate: _activeStartDate,
      endDate: _activeEndDate,
      customerId: _activeCustomerId,
      invoiceType: _activeInvoiceType,
      limit: _pageSize,
      offset: current.nextOffset,
    );

    switch (result) {
      case Success(:final data):
        emit(current.copyWith(
          invoices: [...current.invoices, ...data],
          hasMore: data.length >= _pageSize,
          nextOffset: current.nextOffset + data.length,
          isLoadingMore: false,
        ));
      case FailureResult():
        emit(current.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _onDownloadPdf(
    DownloadInvoicePdfEvent event,
    Emitter<InvoiceState> emit,
  ) async {
    emit(const InvoiceLoading());
    final result = await _invoiceRepository.getInvoicePdf(event.invoiceId);

    switch (result) {
      case Success(:final data):
        emit(InvoicePdfDownloaded(data));
      case FailureResult(:final failure):
        emit(_errorFor(
          'invoice.downloadPdf',
          failure,
          defaultMessage: 'Unable to download PDF. Please try again.',
          defaultKey: 'failed_to_download_pdf',
        ));
    }
  }

  /// Builds a user-friendly [InvoiceError] from a [Failure]. The raw backend
  /// message is logged to analytics, never shown to the user.
  InvoiceError _errorFor(
    String label,
    Failure failure, {
    required String defaultMessage,
    required String defaultKey,
  }) {
    getIt<AnalyticsService>()
        .trackError(label, failure.message ?? 'failure', null);
    if (failure is NetworkFailure) {
      return const InvoiceError(
        'No internet connection. Please check and try again.',
        errorKey: 'no_internet_connection',
      );
    }
    if (failure is TimeoutFailure) {
      return const InvoiceError(
        'Request timed out. Please try again.',
        errorKey: 'request_timed_out',
      );
    }
    if (failure is AuthenticationFailure || failure is AuthorizationFailure) {
      return const InvoiceError(
        'Session expired. Please sign in again.',
        errorKey: 'failed_to_refresh_token',
      );
    }
    return InvoiceError(defaultMessage, errorKey: defaultKey);
  }
}
