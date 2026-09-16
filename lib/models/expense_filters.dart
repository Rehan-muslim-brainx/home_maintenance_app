/// Optional filters for expense lists (null / unset = no restriction).
class ExpenseFilters {
  const ExpenseFilters({
    this.month,
    this.year,
    this.assetId,
    this.category,
  });

  /// Calendar month 1–12.
  final int? month;

  /// Full calendar year, e.g. 2026.
  final int? year;

  final String? assetId;

  /// Asset category label (normalized display string).
  final String? category;

  bool get isEmpty =>
      month == null && year == null && assetId == null && category == null;

  ExpenseFilters copyWith({
    int? month,
    int? year,
    String? assetId,
    String? category,
    bool clearMonth = false,
    bool clearYear = false,
    bool clearAssetId = false,
    bool clearCategory = false,
  }) {
    return ExpenseFilters(
      month: clearMonth ? null : (month ?? this.month),
      year: clearYear ? null : (year ?? this.year),
      assetId: clearAssetId ? null : (assetId ?? this.assetId),
      category: clearCategory ? null : (category ?? this.category),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ExpenseFilters &&
        other.month == month &&
        other.year == year &&
        other.assetId == assetId &&
        other.category == category;
  }

  @override
  int get hashCode => Object.hash(month, year, assetId, category);
}
