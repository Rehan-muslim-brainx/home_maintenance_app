/// Hive box names and type IDs for local persistence.
class HiveConstants {
  HiveConstants._();

  static const String assetsBox = 'assets';
  static const String maintenanceBox = 'maintenance_records';
  static const String schedulesBox = 'maintenance_schedules';
  static const String homeTasksBox = 'home_tasks';
  static const String repairsBox = 'repair_records';
  static const String documentsBox = 'asset_documents';

  /// Untyped box of simple app flags (strings, string lists, booleans).
  /// Needs no adapter or typeId.
  static const String appSettingsBox = 'app_settings';

  /// TypeAdapter IDs (must stay unique and stable across app versions).
  static const int assetTypeId = 0;
  static const int maintenanceRecordTypeId = 1;
  static const int maintenanceScheduleTypeId = 2;
  static const int homeTaskTypeId = 3;
  static const int repairRecordTypeId = 4;
  static const int assetDocumentTypeId = 5;
}
