import 'package:flutter/material.dart';

import '../../core/di/injection.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/utils/currency_utils.dart';
import '../../data/repositories/bank_repository.dart';
import '../models/bank_account_model.dart';

/// Cash or bank, and for bank the account the money goes through.
///
/// The bank option is disabled until the business has a bank account, and a
/// bank payment always names its account: nothing is picked silently.
class PaymentMethodField extends StatefulWidget {
  const PaymentMethodField({
    super.key,
    required this.mode,
    required this.bankAccountId,
    required this.onChanged,
    this.enabled = true,
  });

  final String mode;
  final String? bankAccountId;
  final void Function(String mode, String? bankAccountId) onChanged;
  final bool enabled;

  @override
  State<PaymentMethodField> createState() => _PaymentMethodFieldState();
}

class _PaymentMethodFieldState extends State<PaymentMethodField> {
  List<BankAccountModel> _accounts = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final result = await getIt<BankRepository>().getAccounts(isActive: true);
    if (!mounted) return;
    setState(() {
      _accounts = result.dataOrNull ?? const [];
      _loading = false;
    });
    // An account that no longer exists cannot stay selected.
    if (widget.mode == 'bank' &&
        !_accounts.any((a) => a.id == widget.bankAccountId)) {
      widget.onChanged(
        _accounts.isEmpty ? 'cash' : 'bank',
        _accounts.length == 1 ? _accounts.first.id : null,
      );
    }
  }

  void _select(String mode) {
    if (mode == 'cash') {
      widget.onChanged('cash', null);
    } else {
      widget.onChanged(
        'bank',
        widget.bankAccountId ??
            (_accounts.length == 1 ? _accounts.first.id : null),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final hasAccounts = _accounts.isNotEmpty;

    // Take the full width so the field lines up with the inputs above it
    // even inside a column that centres its children.
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(loc.paymentMode, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                avatar: const Icon(Icons.payments_outlined, size: 18),
                label: Text(loc.cash),
                selected: widget.mode == 'cash',
                onSelected: widget.enabled ? (_) => _select('cash') : null,
              ),
              ChoiceChip(
                avatar: const Icon(Icons.account_balance_outlined, size: 18),
                label: Text(loc.bank),
                selected: widget.mode == 'bank',
                onSelected: widget.enabled && hasAccounts
                    ? (_) => _select('bank')
                    : null,
              ),
            ],
          ),
          if (!_loading && !hasAccounts)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                loc.addBankAccountToPayByBank,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (widget.mode == 'bank' && hasAccounts) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _accounts.any((a) => a.id == widget.bankAccountId)
                  ? widget.bankAccountId
                  : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: loc.selectBankAccount,
                prefixIcon: const Icon(Icons.account_balance),
              ),
              items: [
                for (final account in _accounts)
                  DropdownMenuItem(
                    value: account.id,
                    child: Text(
                      '${account.bankName} · ${CurrencyUtils.formatCurrency(double.tryParse(account.currentBalance) ?? 0)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              validator: (value) =>
                  value == null ? loc.selectBankAccount : null,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged('bank', value)
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}
