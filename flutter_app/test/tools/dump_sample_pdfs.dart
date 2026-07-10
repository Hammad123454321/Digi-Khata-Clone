// Sample-PDF dump tool.
//
// Runs as a Flutter test so we have access to:
//   - `TestWidgetsFlutterBinding` (needed by `pdf` package internals)
//   - `SharedPreferences.setMockInitialValues` (needed by `LocalStorageService`)
//   - the test asset bundle (logo loads gracefully — missing → null logo,
//     PDF still renders)
//
// Run with:
//   flutter test test/tools/dump_sample_pdfs.dart
//
// Output:
//   <project_root>/sample_invoice.pdf
//   <project_root>/sample_stock_report.pdf
//
// Open either file in a PDF viewer to inspect the layout. Re-run any time
// the PDF builders change for a quick visual regression check.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:enshaal_khata/core/analytics/analytics_service.dart';
import 'package:enshaal_khata/core/localization/app_localizations.dart';
import 'package:enshaal_khata/core/storage/local_storage_service.dart';
import 'package:enshaal_khata/features/reports/utils/report_exporter.dart';
import 'package:enshaal_khata/shared/models/invoice_model.dart';
import 'package:enshaal_khata/shared/utils/customer_statement_pdf_builder.dart';
import 'package:enshaal_khata/shared/utils/invoice_pdf_builder.dart';
import 'package:enshaal_khata/shared/utils/payment_receipt_pdf_builder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Both PDFs route through `DateFormat.yMMMd(localeCode)` and friends; the
    // intl package requires locale data to be initialised up front.
    await initializeDateFormatting('en');
    await initializeDateFormatting('ur');
    await initializeDateFormatting('ar');
  });

  test('dump sample_invoice.pdf', () async {
    await _wireMinimalDi(
      businessName: 'Hamza Traders',
      ownerName: 'Hamza',
      phone: '+92 312 4287874',
      currency: 'PKR',
    );

    final loc = AppLocalizations(const Locale('en'));
    final invoice = _sampleInvoice();
    final payments = [
      {
        'date': DateTime.now().subtract(const Duration(days: 7)),
        'amount': 1500.0,
      },
      {
        'date': DateTime.now().subtract(const Duration(days: 2)),
        'amount': 2000.0,
      },
    ];

    final bytes = await InvoicePdfBuilder.build(
      loc: loc,
      invoice: invoice,
      businessName: 'Hamza Traders',
      businessPhone: '+92 312 4287874',
      businessAddress: 'Plot 22, Saddar Bazaar, Karachi',
      customerName: 'Ali Raza',
      customerPhone: '+92 333 1234567',
      customerAddress: 'House 14, F-7 Markaz, Islamabad',
      customerRunningBalance: 8500,
      paymentHistory: payments,
      generatedBy: 'Hamza',
      generatedAt: DateTime(2026, 6, 2, 14, 30),
    );

    final file = File('sample_invoice.pdf');
    await file.writeAsBytes(bytes, flush: true);

    expect(await file.exists(), isTrue);
    expect(bytes.length, greaterThan(1000), reason: 'PDF should not be empty');
    debugPrint('Wrote ${file.absolute.path} (${bytes.length} bytes)');
  });

  test('dump sample_payment_receipt.pdf', () async {
    await _wireMinimalDi(
      businessName: 'Hamza Traders',
      ownerName: 'Hamza',
      phone: '+92 312 4287874',
      currency: 'PKR',
    );

    final loc = AppLocalizations(const Locale('en'));
    // Client's scenario: previous balance 10,000 -> customer pays 2,000 ->
    // 8,000 still outstanding.
    const previousBalance = 10000.0;
    const receivedAmount = 2000.0;
    const newBalance = previousBalance - receivedAmount;

    final bytes = await PaymentReceiptPdfBuilder.build(
      loc: loc,
      receiptNumber: 'RCPT-0007',
      receivedAt: DateTime(2026, 6, 2),
      receivedAmount: receivedAmount,
      previousBalance: previousBalance,
      newBalance: newBalance,
      customerName: 'Ali Raza',
      customerPhone: '+92 333 1234567',
      customerAddress: 'House 14, F-7 Markaz, Islamabad',
      businessName: 'Hamza Traders',
      businessPhone: '+92 312 4287874',
      businessAddress: 'Plot 22, Saddar Bazaar, Karachi',
      paymentMethod: PaymentMethod.cash,
      againstInvoiceNumber: 'INV-0042',
      remarks: 'Part payment received in cash at the shop counter.',
      generatedBy: 'Hamza',
      generatedAt: DateTime(2026, 6, 2, 14, 30),
    );

    final file = File('sample_payment_receipt.pdf');
    await file.writeAsBytes(bytes, flush: true);

    expect(await file.exists(), isTrue);
    expect(bytes.length, greaterThan(1000));
    debugPrint('Wrote ${file.absolute.path} (${bytes.length} bytes)');
  });

  test('dump sample_customer_statement.pdf', () async {
    await _wireMinimalDi(
      businessName: 'Hamza Traders',
      ownerName: 'Hamza',
      phone: '+92 312 4287874',
      currency: 'PKR',
    );

    final loc = AppLocalizations(const Locale('en'));
    final entries = _sampleStatementEntries();
    // Owner-perspective: positive closing = customer owes you ("You will get").
    final totalDebit = entries.where((e) => e.isDebit).fold<double>(
          0,
          (sum, e) => sum + e.amount,
        );
    final totalCredit = entries.where((e) => !e.isDebit).fold<double>(
          0,
          (sum, e) => sum + e.amount,
        );

    final bytes = await CustomerStatementPdfBuilder.build(
      loc: loc,
      customerName: 'Ali Raza',
      customerPhone: '+92 333 1234567',
      customerAddress: 'House 14, F-7 Markaz, Islamabad',
      entries: entries,
      totalDebit: totalDebit,
      totalCredit: totalCredit,
      closingBalance: totalDebit - totalCredit,
      dateRange: DateTimeRange(
        start: DateTime(2026, 4, 1),
        end: DateTime(2026, 6, 30),
      ),
      businessName: 'Hamza Traders',
      businessPhone: '+92 312 4287874',
      businessAddress: 'Plot 22, Saddar Bazaar, Karachi',
      generatedBy: 'Hamza',
      generatedAt: DateTime(2026, 6, 2, 14, 30),
    );

    final file = File('sample_customer_statement.pdf');
    await file.writeAsBytes(bytes, flush: true);

    expect(await file.exists(), isTrue);
    expect(bytes.length, greaterThan(1000));
    debugPrint('Wrote ${file.absolute.path} (${bytes.length} bytes)');
  });

  test('dump sample_stock_report.pdf', () async {
    await _wireMinimalDi(
      businessName: 'Hamza Traders',
      ownerName: 'Hamza',
      phone: '+92 312 4287874',
      currency: 'PKR',
    );

    final loc = AppLocalizations(const Locale('en'));
    final report = _sampleStockReport();

    final bytes = await ReportExporter.buildStockReportPdf(
      loc: loc,
      title: 'Stock Report',
      report: report,
      startDate: DateTime(2026, 5, 1),
      endDate: DateTime(2026, 5, 31),
      generatedAt: DateTime(2026, 6, 2, 14, 30),
    );

    final file = File('sample_stock_report.pdf');
    await file.writeAsBytes(bytes, flush: true);

    expect(await file.exists(), isTrue);
    expect(bytes.length, greaterThan(1000), reason: 'PDF should not be empty');
    debugPrint('Wrote ${file.absolute.path} (${bytes.length} bytes)');
  });
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Registers just enough of the app's services for the PDF builders to run.
/// Avoids `setupDependencyInjection()` (which spins up DB, secure storage,
/// API client, etc.) — this is a render-only dump.
Future<void> _wireMinimalDi({
  required String businessName,
  required String ownerName,
  required String phone,
  required String currency,
}) async {
  SharedPreferences.setMockInitialValues({
    'business_name': businessName,
    'user_name': ownerName,
    'user_phone': phone,
    'currency_preference': currency,
  });
  final prefs = await SharedPreferences.getInstance();

  final getIt = GetIt.instance;
  // Allow re-runs in the same test isolate without "already registered" errors.
  if (!getIt.isRegistered<SharedPreferences>()) {
    getIt.registerSingleton<SharedPreferences>(prefs);
  }
  if (!getIt.isRegistered<Logger>()) {
    getIt.registerSingleton<Logger>(Logger(printer: SimplePrinter()));
  }
  if (!getIt.isRegistered<LocalStorageService>()) {
    getIt.registerSingleton<LocalStorageService>(LocalStorageService(prefs));
  }
  if (!getIt.isRegistered<AnalyticsService>()) {
    getIt.registerSingleton<AnalyticsService>(AnalyticsService());
  }
}

InvoiceModel _sampleInvoice() {
  return InvoiceModel(
    id: 'inv_sample_001',
    invoiceNumber: 'INV-0042',
    customerId: 'cust_sample_001',
    invoiceType: 'credit',
    date: DateTime(2026, 6, 1),
    subtotal: '5200.00',
    taxAmount: '260.00',
    discountAmount: '160.00',
    totalAmount: '5300.00',
    paidAmount: '3500.00',
    remarks: 'Delivered to F-7 store. Receipt signed by Mr. Ali.',
    items: const [
      InvoiceItemModel(
        id: 'item_1',
        itemId: 'stock_1',
        itemName: 'Basmati Rice 5kg',
        quantity: '2',
        unitPrice: '1200.00',
        totalPrice: '2400.00',
      ),
      InvoiceItemModel(
        id: 'item_2',
        itemId: 'stock_2',
        itemName: 'Cooking Oil 5L',
        quantity: '1',
        unitPrice: '1800.00',
        totalPrice: '1800.00',
      ),
      InvoiceItemModel(
        id: 'item_3',
        itemId: 'stock_3',
        itemName: 'Tea Pack 950g',
        quantity: '4',
        unitPrice: '250.00',
        totalPrice: '1000.00',
      ),
    ],
  );
}

/// Newest-first list — matches the in-app ledger ordering. Mix of credit
/// (debit on customer ledger) and payment-received entries spanning roughly
/// one quarter, with realistic running-balance values.
List<StatementEntry> _sampleStatementEntries() {
  return [
    StatementEntry(
      date: DateTime(2026, 6, 1),
      description: 'Credit Invoice - INV-0042',
      amount: 5300,
      isDebit: true,
      runningBalance: 8500,
    ),
    StatementEntry(
      date: DateTime(2026, 5, 28),
      description: 'Payment Received',
      amount: 2000,
      isDebit: false,
      runningBalance: 3200,
    ),
    StatementEntry(
      date: DateTime(2026, 5, 20),
      description: 'Credit Invoice - INV-0040',
      amount: 4200,
      isDebit: true,
      runningBalance: 5200,
    ),
    StatementEntry(
      date: DateTime(2026, 5, 8),
      description: 'Payment Received - partial',
      amount: 1500,
      isDebit: false,
      runningBalance: 1000,
    ),
    StatementEntry(
      date: DateTime(2026, 4, 18),
      description: 'Credit Invoice - INV-0035',
      amount: 2500,
      isDebit: true,
      runningBalance: 2500,
    ),
  ];
}

Map<String, dynamic> _sampleStockReport() {
  return {
    'period_summary': {
      'sold_qty': '127',
      'left_qty': '342',
      'sold_value': '186500.00',
      'sold_entries': 18,
    },
    'profit_loss_summary': {
      'sales_revenue': '186500.00',
      'cogs': '142300.00',
      'gross_profit': '44200.00',
      'gross_margin_percent': '23.70',
    },
    'sold_items': [
      {
        'item_name': 'Basmati Rice 5kg',
        'unit': 'pack',
        'sold_qty': '42',
        'sold_amount': '50400.00',
        'gross_profit': '12600.00',
      },
      {
        'item_name': 'Cooking Oil 5L',
        'unit': 'btl',
        'sold_qty': '28',
        'sold_amount': '50400.00',
        'gross_profit': '11200.00',
      },
      {
        'item_name': 'Tea Pack 950g',
        'unit': 'pack',
        'sold_qty': '37',
        'sold_amount': '9250.00',
        'gross_profit': '2775.00',
      },
      {
        'item_name': 'Sugar 1kg',
        'unit': 'pack',
        'sold_qty': '20',
        'sold_amount': '4400.00',
        'gross_profit': '1100.00',
      },
    ],
    'invoice_reference_rows': [
      {
        'invoice_number': 'INV-0042',
        'customer_name': 'Ali Raza',
        'sold_qty': '7',
        'sold_amount': '5300.00',
        'status': 'partially_paid',
        'invoice_date': '2026-06-01',
        'invoice_type': 'credit',
      },
      {
        'invoice_number': 'INV-0041',
        'customer_name': 'Saima Khan',
        'sold_qty': '3',
        'sold_amount': '4150.00',
        'status': 'paid',
        'invoice_date': '2026-05-30',
        'invoice_type': 'cash',
      },
      {
        'invoice_number': 'INV-0040',
        'customer_name': 'Ali Raza',
        'sold_qty': '5',
        'sold_amount': '6200.00',
        'status': 'paid',
        'invoice_date': '2026-05-28',
        'invoice_type': 'credit',
      },
      {
        'invoice_number': 'INV-0039',
        'customer_name': 'Zubair Ahmed',
        'sold_qty': '12',
        'sold_amount': '14800.00',
        'status': 'paid',
        'invoice_date': '2026-05-26',
        'invoice_type': 'cash',
      },
    ],
  };
}
