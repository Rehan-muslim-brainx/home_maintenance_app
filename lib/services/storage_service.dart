import 'package:uuid/uuid.dart';

import '../models/asset.dart';
import '../models/asset_category.dart';
import '../models/asset_document.dart';
import '../models/asset_document_type.dart';
import '../models/asset_status.dart';
import '../models/home_task.dart';
import '../models/home_task_category.dart';
import '../models/maintenance_record.dart';
import '../models/maintenance_schedule.dart';
import '../models/maintenance_type.dart';
import '../models/repair_record.dart';
import '../models/repair_status.dart';
import '../models/task_frequency.dart';
import '../services/asset_document_file_service.dart';
import '../storage/hive_database.dart';
import '../storage/storage_exception.dart';

/// Local persistence API for assets, maintenance, schedules, and home tasks.
///
/// UI / providers should depend on this service only — never on Hive boxes
/// directly. Empty stores return empty lists (never null).
class StorageService {
  StorageService({
    Uuid? uuid,
    AssetDocumentFileService? documentFiles,
  })  : _uuid = uuid ?? const Uuid(),
        _documentFiles = documentFiles ?? AssetDocumentFileService();

  final Uuid _uuid;
  final AssetDocumentFileService _documentFiles;

  // ══════════════════════════════════════════════════════════════════════════
  // Assets
  // ══════════════════════════════════════════════════════════════════════════

  /// Adds a new asset and returns the persisted entity (with generated id).
  Future<Asset> addAsset({
    required String name,
    required String category,
    String? brand,
    String? model,
    String? serialNumber,
    String? location,
    DateTime? purchaseDate,
    double? purchasePrice,
    DateTime? warrantyStartDate,
    DateTime? warrantyExpiryDate,
    String? warrantyProvider,
    String? warrantyNotes,
    int? expectedLifespanYears,
    String? imagePath,
    String? notes,
    AssetStatus status = AssetStatus.active,
  }) async {
    return _run('add asset', () async {
      final asset = Asset(
        id: _uuid.v4(),
        name: name.trim(),
        category: AssetCategory.normalize(category),
        brand: brand?.trim(),
        model: model?.trim(),
        serialNumber: serialNumber?.trim(),
        location: location?.trim(),
        purchaseDate: purchaseDate,
        purchasePrice: purchasePrice,
        warrantyStartDate: warrantyStartDate,
        warrantyExpiryDate: warrantyExpiryDate,
        warrantyProvider: warrantyProvider?.trim(),
        warrantyNotes: warrantyNotes?.trim(),
        expectedLifespanYears: expectedLifespanYears,
        imagePath: imagePath,
        notes: notes?.trim(),
        status: status,
        createdAt: DateTime.now(),
      );

      await HiveDatabase.assetsBox.put(asset.id, asset);
      return asset;
    });
  }

  /// Replaces an existing asset. Throws if the id does not exist.
  Future<Asset> updateAsset(Asset asset) async {
    return _run('update asset', () async {
      final box = HiveDatabase.assetsBox;
      if (!box.containsKey(asset.id)) {
        throw StorageException('Asset not found: ${asset.id}');
      }
      final normalized = asset.copyWith(
        category: AssetCategory.normalize(asset.category),
      );
      await box.put(normalized.id, normalized);
      return normalized;
    });
  }

  /// Deletes an asset and related maintenance, schedules, and repairs.
  ///
  /// Home tasks optionally linked via [HomeTask.assetId] are unlinked
  /// (assetId cleared) rather than deleted, so household tasks survive.
  Future<void> deleteAsset(String id) async {
    return _run('delete asset', () async {
      final assets = HiveDatabase.assetsBox;
      if (!assets.containsKey(id)) {
        throw StorageException('Asset not found: $id');
      }

      final maintenance = HiveDatabase.maintenanceBox;
      final relatedMaintenanceKeys = maintenance.keys.where((key) {
        final record = maintenance.get(key);
        return record?.assetId == id;
      }).toList();
      for (final key in relatedMaintenanceKeys) {
        await maintenance.delete(key);
      }

      final schedules = HiveDatabase.schedulesBox;
      final relatedScheduleKeys = schedules.keys.where((key) {
        final schedule = schedules.get(key);
        return schedule?.assetId == id;
      }).toList();
      for (final key in relatedScheduleKeys) {
        await schedules.delete(key);
      }

      final repairs = HiveDatabase.repairsBox;
      final relatedRepairKeys = repairs.keys.where((key) {
        final repair = repairs.get(key);
        return repair?.assetId == id;
      }).toList();
      for (final key in relatedRepairKeys) {
        await repairs.delete(key);
      }

      final documents = HiveDatabase.documentsBox;
      final relatedDocumentKeys = documents.keys.where((key) {
        final doc = documents.get(key);
        return doc?.assetId == id;
      }).toList();
      for (final key in relatedDocumentKeys) {
        final doc = documents.get(key);
        if (doc != null) {
          await _documentFiles.deleteDocumentFile(doc.filePath);
        }
        await documents.delete(key);
      }

      final tasks = HiveDatabase.homeTasksBox;
      for (final key in tasks.keys.toList()) {
        final task = tasks.get(key);
        if (task == null || task.assetId != id) continue;
        // Unlink rather than delete — household tasks outlive assets.
        await tasks.put(
          key,
          task.copyWith(clearAssetId: true),
        );
      }

      await assets.delete(id);
    });
  }

  /// Returns all assets sorted by name (case-insensitive).
  Future<List<Asset>> getAllAssets() async {
    return _run('get all assets', () async {
      final assets = HiveDatabase.assetsBox.values.toList(growable: false);
      final sorted = [...assets]..sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      return sorted;
    });
  }

  /// Returns a single asset, or null when missing / store is empty.
  Future<Asset?> getAssetById(String id) async {
    return _run('get asset by id', () async {
      return HiveDatabase.assetsBox.get(id);
    });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Maintenance records
  // ══════════════════════════════════════════════════════════════════════════

  /// Adds a maintenance record linked to an existing asset.
  Future<MaintenanceRecord> addMaintenanceRecord({
    required String assetId,
    required String maintenanceType,
    required DateTime serviceDate,
    double? cost,
    String? serviceProvider,
    String? notes,
    String? receiptImagePath,
    DateTime? nextMaintenanceDate,
    RepairStatus? repairStatus,
  }) async {
    return _run('add maintenance record', () async {
      if (!HiveDatabase.assetsBox.containsKey(assetId)) {
        throw StorageException(
          'Cannot add maintenance: asset not found ($assetId).',
        );
      }

      final normalizedType = MaintenanceType.normalize(maintenanceType.trim());
      final resolvedRepairStatus = repairStatus ??
          (normalizedType.toLowerCase() == 'repair'
              ? RepairStatus.completed
              : null);

      final record = MaintenanceRecord(
        id: _uuid.v4(),
        assetId: assetId,
        maintenanceType: normalizedType,
        serviceDate: serviceDate,
        cost: cost,
        serviceProvider: serviceProvider?.trim(),
        notes: notes?.trim(),
        receiptImagePath: receiptImagePath,
        nextMaintenanceDate: nextMaintenanceDate,
        repairStatus: resolvedRepairStatus,
      );

      await HiveDatabase.maintenanceBox.put(record.id, record);
      return record;
    });
  }

  /// Replaces an existing maintenance record.
  Future<MaintenanceRecord> updateMaintenanceRecord(
    MaintenanceRecord record,
  ) async {
    return _run('update maintenance record', () async {
      final box = HiveDatabase.maintenanceBox;
      if (!box.containsKey(record.id)) {
        throw StorageException('Maintenance record not found: ${record.id}');
      }
      if (!HiveDatabase.assetsBox.containsKey(record.assetId)) {
        throw StorageException(
          'Cannot update maintenance: asset not found (${record.assetId}).',
        );
      }
      final normalized = record.copyWith(
        maintenanceType: MaintenanceType.normalize(record.maintenanceType),
      );
      await box.put(normalized.id, normalized);
      return normalized;
    });
  }

  /// Returns maintenance history for [assetId], newest service date first.
  Future<List<MaintenanceRecord>> getMaintenanceHistory(String assetId) async {
    return _run('get maintenance history', () async {
      final records = HiveDatabase.maintenanceBox.values
          .where((record) => record.assetId == assetId)
          .toList();

      records.sort((a, b) => b.serviceDate.compareTo(a.serviceDate));
      return records;
    });
  }

  /// Returns every maintenance record across assets, newest first.
  Future<List<MaintenanceRecord>> getAllMaintenanceRecords() async {
    return _run('get all maintenance records', () async {
      final records =
          HiveDatabase.maintenanceBox.values.toList(growable: false);
      final sorted = [...records]
        ..sort((a, b) => b.serviceDate.compareTo(a.serviceDate));
      return sorted;
    });
  }

  /// Returns a single maintenance record, or null when missing.
  Future<MaintenanceRecord?> getMaintenanceRecordById(String id) async {
    return _run('get maintenance record by id', () async {
      return HiveDatabase.maintenanceBox.get(id);
    });
  }

  /// Total maintenance cost for [assetId]. Missing costs count as 0.
  Future<double> getMaintenanceCostForAsset(String assetId) async {
    return _run('get maintenance cost for asset', () async {
      final records = HiveDatabase.maintenanceBox.values
          .where((record) => record.assetId == assetId);
      return records.fold<double>(
        0,
        (sum, record) => sum + (record.cost ?? 0),
      );
    });
  }

  /// Maintenance + repair spend for [assetId]. Missing costs count as 0.
  Future<double> getTotalSpendForAsset(String assetId) async {
    return _run('get total spend for asset', () async {
      final maintenance = HiveDatabase.maintenanceBox.values
          .where((record) => record.assetId == assetId)
          .fold<double>(0, (sum, record) => sum + (record.cost ?? 0));
      final repairs = HiveDatabase.repairsBox.values
          .where((record) => record.assetId == assetId)
          .fold<double>(0, (sum, record) => sum + (record.cost ?? 0));
      return maintenance + repairs;
    });
  }

  /// Total maintenance cost across all assets. Missing costs count as 0.
  Future<double> getTotalMaintenanceCost() async {
    return _run('get total maintenance cost', () async {
      return HiveDatabase.maintenanceBox.values.fold<double>(
        0,
        (sum, record) => sum + (record.cost ?? 0),
      );
    });
  }

  /// Combined maintenance + repair spend across the home.
  Future<double> getTotalHomeSpend() async {
    return _run('get total home spend', () async {
      final maintenance = HiveDatabase.maintenanceBox.values.fold<double>(
        0,
        (sum, record) => sum + (record.cost ?? 0),
      );
      final repairs = HiveDatabase.repairsBox.values.fold<double>(
        0,
        (sum, record) => sum + (record.cost ?? 0),
      );
      return maintenance + repairs;
    });
  }

  /// Deletes a single maintenance record.
  Future<void> deleteMaintenanceRecord(String id) async {
    return _run('delete maintenance record', () async {
      final box = HiveDatabase.maintenanceBox;
      if (!box.containsKey(id)) {
        throw StorageException('Maintenance record not found: $id');
      }
      await box.delete(id);
    });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Maintenance schedules (asset-linked recurring maintenance)
  // ══════════════════════════════════════════════════════════════════════════

  Future<MaintenanceSchedule> addMaintenanceSchedule({
    required String assetId,
    required String title,
    String? description,
    required int intervalDays,
    required DateTime nextDueDate,
    DateTime? lastCompletedDate,
    bool isActive = true,
  }) async {
    return _run('add maintenance schedule', () async {
      if (!HiveDatabase.assetsBox.containsKey(assetId)) {
        throw StorageException(
          'Cannot add schedule: asset not found ($assetId).',
        );
      }
      if (intervalDays <= 0) {
        throw const StorageException('Schedule intervalDays must be > 0.');
      }

      final schedule = MaintenanceSchedule(
        id: _uuid.v4(),
        assetId: assetId,
        title: title.trim(),
        description: description?.trim(),
        intervalDays: intervalDays,
        nextDueDate: nextDueDate,
        lastCompletedDate: lastCompletedDate,
        isActive: isActive,
        createdAt: DateTime.now(),
      );

      await HiveDatabase.schedulesBox.put(schedule.id, schedule);
      return schedule;
    });
  }

  Future<MaintenanceSchedule> updateMaintenanceSchedule(
    MaintenanceSchedule schedule,
  ) async {
    return _run('update maintenance schedule', () async {
      final box = HiveDatabase.schedulesBox;
      if (!box.containsKey(schedule.id)) {
        throw StorageException('Schedule not found: ${schedule.id}');
      }
      if (!HiveDatabase.assetsBox.containsKey(schedule.assetId)) {
        throw StorageException(
          'Cannot update schedule: asset not found (${schedule.assetId}).',
        );
      }
      await box.put(schedule.id, schedule);
      return schedule;
    });
  }

  Future<void> deleteMaintenanceSchedule(String id) async {
    return _run('delete maintenance schedule', () async {
      final box = HiveDatabase.schedulesBox;
      if (!box.containsKey(id)) {
        throw StorageException('Schedule not found: $id');
      }
      await box.delete(id);
    });
  }

  Future<List<MaintenanceSchedule>> getSchedulesForAsset(String assetId) async {
    return _run('get schedules for asset', () async {
      final schedules = HiveDatabase.schedulesBox.values
          .where((schedule) => schedule.assetId == assetId)
          .toList();
      schedules.sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
      return schedules;
    });
  }

  Future<List<MaintenanceSchedule>> getAllMaintenanceSchedules() async {
    return _run('get all maintenance schedules', () async {
      final schedules =
          HiveDatabase.schedulesBox.values.toList(growable: false);
      final sorted = [...schedules]
        ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
      return sorted;
    });
  }

  Future<MaintenanceSchedule?> getMaintenanceScheduleById(String id) async {
    return _run('get maintenance schedule by id', () async {
      return HiveDatabase.schedulesBox.get(id);
    });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Home tasks (household responsibilities; asset optional)
  // ══════════════════════════════════════════════════════════════════════════

  Future<HomeTask> addHomeTask({
    required String title,
    String? category,
    String? description,
    String? assetId,
    TaskFrequency frequency = TaskFrequency.monthly,
    int? customIntervalDays,
    int? intervalDays,
    required DateTime nextDueDate,
    DateTime? lastCompletedDate,
    String? notes,
    bool isActive = true,
    List<DateTime> completionHistory = const [],
  }) async {
    return _run('add home task', () async {
      if (assetId != null && !HiveDatabase.assetsBox.containsKey(assetId)) {
        throw StorageException(
          'Cannot add home task: asset not found ($assetId).',
        );
      }

      final resolvedCustom = frequency == TaskFrequency.custom
          ? (customIntervalDays ?? intervalDays)
          : null;
      if (frequency == TaskFrequency.custom &&
          (resolvedCustom == null || resolvedCustom <= 0)) {
        throw const StorageException(
          'Custom home tasks need an interval greater than 0 days.',
        );
      }

      final effectiveInterval = frequency == TaskFrequency.custom
          ? resolvedCustom
          : (intervalDays ?? frequency.presetIntervalDays);

      final task = HomeTask(
        id: _uuid.v4(),
        title: title.trim(),
        category: HomeTaskCategory.normalize(category),
        description: description?.trim(),
        assetId: assetId,
        frequency: frequency,
        customIntervalDays: resolvedCustom,
        intervalDays: effectiveInterval,
        nextDueDate: nextDueDate,
        lastCompletedDate: lastCompletedDate,
        notes: notes?.trim(),
        isActive: isActive,
        createdAt: DateTime.now(),
        completionHistory: completionHistory,
      );

      await HiveDatabase.homeTasksBox.put(task.id, task);
      return task;
    });
  }

  Future<HomeTask> updateHomeTask(HomeTask task) async {
    return _run('update home task', () async {
      final box = HiveDatabase.homeTasksBox;
      if (!box.containsKey(task.id)) {
        throw StorageException('Home task not found: ${task.id}');
      }
      if (task.assetId != null &&
          !HiveDatabase.assetsBox.containsKey(task.assetId)) {
        throw StorageException(
          'Cannot update home task: asset not found (${task.assetId}).',
        );
      }
      await box.put(task.id, task);
      return task;
    });
  }

  /// Marks a task complete, appends history, and rolls [HomeTask.nextDueDate].
  Future<HomeTask> completeHomeTask(
    String id, {
    DateTime? completedOn,
  }) async {
    return _run('complete home task', () async {
      final box = HiveDatabase.homeTasksBox;
      final existing = box.get(id);
      if (existing == null) {
        throw StorageException('Home task not found: $id');
      }
      final updated = existing.completed(completedOn: completedOn);
      await box.put(id, updated);
      return updated;
    });
  }

  Future<HomeTask> setHomeTaskActive(String id, bool isActive) async {
    return _run('set home task active', () async {
      final box = HiveDatabase.homeTasksBox;
      final existing = box.get(id);
      if (existing == null) {
        throw StorageException('Home task not found: $id');
      }
      final updated = existing.copyWith(isActive: isActive);
      await box.put(id, updated);
      return updated;
    });
  }

  Future<void> deleteHomeTask(String id) async {
    return _run('delete home task', () async {
      final box = HiveDatabase.homeTasksBox;
      if (!box.containsKey(id)) {
        throw StorageException('Home task not found: $id');
      }
      await box.delete(id);
    });
  }

  Future<List<HomeTask>> getAllHomeTasks({bool activeOnly = false}) async {
    return _run('get all home tasks', () async {
      var tasks = HiveDatabase.homeTasksBox.values.toList(growable: false);
      if (activeOnly) {
        tasks = tasks.where((t) => t.isActive).toList(growable: false);
      }
      final sorted = [...tasks]
        ..sort((a, b) {
          if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
          return a.nextDueDate.compareTo(b.nextDueDate);
        });
      return sorted;
    });
  }

  Future<HomeTask?> getHomeTaskById(String id) async {
    return _run('get home task by id', () async {
      return HiveDatabase.homeTasksBox.get(id);
    });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Repair records (separate from routine maintenance)
  // ══════════════════════════════════════════════════════════════════════════

  Future<RepairRecord> addRepairRecord({
    required String assetId,
    required String issue,
    required DateTime reportedDate,
    RepairStatus status = RepairStatus.reported,
    DateTime? completedDate,
    double? cost,
    String? serviceProvider,
    String? notes,
    String? receiptImagePath,
  }) async {
    return _run('add repair record', () async {
      if (!HiveDatabase.assetsBox.containsKey(assetId)) {
        throw StorageException(
          'Cannot add repair: asset not found ($assetId).',
        );
      }

      final resolvedCompleted = status == RepairStatus.completed
          ? (completedDate ?? DateTime.now())
          : null;

      final repair = RepairRecord(
        id: _uuid.v4(),
        assetId: assetId,
        issue: issue.trim(),
        reportedDate: reportedDate,
        status: status,
        completedDate: resolvedCompleted,
        cost: cost,
        serviceProvider: serviceProvider?.trim(),
        notes: notes?.trim(),
        receiptImagePath: receiptImagePath,
        createdAt: DateTime.now(),
      );

      await HiveDatabase.repairsBox.put(repair.id, repair);
      await _syncAssetRepairStatus(assetId);
      return repair;
    });
  }

  Future<RepairRecord> updateRepairRecord(RepairRecord repair) async {
    return _run('update repair record', () async {
      final box = HiveDatabase.repairsBox;
      if (!box.containsKey(repair.id)) {
        throw StorageException('Repair not found: ${repair.id}');
      }
      if (!HiveDatabase.assetsBox.containsKey(repair.assetId)) {
        throw StorageException(
          'Cannot update repair: asset not found (${repair.assetId}).',
        );
      }

      var normalized = repair;
      if (repair.status == RepairStatus.completed) {
        normalized = repair.copyWith(
          completedDate: repair.completedDate ?? DateTime.now(),
        );
      } else if (repair.completedDate != null) {
        normalized = repair.copyWith(clearCompletedDate: true);
      }

      await box.put(normalized.id, normalized);
      await _syncAssetRepairStatus(normalized.assetId);
      return normalized;
    });
  }

  Future<void> deleteRepairRecord(String id) async {
    return _run('delete repair record', () async {
      final box = HiveDatabase.repairsBox;
      final existing = box.get(id);
      if (existing == null) {
        throw StorageException('Repair not found: $id');
      }
      final assetId = existing.assetId;
      await box.delete(id);
      await _syncAssetRepairStatus(assetId);
    });
  }

  Future<RepairRecord?> getRepairRecordById(String id) async {
    return _run('get repair record by id', () async {
      return HiveDatabase.repairsBox.get(id);
    });
  }

  /// Repairs for [assetId], newest reported date first.
  Future<List<RepairRecord>> getRepairsForAsset(String assetId) async {
    return _run('get repairs for asset', () async {
      final repairs = HiveDatabase.repairsBox.values
          .where((repair) => repair.assetId == assetId)
          .toList();
      repairs.sort((a, b) => b.reportedDate.compareTo(a.reportedDate));
      return repairs;
    });
  }

  Future<List<RepairRecord>> getAllRepairRecords() async {
    return _run('get all repair records', () async {
      final repairs = HiveDatabase.repairsBox.values.toList(growable: false);
      final sorted = [...repairs]
        ..sort((a, b) => b.reportedDate.compareTo(a.reportedDate));
      return sorted;
    });
  }

  Future<bool> assetHasActiveRepair(String assetId) async {
    return _run('asset has active repair', () async {
      return HiveDatabase.repairsBox.values.any(
        (repair) => repair.assetId == assetId && repair.isActive,
      );
    });
  }

  /// Sets asset status to Needs Repair when any active repair exists.
  /// Clears Needs Repair → Active when the last active repair is gone
  /// (does not override Replaced).
  Future<void> _syncAssetRepairStatus(String assetId) async {
    final assets = HiveDatabase.assetsBox;
    final asset = assets.get(assetId);
    if (asset == null) return;
    if (asset.status == AssetStatus.replaced) return;

    final hasActive = HiveDatabase.repairsBox.values.any(
      (repair) => repair.assetId == assetId && repair.isActive,
    );

    if (hasActive && asset.status != AssetStatus.needsRepair) {
      await assets.put(
        assetId,
        asset.copyWith(status: AssetStatus.needsRepair),
      );
    } else if (!hasActive && asset.status == AssetStatus.needsRepair) {
      await assets.put(
        assetId,
        asset.copyWith(status: AssetStatus.active),
      );
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Asset documents (local attachments)
  // ══════════════════════════════════════════════════════════════════════════

  Future<AssetDocument> addAssetDocument({
    required String assetId,
    required AssetDocumentType type,
    required String sourcePath,
    String? fileName,
    String? mimeType,
  }) async {
    return _run('add asset document', () async {
      if (!HiveDatabase.assetsBox.containsKey(assetId)) {
        throw StorageException(
          'Cannot add document: asset not found ($assetId).',
        );
      }

      final persistedPath = await _documentFiles.persistDocument(
        sourcePath,
        preferredName: fileName,
      );
      final name = (fileName == null || fileName.trim().isEmpty)
          ? persistedPath.split(RegExp(r'[/\\]')).last
          : fileName.trim();

      final document = AssetDocument(
        id: _uuid.v4(),
        assetId: assetId,
        type: type,
        fileName: name,
        filePath: persistedPath,
        mimeType: mimeType,
        createdAt: DateTime.now(),
      );

      await HiveDatabase.documentsBox.put(document.id, document);
      return document;
    });
  }

  Future<void> deleteAssetDocument(String id) async {
    return _run('delete asset document', () async {
      final box = HiveDatabase.documentsBox;
      final existing = box.get(id);
      if (existing == null) {
        throw StorageException('Document not found: $id');
      }
      await _documentFiles.deleteDocumentFile(existing.filePath);
      await box.delete(id);
    });
  }

  Future<AssetDocument?> getAssetDocumentById(String id) async {
    return _run('get asset document by id', () async {
      return HiveDatabase.documentsBox.get(id);
    });
  }

  Future<List<AssetDocument>> getDocumentsForAsset(String assetId) async {
    return _run('get documents for asset', () async {
      final docs = HiveDatabase.documentsBox.values
          .where((doc) => doc.assetId == assetId)
          .toList();
      docs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return docs;
    });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Internals
  // ══════════════════════════════════════════════════════════════════════════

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
