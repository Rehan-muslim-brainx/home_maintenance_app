import 'dart:convert';

import 'repair_status.dart';

/// A problem / repair job tracked against an [Asset].
///
/// Kept separate from [MaintenanceRecord] (routine service history).
class RepairRecord {
  final String id;
  final String assetId;
  final String issue;
  final DateTime reportedDate;
  final RepairStatus status;
  final DateTime? completedDate;
  final double? cost;
  final String? serviceProvider;
  final String? notes;
  final String? receiptImagePath;
  final DateTime createdAt;

  const RepairRecord({
    required this.id,
    required this.assetId,
    required this.issue,
    required this.reportedDate,
    required this.status,
    this.completedDate,
    this.cost,
    this.serviceProvider,
    this.notes,
    this.receiptImagePath,
    required this.createdAt,
  });

  bool get isActive => status.isActive;

  bool get isCompleted => status == RepairStatus.completed;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assetId': assetId,
      'issue': issue,
      'reportedDate': reportedDate.toIso8601String(),
      'status': status.name,
      'completedDate': completedDate?.toIso8601String(),
      'cost': cost,
      'serviceProvider': serviceProvider,
      'notes': notes,
      'receiptImagePath': receiptImagePath,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory RepairRecord.fromJson(Map<String, dynamic> json) {
    return RepairRecord(
      id: json['id'] as String,
      assetId: json['assetId'] as String,
      issue: json['issue'] as String,
      reportedDate: _parseRequiredDate(json['reportedDate']),
      status: RepairStatusX.fromStorage(json['status'] as String?),
      completedDate: _parseDate(json['completedDate']),
      cost: (json['cost'] as num?)?.toDouble(),
      serviceProvider: json['serviceProvider'] as String?,
      notes: json['notes'] as String?,
      receiptImagePath: json['receiptImagePath'] as String?,
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
    );
  }

  String encodeJson() => jsonEncode(toJson());

  factory RepairRecord.decodeJson(String source) =>
      RepairRecord.fromJson(jsonDecode(source) as Map<String, dynamic>);

  RepairRecord copyWith({
    String? id,
    String? assetId,
    String? issue,
    DateTime? reportedDate,
    RepairStatus? status,
    DateTime? completedDate,
    double? cost,
    String? serviceProvider,
    String? notes,
    String? receiptImagePath,
    DateTime? createdAt,
    bool clearCompletedDate = false,
  }) {
    return RepairRecord(
      id: id ?? this.id,
      assetId: assetId ?? this.assetId,
      issue: issue ?? this.issue,
      reportedDate: reportedDate ?? this.reportedDate,
      status: status ?? this.status,
      completedDate:
          clearCompletedDate ? null : (completedDate ?? this.completedDate),
      cost: cost ?? this.cost,
      serviceProvider: serviceProvider ?? this.serviceProvider,
      notes: notes ?? this.notes,
      receiptImagePath: receiptImagePath ?? this.receiptImagePath,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is RepairRecord && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'RepairRecord(id: $id, assetId: $assetId, status: ${status.name})';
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
