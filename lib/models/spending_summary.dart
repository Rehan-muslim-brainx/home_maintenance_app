/// Aggregated spend totals derived from maintenance + repair records.
///
/// Suitable for the Spending screen and dashboard widgets.
class SpendingSummary {
  const SpendingSummary({
    required this.totalMaintenance,
    required this.totalRepair,
    required this.total,
    required this.currentMonth,
    required this.currentYear,
  });

  const SpendingSummary.empty()
      : totalMaintenance = 0,
        totalRepair = 0,
        total = 0,
        currentMonth = 0,
        currentYear = 0;

  final double totalMaintenance;
  final double totalRepair;
  final double total;
  final double currentMonth;
  final double currentYear;

  bool get hasAnySpend => total > 0;
}
