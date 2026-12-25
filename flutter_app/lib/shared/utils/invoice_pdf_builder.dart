import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/localization/app_localizations.dart';
import '../../core/utils/amount_words.dart';
import '../../core/utils/currency_utils.dart';
import '../../core/utils/money_formatter.dart';
import '../models/invoice_model.dart';

/// Builds the customer-facing invoice PDF.
///
/// Design principles:
/// - **One row per invoice** (no itemised list — that lives in owner reports).
/// - **Running ledger balance** (previous + this invoice = new) is the headline
///   khata-app value-add and is rendered prominently.
/// - **Currency, dates, and amount-in-words are locale-aware** — the same PDF
///   reads correctly for a Karachi shopkeeper in Urdu and a Riyadh one in
///   Arabic without any caller-side branching.
class InvoicePdfBuilder {
  InvoicePdfBuilder._();

  // Brand palette (mirrors `AppTheme`).
  static const PdfColor _brandPrimary = PdfColor.fromInt(0xFFE24B2D);
  static const PdfColor _brandSecondary = PdfColor.fromInt(0xFFF0782A);
  static const PdfColor _successColor = PdfColor.fromInt(0xFF4CAF50);
  static const PdfColor _errorColor = PdfColor.fromInt(0xFFE53935);
  static const PdfColor _warningColor = PdfColor.fromInt(0xFFFF9800);
  static const PdfColor _surfaceTint = PdfColor.fromInt(0xFFFBF1ED);
  static const PdfColor _hairline = PdfColors.grey400;
  static const PdfColor _ink = PdfColors.grey900;
  static const PdfColor _muted = PdfColors.grey600;

  static const double _hairlineWidth = 0.5;

  static Future<Uint8List> build({
    required AppLocalizations loc,
    required InvoiceModel invoice,
    String? businessName,
    String? businessPhone,
    String? businessAddress,
    String? customerName,
    String? customerPhone,
    String? customerAddress,

    /// Customer's running ledger balance *after* this invoice was recorded.
    /// `null` skips the running-balance block entirely.
    double? customerRunningBalance,

    /// Newest-first list of `{'date': DateTime, 'amount': double}` entries
    /// recording partial payments against this invoice.
    List<Map<String, dynamic>> paymentHistory = const [],
    String? generatedBy,
    DateTime? generatedAt,
  }) async {
    final pdf = pw.Document();
    final createdAt = generatedAt ?? DateTime.now();
    final localeCode = loc.locale.languageCode;
    final dateFormatter = DateFormat.yMMMd(localeCode);
    final dateTimeFormatter = DateFormat.yMMMd(localeCode).add_jm();
    final shortDateFormatter = DateFormat.MMMd(localeCode);

    final currency = CurrencyUtils.getCurrentCurrency();
    final money = MoneyFormatter.forCurrency(currency);

    final subtotal = _parseAmount(invoice.subtotal);
    final taxAmount = _parseAmount(invoice.taxAmount);
    final discountAmount = _parseAmount(invoice.discountAmount);
    final totalAmount = _parseAmount(invoice.totalAmount);
    final paidAmount = _parseAmount(invoice.paidAmount);
    final invoiceBalance = totalAmount - paidAmount;
    final status = _PaymentStatus.from(totalAmount, paidAmount);

    final logo = await _loadLogo();

    final businessTitle =
        (businessName ?? '').trim().isEmpty ? 'Business' : businessName!.trim();
    final businessPhoneText = (businessPhone ?? '').trim();
    final businessAddressText = (businessAddress ?? '').trim();
    final customerNameText = invoice.customerId == null
        ? loc.walkInCustomer
        : (customerName ?? '').trim();
    final customerPhoneText = (customerPhone ?? '').trim();
    final customerAddressText = (customerAddress ?? '').trim();
    final generatedByText =
        (generatedBy ?? '').trim().isEmpty ? loc.system : generatedBy!.trim();

    // Always render the running-ledger block whenever a customer is attached
    // — the client expects the customer's standing balance on every invoice,
    // even fully-paid ones, so they can hand the receipt over and the buyer
    // sees exactly where they stand on the khata.
    final shouldShowLedger = customerRunningBalance != null;
    final previousBalance = customerRunningBalance == null
        ? 0.0
        : customerRunningBalance - invoiceBalance;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 24),
        theme: pw.ThemeData.withFont(),
        footer: (ctx) => _buildFooter(
          loc: loc,
          generatedBy: generatedByText,
          generatedAt: createdAt,
          dateTimeFormatter: dateTimeFormatter,
          pageNumber: ctx.pageNumber,
          pageCount: ctx.pagesCount,
        ),
        build: (_) => [
          _buildHeader(
            loc: loc,
            logo: logo,
            qrData:
                '${invoice.invoiceNumber}|${invoice.date.toIso8601String()}|${invoice.totalAmount}',
            businessTitle: businessTitle,
            businessPhone: businessPhoneText,
            businessAddress: businessAddressText,
            invoiceNumber: invoice.invoiceNumber,
            invoiceDate: dateFormatter.format(invoice.date),
            invoiceType: invoice.invoiceType,
            status: status,
          ),
          pw.SizedBox(height: 14),
          _buildParties(
            loc: loc,
            customerName: customerNameText,
            customerPhone: customerPhoneText,
            customerAddress: customerAddressText,
            businessName: businessTitle,
            businessPhone: businessPhoneText,
            businessAddress: businessAddressText,
          ),
          pw.SizedBox(height: 12),
          _buildItemsTable(
            loc: loc,
            invoice: invoice,
            total: totalAmount,
            money: money,
          ),
          pw.SizedBox(height: 12),
          _buildTotalsAndWords(
            loc: loc,
            subtotal: subtotal,
            tax: taxAmount,
            discount: discountAmount,
            total: totalAmount,
            paid: paidAmount,
            balance: invoiceBalance,
            money: money,
            currencyCode: currency.code,
            localeCode: localeCode,
          ),
          if (shouldShowLedger) ...[
            pw.SizedBox(height: 12),
            _buildLedgerBlock(
              loc: loc,
              previousBalance: previousBalance,
              thisInvoiceBalance: invoiceBalance,
              newBalance: customerRunningBalance,
              money: money,
            ),
          ],
          if (paymentHistory.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _buildPaymentHistory(
              loc: loc,
              payments: paymentHistory,
              money: money,
              dateFormatter: shortDateFormatter,
            ),
          ],
          if ((invoice.remarks ?? '').trim().isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _buildRemarks(loc: loc, remarks: invoice.remarks!.trim()),
          ],
        ],
      ),
    );

    return Uint8List.fromList(await pdf.save());
  }

  // ---------------------------------------------------------------------------
  // Header
  // ---------------------------------------------------------------------------

  static pw.Widget _buildHeader({
    required AppLocalizations loc,
    required pw.MemoryImage? logo,
    required String qrData,
    required String businessTitle,
    required String businessPhone,
    required String businessAddress,
    required String invoiceNumber,
    required String invoiceDate,
    required String invoiceType,
    required _PaymentStatus status,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        color: _surfaceTint,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      padding: const pw.EdgeInsets.all(14),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 5,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (logo != null)
                  pw.Container(
                    width: 48,
                    height: 48,
                    margin: const pw.EdgeInsets.only(right: 10),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(6)),
                    ),
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Image(logo, fit: pw.BoxFit.contain),
                  ),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        businessTitle,
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: _ink,
                        ),
                      ),
                      if (businessPhone.isNotEmpty) ...[
                        pw.SizedBox(height: 2),
                        pw.Text(
                          businessPhone,
                          style: pw.TextStyle(fontSize: 9, color: _muted),
                        ),
                      ],
                      if (businessAddress.isNotEmpty) ...[
                        pw.SizedBox(height: 1),
                        pw.Text(
                          businessAddress,
                          style: pw.TextStyle(fontSize: 9, color: _muted),
                          maxLines: 2,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.Expanded(
            flex: 4,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  loc.invoice.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: _brandPrimary,
                    letterSpacing: 1.2,
                  ),
                ),
                pw.SizedBox(height: 4),
                _metaLine(label: '#', value: invoiceNumber),
                _metaLine(label: loc.date, value: invoiceDate),
                _metaLine(label: loc.type, value: invoiceType.toUpperCase()),
                pw.SizedBox(height: 6),
                _statusBadge(loc: loc, status: status),
              ],
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Container(
            width: 60,
            height: 60,
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            padding: const pw.EdgeInsets.all(2),
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: qrData,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _metaLine({required String label, required String value}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 1),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(
            '$label: ',
            style: pw.TextStyle(fontSize: 9, color: _muted),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 9,
              color: _ink,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _statusBadge({
    required AppLocalizations loc,
    required _PaymentStatus status,
  }) {
    final (label, color) = switch (status) {
      _PaymentStatus.paid => (loc.paid.toUpperCase(), _successColor),
      _PaymentStatus.unpaid => (loc.unpaid.toUpperCase(), _errorColor),
      _PaymentStatus.partial => (
          loc.partiallyPaid.toUpperCase(),
          _warningColor
        ),
    };
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(20)),
      ),
      child: pw.Text(
        label,
        style: pw.TextStyle(
          fontSize: 9,
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Parties
  // ---------------------------------------------------------------------------

  static pw.Widget _buildParties({
    required AppLocalizations loc,
    required String customerName,
    required String customerPhone,
    required String customerAddress,
    required String businessName,
    required String businessPhone,
    required String businessAddress,
  }) {
    // NB: cannot use `CrossAxisAlignment.stretch` here. Inside `pw.MultiPage`
    // the cross-axis (height) is unbounded, and `stretch` then tries to pin
    // children to that infinity, crashing the renderer.
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: _partyBlock(
            title: loc.customer.toUpperCase(),
            name: customerName.isEmpty ? '-' : customerName,
            phone: customerPhone,
            address: customerAddress,
            accent: _brandPrimary,
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: _partyBlock(
            title: loc.business.toUpperCase(),
            name: businessName,
            phone: businessPhone,
            address: businessAddress,
            accent: _brandSecondary,
          ),
        ),
      ],
    );
  }

  static pw.Widget _partyBlock({
    required String title,
    required String name,
    required String phone,
    required String address,
    required PdfColor accent,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _hairline, width: _hairlineWidth),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: const pw.BorderRadius.only(
                topLeft: pw.Radius.circular(6),
                topRight: pw.Radius.circular(6),
              ),
            ),
            child: pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 8.5,
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  name,
                  style: pw.TextStyle(
                    fontSize: 11,
                    color: _ink,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                if (phone.isNotEmpty) ...[
                  pw.SizedBox(height: 2),
                  pw.Text(
                    phone,
                    style: pw.TextStyle(fontSize: 9, color: _muted),
                  ),
                ],
                if (address.isNotEmpty) ...[
                  pw.SizedBox(height: 2),
                  pw.Text(
                    address,
                    style: pw.TextStyle(fontSize: 9, color: _muted),
                    maxLines: 3,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Itemised table (one row per invoice line item).
  //
  // When the invoice carries no items (some quick credit-entry flows just
  // record a total) we render a single fallback row using the invoice number
  // as the description, so the PDF still produces a valid layout instead of
  // an empty table.
  // ---------------------------------------------------------------------------

  static pw.Widget _buildItemsTable({
    required AppLocalizations loc,
    required InvoiceModel invoice,
    required double total,
    required MoneyFormatter money,
  }) {
    final items = invoice.items ?? const <InvoiceItemModel>[];
    final rows = items.isNotEmpty
        ? items.asMap().entries.map((entry) {
            final lineNo = entry.key + 1;
            final item = entry.value;
            final qty = double.tryParse(item.quantity) ?? 0;
            final rate = double.tryParse(item.unitPrice) ?? 0;
            final parsedTotal = double.tryParse(item.totalPrice) ?? 0;
            final lineTotal = parsedTotal > 0 ? parsedTotal : qty * rate;
            return <String>[
              '$lineNo',
              item.itemName.trim().isEmpty ? '-' : item.itemName.trim(),
              _formatQty(qty),
              money.format(rate),
              money.format(lineTotal),
            ];
          }).toList(growable: false)
        : <List<String>>[
            <String>[
              '1',
              invoice.invoiceNumber,
              '1',
              money.format(total),
              money.format(total),
            ],
          ];

    return pw.TableHelper.fromTextArray(
      headers: [
        '#',
        loc.item,
        loc.quantity,
        loc.rate,
        loc.amount,
      ],
      data: rows,
      headerStyle: pw.TextStyle(
        fontSize: 9.5,
        color: PdfColors.white,
        fontWeight: pw.FontWeight.bold,
      ),
      headerDecoration: const pw.BoxDecoration(color: _brandPrimary),
      cellStyle: pw.TextStyle(fontSize: 9.5, color: _ink),
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
      cellHeight: 22,
      headerHeight: 22,
      border: pw.TableBorder.all(color: _hairline, width: _hairlineWidth),
      columnWidths: {
        0: const pw.FixedColumnWidth(24),
        1: const pw.FlexColumnWidth(4),
        2: const pw.FixedColumnWidth(64),
        3: const pw.FixedColumnWidth(80),
        4: const pw.FixedColumnWidth(95),
      },
      cellAlignments: {
        0: pw.Alignment.center,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      headerPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  /// Renders a quantity without forcing decimals when the value is integral —
  /// `3` instead of `3.00`, `1.5` stays `1.50`.
  static String _formatQty(double qty) {
    if (qty == qty.truncate()) return qty.toInt().toString();
    return qty.toStringAsFixed(2);
  }

  // ---------------------------------------------------------------------------
  // Totals + amount-in-words
  // ---------------------------------------------------------------------------

  static pw.Widget _buildTotalsAndWords({
    required AppLocalizations loc,
    required double subtotal,
    required double tax,
    required double discount,
    required double total,
    required double paid,
    required double balance,
    required MoneyFormatter money,
    required String currencyCode,
    required String localeCode,
  }) {
    final rows = <_TotalsRow>[
      _TotalsRow(loc.subtotal, money.format(subtotal)),
      if (discount > 0)
        _TotalsRow('${loc.discountAmount}  ( - )', money.format(discount)),
      if (tax > 0) _TotalsRow('${loc.taxAmount}  ( + )', money.format(tax)),
      _TotalsRow(loc.totalAmount, money.format(total), emphasised: true),
      _TotalsRow(loc.paid, money.format(paid)),
    ];

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _hairline, width: _hairlineWidth),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  loc.amountInWords,
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    color: _muted,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  AmountWords.localized(
                    total,
                    languageCode: localeCode,
                    currencyCode: currencyCode,
                  ),
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: _ink,
                    fontStyle: pw.FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ),
        pw.SizedBox(width: 12),
        pw.SizedBox(
          width: 220,
          child: pw.Column(
            children: [
              for (final row in rows) _totalsLine(row),
              _balanceBar(
                label: balance > 0.005 ? loc.balanceDue : loc.balance,
                value: money.format(balance),
                color: balance > 0.005 ? _errorColor : _successColor,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _totalsLine(_TotalsRow row) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: _hairline, width: _hairlineWidth),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            row.label,
            style: pw.TextStyle(
              fontSize: row.emphasised ? 10 : 9,
              color: _ink,
              fontWeight:
                  row.emphasised ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            row.value,
            style: pw.TextStyle(
              fontSize: row.emphasised ? 10 : 9,
              color: _ink,
              fontWeight:
                  row.emphasised ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _balanceBar({
    required String label,
    required String value,
    required PdfColor color,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: const pw.BorderRadius.only(
          bottomLeft: pw.Radius.circular(4),
          bottomRight: pw.Radius.circular(4),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 11,
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.4,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 12,
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Customer running ledger (Previous + This Invoice = New)
  // ---------------------------------------------------------------------------

  static pw.Widget _buildLedgerBlock({
    required AppLocalizations loc,
    required double previousBalance,
    required double thisInvoiceBalance,
    required double newBalance,
    required MoneyFormatter money,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            loc.balance.toUpperCase(),
            style: pw.TextStyle(
              fontSize: 8.5,
              color: _muted,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.6,
            ),
          ),
          pw.SizedBox(height: 6),
          _ledgerRow(loc.previousBalance, money.format(previousBalance)),
          _ledgerRow(loc.invoice, money.format(thisInvoiceBalance)),
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 4),
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: pw.BoxDecoration(
              color: newBalance.abs() <= 0.005
                  ? _successColor
                  : (newBalance > 0 ? _errorColor : _successColor),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  loc.newBalance,
                  style: pw.TextStyle(
                    fontSize: 10.5,
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  money.format(newBalance),
                  style: pw.TextStyle(
                    fontSize: 11.5,
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _ledgerRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 9.5, color: _ink)),
          pw.Text(value, style: pw.TextStyle(fontSize: 9.5, color: _ink)),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Payment history (only when payments exist)
  // ---------------------------------------------------------------------------

  static pw.Widget _buildPaymentHistory({
    required AppLocalizations loc,
    required List<Map<String, dynamic>> payments,
    required MoneyFormatter money,
    required DateFormat dateFormatter,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _hairline, width: _hairlineWidth),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            loc.paymentHistory.toUpperCase(),
            style: pw.TextStyle(
              fontSize: 8.5,
              color: _muted,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.6,
            ),
          ),
          pw.SizedBox(height: 6),
          for (final payment in payments)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 2),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    dateFormatter.format(payment['date'] as DateTime),
                    style: pw.TextStyle(fontSize: 9.5, color: _ink),
                  ),
                  pw.Text(
                    money.format((payment['amount'] as num).toDouble()),
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      color: _successColor,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Remarks
  // ---------------------------------------------------------------------------

  static pw.Widget _buildRemarks({
    required AppLocalizations loc,
    required String remarks,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            loc.remarks.toUpperCase(),
            style: pw.TextStyle(
              fontSize: 8.5,
              color: _muted,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.6,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            remarks,
            style: pw.TextStyle(fontSize: 10, color: _ink),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Footer
  // ---------------------------------------------------------------------------

  static pw.Widget _buildFooter({
    required AppLocalizations loc,
    required String generatedBy,
    required DateTime generatedAt,
    required DateFormat dateTimeFormatter,
    required int pageNumber,
    required int pageCount,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: _hairline, width: _hairlineWidth),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            loc.thankYouForBusiness,
            style: pw.TextStyle(
              fontSize: 10,
              color: _brandPrimary,
              fontWeight: pw.FontWeight.bold,
              fontStyle: pw.FontStyle.italic,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${loc.generatedBy}: $generatedBy',
                style: pw.TextStyle(fontSize: 7.5, color: _muted),
              ),
              pw.Text(
                loc.pageXOfY(pageNumber, pageCount),
                style: pw.TextStyle(fontSize: 7.5, color: _muted),
              ),
              pw.Text(
                dateTimeFormatter.format(generatedAt),
                style: pw.TextStyle(fontSize: 7.5, color: _muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  static Future<pw.MemoryImage?> _loadLogo() async {
    try {
      final bytes = await rootBundle.load('app-logo.jpeg');
      return pw.MemoryImage(bytes.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static double _parseAmount(String? value) {
    return double.tryParse(value ?? '') ?? 0;
  }
}

class _TotalsRow {
  const _TotalsRow(this.label, this.value, {this.emphasised = false});

  final String label;
  final String value;
  final bool emphasised;
}

enum _PaymentStatus {
  paid,
  unpaid,
  partial;

  static _PaymentStatus from(double total, double paid) {
    if (paid <= 0) return _PaymentStatus.unpaid;
    if (paid + 0.005 >= total) return _PaymentStatus.paid;
    return _PaymentStatus.partial;
  }
}
