import 'package:flutter/foundation.dart';

import '../core/utils/maintenance_status_utils.dart';
import '../models/asset.dart';
import '../models/asset_maintenance_status.dart';
import '../models/asset_status.dart';
import '../models/maintenance_record.dart';
import '../services/reminder_scheduler.dart';
import '../services/storage_service.dart';
import '../storage/storage_exception.dart';

/// Manages the assets list and asset CRUD operations.
class AssetsProvider extends ChangeNotifier {
  AssetsProvider(
    this._storage, {
    this.reminderScheduler,
  });

  final StorageService _storage;
  final ReminderScheduler? reminderScheduler;

  static const int dueSoonDays = MaintenanceStatusUtils.dueSoonDays;

  bool _isLoading = false;
  bool _hasLoaded = false;
  bool _isSaving = false;
  bool _isDeleting = false;
  String? _errorMessage;
  List<Asset> _assets = const [];
  Map<String, AssetMaintenanceStatus> _maintenanceByAssetId = const {};
  Set<String> _activeRepairAssetIds = const {};

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get isSaving => _isSaving;
  bool get isDeleting => _isDeleting;
  String? get errorMessage => _errorMessage;
  List<Asset> get assets => _assets;
  bool get isEmpty => _hasLoaded && _assets.isEmpty;

  /// Derived maintenance urgency for list cards.
  AssetMaintenanceStatus maintenanceStatusFor(String assetId) {
    return _maintenanceByAssetId[assetId] ?? AssetMaintenanceStatus.none;
  }

  /// Inventory chip status, forcing Needs Repair when an active repair exists.
  AssetStatus displayStatusFor(Asset asset) {
    if (asset.status == AssetStatus.replaced) return AssetStatus.replaced;
    if (_activeRepairAssetIds.contains(asset.id)) {
      return AssetStatus.needsRepair;
    }
    return asset.status;
  }

  Future<void> load({bool showLoading = true}) async {
    if (showLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final assets = await _storage.getAllAssets();
      final records = await _storage.getAllMaintenanceRecords();
      final repairs = await _storage.getAllRepairRecords();
      _assets = assets;
      _maintenanceByAssetId = _buildMaintenanceMap(records);
      _activeRepairAssetIds = {
        for (final repair in repairs)
          if (repair.isActive) repair.assetId,
      };
      _errorMessage = null;
      _hasLoaded = true;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      _hasLoaded = true;
    } catch (_) {
      _errorMessage = 'Could not load assets.';
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Asset?> getById(String id) => _storage.getAssetById(id);

  Future<Asset?> addAsset({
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
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final asset = await _storage.addAsset(
        name: name,
        category: category,
        brand: brand,
        model: model,
        serialNumber: serialNumber,
        location: location,
        purchaseDate: purchaseDate,
        purchasePrice: purchasePrice,
        warrantyStartDate: warrantyStartDate,
        warrantyExpiryDate: warrantyExpiryDate,
        warrantyProvider: warrantyProvider,
        warrantyNotes: warrantyNotes,
        expectedLifespanYears: expectedLifespanYears,
        imagePath: imagePath,
        notes: notes,
        status: status,
      );

      await load(showLoading: false);
      await _resyncReminders();
      return asset;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Could not save asset.';
      notifyListeners();
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<Asset?> updateAsset(Asset asset) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _storage.updateAsset(asset);
      await load(showLoading: false);
      await _resyncReminders();
      return updated;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Could not update asset.';
      notifyListeners();
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteAsset(String id) async {
    _isDeleting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _storage.deleteAsset(id);
      await load(showLoading: false);
      await _resyncReminders();
      return true;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Could not delete asset.';
      notifyListeners();
      return false;
    } finally {
      _isDeleting = false;
      notifyListeners();
    }
  }

  Future<void> _resyncReminders() async {
    try {
      await reminderScheduler?.resyncAll();
    } catch (error) {
      debugPrint('Reminder resync failed: $error');
    }
  }

  static Map<String, AssetMaintenanceStatus> _buildMaintenanceMap(
    List<MaintenanceRecord> records,
  ) {
    final soonestByAsset = <String, DateTime>{};

    for (final record in records) {
      final next = record.nextMaintenanceDate;
      if (next == null) continue;
      final existing = soonestByAsset[record.assetId];
      if (existing == null || next.isBefore(existing)) {
        soonestByAsset[record.assetId] = next;
      }
    }

    return {
      for (final entry in soonestByAsset.entries)
        entry.key: _statusForDueDate(entry.value),
    };
  }

  static AssetMaintenanceStatus _statusForDueDate(DateTime due) {
    return MaintenanceStatusUtils.fromDueDate(
      due,
      dueSoonDays: dueSoonDays,
    );
  }
}