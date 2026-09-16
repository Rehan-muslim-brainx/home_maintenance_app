import '../core/utils/date_utils.dart';
import '../models/asset.dart';
import '../models/home_health_score.dart';
import '../models/home_task.dart';
import '../models/home_task_status.dart';
import '../models/maintenance_record.dart';
import '../models/repair_record.dart';

/// Transparent, isolated Home Health scoring (0–100).
///
/// Weights (sum = 100):
/// - Maintenance 30 — overdue / due-soon status + scheduled upcoming coverage
/// - Tasks 20 — overdue / due-soon home tasks
/// - Repairs 20 — open repair jobs
/// - Warranty 15 — coverage quality across assets
/// - Information 15 — asset profile completeness
///
/// All inputs come from real local records — nothing is random or hardcoded
/// as a final score.
class HomeHealthScoreService {
  HomeHealthScoreService({
    this.maintenanceDueSoonDays = 30,
    this.taskDueSoonDays = 7,
    this.warrantySoonDays = 30,
  });

  final int maintenanceDueSoonDays;
  final int taskDueSoonDays;
  final int warrantySoonDays;

  static const int maintenanceWeight = 30;
  static const int tasksWeight = 20;
  static const int repairsWeight = 20;
  static const int warrantyWeight = 15;
  static const int informationWeight = 15;

  /// Calculates a full [HomeHealthScore] from current app snapshots.
  HomeHealthScore calculate({
    required List<Asset> assets,
    required List<MaintenanceRecord> maintenance,
    required List<RepairRecord> repairs,
    required List<HomeTask> tasks,
    int? previousOverall,
  }) {
    final maintenanceBreakdown = _scoreMaintenance(assets, maintenance);
    final tasksBreakdown = _scoreTasks(tasks);
    final repairsBreakdown = _scoreRepairs(assets, repairs);
    final warrantyBreakdown = _scoreWarranty(assets);
    final informationBreakdown = _scoreInformation(assets);

    final weighted = (maintenanceBreakdown.score * maintenanceWeight +
            tasksBreakdown.score * tasksWeight +
            repairsBreakdown.score * repairsWeight +
            warrantyBreakdown.score * warrantyWeight +
            informationBreakdown.score * informationWeight) /
        100;

    final overall = weighted.round().clamp(0, 100);

    final recommendations = <HomeHealthRecommendation>[
      ...maintenanceBreakdown.recommendations,
      ...tasksBreakdown.recommendations,
      ...repairsBreakdown.recommendations,
      ...warrantyBreakdown.recommendations,
      ...informationBreakdown.recommendations,
    ]..sort((a, b) => a.priority.compareTo(b.priority));

    final limited = recommendations.take(5).toList(growable: false);

    final score = HomeHealthScore(
      overall: overall,
      maintenancePercent: maintenanceBreakdown.score,
      tasksPercent: tasksBreakdown.score,
      repairsPercent: repairsBreakdown.score,
      warrantyPercent: warrantyBreakdown.score,
      informationPercent: informationBreakdown.score,
      recommendations: limited,
    );

    return score.withPrevious(previousOverall);
  }

  _AreaResult _scoreMaintenance(
    List<Asset> assets,
    List<MaintenanceRecord> maintenance,
  ) {
    if (assets.isEmpty) {
      return const _AreaResult(100, []);
    }

    final soonestByAsset = <String, DateTime>{};
    for (final record in maintenance) {
      final next = record.nextMaintenanceDate;
      if (next == null) continue;
      final existing = soonestByAsset[record.assetId];
      if (existing == null || next.isBefore(existing)) {
        soonestByAsset[record.assetId] = next;
      }
    }

    var overdue = 0;
    var dueSoon = 0;
    for (final due in soonestByAsset.values) {
      final days = AppDateUtils.daysUntil(due);
      if (days < 0) {
        overdue++;
      } else if (days <= maintenanceDueSoonDays) {
        dueSoon++;
      }
    }

    final scheduledCount = soonestByAsset.length;
    final unscheduledCount = assets.length - scheduledCount;

    // Overdue hurts most; due-soon moderately; missing schedules reduce
    // "upcoming maintenance" readiness.
    final overduePenalty = (overdue * 20).clamp(0, 60);
    final dueSoonPenalty = (dueSoon * 8).clamp(0, 24);
    final unscheduledPenalty =
        ((unscheduledCount / assets.length) * 20).round().clamp(0, 20);

    final score =
        (100 - overduePenalty - dueSoonPenalty - unscheduledPenalty)
            .clamp(0, 100);

    final recommendations = <HomeHealthRecommendation>[];
    if (overdue > 0) {
      recommendations.add(
        HomeHealthRecommendation(
          message: overdue == 1
              ? '1 maintenance item is overdue.'
              : '$overdue maintenance items are overdue.',
          priority: 10,
        ),
      );
    }
    if (dueSoon > 0 && overdue == 0) {
      recommendations.add(
        HomeHealthRecommendation(
          message: dueSoon == 1
              ? '1 maintenance item is due soon — schedule it before it slips.'
              : '$dueSoon maintenance items are due soon.',
          priority: 40,
        ),
      );
    }
    if (unscheduledCount > 0 && assets.isNotEmpty) {
      recommendations.add(
        HomeHealthRecommendation(
          message: unscheduledCount == 1
              ? '1 asset has no upcoming maintenance scheduled.'
              : '$unscheduledCount assets have no upcoming maintenance scheduled.',
          priority: 55,
        ),
      );
    }

    return _AreaResult(score, recommendations);
  }

  _AreaResult _scoreTasks(List<HomeTask> tasks) {
    final active = tasks.where((t) => t.isActive).toList(growable: false);
    if (active.isEmpty) {
      return const _AreaResult(100, []);
    }

    var overdue = 0;
    var dueSoon = 0;
    for (final task in active) {
      if (task.status == HomeTaskStatus.overdue) {
        overdue++;
      } else {
        final days = AppDateUtils.daysUntil(task.nextDueDate);
        if (days >= 0 && days <= taskDueSoonDays) dueSoon++;
      }
    }

    final overduePenalty = (overdue * 25).clamp(0, 80);
    final dueSoonPenalty = (dueSoon * 5).clamp(0, 15);
    final score = (100 - overduePenalty - dueSoonPenalty).clamp(0, 100);

    final recommendations = <HomeHealthRecommendation>[];
    if (overdue > 0) {
      final sample = active.firstWhere(
        (t) => t.status == HomeTaskStatus.overdue,
      );
      recommendations.add(
        HomeHealthRecommendation(
          message: overdue == 1
              ? 'Home task "${sample.title}" is overdue.'
              : '$overdue home tasks are overdue.',
          priority: 15,
          detailId: sample.id,
        ),
      );
    }

    return _AreaResult(score, recommendations);
  }

  _AreaResult _scoreRepairs(
    List<Asset> assets,
    List<RepairRecord> repairs,
  ) {
    final active = repairs.where((r) => r.isActive).toList(growable: false);
    if (assets.isEmpty && active.isEmpty) {
      return const _AreaResult(100, []);
    }

    final penalty = (active.length * 25).clamp(0, 80);
    final score = (100 - penalty).clamp(0, 100);

    final recommendations = <HomeHealthRecommendation>[];
    final assetById = {for (final asset in assets) asset.id: asset};
    for (final repair in active.take(2)) {
      final asset = assetById[repair.assetId];
      final label = asset?.displayTitle ?? 'an asset';
      recommendations.add(
        HomeHealthRecommendation(
          message: 'Complete the active repair for your $label.',
          priority: 20,
          assetId: repair.assetId,
          detailId: repair.id,
        ),
      );
    }

    return _AreaResult(score, recommendations);
  }

  _AreaResult _scoreWarranty(List<Asset> assets) {
    if (assets.isEmpty) {
      return const _AreaResult(100, []);
    }

    var total = 0.0;
    final recommendations = <HomeHealthRecommendation>[];

    for (final asset in assets) {
      final status = asset.warrantyStatus;
      final points = switch (status) {
        WarrantyStatus.active => 100.0,
        WarrantyStatus.expiringSoon => 70.0,
        WarrantyStatus.expired => 35.0,
        WarrantyStatus.none => 45.0,
      };
      total += points;

      if (status == WarrantyStatus.none) {
        recommendations.add(
          HomeHealthRecommendation(
            message:
                'Add warranty information for your ${asset.displayTitle}.',
            priority: 45,
            assetId: asset.id,
          ),
        );
      } else if (status == WarrantyStatus.expired) {
        recommendations.add(
          HomeHealthRecommendation(
            message:
                'Warranty for ${asset.displayTitle} has expired — update or renew coverage.',
            priority: 35,
            assetId: asset.id,
          ),
        );
      } else if (status == WarrantyStatus.expiringSoon) {
        recommendations.add(
          HomeHealthRecommendation(
            message:
                'Warranty for ${asset.displayTitle} expires soon.',
            priority: 42,
            assetId: asset.id,
          ),
        );
      }
    }

    final score = (total / assets.length).round().clamp(0, 100);
    // Keep at most 2 warranty tips to avoid flooding.
    recommendations.sort((a, b) => a.priority.compareTo(b.priority));
    return _AreaResult(
      score,
      recommendations.take(2).toList(growable: false),
    );
  }

  _AreaResult _scoreInformation(List<Asset> assets) {
    if (assets.isEmpty) {
      return const _AreaResult(
        100,
        [
          HomeHealthRecommendation(
            message: 'Add your first asset to start measuring home health.',
            priority: 5,
          ),
        ],
      );
    }

    var total = 0.0;
    Asset? weakest;
    var weakestRatio = 2.0;

    for (final asset in assets) {
      final fields = <bool>[
        _filled(asset.brand),
        _filled(asset.model),
        _filled(asset.serialNumber),
        _filled(asset.location),
        asset.purchaseDate != null,
        _filled(asset.imagePath),
      ];
      final filled = fields.where((f) => f).length;
      final ratio = filled / fields.length;
      total += ratio * 100;
      if (ratio < weakestRatio) {
        weakestRatio = ratio;
        weakest = asset;
      }
    }

    final score = (total / assets.length).round().clamp(0, 100);
    final recommendations = <HomeHealthRecommendation>[];
    if (weakest != null && weakestRatio < 0.7) {
      recommendations.add(
        HomeHealthRecommendation(
          message:
              'Complete details for ${weakest.displayTitle} (brand, serial, photo, or purchase date).',
          priority: 60,
          assetId: weakest.id,
        ),
      );
    }

    return _AreaResult(score, recommendations);
  }

  static bool _filled(String? value) =>
      value != null && value.trim().isNotEmpty;
}

class _AreaResult {
  const _AreaResult(this.score, this.recommendations);

  final int score;
  final List<HomeHealthRecommendation> recommendations;
}
