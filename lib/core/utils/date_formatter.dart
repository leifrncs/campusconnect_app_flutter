import 'package:intl/intl.dart';

/// Utility helpers for formatting dates consistently across screens.
class DateFormatter {
  DateFormatter._();

  static String formatIsoDate(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);

  static String formatReadableDate(DateTime date) =>
      DateFormat.yMMMd().format(date);
}
