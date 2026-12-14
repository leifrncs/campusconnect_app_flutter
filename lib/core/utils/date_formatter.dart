// lib/core/utils/date_formatter.dart

import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final DateFormat _isoDate = DateFormat('yyyy-MM-dd');
  static final DateFormat _displayDate = DateFormat('MMM d, yyyy');
  static final DateFormat _displayDateTime = DateFormat('MMM d, yyyy · h:mm a');

  /// Formats [date] as `YYYY-MM-DD` (e.g. `2025-01-10`).
  static String formatIsoDate(DateTime date) => _isoDate.format(date.toLocal());

  /// Formats [date] as `MMM d, yyyy` (e.g. `Jan 10, 2025`).
  static String formatDisplayDate(DateTime date) =>
      _displayDate.format(date.toLocal());

  /// Formats [date] with time (e.g. `Jan 10, 2025 · 2:30 PM`).
  static String formatDateTime(DateTime date) =>
      _displayDateTime.format(date.toLocal());

  /// Safely parses an ISO-8601 date string, returning `null` if invalid.
  static DateTime? tryParse(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }
}
