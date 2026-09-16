/// Operational status of a home asset in the inventory.
enum AssetStatus {
  active,
  needsRepair,
  replaced,
}

extension AssetStatusX on AssetStatus {
  String get label => switch (this) {
        AssetStatus.active => 'Active',
        AssetStatus.needsRepair => 'Needs Repair',
        AssetStatus.replaced => 'Replaced',
      };

  static AssetStatus fromStorage(String? raw) {
    if (raw == null || raw.isEmpty) return AssetStatus.active;
    for (final value in AssetStatus.values) {
      if (value.name == raw) return value;
    }
    // Tolerate human-readable labels from older drafts.
    final normalized = raw.trim().toLowerCase();
    return switch (normalized) {
      'needs repair' || 'needs_repair' => AssetStatus.needsRepair,
      'replaced' => AssetStatus.replaced,
      _ => AssetStatus.active,
    };
  }

  static List<String> get labels =>
      AssetStatus.values.map((s) => s.label).toList(growable: false);

  static AssetStatus? fromLabel(String label) {
    for (final value in AssetStatus.values) {
      if (value.label == label) return value;
    }
    return null;
  }
}
