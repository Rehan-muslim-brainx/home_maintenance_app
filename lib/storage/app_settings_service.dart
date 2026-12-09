import 'dart:convert';

import '../models/home_system_type.dart';
import '../models/home_type.dart';
import '../services/home_setup_planner.dart';
import 'hive_database.dart';
import 'storage_exception.dart';

/// Reads and writes simple app flags in the `app_settings` Hive box.
///
/// Only strings, string lists and booleans are stored, so no adapter is
/// needed. Screens must use this service, never the box directly.
class AppSettingsService {
  static const String _setupStatusKey = 'home_setup_status';
  static const String _homeTypeKey = 'home_type';
  static const String _homeSystemsKey = 'home_systems';
  static const String _planLedgerKey = 'maintenance_plan_ledger';

  /// Plan ledger: "assetId|templateId" mapped to the created home task id.
  ///
  /// Stored as a JSON string. Returns an empty map when nothing is stored,
  /// and null when stored data is unreadable, so callers can refuse to
  /// generate rather than recreate tasks.
  Map<String, String>? get planLedger {
    final raw = HiveDatabase.appSettingsBox.get(_planLedgerKey);
    if (raw == null) return {};
    if (raw is! String) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return {
        for (final entry in decoded.entries)
          if (entry.key is String && entry.value is String)
            entry.key as String: entry.value as String,
      };
    } catch (_) {
      return null;
    }
  }

  /// Replaces the stored plan ledger.
  Future<void> savePlanLedger(Map<String, String> ledger) {
    return _run('save maintenance plan', () async {
      await HiveDatabase.appSettingsBox.put(_planLedgerKey, jsonEncode(ledger));
    });
  }

  /// Stored setup status, or null when the user has never been asked.
  HomeSetupStatus? get setupStatus => HomeSetupStatusX.fromStorage(
    HiveDatabase.appSettingsBox.get(_setupStatusKey),
  );

  /// Stored home type, or null when unset or unknown.
  HomeType? get homeType {
    final raw = HiveDatabase.appSettingsBox.get(_homeTypeKey);
    return raw is String ? HomeTypeX.fromStorage(raw) : null;
  }

  /// Stored systems. Unknown values (e.g. from a newer version) are ignored.
  List<HomeSystemType> get selectedSystems {
    final raw = HiveDatabase.appSettingsBox.get(_homeSystemsKey);
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is String) ?HomeSystemTypeX.fromStorage(item),
    ];
  }

  /// True when any user data exists in the main boxes.
  ///
  /// Uses box lengths only (no decoding) so it is cheap at startup.
  bool hasExistingUserData() {
    return HiveDatabase.assetsBox.isNotEmpty ||
        HiveDatabase.homeTasksBox.isNotEmpty ||
        HiveDatabase.schedulesBox.isNotEmpty ||
        HiveDatabase.maintenanceBox.isNotEmpty ||
        HiveDatabase.repairsBox.isNotEmpty;
  }

  /// Adds [system] to the stored selected systems if it is not there yet.
  /// Setup status and home type are left unchanged.
  Future<void> addSelectedSystem(HomeSystemType system) {
    return _run('save home systems', () async {
      final systems = selectedSystems;
      if (systems.contains(system)) return;
      await HiveDatabase.appSettingsBox.put(
        _homeSystemsKey,
        [...systems.map((s) => s.name), system.name],
      );
    });
  }

  /// Stores only the setup status.
  Future<void> setSetupStatus(HomeSetupStatus status) {
    return _run('save setup status', () async {
      await HiveDatabase.appSettingsBox.put(
        _setupStatusKey,
        status.storageValue,
      );
    });
  }

  /// Stores the setup answers together with [status].
  Future<void> saveSetup({
    required HomeSetupStatus status,
    required HomeType? homeType,
    required Iterable<HomeSystemType> systems,
  }) {
    return _run('save home setup', () async {
      final box = HiveDatabase.appSettingsBox;
      if (homeType == null) {
        await box.delete(_homeTypeKey);
      } else {
        await box.put(_homeTypeKey, homeType.name);
      }
      await box.put(
        _homeSystemsKey,
        systems.map((s) => s.name).toSet().toList(),
      );
      await box.put(_setupStatusKey, status.storageValue);
    });
  }

  Future<T> _run<T>(String operation, Future<T> Function() action) async {
    try {
      return await action();
    } on StorageException {
      rethrow;
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        StorageException('Failed to $operation.', cause: error),
        stackTrace,
      );
    }
  }
}
