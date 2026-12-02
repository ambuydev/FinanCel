import 'package:intl/intl.dart';

class AppDateUtils {
  static final DateFormat _monthYearShort = DateFormat('MMM yyyy', 'es_UY');
  static final DateFormat _monthYearFull = DateFormat('MMMM yyyy', 'es_UY');
  static final DateFormat _dayMonthYear = DateFormat('dd/MM/yyyy', 'es_UY');

  static String formatMonthShort(DateTime dt) {
    final str = _monthYearShort.format(dt).replaceAll('.', '');
    return str.toLowerCase();
  }

  static String formatMonthFull(DateTime dt) {
    final str = _monthYearFull.format(dt);
    if (str.isEmpty) return '';
    return str[0].toUpperCase() + str.substring(1);
  }

  static String formatDateShort(DateTime dt) {
    return _dayMonthYear.format(dt);
  }

  static DateTime firstDayOfMonth(DateTime dt) {
    return DateTime(dt.year, dt.month, 1);
  }

  static DateTime nextMonth(DateTime dt) {
    return DateTime(dt.year, dt.month + 1, 1);
  }

  static DateTime previousMonth(DateTime dt) {
    return DateTime(dt.year, dt.month - 1, 1);
  }

  static bool isSameMonth(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month;
  }
}
