import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/utils/money_formatter.dart';

class ReportShareResult {
  const ReportShareResult({
    required this.success,
    this.message,
    this.usedFallback = false,
  });

  final bool success;
  final String? message;
  final bool usedFallback;
}

class ReportExporter {
  ReportExporter._();

  static const double _outerBorder = 1.2;
  static const double _innerBorder = 0.75;

  static Future<ReportShareResult> shareReportPdf({
    required AppLocalizations loc,
    required String title,
    required Map<String, dynamic> report,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      if (_isStockReport(report)) {
        return await _shareStockReportPdf(
          loc: loc,
          title: title,
          report: report,
          startDate: startDate,
          endDate: endDate,
        );
      }

      final doc = pw.Document();
      final generatedAt = DateTime.now();
      final localStorage = getIt<LocalStorageService>();
      final logo = await _loadLogo();

      final scalarRows = _extractScalarRows(report);
      final referenceRows = _listOfMaps(report['reference_rows']);
      final listSections = referenceRows.isNotEmpty
          ? [('reference_rows', referenceRows)]
          : _extractListSections(report);

      final tableModel = _buildTableModel(
        loc: loc,
        scalarRows: scalarRows,
        listSections: listSections,
      );
      final totals = _buildTotalsRows(
        loc: loc,
        scalarRows: scalarRows,
        tableRowsCount: tableModel.rows.length,
      );

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(18, 18, 18, 18),
          footer: (ctx) => _buildFooter(
            loc: loc,
            generatedBy: localStorage.getUserName() ?? loc.system,
            generatedAt: generatedAt,
            pageNumber: ctx.pageNumber,
            pageCount: ctx.pagesCount,
          ),
          build: (_) => [
            _buildHeader(
              title: title,
              logo: logo,
              qrData: '$title|${generatedAt.toIso8601String()}',
              businessName: localStorage.getBusinessName() ?? 'Business',
              businessPhone: localStorage.getUserPhone() ?? '',
            ),
            pw.SizedBox(height: 12),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: _buildMetaTable([
                    (loc.report, title),
                    (
                      loc.dateRange,
                      _buildDateRangeText(
                        startDate: startDate,
                        endDate: endDate,
                      ),
                    ),
                    (loc.entries, '${tableModel.actualRowsCount}'),
                    (loc.date, DateFormat('dd/MM/yyyy').format(generatedAt)),
                  ]),
                ),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: _buildMetaTable(
                    scalarRows.take(4).isEmpty
                        ? [(loc.total, '-')]
                        : scalarRows.take(4).toList(growable: false),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 12),
            _buildTable(
              headers: tableModel.headers,
              rows: tableModel.rows,
            ),
            pw.SizedBox(height: tableModel.rows.length <= 10 ? 120 : 12),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Text(
                    loc.additionalNotes,
                    style: const pw.TextStyle(fontSize: 8.2),
                  ),
                ),
                pw.SizedBox(width: 10),
                _buildTotalsPanel(totals),
              ],
            ),
            pw.SizedBox(height: 10),
            _buildNotesPanel(loc),
          ],
        ),
      );

      final bytes = await doc.save();
      final filename = _buildFileName(title, generatedAt);
      return await _sharePdfWithFallback(
        loc: loc,
        bytes: bytes,
        filename: filename,
      );
    } catch (_) {
      return ReportShareResult(
        success: false,
        message: loc.unableToGenerateReportPdf,
      );
    }
  }

  static bool _isStockReport(Map<String, dynamic> report) {
    return report.containsKey('period_summary') &&
        report.containsKey('sold_items') &&
        report.containsKey('profit_loss_summary');
  }

  static Future<ReportShareResult> _shareStockReportPdf({
    required AppLocalizations loc,
    required String title,
    required Map<String, dynamic> report,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final generatedAt = DateTime.now();
    final bytes = await buildStockReportPdf(
      loc: loc,
      title: title,
      report: report,
      startDate: startDate,
      endDate: endDate,
      generatedAt: generatedAt,
    );
    final filename = _buildFileName(title, generatedAt);
    return _sharePdfWithFallback(
      loc: loc,
      bytes: bytes,
      filename: filename,
    );
  }

  /// Builds the stock-report PDF and returns its bytes.
  ///
  /// Public so it can be invoked from non-share contexts (e.g. a sample-dump
  /// tool, snapshot tests, or a future "save to disk" flow). The share path
  /// is a thin wrapper around this method.
  static Future<Uint8List> buildStockReportPdf({
    required AppLocalizations loc,
    required String title,
    required Map<String, dynamic> report,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? generatedAt,
  }) async {
    final doc = pw.Document();
    final renderedAt = generatedAt ?? DateTime.now();
    final localStorage = getIt<LocalStorageService>();
    final logo = await _loadLogo();

    final periodSummary = _mapFromDynamic(report['period_summary']);
    final profitLossSummary = _mapFromDynamic(report['profit_loss_summary']);
    final invoiceRows = _listOfMaps(report['invoice_reference_rows']);
    final soldItems = _listOfMaps(report['sold_items']);
    final money = MoneyFormatter.current();

    final kpiRows = <List<String>>[
      [
        loc.stockGone,
        _stringifyCell(periodSummary['sold_qty'] ?? report['total_sold_qty']),
      ],
      [
        loc.stockLeft,
        _stringifyCell(periodSummary['left_qty']),
      ],
      [
        loc.sales,
        _formatMoneyCell(
          periodSummary['sold_value'] ?? profitLossSummary['sales_revenue'],
          money,
        ),
      ],
      [
        loc.grossProfit,
        _formatMoneyCell(profitLossSummary['gross_profit'], money),
      ],
    ];

    // Per-invoice detail rows (the report PDF, unlike the customer-facing
    // invoice PDF, is allowed to list everything).
    final invoiceDetailRows = invoiceRows
        .asMap()
        .entries
        .map(
          (entry) => <String>[
            '${entry.key + 1}',
            _stringifyCell(entry.value['invoice_number']),
            _stringifyCell(entry.value['customer_name']),
            _stringifyCell(entry.value['sold_qty']),
            _formatMoneyCell(entry.value['sold_amount'], money),
            _stringifyCell(entry.value['status'])
                .replaceAll('_', ' ')
                .toUpperCase(),
            _stringifyCell(entry.value['invoice_date']),
          ],
        )
        .toList(growable: false);

    final topCustomerRows = _topCustomers(invoiceRows, money);
    final topItemRows = _topItems(soldItems, money);
    final paymentSplitRows = _paymentSplit(invoiceRows, loc, money);

    final profitRows = <List<String>>[
      [
        loc.salesRevenue,
        _formatMoneyCell(profitLossSummary['sales_revenue'], money),
      ],
      [loc.cogs, _formatMoneyCell(profitLossSummary['cogs'], money)],
      [
        loc.grossProfit,
        _formatMoneyCell(profitLossSummary['gross_profit'], money),
      ],
      [
        loc.grossMarginPercent,
        '${_stringifyCell(profitLossSummary['gross_margin_percent'])} %',
      ],
    ];

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(18, 18, 18, 18),
        footer: (ctx) => _buildFooter(
          loc: loc,
          generatedBy: localStorage.getUserName() ?? loc.system,
          generatedAt: renderedAt,
          pageNumber: ctx.pageNumber,
          pageCount: ctx.pagesCount,
        ),
        build: (_) => [
          _buildHeader(
            title: title,
            logo: logo,
            qrData: '$title|${renderedAt.toIso8601String()}',
            businessName: localStorage.getBusinessName() ?? 'Business',
            businessPhone: localStorage.getUserPhone() ?? '',
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _buildMetaTable([
                  (loc.report, title),
                  (
                    loc.dateRange,
                    _buildDateRangeText(
                      startDate: startDate,
                      endDate: endDate,
                    ),
                  ),
                  (
                    loc.entries,
                    _stringifyCell(
                      periodSummary['sold_entries'] ?? invoiceRows.length,
                    ),
                  ),
                  (loc.date, DateFormat('dd/MM/yyyy').format(renderedAt)),
                ]),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: _buildSimpleTable(
                  headers: [loc.kpi, loc.value],
                  rows: kpiRows,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          _sectionTitle(loc.invoiceWiseStockGone),
          pw.SizedBox(height: 6),
          _buildSimpleTable(
            headers: [
              '#',
              loc.invoice,
              loc.customer,
              loc.quantity,
              loc.amount,
              loc.status,
              loc.date,
            ],
            rows: invoiceDetailRows.isEmpty
                ? [
                    ['-', loc.noInvoiceSalesInRange, '-', '-', '-', '-', '-'],
                  ]
                : invoiceDetailRows,
          ),
          if (topItemRows.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _sectionTitle(loc.topItems),
            pw.SizedBox(height: 6),
            _buildSimpleTable(
              headers: [
                '#',
                loc.item,
                loc.unit,
                loc.quantity,
                loc.amount,
                loc.grossProfit,
              ],
              rows: topItemRows,
            ),
          ],
          if (topCustomerRows.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _sectionTitle(loc.topCustomers),
            pw.SizedBox(height: 6),
            _buildSimpleTable(
              headers: [
                '#',
                loc.customer,
                loc.quantity,
                loc.amount,
                loc.invoicesCount,
                loc.lastSale,
              ],
              rows: topCustomerRows,
            ),
          ],
          if (paymentSplitRows.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _sectionTitle(loc.paymentModeSplit),
            pw.SizedBox(height: 6),
            _buildSimpleTable(
              headers: [loc.type, loc.invoicesCount, loc.amount],
              rows: paymentSplitRows,
            ),
          ],
          pw.SizedBox(height: 14),
          _sectionTitle(loc.profitLossSummary),
          pw.SizedBox(height: 6),
          _buildSimpleTable(
            headers: [loc.metric, loc.value],
            rows: profitRows,
          ),
        ],
      ),
    );

    return Uint8List.fromList(await doc.save());
  }

  static Future<ReportShareResult> _sharePdfWithFallback({
    required AppLocalizations loc,
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      await Printing.sharePdf(
        bytes: bytes,
        filename: filename,
      );
      return const ReportShareResult(success: true);
    } catch (_) {
      try {
        final tempDir = await getTemporaryDirectory();
        final filePath = path.join(tempDir.path, filename);
        final file = File(filePath);
        await file.writeAsBytes(bytes, flush: true);

        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'application/pdf')],
          subject: filename,
        );
        return const ReportShareResult(
          success: true,
          usedFallback: true,
        );
      } catch (_) {
        return ReportShareResult(
          success: false,
          message: loc.unableToShareReport,
        );
      }
    }
  }

  static Future<pw.MemoryImage?> _loadLogo() async {
    try {
      final bytes = await rootBundle.load('app-logo.jpeg');
      return pw.MemoryImage(bytes.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static pw.Widget _buildHeader({
    required String title,
    required pw.MemoryImage? logo,
    required String qrData,
    required String businessName,
    required String businessPhone,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.black, width: _outerBorder),
        borderRadius: const pw.BorderRadius.all(
          pw.Radius.circular(4),
        ),
      ),
      padding: const pw.EdgeInsets.all(7),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            width: 70,
            height: 70,
            decoration: pw.BoxDecoration(
              border:
                  pw.Border.all(color: PdfColors.black, width: _innerBorder),
            ),
            alignment: pw.Alignment.center,
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: qrData,
              width: 58,
              height: 58,
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (logo != null)
                  pw.SizedBox(
                    width: 78,
                    height: 48,
                    child: pw.Image(logo),
                  )
                else
                  pw.Text(
                    'ENSHAAL KHATA',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                pw.SizedBox(height: 3),
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 10),
          pw.SizedBox(
            width: 150,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  businessName,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textAlign: pw.TextAlign.right,
                ),
                if (businessPhone.trim().isNotEmpty) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    businessPhone.trim(),
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildMetaTable(List<(String, String)> rows) {
    return pw.Table(
      columnWidths: {
        0: const pw.FixedColumnWidth(78),
      },
      children: rows
          .map(
            (row) => pw.TableRow(
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.fromLTRB(0, 1, 4, 5),
                  child: pw.Text(
                    row.$1,
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                      fontSize: 7.8,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Container(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(
                        color: PdfColors.black,
                        width: _innerBorder,
                      ),
                    ),
                  ),
                  padding: const pw.EdgeInsets.fromLTRB(3, 1, 2, 5),
                  child: pw.Text(
                    row.$2,
                    style: const pw.TextStyle(fontSize: 7.8),
                    maxLines: 2,
                  ),
                ),
              ],
            ),
          )
          .toList(growable: false),
    );
  }

  static pw.Widget _buildTable({
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerStyle: pw.TextStyle(
        fontSize: 8,
        fontWeight: pw.FontWeight.bold,
      ),
      cellStyle: const pw.TextStyle(fontSize: 7.7),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
      border: pw.TableBorder.all(color: PdfColors.black, width: _innerBorder),
      cellHeight: 18,
      headerHeight: 18,
      columnWidths: {
        for (var i = 0; i < headers.length; i++)
          i: i == 0
              ? const pw.FixedColumnWidth(22)
              : (i == 1
                  ? const pw.FlexColumnWidth(3.6)
                  : (i == headers.length - 1
                      ? const pw.FixedColumnWidth(56)
                      : const pw.FixedColumnWidth(40))),
      },
      cellAlignments: {
        for (var i = 0; i < headers.length; i++)
          i: i == 0 ? pw.Alignment.center : pw.Alignment.centerLeft,
      },
    );
  }

  static pw.Widget _buildSimpleTable({
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerStyle: pw.TextStyle(
        fontSize: 8,
        fontWeight: pw.FontWeight.bold,
      ),
      cellStyle: const pw.TextStyle(fontSize: 7.6),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
      border: pw.TableBorder.all(color: PdfColors.black, width: _innerBorder),
      cellHeight: 18,
      headerHeight: 18,
      cellAlignments: {
        for (var i = 0; i < headers.length; i++)
          i: i == 0 ? pw.Alignment.center : pw.Alignment.centerLeft,
      },
    );
  }

  static pw.Widget _buildTotalsPanel(List<(String, String)> totals) {
    return pw.Container(
      width: 205,
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.black, width: _outerBorder),
      ),
      child: pw.Table(
        children: totals
            .map(
              (row) => pw.TableRow(
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 3,
                    ),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        right: pw.BorderSide(
                          color: PdfColors.black,
                          width: _innerBorder,
                        ),
                        bottom: pw.BorderSide(
                          color: PdfColors.black,
                          width: _innerBorder,
                        ),
                      ),
                    ),
                    child: pw.Text(
                      row.$1,
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 7.8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 3,
                    ),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        bottom: pw.BorderSide(
                          color: PdfColors.black,
                          width: _innerBorder,
                        ),
                      ),
                    ),
                    child: pw.Text(
                      row.$2,
                      textAlign: pw.TextAlign.right,
                      style: const pw.TextStyle(fontSize: 7.8),
                    ),
                  ),
                ],
              ),
            )
            .toList(growable: false),
      ),
    );
  }

  static pw.Widget _buildNotesPanel(AppLocalizations loc) {
    pw.Widget noteBox(String label) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 4),
        height: 20,
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.black, width: _outerBorder),
        ),
        alignment: pw.Alignment.center,
        child: pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 7.8,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      );
    }

    return pw.Row(
      children: [
        pw.Expanded(child: pw.SizedBox()),
        pw.SizedBox(width: 10),
        pw.SizedBox(
          width: 205,
          child: pw.Column(
            children: [
              noteBox(loc.additionalNotes),
              noteBox(loc.remarks),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildFooter({
    required AppLocalizations loc,
    required String generatedBy,
    required DateTime generatedAt,
    required int pageNumber,
    required int pageCount,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 5),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.black, width: _outerBorder),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            '${loc.generatedBy}: $generatedBy',
            style: const pw.TextStyle(fontSize: 7.8),
          ),
          pw.Row(
            children: [
              pw.Text(
                loc.pageXOfY(pageNumber, pageCount),
                style: const pw.TextStyle(fontSize: 7.8),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                DateFormat('dd/MM/yyyy hh:mm a').format(generatedAt),
                style: const pw.TextStyle(fontSize: 7.8),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _buildDateRangeText({
    DateTime? startDate,
    DateTime? endDate,
  }) {
    if (startDate == null || endDate == null) return '-';
    final formatter = DateFormat('dd/MM/yyyy');
    return '${formatter.format(startDate)} - ${formatter.format(endDate)}';
  }

  static String _buildFileName(String title, DateTime generatedAt) {
    final safeTitle =
        title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final stamp = DateFormat('yyyyMMdd_HHmm').format(generatedAt);
    return '${safeTitle}_$stamp.pdf';
  }

  static _ReportTableModel _buildTableModel({
    required AppLocalizations loc,
    required List<(String, String)> scalarRows,
    required List<(String, List<Map<String, dynamic>>)> listSections,
  }) {
    if (listSections.isNotEmpty) {
      final rows = listSections.first.$2;
      final headers = _extractHeaders(rows);
      final headerLabels = <String>[
        '#',
        ...headers.map(_toLabel),
      ];
      final tableRows =
          rows.take(30).toList(growable: false).asMap().entries.map(
        (entry) {
          final index = entry.key + 1;
          final row = entry.value;
          return [
            '$index',
            ...headers.map((header) => _stringifyCell(row[header])),
          ];
        },
      ).toList(growable: true);

      const minRows = 10;
      if (tableRows.length < minRows) {
        final missing = minRows - tableRows.length;
        final columnCount = headerLabels.length;
        for (var i = 0; i < missing; i++) {
          tableRows.add(List<String>.filled(columnCount, ''));
        }
      }

      return _ReportTableModel(
        headers: headerLabels,
        rows: tableRows,
        actualRowsCount: rows.length,
      );
    }

    final headerLabels = <String>['#', loc.entries, loc.total];
    final tableRows =
        scalarRows.take(30).toList(growable: false).asMap().entries.map(
      (entry) {
        final index = entry.key + 1;
        final row = entry.value;
        return ['$index', row.$1, row.$2];
      },
    ).toList(growable: true);

    const minRows = 10;
    if (tableRows.length < minRows) {
      final missing = minRows - tableRows.length;
      for (var i = 0; i < missing; i++) {
        tableRows.add(List<String>.filled(headerLabels.length, ''));
      }
    }

    return _ReportTableModel(
      headers: headerLabels,
      rows: tableRows,
      actualRowsCount: scalarRows.length,
    );
  }

  static List<(String, String)> _buildTotalsRows({
    required AppLocalizations loc,
    required List<(String, String)> scalarRows,
    required int tableRowsCount,
  }) {
    final numericRows = scalarRows
        .where(
          (row) => _looksLikeTotalField(row.$1) || _isNumericLike(row.$2),
        )
        .take(5)
        .toList(growable: false);

    if (numericRows.isNotEmpty) {
      return numericRows;
    }

    return [
      (loc.entries, '$tableRowsCount'),
      ...scalarRows.take(4),
    ];
  }

  static List<(String, String)> _extractScalarRows(
    Map<String, dynamic> report,
  ) {
    final rows = <(String, String)>[];
    report.forEach((key, value) {
      if (key == 'is_offline' || value is List || value is Map) {
        return;
      }
      rows.add((_toLabel(key), _stringifyCell(value)));
    });
    return rows;
  }

  static List<(String, List<Map<String, dynamic>>)> _extractListSections(
    Map<String, dynamic> report,
  ) {
    final sections = <(String, List<Map<String, dynamic>>)>[];
    report.forEach((key, value) {
      if (value is! List || value.isEmpty) return;
      final rows = value
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList(growable: false);
      if (rows.isNotEmpty) {
        sections.add((key, rows));
      }
    });
    return sections;
  }

  static List<String> _extractHeaders(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) return const ['details'];
    final first = rows.first;
    final keys = first.keys.toList(growable: false);
    if (keys.length <= 7) {
      return keys;
    }
    return keys.take(7).toList(growable: false);
  }

  static Map<String, dynamic> _mapFromDynamic(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return const {};
  }

  static List<Map<String, dynamic>> _listOfMaps(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList(growable: false);
  }

  static bool _isNumericLike(String value) {
    final normalized =
        value.replaceAll(',', '').replaceAll(RegExp(r'[^0-9.\\-]'), '');
    return normalized.isNotEmpty && double.tryParse(normalized) != null;
  }

  static bool _looksLikeTotalField(String key) {
    final lower = key.toLowerCase();
    return lower.contains('total') ||
        lower.contains('balance') ||
        lower.contains('amount') ||
        lower.contains('profit') ||
        lower.contains('loss') ||
        lower.contains('value');
  }

  static String _stringifyCell(dynamic value) {
    if (value == null) return '-';
    if (value is DateTime) {
      return DateFormat('dd/MM/yyyy').format(value);
    }
    final text = value.toString().trim();
    return text.isEmpty ? '-' : text;
  }

  static String _toLabel(String key) {
    final raw = key.replaceAll('_', ' ').trim();
    if (raw.isEmpty) return key;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  /// Section heading with a brand-colour accent bar. Used inside the stock
  /// report to break up data tables.
  static pw.Widget _sectionTitle(String text) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: 3,
          height: 11,
          color: const PdfColor.fromInt(0xFFE24B2D),
        ),
        pw.SizedBox(width: 6),
        pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 10.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.grey900,
          ),
        ),
      ],
    );
  }

  /// Aggregates [invoiceRows] by `customer_name` and returns the top 10 by
  /// total amount, formatted as table rows: `#`, customer, qty, amount,
  /// invoice count, last sale date.
  static List<List<String>> _topCustomers(
    List<Map<String, dynamic>> invoiceRows,
    MoneyFormatter money,
  ) {
    if (invoiceRows.isEmpty) return const [];

    final agg = <String, _CustomerAgg>{};
    for (final row in invoiceRows) {
      final name = _stringifyCell(row['customer_name']);
      final qty = _toDoubleSafe(row['sold_qty']);
      final amount = _toDoubleSafe(row['sold_amount']);
      final dateStr = row['invoice_date']?.toString() ??
          row['last_sale_at']?.toString();
      agg.update(
        name,
        (existing) => existing
          ..qty += qty
          ..amount += amount
          ..invoiceCount += 1
          ..lastSaleAt = _laterDateString(existing.lastSaleAt, dateStr),
        ifAbsent: () => _CustomerAgg(
          name: name,
          qty: qty,
          amount: amount,
          invoiceCount: 1,
          lastSaleAt: dateStr,
        ),
      );
    }

    final sorted = agg.values.toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final top = sorted.take(10);

    return top
        .toList()
        .asMap()
        .entries
        .map(
          (entry) => <String>[
            '${entry.key + 1}',
            entry.value.name,
            entry.value.qty.toStringAsFixed(2),
            money.format(entry.value.amount),
            entry.value.invoiceCount.toString(),
            _stringifyCell(entry.value.lastSaleAt),
          ],
        )
        .toList(growable: false);
  }

  /// Top selling items by total sold amount (uses the backend's already-
  /// aggregated `sold_items` payload — no client-side rollup needed).
  static List<List<String>> _topItems(
    List<Map<String, dynamic>> soldItems,
    MoneyFormatter money,
  ) {
    if (soldItems.isEmpty) return const [];
    final sorted = [...soldItems]..sort(
        (a, b) => _toDoubleSafe(b['sold_amount'])
            .compareTo(_toDoubleSafe(a['sold_amount'])),
      );
    return sorted
        .take(10)
        .toList()
        .asMap()
        .entries
        .map(
          (entry) => <String>[
            '${entry.key + 1}',
            _stringifyCell(entry.value['item_name']),
            _stringifyCell(entry.value['unit']),
            _stringifyCell(entry.value['sold_qty']),
            money.format(_toDoubleSafe(entry.value['sold_amount'])),
            money.format(_toDoubleSafe(entry.value['gross_profit'])),
          ],
        )
        .toList(growable: false);
  }

  /// Splits invoices by `invoice_type` ('cash' / 'credit') and returns row
  /// payload `[type, count, total amount]`. Returns an empty list when the
  /// data doesn't carry an invoice-type field.
  static List<List<String>> _paymentSplit(
    List<Map<String, dynamic>> invoiceRows,
    AppLocalizations loc,
    MoneyFormatter money,
  ) {
    if (invoiceRows.isEmpty) return const [];
    if (!invoiceRows.any((r) => r['invoice_type'] != null)) {
      return const [];
    }

    var cashCount = 0;
    var creditCount = 0;
    var cashAmount = 0.0;
    var creditAmount = 0.0;
    for (final row in invoiceRows) {
      final type = (row['invoice_type'] ?? '').toString().toLowerCase();
      final amount = _toDoubleSafe(row['sold_amount']);
      if (type == 'credit') {
        creditCount++;
        creditAmount += amount;
      } else {
        cashCount++;
        cashAmount += amount;
      }
    }

    return <List<String>>[
      [loc.cash, cashCount.toString(), money.format(cashAmount)],
      [
        loc.creditInvoice,
        creditCount.toString(),
        money.format(creditAmount),
      ],
    ];
  }

  /// Formats a raw report-payload value as money. Falls through to a dash
  /// when the value is missing or unparseable.
  static String _formatMoneyCell(dynamic value, MoneyFormatter money) {
    if (value == null) return '-';
    final n = _toDoubleSafe(value);
    return money.format(n);
  }

  static double _toDoubleSafe(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  static String? _laterDateString(String? a, String? b) {
    if (a == null) return b;
    if (b == null) return a;
    final da = DateTime.tryParse(a);
    final db = DateTime.tryParse(b);
    if (da == null) return b;
    if (db == null) return a;
    return db.isAfter(da) ? b : a;
  }
}

class _CustomerAgg {
  _CustomerAgg({
    required this.name,
    required this.qty,
    required this.amount,
    required this.invoiceCount,
    required this.lastSaleAt,
  });

  final String name;
  double qty;
  double amount;
  int invoiceCount;
  String? lastSaleAt;
}

class _ReportTableModel {
  const _ReportTableModel({
    required this.headers,
    required this.rows,
    required this.actualRowsCount,
  });

  final List<String> headers;
  final List<List<String>> rows;
  final int actualRowsCount;
}
