import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final _format = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final _compact = NumberFormat.compactCurrency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 1,
  );

  static String format(double amount) => _format.format(amount);

  static String compact(double amount) {
    if (amount.abs() >= 1000) return _compact.format(amount);
    return _format.format(amount);
  }

  static String sign(double amount, {bool showPlus = true}) {
    final formatted = format(amount.abs());
    if (amount >= 0 && showPlus) return '+$formatted';
    if (amount < 0) return '-$formatted';
    return formatted;
  }
}
