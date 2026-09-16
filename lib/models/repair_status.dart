/// Lifecycle status for a [RepairRecord].
enum RepairStatus {
  reported,
  inProgress,
  completed,
}

extension RepairStatusX on RepairStatus {
  String get label => switch (this) {
        RepairStatus.reported => 'Reported',
        RepairStatus.inProgress => 'In Progress',
        RepairStatus.completed => 'Completed',
      };

  bool get isActive =>
      this == RepairStatus.reported || this == RepairStatus.inProgress;

  static RepairStatus fromStorage(String? raw) {
    if (raw == null || raw.isEmpty) return RepairStatus.reported;
    for (final value in RepairStatus.values) {
      if (value.name == raw) return value;
    }
    // Legacy MaintenanceRecord values / human labels.
    final normalized = raw.trim().toLowerCase();
    return switch (normalized) {
      'planned' || 'reported' => RepairStatus.reported,
      'in progress' || 'in_progress' || 'inprogress' => RepairStatus.inProgress,
      'completed' || 'complete' => RepairStatus.completed,
      _ => RepairStatus.reported,
    };
  }

  static RepairStatus? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return fromStorage(raw);
  }

  static List<String> get labels =>
      RepairStatus.values.map((s) => s.label).toList(growable: false);

  static RepairStatus? fromLabel(String label) {
    for (final value in RepairStatus.values) {
      if (value.label == label) return value;
    }
    return null;
  }
}
