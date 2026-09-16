import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

/// Utility functions for formatting and parsing dates across the app.
class AppDateUtils {
  AppDateUtils._();

  static final DateFormat _displayFormat =
      DateFormat(AppConstants.displayDateFormat);

  static final DateFormat _displayDateTimeFormat =
      DateFormat(AppConstants.displayDateTimeFormat);

  /// Format a [DateTime] for display (e.g. "Sep 9, 2026").
  static String formatDate(DateTime date) => _displayFormat.format(date);

  /// Format a [DateTime] with time for display (e.g. "Sep 9, 2026 • 11:00 AM").
  static String formatDateTime(DateTime date) =>
      _displayDateTimeFormat.format(date);

  /// Parse an ISO-8601 string (as stored in Hive JSON) to [DateTime].
  static DateTime? parseIso(String? isoString) {
    if (isoString == null || isoString.isEmpty) return null;
    return DateTime.tryParse(isoString);
  }

  /// Convert [DateTime] to ISO-8601 string for storage.
  static String toIso(DateTime date) => date.toIso8601String();

  /// Number of days until [date] from today.
  /// Negative means overdue.
  static int daysUntil(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    return target.difference(today).inDays;
  }

  /// Human-readable relative label: "Today", "In 3 days", "Overdue 5 days".
  static String relativeLabel(DateTime date) {
    final days = daysUntil(date);
    if (days == 0) return 'Today';
    if (days == 1) return 'Tomorrow';
    if (days > 1) return 'In $days days';
    if (days == -1) return 'Yesterday';
    return 'Overdue ${days.abs()} days';
  }

  /// Returns true if the date is within the next [thresholdDays] days.
  static bool isUpcoming(DateTime date, {int thresholdDays = 30}) {
    final d = daysUntil(date);
    return d >= 0 && d <= thresholdDays;
  }

  /// Returns true if the date has passed.
  static bool isOverdue(DateTime date) => daysUntil(date) < 0;

  /// Time-of-day greeting, e.g. "Good morning".
  static String greeting({DateTime? now}) {
    final hour = (now ?? DateTime.now()).hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
