import 'package:hive_flutter/hive_flutter.dart';

import '../core/constants/hive_constants.dart';
import '../models/asset.dart';
import '../models/asset_document.dart';
import '../models/home_task.dart';
import '../models/maintenance_record.dart';
import '../models/maintenance_schedule.dart';
import '../models/repair_record.dart';
import 'adapters/asset_adapter.dart';
import 'adapters/asset_document_adapter.dart';
import 'adapters/home_task_adapter.dart';
import 'adapters/maintenance_record_adapter.dart';
import 'adapters/maintenance_schedule_adapter.dart';
import 'adapters/repair_record_adapter.dart';
import 'storage_exception.dart';

/// Initializes Hive and opens typed boxes used by [StorageService].
class HiveDatabase {
  HiveDatabase._();

  static bool _initialized = false;

  static Box<Asset>? _assetsBox;
  static Box<MaintenanceRecord>? _maintenanceBox;
  static Box<MaintenanceSchedule>? _schedulesBox;
  static Box<HomeTask>? _homeTasksBox;
  static Box<RepairRecord>? _repairsBox;
  static Box<AssetDocument>? _documentsBox;
  static Box<dynamic>? _appSettingsBox;

  static bool get isInitialized => _initialized;

  static Box<Asset> get assetsBox {
    _ensureInitialized();
    return _assetsBox!;
  }

  static Box<MaintenanceRecord> get maintenanceBox {
    _ensureInitialized();
    return _maintenanceBox!;
  }

  static Box<MaintenanceSchedule> get schedulesBox {
    _ensureInitialized();
    return _schedulesBox!;
  }

  static Box<HomeTask> get homeTasksBox {
    _ensureInitialized();
    return _homeTasksBox!;
  }

  static Box<RepairRecord> get repairsBox {
    _ensureInitialized();
    return _repairsBox!;
  }

  static Box<AssetDocument> get documentsBox {
    _ensureInitialized();
    return _documentsBox!;
  }

  /// Simple app flags. Only primitives are stored, so no adapter is needed.
  static Box<dynamic> get appSettingsBox {
    _ensureInitialized();
    return _appSettingsBox!;
  }

  static Future<void> init({String? testPath}) async {
    if (_initialized) return;

    try {
      if (testPath != null) {
        Hive.init(testPath);
      } else {
        await Hive.initFlutter();
      }

      _registerAdapters();

      _assetsBox = await Hive.openBox<Asset>(HiveConstants.assetsBox);
      _maintenanceBox = await Hive.openBox<MaintenanceRecord>(
        HiveConstants.maintenanceBox,
      );
      _schedulesBox = await Hive.openBox<MaintenanceSchedule>(
        HiveConstants.schedulesBox,
      );
      _homeTasksBox = await Hive.openBox<HomeTask>(HiveConstants.homeTasksBox);
      _repairsBox = await Hive.openBox<RepairRecord>(HiveConstants.repairsBox);
      _documentsBox =
          await Hive.openBox<AssetDocument>(HiveConstants.documentsBox);
      _appSettingsBox = await Hive.openBox<dynamic>(
        HiveConstants.appSettingsBox,
      );

      _initialized = true;
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        StorageException(
          'Failed to initialize local database.',
          cause: error,
        ),
        stackTrace,
      );
    }
  }

  static Future<void> close() async {
    try {
      if (_assetsBox?.isOpen ?? false) await _assetsBox!.close();
      if (_maintenanceBox?.isOpen ?? false) await _maintenanceBox!.close();
      if (_schedulesBox?.isOpen ?? false) await _schedulesBox!.close();
      if (_homeTasksBox?.isOpen ?? false) await _homeTasksBox!.close();
      if (_repairsBox?.isOpen ?? false) await _repairsBox!.close();
      if (_documentsBox?.isOpen ?? false) await _documentsBox!.close();
      if (_appSettingsBox?.isOpen ?? false) await _appSettingsBox!.close();
    } finally {
      _assetsBox = null;
      _maintenanceBox = null;
      _schedulesBox = null;
      _homeTasksBox = null;
      _repairsBox = null;
      _documentsBox = null;
      _appSettingsBox = null;
      _initialized = false;
    }
  }

  static Future<void> clearAll() async {
    _ensureInitialized();
    try {
      await assetsBox.clear();
      await maintenanceBox.clear();
      await schedulesBox.clear();
      await homeTasksBox.clear();
      await repairsBox.clear();
      await documentsBox.clear();
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        StorageException('Failed to clear local database.', cause: error),
        stackTrace,
      );
    }
  }

  static void _registerAdapters() {
    if (!Hive.isAdapterRegistered(HiveConstants.assetTypeId)) {
      Hive.registerAdapter(AssetAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.maintenanceRecordTypeId)) {
      Hive.registerAdapter(MaintenanceRecordAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.maintenanceScheduleTypeId)) {
      Hive.registerAdapter(MaintenanceScheduleAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.homeTaskTypeId)) {
      Hive.registerAdapter(HomeTaskAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.repairRecordTypeId)) {
      Hive.registerAdapter(RepairRecordAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.assetDocumentTypeId)) {
      Hive.registerAdapter(AssetDocumentAdapter());
    }
  }

  static void _ensureInitialized() {
    if (!_initialized ||
        _assetsBox == null ||
        _maintenanceBox == null ||
        _schedulesBox == null ||
        _homeTasksBox == null ||
        _repairsBox == null ||
        _documentsBox == null ||
        _appSettingsBox == null) {
      throw const StorageException(
        'Hive database is not initialized. Call HiveDatabase.init() first.',
      );
    }
  }
}
