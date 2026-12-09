import 'package:flutter/foundation.dart';

import '../core/utils/date_utils.dart';
import '../models/asset.dart';
import '../models/dashboard_item.dart';
import '../models/home_health_score.dart';
import '../models/home_task.dart';
import '../models/maintenance_record.dart';
import '../models/home_task_status.dart';
import '../models/repair_record.dart';
import '../models/repair_status.dart';
import '../models/spending_summary.dart';
import '../services/expense_service.dart';
import '../services/home_health_score_service.dart';
import '../services/storage_service.dart';
import '../storage/storage_exception.dart';

/// Aggregates live local data for the home dashboard.
class DashboardProvider extends ChangeNotifier {
  DashboardProvider(
    this._storage, {
    ExpenseService? expenseService,
    HomeHealthScoreService? healthScoreService,
  })  : _expenseService = expenseService ?? ExpenseService(_storage),
        _healthScoreService = healthScoreService ?? HomeHealthScoreService();

  final StorageService _storage;
  final ExpenseService _expenseService;
  final HomeHealthScoreService _healthScoreService;

  static const int dueSoonDays = 30;
  static const int warrantySoonDays = 30;
  static const int taskDueSoonDays = 7;
  static const int maxAttentionItems = 6;
  static const int maxUpcomingItems = 6;

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  int _totalAssets = 0;
  int _maintenanceDueCount = 0;
  int _overdueItemsCount = 0;
  int _warrantyExpiringCount = 0;
  int _activeRepairsCount = 0;

  List<DashboardItem> _attentionItems = const [];
  List<DashboardItem> _upcomingItems = const [];
  SpendingSummary _spendingSummary = const SpendingSummary.empty();
  List<Asset> _assets = const [];
  List<HomeTask> _tasks = const [];
  List<RepairRecord> _repairs = const [];
  List<MaintenanceRecord> _maintenance = const [];
  HomeHealthScore _healthScore = const HomeHealthScore.empty();
  int? _previousHealthOverall;

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;

  int get totalAssets => _totalAssets;
  int get maintenanceDueCount => _maintenanceDueCount;
  int get overdueItemsCount => _overdueItemsCount;
  int get warrantyExpiringCount => _warrantyExpiringCount;
  int get activeRepairsCount => _activeRepairsCount;

  List<DashboardItem> get attentionItems => _attentionItems;
  List<DashboardItem> get upcomingItems => _upcomingItems;
  SpendingSummary get spendingSummary => _spendingSummary;
  List<Asset> get assets => _assets;

  /// All home tasks from the last load (for the Home Health section).
  List<HomeTask> get tasks => _tasks;

  /// All repairs from the last load (for the Home Health section).
  List<RepairRecord> get repairs => _repairs;

  /// All maintenance records from the last load (for the Home Health section).
  List<MaintenanceRecord> get maintenance => _maintenance;
  HomeHealthScore get healthScore => _healthScore;

  /// True when there is nothing useful to show yet.
  bool get isEmpty =>
      _hasLoaded &&
      _totalAssets == 0 &&
      _attentionItems.isEmpty &&
      _upcomingItems.isEmpty &&
      !_spendingSummary.hasAnySpend &&
      _activeRepairsCount == 0;

  /// Alias for overview "Maintenance Due" count.
  int get upcomingMaintenanceCount => _maintenanceDueCount;

  Future<void> load({bool showLoading = true}) async {
    if (showLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final assets = await _storage.getAllAssets();
      final maintenance = await _storage.getAllMaintenanceRecords();
      final repairs = await _storage.getAllRepairRecords();
      final tasks = await _storage.getAllHomeTasks();
      final spending = await _expenseService.loadSummary();

      final assetById = {for (final asset in assets) asset.id: asset};
      _assets = assets;
      _tasks = tasks;
      _repairs = repairs;
      _maintenance = maintenance;
      _totalAssets = assets.length;
      _spendingSummary = spending;

      final attention = <DashboardItem>[];
      final upcoming = <DashboardItem>[];

      var maintenanceDue = 0;
      var overdueMaintenance = 0;
      var overdueTasks = 0;

      // Soonest next-due per asset (avoids duplicate rows).
      final soonestByAsset =
          <String, ({DateTime due, String type, String id})>{};
      for (final record in maintenance) {
        final nextDue = record.nextMaintenanceDate;
        if (nextDue == null) continue;
        final existing = soonestByAsset[record.assetId];
        if (existing == null || nextDue.isBefore(existing.due)) {
          soonestByAsset[record.assetId] = (
            due: nextDue,
            type: record.maintenanceType,
            id: record.id,
          );
        }
      }

      for (final entry in soonestByAsset.entries) {
        final asset = assetById[entry.key];
        if (asset == null) continue;
        final due = entry.value.due;
        final days = AppDateUtils.daysUntil(due);
        final title = _assetTitle(asset);

        if (days < 0) {
          overdueMaintenance++;
          maintenanceDue++;
          attention.add(
            DashboardItem(
              kind: DashboardItemKind.overdueMaintenance,
              title: title,
              subtitle: entry.value.type,
              date: due,
              assetId: asset.id,
              detailId: entry.value.id,
              urgencyRank: 10 + days,
            ),
          );
        } else if (days <= dueSoonDays) {
          maintenanceDue++;
          upcoming.add(
            DashboardItem(
              kind: DashboardItemKind.upcomingMaintenance,
              title: title,
              subtitle: entry.value.type,
              date: due,
              assetId: asset.id,
              detailId: entry.value.id,
              urgencyRank: 40 + days,
            ),
          );
        }
      }

      for (final task in tasks) {
        if (!task.isActive) continue;
        final days = AppDateUtils.daysUntil(task.nextDueDate);
        if (task.status == HomeTaskStatus.overdue) {
          overdueTasks++;
          attention.add(
            DashboardItem(
              kind: DashboardItemKind.overdueTask,
              title: task.title,
              subtitle: '${task.category} · ${task.frequencyLabel}',
              date: task.nextDueDate,
              detailId: task.id,
              urgencyRank: 20 + days,
            ),
          );
        } else if (days <= taskDueSoonDays) {
          upcoming.add(
            DashboardItem(
              kind: DashboardItemKind.upcomingTask,
              title: task.title,
              subtitle: '${task.category} · ${task.frequencyLabel}',
              date: task.nextDueDate,
              detailId: task.id,
              urgencyRank: 50 + days,
            ),
          );
        }
      }

      final activeRepairs =
          repairs.where((repair) => repair.isActive).toList(growable: false);
      _activeRepairsCount = activeRepairs.length;
      for (final repair in activeRepairs) {
        final asset = assetById[repair.assetId];
        attention.add(
          DashboardItem(
            kind: DashboardItemKind.activeRepair,
            title: asset != null ? _assetTitle(asset) : 'Unknown asset',
            subtitle: '${repair.status.label} · ${repair.issue}',
            date: repair.reportedDate,
            assetId: repair.assetId,
            detailId: repair.id,
            urgencyRank:
                repair.status.name == 'inProgress' ? 25 : 28,
          ),
        );
      }

      var warrantyExpiring = 0;
      for (final asset in assets) {
        final expiry = asset.warrantyExpiryDate;
        if (expiry == null) continue;
        final days = AppDateUtils.daysUntil(expiry);

        if (days < 0) {
          attention.add(
            DashboardItem(
              kind: DashboardItemKind.warrantyExpiring,
              title: _assetTitle(asset),
              subtitle: 'Warranty expired',
              date: expiry,
              assetId: asset.id,
              urgencyRank: 32 + days.clamp(-30, 0),
            ),
          );
          continue;
        }

        if (days <= warrantySoonDays) {
          warrantyExpiring++;
          final subtitle = days == 0
              ? 'Warranty expires today'
              : 'Warranty expires in $days days';
          if (days <= 7) {
            attention.add(
              DashboardItem(
                kind: DashboardItemKind.warrantyExpiring,
                title: _assetTitle(asset),
                subtitle: subtitle,
                date: expiry,
                assetId: asset.id,
                urgencyRank: 35 + days,
              ),
            );
          } else {
            upcoming.add(
              DashboardItem(
                kind: DashboardItemKind.upcomingWarranty,
                title: _assetTitle(asset),
                subtitle: subtitle,
                date: expiry,
                assetId: asset.id,
                urgencyRank: 60 + days,
              ),
            );
          }
        }
      }

      attention.sort((a, b) {
        final rank = a.urgencyRank.compareTo(b.urgencyRank);
        if (rank != 0) return rank;
        return a.date.compareTo(b.date);
      });
      upcoming.sort((a, b) => a.date.compareTo(b.date));

      _attentionItems =
          attention.take(maxAttentionItems).toList(growable: false);
      _upcomingItems = upcoming.take(maxUpcomingItems).toList(growable: false);
      _maintenanceDueCount = maintenanceDue;
      _overdueItemsCount = overdueMaintenance + overdueTasks;
      _warrantyExpiringCount = warrantyExpiring;

      _healthScore = _healthScoreService.calculate(
        assets: assets,
        maintenance: maintenance,
        repairs: repairs,
        tasks: tasks,
        previousOverall: _previousHealthOverall,
      );
      _previousHealthOverall = _healthScore.overall;

      _errorMessage = null;
      _hasLoaded = true;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      _hasLoaded = true;
    } catch (_) {
      _errorMessage = 'Could not load dashboard data.';
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  static String _assetTitle(Asset asset) {
    final location = asset.location?.trim();
    if (location == null || location.isEmpty) return asset.displayTitle;
    return '$location ${asset.displayTitle}';
  }
}
