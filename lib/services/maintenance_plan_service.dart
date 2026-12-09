import 'package:flutter/foundation.dart';

import '../models/home_system_type.dart';
import '../models/home_type.dart';
import '../providers/home_tasks_provider.dart';
import '../storage/app_settings_service.dart';
import '../storage/storage_exception.dart';
import 'maintenance_planner.dart';
import 'reminder_scheduler.dart';
import 'storage_service.dart';

/// Persists the maintenance plan as ordinary home tasks.
///
/// Thin wrapper around [MaintenancePlanner]: it reads assets and the ledger,
/// creates each missing task through [StorageService.addHomeTask] (the same
/// storage path the Tasks tab uses), records it in the ledger immediately,
/// then reloads [HomeTasksProvider] and re-syncs reminders once.
///
/// Safe to run any number of times: ledger keys are never created twice.
class MaintenancePlanService {
  /// Creates the service from existing app services.
  MaintenancePlanService({
    required this.storage,
    required this.settings,
    this.homeTasks,
    this.reminderScheduler,
  });

  /// Local storage (assets and home tasks).
  final StorageService storage;

  /// Settings box access (ledger, stored setup answers).
  final AppSettingsService settings;

  /// Reloaded after generation so the Tasks tab is current. Null at app
  /// launch, before providers exist.
  final HomeTasksProvider? homeTasks;

  /// Re-synced once after a batch that created tasks. Null at app launch,
  /// where main() runs its own resync right afterwards.
  final ReminderScheduler? reminderScheduler;

  /// Generates missing plan tasks for [homeType] and [systems].
  ///
  /// Items first due within [MaintenancePlanner.windowDays] become HomeTasks;
  /// later items are stored in the ledger as pending, and pending items are
  /// promoted once they enter the window. Returns how many tasks were created. Throws [StorageException] when the
  /// ledger is unreadable (nothing is created in that case).
  ///
  /// [forAsset] limits planning to one asset and its system (quick add).
  Future<int> generate({
    required HomeType? homeType,
    required List<HomeSystemType> systems,
    DateTime? today,
    ({String assetId, HomeSystemType system})? forAsset,
  }) async {
    final ledger = settings.planLedger;
    if (ledger == null) {
      throw const StorageException(
        'Your maintenance plan data could not be read.',
      );
    }

    // Existing plan tasks count toward the weekly cap.
    final taskIds = ledger.values.toSet();
    final existingDueDates = [
      for (final task in await storage.getAllHomeTasks())
        if (task.isActive && taskIds.contains(task.id)) task.nextDueDate,
    ];

    final planned = MaintenancePlanner.plan(
      homeType: homeType,
      systems: systems,
      assets: await storage.getAllAssets(),
      ledger: ledger,
      today: today ?? DateTime.now(),
      existingPlanDueDates: existingDueDates,
      forAsset: forAsset,
    );

    var created = 0;
    try {
      final pending = planned.where((p) => !p.createTask);
      if (pending.isNotEmpty) {
        for (final item in pending) {
          ledger[item.ledgerKey] = MaintenancePlanner.pendingMarker;
        }
        await settings.savePlanLedger(ledger);
      }
      for (final item in planned.where((p) => p.createTask)) {
        final task = await storage.addHomeTask(
          title: item.template.title,
          category: item.category,
          description: item.template.shortDescription,
          assetId: item.assetId,
          frequency: item.frequency,
          customIntervalDays: item.customIntervalDays,
          nextDueDate: item.firstDueDate,
        );
        ledger[item.ledgerKey] = task.id;
        // Save per task so a failure part-way never causes duplicates.
        await settings.savePlanLedger(ledger);
        created++;
      }
    } finally {
      if (created > 0) {
        await homeTasks?.load(showLoading: false);
        try {
          await reminderScheduler?.resyncAll();
        } catch (error) {
          debugPrint('Reminder resync failed: $error');
        }
      }
    }
    return created;
  }

  /// "Refresh my plan": re-runs [generate] with the stored setup answers.
  Future<int> refresh() =>
      generate(homeType: settings.homeType, systems: settings.selectedSystems);
}
