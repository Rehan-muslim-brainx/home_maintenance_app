import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

/// Utility functions for formatting currency values.
class CurrencyUtils {
  CurrencyUtils._();

  static final NumberFormat _formatter = NumberFormat.currency(
    locale: AppConstants.currencyLocale,
    symbol: AppConstants.currencySymbol,
    decimalDigits: 2,
  );

  static final NumberFormat _compactFormatter = NumberFormat.compactCurrency(
    locale: AppConstants.currencyLocale,
    symbol: AppConstants.currencySymbol,
    decimalDigits: 0,
  );

  /// Format a double as currency string (e.g. "\$1,234.56").
  static String format(double? amount) {
    if (amount == null) return '—';
    return _formatter.format(amount);
  }

  /// Compact format for large numbers (e.g. "\$1.2K").
  static String compact(double? amount) {
    if (amount == null) return '—';
    return _compactFormatter.format(amount);
  }

  /// Parse a currency string back to double. Returns null on failure.
  static double? parse(String text) {
    final cleaned = text.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned);
  }
}
