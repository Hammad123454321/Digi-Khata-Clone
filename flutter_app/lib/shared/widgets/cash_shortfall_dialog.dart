import 'package:flutter/material.dart';

import '../../core/di/injection.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/utils/currency_utils.dart';
import '../../data/repositories/cash_repository.dart';

/// Checks today's cash in hand before money is paid out in cash.
///
/// Cash may go negative (an owner can pay from their own pocket), but never
/// without the user seeing it: when the payment would leave less than zero,
/// they confirm first. Returns true when the payment may go ahead. A balance
/// that cannot be read never blocks a payment.
Future<bool> confirmCashPayout(BuildContext context, double amount) async {
  final result = await getIt<CashRepository>().getDailyBalance(DateTime.now());
  final cashInHand = double.tryParse(result.dataOrNull?.closingBalance ?? '');
  if (cashInHand == null || !context.mounted) return true;
  return confirmCashShortfall(context, cashInHand: cashInHand, amount: amount);
}

/// Asks before a cash payment of [amount] takes [cashInHand] below zero.
Future<bool> confirmCashShortfall(
  BuildContext context, {
  required double cashInHand,
  required double amount,
}) async {
  final after = cashInHand - amount;
  if (after >= 0) return true;

  final loc = AppLocalizations.of(context)!;
  final message = loc.cashWillGoNegative
      .replaceAll('{balance}', CurrencyUtils.formatCurrency(cashInHand))
      .replaceAll('{amount}', CurrencyUtils.formatCurrency(amount))
      .replaceAll('{after}', CurrencyUtils.formatCurrency(after));

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
      title: Text(loc.notEnoughCash),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(loc.cancel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(loc.recordAnyway),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
