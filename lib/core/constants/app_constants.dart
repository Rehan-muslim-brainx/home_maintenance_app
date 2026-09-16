import '../../models/asset_category.dart';
import '../../models/maintenance_type.dart';

/// Global application-level constants.
class AppConstants {
  AppConstants._();

  // ── App Identity ──────────────────────────────────────────────────────────
  static const String appName = 'Home Maintenance Log';
  static const String appVersion = '1.0.0';
  static const String appTagline =
      'Track assets, maintenance, warranties, and costs.';
  static const String supportEmail = 'support@homemaintenancelog.app';
  static const String privacyPolicyUrl = 'https://home-maintenance-beta.vercel.app/';
  static const String privacySummary =
      'All data stays on your device. No account or cloud sync in this version.';

  // ── Asset Categories ──────────────────────────────────────────────────────
  /// Predefined categories for asset forms and filters.
  /// Prefer [AssetCategory.values] when you need typed access.
  static List<String> get assetCategories => AssetCategory.labels;

  // ── Maintenance Types ─────────────────────────────────────────────────────
  static List<String> get maintenanceTypes => MaintenanceType.labels;

  // ── Maintenance Intervals (days) ──────────────────────────────────────────
  static const Map<String, int> maintenanceIntervals = {
    'Weekly': 7,
    'Monthly': 30,
    'Quarterly': 90,
    'Semi-Annual': 180,
    'Annual': 365,
    'Custom': 0,
  };

  // ── UI Limits ─────────────────────────────────────────────────────────────
  static const int maxNotesLength = 500;
  static const int maxNameLength = 100;

  // ── Date Formats ──────────────────────────────────────────────────────────
  static const String displayDateFormat = 'MMM d, yyyy';
  static const String displayDateTimeFormat = 'MMM d, yyyy • h:mm a';

  // ── Currency ──────────────────────────────────────────────────────────────
  static const String currencySymbol = '\$';
  static const String currencyLocale = 'en_US';
}
