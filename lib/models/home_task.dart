import 'dart:convert';

import 'home_task_category.dart';
import 'home_task_status.dart';
import 'task_frequency.dart';

/// A recurring household responsibility (not an asset maintenance record).
///
/// Optional [assetId] may link a task to an asset when useful, but tasks stand
/// alone — e.g. smoke detectors, pest control, insurance renewal.
class HomeTask {
  static const int maxHistoryLength = 25;

  final String id;
  final String title;
  final String category;
  final String? description;

  /// Optional link when the task happens to relate to an asset.
  final String? assetId;

  final TaskFrequency frequency;

  /// Used when [frequency] is [TaskFrequency.custom]; ignored otherwise.
  final int? customIntervalDays;

  /// Legacy / derived interval in days (kept for older data & schedules).
  final int? intervalDays;

  final DateTime nextDueDate;
  final DateTime? lastCompletedDate;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;

  /// Recent completion dates, newest first.
  final List<DateTime> completionHistory;

  const HomeTask({
    required this.id,
    required this.title,
    this.category = 'Other',
    this.description,
    this.assetId,
    this.frequency = TaskFrequency.monthly,
    this.customIntervalDays,
    this.intervalDays,
    required this.nextDueDate,
    this.lastCompletedDate,
    this.notes,
    this.isActive = true,
    required this.createdAt,
    this.completionHistory = const [],
  });

  bool get isRecurring => true;

  int get effectiveIntervalDays {
    if (frequency == TaskFrequency.custom) {
      return (customIntervalDays != null && customIntervalDays! > 0)
          ? customIntervalDays!
          : (intervalDays ?? 30);
    }
    return frequency.presetIntervalDays ?? intervalDays ?? 30;
  }

  HomeTaskStatus get status => HomeTaskStatusUtils.fromTask(
        isActive: isActive,
        nextDueDate: nextDueDate,
      );

  bool get isOverdue => status == HomeTaskStatus.overdue;

  int get daysUntilDue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return due.difference(today).inDays;
  }

  String get frequencyLabel {
    if (frequency == TaskFrequency.custom) {
      final days = effectiveIntervalDays;
      return 'Every $days day${days == 1 ? '' : 's'}';
    }
    return frequency.label;
  }

  /// Next due date after completing on [completedOn] (defaults to now).
  DateTime nextDueDateAfterCompletion({DateTime? completedOn}) {
    final base = completedOn ?? DateTime.now();
    return frequency.nextDueAfter(
      base,
      customIntervalDays: effectiveIntervalDays,
    );
  }

  /// Returns a copy marked complete with history + rolled-forward due date.
  HomeTask completed({DateTime? completedOn}) {
    final done = completedOn ?? DateTime.now();
    final day = DateTime(done.year, done.month, done.day);
    final history = [day, ...completionHistory]
        .take(maxHistoryLength)
        .toList(growable: false);
    return copyWith(
      lastCompletedDate: day,
      nextDueDate: nextDueDateAfterCompletion(completedOn: day),
      completionHistory: history,
      isActive: true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'description': description,
      'assetId': assetId,
      'frequency': frequency.name,
      'customIntervalDays': customIntervalDays,
      'intervalDays': intervalDays ?? effectiveIntervalDays,
      'nextDueDate': nextDueDate.toIso8601String(),
      'lastCompletedDate': lastCompletedDate?.toIso8601String(),
      'notes': notes,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'completionHistory': completionHistory
          .map((d) => d.toIso8601String())
          .toList(growable: false),
    };
  }

  factory HomeTask.fromJson(Map<String, dynamic> json) {
    final intervalDays = json['intervalDays'] as int?;
    final frequency = TaskFrequencyX.fromStorage(
      json['frequency'] as String?,
      intervalDays: intervalDays,
    );
    final customDays = json['customIntervalDays'] as int? ??
        (frequency == TaskFrequency.custom ? intervalDays : null);

    return HomeTask(
      id: json['id'] as String,
      title: json['title'] as String,
      category: HomeTaskCategory.normalize(json['category'] as String?),
      description: json['description'] as String?,
      assetId: json['assetId'] as String?,
      frequency: frequency,
      customIntervalDays: customDays,
      intervalDays: intervalDays,
      nextDueDate: _parseRequiredDate(json['nextDueDate']),
      lastCompletedDate: _parseDate(json['lastCompletedDate']),
      notes: json['notes'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      completionHistory: _parseHistory(json['completionHistory']),
    );
  }

  String encodeJson() => jsonEncode(toJson());

  factory HomeTask.decodeJson(String source) =>
      HomeTask.fromJson(jsonDecode(source) as Map<String, dynamic>);

  HomeTask copyWith({
    String? id,
    String? title,
    String? category,
    String? description,
    String? assetId,
    bool clearAssetId = false,
    TaskFrequency? frequency,
    int? customIntervalDays,
    bool clearCustomIntervalDays = false,
    int? intervalDays,
    DateTime? nextDueDate,
    DateTime? lastCompletedDate,
    String? notes,
    bool? isActive,
    DateTime? createdAt,
    List<DateTime>? completionHistory,
  }) {
    return HomeTask(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      assetId: clearAssetId ? null : (assetId ?? this.assetId),
      frequency: frequency ?? this.frequency,
      customIntervalDays: clearCustomIntervalDays
          ? null
          : (customIntervalDays ?? this.customIntervalDays),
      intervalDays: intervalDays ?? this.intervalDays,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      lastCompletedDate: lastCompletedDate ?? this.lastCompletedDate,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      completionHistory: completionHistory ?? this.completionHistory,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is HomeTask && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'HomeTask(id: $id, title: $title)';
}

DateTime? _parseDate(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
  return null;
}

DateTime _parseRequiredDate(Object? value) {
  final parsed = _parseDate(value);
  if (parsed == null) {
    throw FormatException('Invalid or missing date value: $value');
  }
  return parsed;
}

List<DateTime> _parseHistory(Object? value) {
  if (value is! List) return const [];
  final dates = <DateTime>[];
  for (final item in value) {
    final parsed = _parseDate(item);
    if (parsed != null) dates.add(parsed);
  }
  dates.sort((a, b) => b.compareTo(a));
  return dates;
}
