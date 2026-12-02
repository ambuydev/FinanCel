import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final NumberFormat _uyuFormat = NumberFormat.currency(
    locale: 'es_UY',
    symbol: r'$ ',
    decimalDigits: 2,
  );

  static final NumberFormat _usdFormat = NumberFormat.currency(
    locale: 'es_UY',
    symbol: r'U$S ',
    decimalDigits: 2,
  );

  static String formatUyu(double amount) {
    return _uyuFormat.format(amount);
  }

  static String formatUsd(double amount) {
    return _usdFormat.format(amount);
  }

  static String formatPair(double uyu, double usd) {
    if (usd != 0) {
      return '${formatUyu(uyu)} / ${formatUsd(usd)}';
    }
    return formatUyu(uyu);
  }
}
