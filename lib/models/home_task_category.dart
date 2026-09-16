/// Categories for household tasks (independent of asset categories).
class HomeTaskCategory {
  const HomeTaskCategory._(this.value);

  final String value;

  static const cleaning = HomeTaskCategory._('Cleaning');
  static const safety = HomeTaskCategory._('Safety');
  static const water = HomeTaskCategory._('Water');
  static const pestControl = HomeTaskCategory._('Pest Control');
  static const generator = HomeTaskCategory._('Generator');
  static const plumbing = HomeTaskCategory._('Plumbing');
  static const insurance = HomeTaskCategory._('Insurance');
  static const seasonal = HomeTaskCategory._('Seasonal');
  static const other = HomeTaskCategory._('Other');

  static const List<HomeTaskCategory> values = [
    cleaning,
    safety,
    water,
    pestControl,
    generator,
    plumbing,
    insurance,
    seasonal,
    other,
  ];

  static List<String> get labels =>
      values.map((c) => c.value).toList(growable: false);

  static String normalize(String? label) {
    if (label == null || label.trim().isEmpty) return other.value;
    final trimmed = label.trim();
    for (final value in values) {
      if (value.value.toLowerCase() == trimmed.toLowerCase()) {
        return value.value;
      }
    }
    return trimmed;
  }

  static bool isValid(String label) =>
      values.any((c) => c.value == label);
}
