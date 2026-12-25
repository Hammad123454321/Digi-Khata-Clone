import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/localization/app_localizations.dart';
import '../../core/utils/amount_words.dart';
import '../../core/utils/currency_utils.dart';
import '../../core/utils/money_formatter.dart';

/// One row in a customer statement (debit-or-credit on the running ledger).
///
/// Kept intentionally minimal + framework-free so the builder doesn't depend
/// on any screen-private model types — anything that has a date, an amount,
/// a direction, and an optional description can be projected into this DTO.
class StatementEntry {
  const StatementEntry({
    required this.date,
    required this.description,
    required this.amount,
    required this.isDebit,
    this.runningBalance,
  });

  final DateTime? date;
  final String description;
  final double amount;

  /// `true` when this entry increases what the customer owes (a credit
  /// invoice / "You Gave"); `false` for a payment received ("You Got").
  final bool isDebit;

  /// Optional pre-computed running balance after this entry. When null the
  /// builder still renders the rest of the table — the closing-balance
  /// summary on the right uses the caller-supplied [closingBalance] instead.
  final double? runningBalance;
}

/// Builds the customer-facing statement PDF (a date-ranged ledger the
/// shopkeeper can share with the customer over WhatsApp / email).
///
/// Mirrors the visual language of [InvoicePdfBuilder] and
/// [ReportExporter.buildStockReportPdf]: brand-tinted header, Bill To /
/// From cards, lakh-grouped money via [MoneyFormatter], localised
/// amount-in-words via [AmountWords], paged footer with "Thank you" line.
class CustomerStatementPdfBuilder {
  CustomerStatementPdfBuilder._();

  // Brand palette — keep in sync with `AppTheme`.
  static const PdfColor _brandPrimary = PdfColor.fromInt(0xFFE24B2D);
  static const PdfColor _brandSecondary = PdfColor.fromInt(0xFFF0782A);
  static const PdfColor _successColor = PdfColor.fromInt(0xFF4CAF50);
  static const PdfColor _errorColor = PdfColor.fromInt(0xFFE53935);
  static const PdfColor _surfaceTint = PdfColor.fromInt(0xFFFBF1ED);
  static const PdfColor _hairline = PdfColors.grey400;
  static const PdfColor _ink = PdfColors.grey900;
  static const PdfColor _muted = PdfColors.grey600;

  static const double _hairlineWidth = 0.5;

  /// Renders the statement to a fresh PDF document and returns the bytes.
  ///
  /// [entries] are expected newest-first (matches the in-app ledger view);
  /// the builder displays them oldest-first inside the table for natural
  /// reading. Passing an empty list still produces a valid PDF — useful when
  /// the caller wants to show only the period summary.
  static Future<Uint8List> build({
    required AppLocalizations loc,
    required String customerName,
    String? customerPhone,
    String? customerAddress,
    required List<StatementEntry> entries,
    required double totalDebit,
    required double totalCredit,
    required double closingBalance,
    DateTimeRange? dateRange,
    String? businessName,
    String? businessPhone,
    String? businessAddress,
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

    // Show the table oldest-first; the caller passes entries newest-first to
    // match the in-app list ordering.
    final orderedEntries = List<StatementEntry>.from(entries.reversed);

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
                'statement|${customerName.trim()}|${createdAt.toIso8601String()}|$closingBalance',
            businessTitle: businessTitle,
            businessPhone: (businessPhone ?? '').trim(),
            businessAddress: (businessAddress ?? '').trim(),
            periodLabel: _periodLabel(loc, dateRange, dateFormatter),
            generatedDate: dateFormatter.format(createdAt),
            entryCount: entries.length,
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
          pw.SizedBox(height: 12),
          _buildSummaryStrip(
            loc: loc,
            totalDebit: totalDebit,
            totalCredit: totalCredit,
            closingBalance: closingBalance,
            money: money,
          ),
          pw.SizedBox(height: 12),
          _buildEntriesTable(
            loc: loc,
            entries: orderedEntries,
            money: money,
            dateFormatter: shortDateFormatter,
          ),
          pw.SizedBox(height: 12),
          _buildClosingPanel(
            loc: loc,
            totalDebit: totalDebit,
            totalCredit: totalCredit,
            closingBalance: closingBalance,
            money: money,
            currencyCode: currency.code,
            localeCode: localeCode,
          ),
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
    required String periodLabel,
    required String generatedDate,
    required int entryCount,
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
                  loc.statement.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: _brandPrimary,
                    letterSpacing: 1.2,
                  ),
                ),
                pw.SizedBox(height: 4),
                _metaLine(label: loc.periodWord, value: periodLabel),
                _metaLine(label: loc.date, value: generatedDate),
                _metaLine(label: loc.entries, value: '$entryCount'),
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

  static String _periodLabel(
    AppLocalizations loc,
    DateTimeRange? range,
    DateFormat dateFormatter,
  ) {
    if (range == null) return loc.allTime;
    // Use ASCII hyphen — the default Helvetica fallback used by the `pdf`
    // package doesn't ship em/en dash glyphs.
    return '${dateFormatter.format(range.start)}  -  ${dateFormatter.format(range.end)}';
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
    // NB: `CrossAxisAlignment.start` (not `stretch`). `MultiPage` has an
    // unbounded vertical axis; stretch would crash the renderer.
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
  // Summary strip: You Gave / You Got / Closing Balance
  // ---------------------------------------------------------------------------

  static pw.Widget _buildSummaryStrip({
    required AppLocalizations loc,
    required double totalDebit,
    required double totalCredit,
    required double closingBalance,
    required MoneyFormatter money,
  }) {
    final isSettled = closingBalance.abs() <= 0.005;
    final balanceIsOwed = closingBalance > 0.005;
    final balanceColor = isSettled
        ? _muted
        : (balanceIsOwed ? _errorColor : _successColor);
    final balanceLabel = isSettled
        ? loc.settledUp
        : (balanceIsOwed ? loc.youWillGet : loc.youWillGive);
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: _summaryTile(
            label: loc.youGave.toUpperCase(),
            value: money.format(totalDebit),
            accent: _errorColor,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _summaryTile(
            label: loc.youGot.toUpperCase(),
            value: money.format(totalCredit),
            accent: _successColor,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _summaryTile(
            label: balanceLabel.toUpperCase(),
            value: money.format(closingBalance.abs()),
            accent: balanceColor,
            filled: true,
          ),
        ),
      ],
    );
  }

  static pw.Widget _summaryTile({
    required String label,
    required String value,
    required PdfColor accent,
    bool filled = false,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        color: filled ? accent : PdfColors.grey100,
        border: filled
            ? null
            : pw.Border.all(color: _hairline, width: _hairlineWidth),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 8,
              color: filled ? PdfColors.white : _muted,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.6,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 12,
              color: filled ? PdfColors.white : _ink,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Entries table — Date | Description | Debit | Credit | Balance
  // ---------------------------------------------------------------------------

  static pw.Widget _buildEntriesTable({
    required AppLocalizations loc,
    required List<StatementEntry> entries,
    required MoneyFormatter money,
    required DateFormat dateFormatter,
  }) {
    final rows = entries.map((e) {
      final dateText = e.date != null ? dateFormatter.format(e.date!) : '-';
      final desc = e.description.trim().isEmpty ? '-' : e.description.trim();
      final amount = money.format(e.amount.abs());
      return <String>[
        dateText,
        desc,
        e.isDebit ? amount : '',
        e.isDebit ? '' : amount,
        e.runningBalance != null
            ? money.format(e.runningBalance!.abs())
            : '-',
      ];
    }).toList(growable: false);

    return pw.TableHelper.fromTextArray(
      headers: [
        loc.date,
        loc.transaction,
        loc.debit,
        loc.creditColumn,
        loc.balance,
      ],
      data: rows.isEmpty
          ? [
              ['-', loc.noTransactionsYet, '-', '-', '-'],
            ]
          : rows,
      headerStyle: pw.TextStyle(
        fontSize: 9.5,
        color: PdfColors.white,
        fontWeight: pw.FontWeight.bold,
      ),
      headerDecoration: const pw.BoxDecoration(color: _brandPrimary),
      cellStyle: pw.TextStyle(fontSize: 9, color: _ink),
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
      cellHeight: 20,
      headerHeight: 22,
      border: pw.TableBorder.all(color: _hairline, width: _hairlineWidth),
      columnWidths: {
        0: const pw.FixedColumnWidth(60),
        1: const pw.FlexColumnWidth(4),
        2: const pw.FixedColumnWidth(80),
        3: const pw.FixedColumnWidth(80),
        4: const pw.FixedColumnWidth(85),
      },
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      headerPadding:
          const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  // ---------------------------------------------------------------------------
  // Closing panel: amount-in-words (left) + totals + closing bar (right)
  // ---------------------------------------------------------------------------

  static pw.Widget _buildClosingPanel({
    required AppLocalizations loc,
    required double totalDebit,
    required double totalCredit,
    required double closingBalance,
    required MoneyFormatter money,
    required String currencyCode,
    required String localeCode,
  }) {
    final isSettled = closingBalance.abs() <= 0.005;
    final isOwed = closingBalance > 0.005;
    final color =
        isSettled ? _muted : (isOwed ? _errorColor : _successColor);
    final label = isSettled
        ? loc.settledUp
        : (isOwed ? loc.youWillGet : loc.youWillGive);

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border:
                  pw.Border.all(color: _hairline, width: _hairlineWidth),
              borderRadius:
                  const pw.BorderRadius.all(pw.Radius.circular(6)),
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
                    closingBalance.abs(),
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
              _totalsLine(loc.youGave, money.format(totalDebit)),
              _totalsLine(loc.youGot, money.format(totalCredit)),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10, vertical: 7),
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
                      money.format(closingBalance.abs()),
                      style: pw.TextStyle(
                        fontSize: 12,
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _totalsLine(String label, String value) {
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
          pw.Text(label, style: pw.TextStyle(fontSize: 9, color: _ink)),
          pw.Text(value, style: pw.TextStyle(fontSize: 9, color: _ink)),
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
