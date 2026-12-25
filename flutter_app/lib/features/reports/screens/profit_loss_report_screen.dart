import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/error_widget.dart';
import '../../../shared/widgets/loading_overlay.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../core/utils/json_utils.dart';
import '../../../core/localization/app_localizations.dart';
import '../utils/report_exporter.dart';
import '../bloc/reports_bloc.dart';
import '../bloc/reports_event.dart';
import '../bloc/reports_state.dart';

class ProfitLossReportScreen extends StatefulWidget {
  const ProfitLossReportScreen({
    super.key,
    required this.startDate,
    required this.endDate,
  });

  final DateTime startDate;
  final DateTime endDate;

  @override
  State<ProfitLossReportScreen> createState() => _ProfitLossReportScreenState();
}

class _ProfitLossReportScreenState extends State<ProfitLossReportScreen> {
  Map<String, dynamic>? _currentReport;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  void _loadReport() {
    context.read<ReportsBloc>().add(
          LoadProfitLossReportEvent(
            startDate: widget.startDate,
            endDate: widget.endDate,
          ),
        );
  }

  Future<void> _shareReport() async {
    final report = _currentReport;
    if (report == null) return;
    final loc = AppLocalizations.of(context)!;
    await ReportExporter.shareReportPdf(
      loc: loc,
      title: loc.profitLossReport,
      // total_profit repeats gross_profit for older app versions.
      report: Map.of(report)..remove('total_profit'),
      startDate: widget.startDate,
      endDate: widget.endDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          loc.profitLossReport,
          style: theme.textTheme.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.primaryGradient,
          ),
        ),
        actions: [
          IconButton(
            tooltip: loc.share,
            onPressed: _currentReport == null ? null : _shareReport,
            icon: const Icon(Icons.share, color: Colors.white),
          ),
        ],
      ),
      body: BlocBuilder<ReportsBloc, ReportsState>(
        builder: (context, state) {
          return LoadingOverlay(
            isLoading: state is ReportsLoading,
            child: _buildReportContent(state, theme),
          );
        },
      ),
    );
  }

  Widget _buildReportContent(
    ReportsState state,
    ThemeData theme,
  ) {
    final loc = AppLocalizations.of(context)!;
    if (state is ReportsError) {
      return AppErrorWidget(
        message: state.message,
        onRetry: _loadReport,
      );
    }
    if (state is! ProfitLossReportLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final report = state.report;
    _currentReport = report;
    final isOffline = report['is_offline'] == true;
    double? amount(dynamic value) => double.tryParse(value?.toString() ?? '');

    final netSales = amount(report['total_revenue']) ?? 0;
    final expenses = amount(report['total_expenses']) ?? 0;
    // Cost of goods, salaries and so profit come only from the server; the
    // offline report has sales and expenses alone and shows no profit
    // rather than a wrong one.
    final costOfGoods = amount(report['cost_of_goods']);
    final grossProfit = amount(report['gross_profit']);
    final salaries = amount(report['total_salaries']);
    final netProfit = amount(report['net_profit']);

    final revenue = JsonUtils.asMap(report['revenue_breakdown']);
    final byCategory = JsonUtils.asMap(report['expenses_by_category']);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isOffline) ...[
            const OfflineBanner(),
            const SizedBox(height: 12),
          ],
          if (netProfit != null) ...[
            _NetProfitCard(
              netProfit: netProfit,
              netSales: netSales,
            ),
            const SizedBox(height: 12),
          ],
          AppCard(
            child: Column(
              children: [
                _StatementLine(label: loc.netSales, value: netSales),
                if (costOfGoods != null)
                  _StatementLine(label: loc.cogs, value: -costOfGoods),
                if (grossProfit != null)
                  _StatementLine(
                    label: loc.grossProfit,
                    value: grossProfit,
                    emphasis: true,
                  ),
                _StatementLine(label: loc.totalExpenses, value: -expenses),
                if (salaries != null)
                  _StatementLine(label: loc.staffSalaries, value: -salaries),
                if (netProfit != null)
                  _StatementLine(
                    label: loc.netProfitLoss,
                    value: netProfit,
                    emphasis: true,
                  ),
              ],
            ),
          ),
          if (netProfit == null) ...[
            const SizedBox(height: 8),
            Text(
              loc.profitNeedsConnection,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (amount(revenue['gross_sales']) != null) ...[
            const SizedBox(height: 24),
            Text(
              loc.revenueBreakdown,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                children: [
                  _StatementLine(
                    label: loc.cashSales,
                    value: amount(revenue['cash_sales']) ?? 0,
                  ),
                  _StatementLine(
                    label: loc.creditSales,
                    value: amount(revenue['credit_sales']) ?? 0,
                  ),
                  _StatementLine(
                    label: loc.discountsGiven,
                    value: amount(revenue['total_discount']) ?? 0,
                  ),
                  _StatementLine(
                    label: loc.taxCollectedNotIncome,
                    value: amount(revenue['tax_collected']) ?? 0,
                  ),
                ],
              ),
            ),
          ],
          if (byCategory.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              loc.expenseBreakdown,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                children: [
                  for (final entry in byCategory.entries)
                    _StatementLine(
                      label: entry.key,
                      value: amount(entry.value) ?? 0,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NetProfitCard extends StatelessWidget {
  const _NetProfitCard({required this.netProfit, required this.netSales});

  final double netProfit;
  final double netSales;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;
    final margin =
        netSales > 0 ? (netProfit / netSales * 100).toStringAsFixed(1) : '0.0';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.netProfitLoss,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyUtils.formatCurrency(netProfit),
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color:
                  netProfit >= 0 ? AppTheme.successColor : AppTheme.errorColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            loc.profitMarginLabel.replaceAll('{percent}', margin),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// One line of the statement: a label and an amount, deductions negative.
class _StatementLine extends StatelessWidget {
  const _StatementLine({
    required this.label,
    required this.value,
    this.emphasis = false,
  });

  final String label;
  final double value;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasis
        ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
        : theme.textTheme.bodyLarge;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: emphasis
          ? BoxDecoration(
              border: Border(
                top: BorderSide(color: theme.dividerColor),
              ),
            )
          : null,
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(CurrencyUtils.formatCurrency(value), style: style),
        ],
      ),
    );
  }
}
