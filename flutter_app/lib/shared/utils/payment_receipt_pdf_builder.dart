import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/localization/app_localizations.dart';
import '../../core/utils/amount_words.dart';
import '../../core/utils/currency_utils.dart';
import '../../core/utils/money_formatter.dart';

/// Method by which a payment was received. Used purely for display on the
/// receipt — drives the localised label rendered in the "Method" row.
enum PaymentMethod { cash, bankTransfer, cheque, other }

/// Builds the customer-facing **payment receipt** PDF.
///
/// Different document from an invoice: an invoice records a SALE (line
/// items), a receipt records MONEY RECEIVED back from the customer (no
/// items). Hero figure is the amount received, with the customer ledger
/// running balance underneath so the buyer sees `Previous -> Now -> New`.
class PaymentReceiptPdfBuilder {
  PaymentReceiptPdfBuilder._();

  // Brand palette — keep in sync with `AppTheme`.
  static const PdfColor _brandPrimary = PdfColor.fromInt(0xFFE24B2D);
  static const PdfColor _brandSecondary = PdfColor.fromInt(0xFFF0782A);
  static const PdfColor _successColor = PdfColor.fromInt(0xFF4CAF50);
  static const PdfColor _errorColor = PdfColor.fromInt(0xFFE53935);
  static const PdfColor _surfaceTint = PdfColor.fromInt(0xFFFBF1ED);
  static const PdfColor _successTint = PdfColor.fromInt(0xFFE8F5E9);
  static const PdfColor _hairline = PdfColors.grey400;
  static const PdfColor _ink = PdfColors.grey900;
  static const PdfColor _muted = PdfColors.grey600;

  static const double _hairlineWidth = 0.5;

  static Future<Uint8List> build({
    required AppLocalizations loc,
    required String receiptNumber,
    required DateTime receivedAt,
    required double receivedAmount,
    required double previousBalance,
    required double newBalance,
    required String customerName,
    String? customerPhone,
    String? customerAddress,
    String? businessName,
    String? businessPhone,
    String? businessAddress,
    PaymentMethod? paymentMethod,
    String? againstInvoiceNumber,
    String? remarks,
    String? generatedBy,
    DateTime? generatedAt,
  }) async {
    final pdf = pw.Document();
    final renderedAt = generatedAt ?? DateTime.now();
    final localeCode = loc.locale.languageCode;
    final dateFormatter = DateFormat.yMMMd(localeCode);
    final dateTimeFormatter = DateFormat.yMMMd(localeCode).add_jm();

    final currency = CurrencyUtils.getCurrentCurrency();
    final money = MoneyFormatter.forCurrency(currency);

    final logo = await _loadLogo();
    final businessTitle =
        (businessName ?? '').trim().isEmpty ? 'Business' : businessName!.trim();
    final generatedByText =
        (generatedBy ?? '').trim().isEmpty ? loc.system : generatedBy!.trim();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 24),
        theme: pw.ThemeData.withFont(),
        footer: (ctx) => _buildFooter(
          loc: loc,
          generatedBy: generatedByText,
          generatedAt: renderedAt,
          dateTimeFormatter: dateTimeFormatter,
          pageNumber: ctx.pageNumber,
          pageCount: ctx.pagesCount,
        ),
        build: (_) => [
          _buildHeader(
            loc: loc,
            logo: logo,
            qrData:
                'receipt|$receiptNumber|${receivedAt.toIso8601String()}|$receivedAmount',
            businessTitle: businessTitle,
            businessPhone: (businessPhone ?? '').trim(),
            businessAddress: (businessAddress ?? '').trim(),
            receiptNumber: receiptNumber,
            receivedDate: dateFormatter.format(receivedAt),
            againstInvoiceNumber: againstInvoiceNumber?.trim(),
          ),
          pw.SizedBox(height: 14),
          _buildParties(
            loc: loc,
            customerName: customerName,
            customerPhone: (customerPhone ?? '').trim(),
            customerAddress: (customerAddress ?? '').trim(),
            businessName: businessTitle,
            businessPhone: (businessPhone ?? '').trim(),
            businessAddress: (businessAddress ?? '').trim(),
          ),
          pw.SizedBox(height: 14),
          _buildAmountHero(
            loc: loc,
            amount: receivedAmount,
            money: money,
            currencyCode: currency.code,
            localeCode: localeCode,
            method: paymentMethod,
          ),
          pw.SizedBox(height: 14),
          _buildLedgerBlock(
            loc: loc,
            previousBalance: previousBalance,
            receivedAmount: receivedAmount,
            newBalance: newBalance,
            money: money,
          ),
          if ((remarks ?? '').trim().isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _buildRemarks(loc: loc, remarks: remarks!.trim()),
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
    required String receiptNumber,
    required String receivedDate,
    String? againstInvoiceNumber,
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
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius:
                          pw.BorderRadius.all(pw.Radius.circular(6)),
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
                  loc.receipt.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: _brandPrimary,
                    letterSpacing: 1.2,
                  ),
                ),
                pw.SizedBox(height: 4),
                _metaLine(label: '#', value: receiptNumber),
                _metaLine(label: loc.date, value: receivedDate),
                if (againstInvoiceNumber != null &&
                    againstInvoiceNumber.isNotEmpty)
                  _metaLine(
                    label: loc.againstInvoice,
                    value: againstInvoiceNumber,
                  ),
              ],
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Container(
            width: 60,
            height: 60,
            decoration: const pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(4)),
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

  // ---------------------------------------------------------------------------
  // Parties (Bill To + From)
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
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: _partyBlock(
            title: loc.customer.toUpperCase(),
            name: customerName.trim().isEmpty ? '-' : customerName.trim(),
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
            padding:
                const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
  // Hero: "Amount Received" panel — the headline of the document
  // ---------------------------------------------------------------------------

  static pw.Widget _buildAmountHero({
    required AppLocalizations loc,
    required double amount,
    required MoneyFormatter money,
    required String currencyCode,
    required String localeCode,
    PaymentMethod? method,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _successTint,
        border: pw.Border.all(color: _successColor, width: 1.2),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                loc.amountReceived.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 9,
                  color: _successColor,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              if (method != null)
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: pw.BoxDecoration(
                    color: _successColor,
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(20)),
                  ),
                  child: pw.Text(
                    _methodLabel(loc, method).toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      color: PdfColors.white,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            money.format(amount),
            style: pw.TextStyle(
              fontSize: 28,
              color: _successColor,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            AmountWords.localized(
              amount,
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
    );
  }

  static String _methodLabel(AppLocalizations loc, PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash:
        return loc.cashPayment;
      case PaymentMethod.bankTransfer:
        return loc.bankTransfer;
      case PaymentMethod.cheque:
        return loc.cheque;
      case PaymentMethod.other:
        return loc.paymentMethod;
    }
  }

  // ---------------------------------------------------------------------------
  // Ledger block: Previous Balance / Received Now / New Balance
  // ---------------------------------------------------------------------------

  static pw.Widget _buildLedgerBlock({
    required AppLocalizations loc,
    required double previousBalance,
    required double receivedAmount,
    required double newBalance,
    required MoneyFormatter money,
  }) {
    final isCleared = newBalance.abs() <= 0.005;
    final isOwed = newBalance > 0.005;
    final newBalanceColor = isCleared
        ? _successColor
        : (isOwed ? _errorColor : _successColor);
    final newBalanceLabel = isCleared
        ? loc.balance
        : (isOwed ? loc.balanceDue : loc.balance);

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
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
          pw.SizedBox(height: 8),
          _ledgerRow(loc.previousBalance, money.format(previousBalance)),
          _ledgerRow(
            loc.receivedNow,
            '- ${money.format(receivedAmount)}',
            valueColor: _successColor,
          ),
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 6),
            padding:
                const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: pw.BoxDecoration(
              color: newBalanceColor,
              borderRadius:
                  const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  isCleared ? loc.newBalance : newBalanceLabel,
                  style: pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  money.format(newBalance.abs()),
                  style: pw.TextStyle(
                    fontSize: 13,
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

  static pw.Widget _ledgerRow(
    String label,
    String value, {
    PdfColor? valueColor,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 10, color: _ink)),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 10,
              color: valueColor ?? _ink,
              fontWeight: valueColor != null
                  ? pw.FontWeight.bold
                  : pw.FontWeight.normal,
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
      decoration: const pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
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
  // Footer (paged)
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
}
