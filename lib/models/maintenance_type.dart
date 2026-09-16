/// Predefined maintenance types shown in Add / Edit Maintenance forms.
class MaintenanceType {
  const MaintenanceType._(this.value, {required this.defaultIntervalDays});

  /// Display / stored label.
  final String value;

  /// Default days until the next reminder after this type of work.
  final int defaultIntervalDays;

  static const routineService =
      MaintenanceType._('Routine Service', defaultIntervalDays: 180);
  static const cleaning =
      MaintenanceType._('Cleaning', defaultIntervalDays: 90);
  static const inspection =
      MaintenanceType._('Inspection', defaultIntervalDays: 180);
  static const replacement =
      MaintenanceType._('Replacement', defaultIntervalDays: 365);
  static const other = MaintenanceType._('Other', defaultIntervalDays: 90);

  /// All types in display order.
  static const List<MaintenanceType> values = [
    routineService,
    cleaning,
    inspection,
    replacement,
    other,
  ];

  static List<String> get labels =>
      values.map((type) => type.value).toList(growable: false);

  /// Maps legacy labels to current V1 labels.
  static String normalize(String label) {
    final trimmed = label.trim();
    return switch (trimmed) {
      'Service' => routineService.value,
      'Repair' => other.value,
      _ => trimmed,
    };
  }

  static MaintenanceType? fromLabel(String label) {
    final normalized = normalize(label);
    for (final type in values) {
      if (type.value == normalized) return type;
    }
    return null;
  }

  /// Suggested next maintenance date from a completed [serviceDate].
  DateTime nextReminderFrom(DateTime serviceDate) {
    return DateTime(
      serviceDate.year,
      serviceDate.month,
      serviceDate.day,
    ).add(Duration(days: defaultIntervalDays));
  }

  @override
  String toString() => value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MaintenanceType && other.value == value);

  @override
  int get hashCode => value.hashCode;
}

/// How maintenance history lists are ordered.
enum MaintenanceHistorySort {
  latest,
  highestCost,
}

extension MaintenanceHistorySortX on MaintenanceHistorySort {
  String get label => switch (this) {
        MaintenanceHistorySort.latest => 'Latest',
        MaintenanceHistorySort.highestCost => 'Highest cost',
      };
}
