import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/utils/currency_utils.dart';
import '../theme/app_theme.dart';

/// A contact's balance in a list row.
///
/// Shows a placeholder while [balance] is still unknown rather than a
/// misleading zero, a neutral colour when it is settled, and otherwise red
/// or green from the shopkeeper's point of view.
class BalanceAmount extends StatelessWidget {
  const BalanceAmount({
    super.key,
    required this.balance,
    required this.positiveMeansYouGet,
  });

  /// Null while it is loading.
  final double? balance;

  /// True for customers (a positive balance is owed to you), false for
  /// suppliers (a positive balance is what you owe).
  final bool positiveMeansYouGet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = balance;
    if (value == null) {
      return Semantics(
        label: AppLocalizations.of(context)?.loading,
        child: Container(
          key: const ValueKey('balance-placeholder'),
          width: 72,
          height: 18,
          margin: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      );
    }

    final Color color;
    if (value.abs() < 0.005) {
      color = theme.colorScheme.onSurfaceVariant;
    } else if ((value > 0) == positiveMeansYouGet) {
      color = AppTheme.errorColor;
    } else {
      color = AppTheme.successColor;
    }
    return Text(
      CurrencyUtils.formatCurrency(value.abs() < 0.005 ? 0 : value),
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
        color: color,
      ),
    );
  }
}
