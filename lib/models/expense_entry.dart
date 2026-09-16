/// Source of a derived expense line (not persisted — built from records).
enum ExpenseType {
  maintenance,
  repair,
}

extension ExpenseTypeX on ExpenseType {
  String get label => switch (this) {
        ExpenseType.maintenance => 'Maintenance',
        ExpenseType.repair => 'Repair',
      };
}

/// A single spend line derived from a maintenance or repair record.
class ExpenseEntry {
  const ExpenseEntry({
    required this.id,
    required this.type,
    required this.assetId,
    required this.assetName,
    required this.category,
    required this.date,
    required this.amount,
    required this.title,
  });

  /// Underlying record id (maintenance or repair).
  final String id;
  final ExpenseType type;
  final String assetId;
  final String assetName;
  final String category;
  final DateTime date;
  final double amount;

  /// Maintenance type label or repair issue.
  final String title;
}
