import 'package:flutter/foundation.dart';

import '../core/utils/maintenance_status_utils.dart';
import '../models/asset.dart';
import '../models/asset_document.dart';
import '../models/asset_document_type.dart';
import '../models/asset_maintenance_status.dart';
import '../models/asset_status.dart';
import '../models/maintenance_record.dart';
import '../models/maintenance_type.dart';
import '../models/repair_record.dart';
import '../services/storage_service.dart';
import '../storage/storage_exception.dart';

/// Loads a single asset with maintenance, repair, and document history.
class AssetDetailProvider extends ChangeNotifier {
  AssetDetailProvider(this._storage, this.assetId);

  final StorageService _storage;
  final String assetId;

  static const int dueSoonDays = MaintenanceStatusUtils.dueSoonDays;

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  Asset? _asset;
  List<MaintenanceRecord> _history = const [];
  List<RepairRecord> _repairs = const [];
  List<AssetDocument> _documents = const [];
  MaintenanceHistorySort _historySort = MaintenanceHistorySort.latest;

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  Asset? get asset => _asset;
  MaintenanceHistorySort get historySort => _historySort;
  List<RepairRecord> get repairs => _repairs;
  List<AssetDocument> get documents => _documents;

  List<RepairRecord> get activeRepairs =>
      _repairs.where((repair) => repair.isActive).toList(growable: false);

  List<RepairRecord> get completedRepairs =>
      _repairs.where((repair) => repair.isCompleted).toList(growable: false);

  bool get hasActiveRepair => activeRepairs.isNotEmpty;

  AssetStatus get displayStatus {
    final asset = _asset;
    if (asset == null) return AssetStatus.active;
    if (asset.status == AssetStatus.replaced) return AssetStatus.replaced;
    if (hasActiveRepair) return AssetStatus.needsRepair;
    return asset.status;
  }

  List<MaintenanceRecord> get history {
    final items = [..._history];
    switch (_historySort) {
      case MaintenanceHistorySort.latest:
        items.sort((a, b) => b.serviceDate.compareTo(a.serviceDate));
      case MaintenanceHistorySort.highestCost:
        items.sort((a, b) => (b.cost ?? 0).compareTo(a.cost ?? 0));
    }
    return items;
  }

  DateTime? get nextMaintenanceDate {
    return MaintenanceStatusUtils.soonestDue(
      _history.map((record) => record.nextMaintenanceDate),
    );
  }

  AssetMaintenanceStatus get maintenanceStatus {
    return MaintenanceStatusUtils.fromDueDate(
      nextMaintenanceDate,
      dueSoonDays: dueSoonDays,
    );
  }

  double get totalMaintenanceCost {
    return _history.fold<double>(
      0,
      (sum, record) => sum + (record.cost ?? 0),
    );
  }

  double get totalRepairCost {
    return _repairs.fold<double>(
      0,
      (sum, record) => sum + (record.cost ?? 0),
    );
  }

  double get totalSpend => totalMaintenanceCost + totalRepairCost;

  void setHistorySort(MaintenanceHistorySort sort) {
    if (_historySort == sort) return;
    _historySort = sort;
    notifyListeners();
  }

  Future<void> load({bool showLoading = true}) async {
    if (showLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      _asset = await _storage.getAssetById(assetId);
      if (_asset == null) {
        _history = const [];
        _repairs = const [];
        _documents = const [];
        _errorMessage = 'Asset not found.';
      } else {
        _history = await _storage.getMaintenanceHistory(assetId);
        _repairs = await _storage.getRepairsForAsset(assetId);
        _documents = await _storage.getDocumentsForAsset(assetId);
        _errorMessage = null;
      }
      _hasLoaded = true;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      _hasLoaded = true;
    } catch (_) {
      _errorMessage = 'Could not load asset details.';
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<AssetDocument?> addDocument({
    required AssetDocumentType type,
    required String sourcePath,
    String? fileName,
    String? mimeType,
  }) async {
    try {
      final document = await _storage.addAssetDocument(
        assetId: assetId,
        type: type,
        sourcePath: sourcePath,
        fileName: fileName,
        mimeType: mimeType,
      );
      await load(showLoading: false);
      return document;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Could not attach document.';
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteDocument(String documentId) async {
    try {
      await _storage.deleteAssetDocument(documentId);
      await load(showLoading: false);
      return true;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Could not delete document.';
      notifyListeners();
      return false;
    }
  }
}
