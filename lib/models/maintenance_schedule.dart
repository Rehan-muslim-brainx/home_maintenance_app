import 'dart:convert';

/// A recurring maintenance schedule tied to a specific [Asset].
///
/// Examples: "Change HVAC filter every 90 days", "Annual roof inspection".
/// Distinct from [HomeTask], which may exist without an asset.
class MaintenanceSchedule {
  final String id;
  final String assetId;
  final String title;
  final String? description;

  /// Recurrence period in days (e.g. 30 = monthly).
  final int intervalDays;

  final DateTime nextDueDate;
  final DateTime? lastCompletedDate;
  final bool isActive;
  final DateTime createdAt;

  const MaintenanceSchedule({
    required this.id,
    required this.assetId,
    required this.title,
    this.description,
    required this.intervalDays,
    required this.nextDueDate,
    this.lastCompletedDate,
    this.isActive = true,
    required this.createdAt,
  });

  /// Returns true if the next due date has passed.
  bool get isOverdue => nextDueDate.isBefore(DateTime.now());

  /// Days until next due date. Negative means overdue.
  int get daysUntilDue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return due.difference(today).inDays;
  }

  /// Calculates the next due date after completing on [completedOn].
  DateTime nextDueDateAfterCompletion({DateTime? completedOn}) {
    final base = completedOn ?? DateTime.now();
    return DateTime(base.year, base.month, base.day)
        .add(Duration(days: intervalDays));
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assetId': assetId,
      'title': title,
      'description': description,
      'intervalDays': intervalDays,
      'nextDueDate': nextDueDate.toIso8601String(),
      'lastCompletedDate': lastCompletedDate?.toIso8601String(),
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory MaintenanceSchedule.fromJson(Map<String, dynamic> json) {
    return MaintenanceSchedule(
      id: json['id'] as String,
      assetId: json['assetId'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      intervalDays: json['intervalDays'] as int,
      nextDueDate: _parseRequiredDate(json['nextDueDate']),
      lastCompletedDate: _parseDate(json['lastCompletedDate']),
      isActive: json['isActive'] as bool? ?? true,
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
    );
  }

  String encodeJson() => jsonEncode(toJson());

  factory MaintenanceSchedule.decodeJson(String source) =>
      MaintenanceSchedule.fromJson(jsonDecode(source) as Map<String, dynamic>);

  MaintenanceSchedule copyWith({
    String? id,
    String? assetId,
    String? title,
    String? description,
    int? intervalDays,
    DateTime? nextDueDate,
    DateTime? lastCompletedDate,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return MaintenanceSchedule(
      id: id ?? this.id,
      assetId: assetId ?? this.assetId,
      title: title ?? this.title,
      description: description ?? this.description,
      intervalDays: intervalDays ?? this.intervalDays,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      lastCompletedDate: lastCompletedDate ?? this.lastCompletedDate,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MaintenanceSchedule && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'MaintenanceSchedule(id: $id, assetId: $assetId, title: $title)';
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
