/// Predefined home-asset categories used across forms and filters.
class AssetCategory {
  const AssetCategory._(this.value);

  /// Display / stored label.
  final String value;

  static const hvacAc = AssetCategory._('HVAC / AC');
  static const appliance = AssetCategory._('Appliances');
  static const plumbing = AssetCategory._('Plumbing');
  static const electrical = AssetCategory._('Electrical');
  static const generator = AssetCategory._('Generator');
  static const waterSystem = AssetCategory._('Water System');
  static const security = AssetCategory._('Security');
  static const other = AssetCategory._('Other');

  /// All categories in display order.
  static const List<AssetCategory> values = [
    hvacAc,
    appliance,
    plumbing,
    electrical,
    generator,
    waterSystem,
    security,
    other,
  ];

  /// Convenience string list for dropdowns and validation.
  static List<String> get labels =>
      values.map((category) => category.value).toList(growable: false);

  /// Normalizes legacy labels (e.g. "Appliance" → "Appliances").
  static String normalize(String label) {
    final trimmed = label.trim();
    if (trimmed == 'Appliance') return appliance.value;
    return trimmed;
  }

  /// Returns true when [label] matches a predefined (or legacy) category.
  static bool isValid(String label) {
    final normalized = normalize(label);
    return labels.contains(normalized);
  }

  /// Finds a category by label, or null if unknown.
  static AssetCategory? fromLabel(String label) {
    final normalized = normalize(label);
    for (final category in values) {
      if (category.value == normalized) return category;
    }
    return null;
  }

  @override
  String toString() => value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AssetCategory && other.value == value);

  @override
  int get hashCode => value.hashCode;
}
