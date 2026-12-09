import '../core/constants/maintenance_template_catalog.dart';
import '../models/asset.dart';
import '../models/asset_category.dart';
import '../models/home_system_type.dart';
import '../models/home_task_category.dart';
import '../models/home_type.dart';
import '../models/maintenance_template.dart';
import '../models/task_frequency.dart';

/// One home task the plan wants to create. Pure data; nothing is persisted.
class PlannedTask {
  /// Creates a planned task.
  const PlannedTask({
    required this.ledgerKey,
    required this.assetId,
    required this.template,
    required this.frequency,
    required this.customIntervalDays,
    required this.firstDueDate,
    required this.createTask,
  });

  /// "assetId|templateId", the idempotency key stored in the plan ledger.
  final String ledgerKey;

  /// Asset the task is linked to.
  final String assetId;

  /// Source template (title, description, priority, season...).
  final MaintenanceTemplate template;

  /// Preset frequency when the interval matches one, else custom.
  final TaskFrequency frequency;

  /// Interval in days when [frequency] is custom, otherwise null.
  final int? customIntervalDays;

  /// First due date (date only, no time).
  final DateTime firstDueDate;

  /// True when [firstDueDate] is inside the rolling window, so a HomeTask
  /// should be created now. False means: record the key as pending.
  final bool createTask;

  /// Home task category for this template's system.
  String get category =>
      MaintenancePlanner.taskCategoryFor(template.systemType);
}

/// Plan screen section.
enum PlanSection {
  /// Due before today.
  overdue,

  /// Due today or later within the current calendar month.
  thisMonth,

  /// Seasonal templates due after this month.
  seasonal,

  /// Non-seasonal templates due after this month.
  upcoming,
}

/// Pure maintenance-plan logic. No Hive or Flutter imports.
///
/// The plan is stored as ordinary [HomeTask]s so the existing Tasks tab,
/// completion flow and reminders all apply to it. A ledger of
/// "assetId|templateId" keys guarantees each template is created at most once
/// per asset, even if the user later deletes the task.
class MaintenancePlanner {
  MaintenancePlanner._();

  /// Average days per month used to convert template months to days.
  static const double daysPerMonth = 30.4375;

  /// High-priority non-seasonal templates are first due within this many
  /// days.
  static const int highPriorityWindowDays = 14;

  /// Medium/low non-seasonal templates spread over their interval, but never
  /// further out than this many days.
  static const int maxSpreadDays = 365;

  /// Only items first due within this many days become HomeTasks.
  static const int windowDays = 90;

  /// Ledger value for an item recorded but not yet created as a HomeTask.
  static const String pendingMarker = 'pending';

  /// True when a ledger [value] marks a pending (not yet created) item.
  static bool isPending(String value) => value == pendingMarker;

  /// True when [dueDate] is on or before `today + windowDays`.
  static bool isWithinWindow(DateTime dueDate, DateTime today) {
    final limit = DateTime(today.year, today.month, today.day + windowDays);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return !due.isAfter(limit);
  }

  /// Extracts the asset id from a ledger key, or null if malformed.
  static String? assetIdFromKey(String key) {
    final index = key.lastIndexOf('|');
    if (index <= 0 || index == key.length - 1) return null;
    return key.substring(0, index);
  }

  /// Builds the ledger key for [assetId] and [templateId].
  static String ledgerKey(String assetId, String templateId) =>
      '$assetId|$templateId';

  /// Extracts the template id from a ledger key, or null if malformed.
  static String? templateIdFromKey(String key) {
    final index = key.lastIndexOf('|');
    if (index <= 0 || index == key.length - 1) return null;
    return key.substring(index + 1);
  }

  /// `round(months * 30.4375)`.
  static int intervalDaysFor(int months) => (months * daysPerMonth).round();

  /// Uses a calendar preset for 1, 3, 6 and 12 months (so completion rolls
  /// by calendar months, like user-created tasks); anything else is custom.
  static TaskFrequency frequencyFor(int months) => switch (months) {
    1 => TaskFrequency.monthly,
    3 => TaskFrequency.quarterly,
    6 => TaskFrequency.everySixMonths,
    12 => TaskFrequency.yearly,
    _ => TaskFrequency.custom,
  };

  /// Existing home task category used for a system's plan tasks.
  static String taskCategoryFor(HomeSystemType system) => switch (system) {
    HomeSystemType.smokeCoDetectors => HomeTaskCategory.safety.value,
    HomeSystemType.electrical => HomeTaskCategory.safety.value,
    HomeSystemType.generator => HomeTaskCategory.generator.value,
    HomeSystemType.plumbing => HomeTaskCategory.plumbing.value,
    HomeSystemType.waterHeater => HomeTaskCategory.water.value,
    HomeSystemType.waterTankPump => HomeTaskCategory.water.value,
    HomeSystemType.pool => HomeTaskCategory.water.value,
    _ => HomeTaskCategory.other.value,
  };

  /// Stable non-negative hash of [text] (FNV-1a, 32-bit).
  ///
  /// Used instead of [String.hashCode], which is not guaranteed to be stable
  /// across runs or platforms.
  static int stableHash(String text) {
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash;
  }

  /// Deterministic stagger in `0 .. modulo-1` derived from [templateId].
  static int staggerDays(String templateId, int modulo) =>
      modulo <= 1 ? 0 : stableHash(templateId) % modulo;

  /// The first due date for [template], computed from [today].
  ///
  /// Rule:
  /// - Seasonal: the nearest month in the season (northern hemisphere, the
  ///   app has no hemisphere setting). If that is the current month, due
  ///   today plus a stagger of 0–6 days, clamped to the month's last day.
  ///   Otherwise due on day 1 + stagger (0–13) of that month.
  /// - Non-seasonal, high priority: due 1..14 days from today.
  /// - Non-seasonal, medium or low priority: due 1..span days from today,
  ///   where span is the template interval capped at 365 days, so long
  ///   intervals start spread out over the year.
  /// In both cases the exact day is a stagger from [stableHash] of the
  /// template id, so the result is deterministic.
  static DateTime firstDueDate(MaintenanceTemplate template, DateTime today) {
    final day = DateTime(today.year, today.month, today.day);

    if (template.isSeasonal) {
      final months = template.season.months();
      for (var k = 0; k < 12; k++) {
        final month = ((day.month - 1 + k) % 12) + 1;
        if (!months.contains(month)) continue;
        if (k == 0) {
          final lastDay = DateTime(day.year, day.month + 1, 0).day;
          final target = day.day + staggerDays(template.id, 7);
          return DateTime(
            day.year,
            day.month,
            target > lastDay ? lastDay : target,
          );
        }
        final year = day.year + ((day.month - 1 + k) ~/ 12);
        return DateTime(year, month, 1 + staggerDays(template.id, 14));
      }
    }

    final span = template.priority == TemplatePriority.high
        ? highPriorityWindowDays
        : _min(intervalDaysFor(template.frequencyMonths), maxSpreadDays);
    final offset = 1 + staggerDays(template.id, span);
    return DateTime(day.year, day.month, day.day + offset);
  }

  /// Finds the asset a system's plan tasks attach to: same category and
  /// the system's default name (trimmed, case-insensitive). When several
  /// match, the oldest wins. Returns null when none match.
  static Asset? matchAsset(HomeSystemType system, List<Asset> assets) {
    final wantedName = system.defaultAssetName.trim().toLowerCase();
    final wantedCategory = system.assetCategory.value;
    Asset? best;
    for (final asset in assets) {
      if (AssetCategory.normalize(asset.category) != wantedCategory) continue;
      if (asset.name.trim().toLowerCase() != wantedName) continue;
      if (best == null || asset.createdAt.isBefore(best.createdAt)) {
        best = asset;
      }
    }
    return best;
  }

  /// Plan items to act on, given the current [ledger].
  ///
  /// Ledger values are a HomeTask id (created) or [pendingMarker].
  /// - Keys not in the ledger come from [MaintenanceTemplateCatalog.templatesFor]
  ///   for [systems] and [homeType] (systems with no matching asset are
  ///   skipped). Each is returned with [PlannedTask.createTask] true when its
  ///   first due date is within [windowDays], otherwise false (store pending).
  /// - Pending keys whose asset still exists and whose system is still in
  ///   [systems] are returned with `createTask: true` once they enter the
  ///   window. Otherwise they are left pending (never deleted).
  /// - Keys holding a task id are never returned, even if that task was
  ///   deleted, so deletions are respected and a second run creates nothing.
  ///
  /// [weeklyCap] is then applied (see [applyWeeklyCap]); plan tasks that
  /// already exist count toward it via [existingPlanDueDates].
  ///
  /// When [forAsset] is given, only that asset's templates for its system are
  /// planned (quick add): no name matching and no pending promotion.
  static List<PlannedTask> plan({
    required HomeType? homeType,
    required Iterable<HomeSystemType> systems,
    required List<Asset> assets,
    required Map<String, String> ledger,
    required DateTime today,
    List<DateTime> existingPlanDueDates = const [],
    ({String assetId, HomeSystemType system})? forAsset,
  }) {
    final result = <PlannedTask>[];

    PlannedTask build(String key, String assetId, MaintenanceTemplate t) {
      final frequency = frequencyFor(t.frequencyMonths);
      final due = firstDueDate(t, today);
      return PlannedTask(
        ledgerKey: key,
        assetId: assetId,
        template: t,
        frequency: frequency,
        customIntervalDays: frequency == TaskFrequency.custom
            ? intervalDaysFor(t.frequencyMonths)
            : null,
        firstDueDate: due,
        createTask: isWithinWindow(due, today),
      );
    }

    // 1. Promote pending items that have entered the window.
    final selected = systems.toSet();
    final assetIds = {for (final a in assets) a.id};
    final pendingKeys =
        ledger.entries
            .where((e) => isPending(e.value))
            .map((e) => e.key)
            .toList()
          ..sort();
    for (final key in forAsset == null ? pendingKeys : const <String>[]) {
      final assetId = assetIdFromKey(key);
      final templateId = templateIdFromKey(key);
      if (assetId == null || templateId == null) continue;
      if (!assetIds.contains(assetId)) continue;
      final template = MaintenanceTemplateCatalog.byId(templateId);
      if (template == null) continue;
      if (!selected.contains(template.systemType)) continue; // deselected
      final item = build(key, assetId, template);
      if (item.createTask) result.add(item);
    }

    // 2. New templates not yet in the ledger.
    final assetIdBySystem = <HomeSystemType, String>{};
    if (forAsset != null) {
      assetIdBySystem[forAsset.system] = forAsset.assetId;
    } else {
      for (final system in systems.toSet()) {
        final asset = matchAsset(system, assets);
        if (asset != null) assetIdBySystem[system] = asset.id;
      }
    }
    final templates = MaintenanceTemplateCatalog.templatesFor(
      systems: assetIdBySystem.keys,
      homeType: homeType,
    );
    for (final template in templates) {
      final assetId = assetIdBySystem[template.systemType]!;
      final key = ledgerKey(assetId, template.id);
      if (ledger.containsKey(key)) continue;
      result.add(build(key, assetId, template));
    }
    return applyWeeklyCap(result, existingPlanDueDates, today);
  }

  /// Most plan tasks allowed to be first due in one Monday-Sunday week.
  static const int weeklyCap = 3;

  /// Monday of the week containing [date], as a UTC date (DST-safe key).
  static DateTime weekStart(DateTime date) {
    final day = DateTime.utc(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  /// Spreads items that will be created now so no week holds more than
  /// [weeklyCap] plan tasks, counting [existingDueDates] first.
  ///
  /// Items are placed in priority order, then by [stableHash] of the
  /// template id (then ledger key), which makes the result deterministic.
  /// An item over the cap moves forward a week at a time, keeping its
  /// weekday, to the first week with room. If that lands past the 90-day
  /// window it becomes pending. A seasonal item never leaves its season: if
  /// no in-season week has room it keeps its original date. Pending items
  /// pass through unchanged and are not counted.
  static List<PlannedTask> applyWeeklyCap(
    List<PlannedTask> items,
    List<DateTime> existingDueDates,
    DateTime today,
  ) {
    final perWeek = <DateTime, int>{};
    void count(DateTime date) {
      final week = weekStart(date);
      perWeek[week] = (perWeek[week] ?? 0) + 1;
    }

    existingDueDates.forEach(count);

    final order =
        [
          for (var i = 0; i < items.length; i++)
            if (items[i].createTask) i,
        ]..sort((a, b) {
          final x = items[a];
          final y = items[b];
          final byPriority = x.template.priority.rank.compareTo(
            y.template.priority.rank,
          );
          if (byPriority != 0) return byPriority;
          final byHash = stableHash(x.template.id)
              .compareTo(stableHash(y.template.id));
          if (byHash != 0) return byHash;
          return x.ledgerKey.compareTo(y.ledgerKey);
        });

    final result = [...items];
    for (final i in order) {
      final item = items[i];
      final original = item.firstDueDate;
      var due = original;
      var weeks = 0;
      var keepOriginal = false;
      while ((perWeek[weekStart(due)] ?? 0) >= weeklyCap) {
        weeks++;
        due = DateTime(original.year, original.month, original.day + 7 * weeks);
        if (item.template.isSeasonal &&
            !item.template.season.months().contains(due.month)) {
          keepOriginal = true;
          break;
        }
      }
      if (keepOriginal) due = original;

      final createNow = isWithinWindow(due, today);
      if (createNow) count(due);
      result[i] = PlannedTask(
        ledgerKey: item.ledgerKey,
        assetId: item.assetId,
        template: item.template,
        frequency: item.frequency,
        customIntervalDays: item.customIntervalDays,
        firstDueDate: due,
        createTask: createNow,
      );
    }
    return result;
  }

  static int _min(int a, int b) => a < b ? a : b;

  /// Section for a task due on [dueDate], relative to [today].
  static PlanSection sectionFor({
    required DateTime dueDate,
    required bool isSeasonal,
    required DateTime today,
  }) {
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final day = DateTime(today.year, today.month, today.day);
    if (due.isBefore(day)) return PlanSection.overdue;
    if (due.year == day.year && due.month == day.month) {
      return PlanSection.thisMonth;
    }
    return isSeasonal ? PlanSection.seasonal : PlanSection.upcoming;
  }
}
