import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  /// Formats an integer paise value as Indian Rupees (e.g. `₹1,450.00`, `-₹120.50`).
  static String formatPaise(int paise) {
    final formatted = _currencyFormat.format(paise.abs() / 100);
    return paise < 0 ? '-$formatted' : formatted;
  }

  /// Formats an integer paise delta with an explicit sign (`+₹120.50`, `-₹45.00`, `₹0.00`).
  static String formatSignedPaise(int paise) {
    final formatted = _currencyFormat.format(paise.abs() / 100);
    if (paise > 0) return '+$formatted';
    if (paise < 0) return '-$formatted';
    return formatted;
  }

  /// Formats a percentage delta with an explicit sign (`+2.45%`, `-1.10%`, `0.00%`).
  static String formatSignedPercent(double percent) {
    final fixed = percent.abs().toStringAsFixed(2);
    if (percent > 0) return '+$fixed%';
    if (percent < 0) return '-$fixed%';
    return '0.00%';
  }
}
