import 'package:intl/intl.dart';

import '../models/currency_model.dart';
import 'currency_utils.dart';

/// Formats money for PDFs and exports — explicitly currency-aware and
/// grouping-aware (Indian lakh grouping for PK/IN currencies, Western
/// thousands grouping otherwise).
///
/// Use this from PDF builders where you need a stable, render-cheap formatter
/// rather than going through [CurrencyUtils.formatCurrency] (which is shaped
/// for in-app currency display, not document layout).
class MoneyFormatter {
  MoneyFormatter._(this._format, this.currency);

  final NumberFormat _format;
  final CurrencyModel currency;

  /// Builds a formatter for the user's current currency preference.
  factory MoneyFormatter.current() {
    return MoneyFormatter.forCurrency(CurrencyUtils.getCurrentCurrency());
  }

  /// Builds a formatter for the given [currency].
  factory MoneyFormatter.forCurrency(CurrencyModel currency) {
    final pattern = _indianGrouping.contains(currency.code)
        ? '##,##,##0.00'
        : '#,##0.00';
    final format = NumberFormat(pattern, 'en');
    return MoneyFormatter._(format, currency);
  }

  static const Set<String> _indianGrouping = {'PKR', 'INR'};

  /// `Rs 1,23,456.78` (or `﷼ 12,345.67` etc.). The symbol is followed by a
  /// space so symbols of varying widths still align consistently in tables.
  String format(num value) {
    final symbol = currency.symbol.trim();
    return '$symbol ${_format.format(value)}';
  }

  /// Same as [format] but renders an explicit minus prefix for negative
  /// values so they stay visually distinct from `( ... )` accounting style.
  String formatSigned(num value) {
    if (value < 0) {
      return '- ${format(value.abs())}';
    }
    return format(value);
  }
}
