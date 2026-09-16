/// How often a [HomeTask] repeats.
enum TaskFrequency {
  weekly,
  monthly,
  quarterly,
  everySixMonths,
  yearly,
  custom,
}

extension TaskFrequencyX on TaskFrequency {
  String get label => switch (this) {
        TaskFrequency.weekly => 'Weekly',
        TaskFrequency.monthly => 'Monthly',
        TaskFrequency.quarterly => 'Quarterly',
        TaskFrequency.everySixMonths => 'Every 6 months',
        TaskFrequency.yearly => 'Yearly',
        TaskFrequency.custom => 'Custom',
      };

  /// Approximate days for presets (custom uses [customIntervalDays]).
  int? get presetIntervalDays => switch (this) {
        TaskFrequency.weekly => 7,
        TaskFrequency.monthly => 30,
        TaskFrequency.quarterly => 90,
        TaskFrequency.everySixMonths => 180,
        TaskFrequency.yearly => 365,
        TaskFrequency.custom => null,
      };

  static List<String> get labels =>
      TaskFrequency.values.map((f) => f.label).toList(growable: false);

  static TaskFrequency fromStorage(String? raw, {int? intervalDays}) {
    if (raw != null && raw.isNotEmpty) {
      for (final value in TaskFrequency.values) {
        if (value.name == raw || value.label == raw) return value;
      }
    }
    return fromIntervalDays(intervalDays);
  }

  static TaskFrequency? fromLabel(String label) {
    for (final value in TaskFrequency.values) {
      if (value.label == label) return value;
    }
    return null;
  }

  /// Best-effort mapping for legacy tasks that only stored [intervalDays].
  static TaskFrequency fromIntervalDays(int? days) {
    if (days == null || days <= 0) return TaskFrequency.monthly;
    return switch (days) {
      7 => TaskFrequency.weekly,
      30 => TaskFrequency.monthly,
      90 => TaskFrequency.quarterly,
      180 => TaskFrequency.everySixMonths,
      365 => TaskFrequency.yearly,
      _ => TaskFrequency.custom,
    };
  }

  /// Next due date after [from] for this frequency.
  DateTime nextDueAfter(DateTime from, {int? customIntervalDays}) {
    final base = DateTime(from.year, from.month, from.day);
    return switch (this) {
      TaskFrequency.weekly => base.add(const Duration(days: 7)),
      TaskFrequency.monthly => _addCalendarMonths(base, 1),
      TaskFrequency.quarterly => _addCalendarMonths(base, 3),
      TaskFrequency.everySixMonths => _addCalendarMonths(base, 6),
      TaskFrequency.yearly => _addCalendarMonths(base, 12),
      TaskFrequency.custom => base.add(
          Duration(days: (customIntervalDays != null && customIntervalDays > 0)
              ? customIntervalDays
              : 30),
        ),
    };
  }
}

DateTime _addCalendarMonths(DateTime date, int months) {
  var year = date.year;
  var month = date.month + months;
  while (month > 12) {
    month -= 12;
    year++;
  }
  while (month < 1) {
    month += 12;
    year--;
  }
  final daysInMonth = DateTime(year, month + 1, 0).day;
  final day = date.day > daysInMonth ? daysInMonth : date.day;
  return DateTime(year, month, day);
}
