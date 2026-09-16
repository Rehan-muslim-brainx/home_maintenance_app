import 'dart:convert';

import 'maintenance_type.dart';
import 'repair_status.dart';

/// A single maintenance event performed on an [Asset].
///
/// Routine service history only. Asset problems use [RepairRecord] instead.
/// Legacy [repairStatus] may still exist on older saved records.
class MaintenanceRecord {
  final String id;
  final String assetId;
  final String maintenanceType;
  final DateTime serviceDate;
  final double? cost;
  final String? serviceProvider;
  final String? notes;
  final String? receiptImagePath;
  final DateTime? nextMaintenanceDate;

  /// Set for repair-type work; null for service/cleaning/etc.
  final RepairStatus? repairStatus;

  const MaintenanceRecord({
    required this.id,
    required this.assetId,
    required this.maintenanceType,
    required this.serviceDate,
    this.cost,
    this.serviceProvider,
    this.notes,
    this.receiptImagePath,
    this.nextMaintenanceDate,
    this.repairStatus,
  });

  bool get isRepair =>
      maintenanceType.trim().toLowerCase() == 'repair' || repairStatus != null;

  /// True when [nextMaintenanceDate] exists and is in the past.
  bool get isNextMaintenanceOverdue {
    final next = nextMaintenanceDate;
    if (next == null) return false;
    return next.isBefore(DateTime.now());
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assetId': assetId,
      'maintenanceType': maintenanceType,
      'serviceDate': serviceDate.toIso8601String(),
      'cost': cost,
      'serviceProvider': serviceProvider,
      'notes': notes,
      'receiptImagePath': receiptImagePath,
      'nextMaintenanceDate': nextMaintenanceDate?.toIso8601String(),
      'repairStatus': repairStatus?.name,
    };
  }

  factory MaintenanceRecord.fromJson(Map<String, dynamic> json) {
    return MaintenanceRecord(
      id: json['id'] as String,
      assetId: json['assetId'] as String,
      maintenanceType: MaintenanceType.normalize(
        json['maintenanceType'] as String,
      ),
      serviceDate: _parseRequiredDate(json['serviceDate']),
      cost: (json['cost'] as num?)?.toDouble(),
      serviceProvider: json['serviceProvider'] as String?,
      notes: json['notes'] as String?,
      receiptImagePath: json['receiptImagePath'] as String?,
      nextMaintenanceDate: _parseDate(json['nextMaintenanceDate']),
      repairStatus: RepairStatusX.tryParse(json['repairStatus'] as String?),
    );
  }

  String encodeJson() => jsonEncode(toJson());

  factory MaintenanceRecord.decodeJson(String source) =>
      MaintenanceRecord.fromJson(jsonDecode(source) as Map<String, dynamic>);

  MaintenanceRecord copyWith({
    String? id,
    String? assetId,
    String? maintenanceType,
    DateTime? serviceDate,
    double? cost,
    String? serviceProvider,
    String? notes,
    String? receiptImagePath,
    DateTime? nextMaintenanceDate,
    RepairStatus? repairStatus,
  }) {
    return MaintenanceRecord(
      id: id ?? this.id,
      assetId: assetId ?? this.assetId,
      maintenanceType: maintenanceType ?? this.maintenanceType,
      serviceDate: serviceDate ?? this.serviceDate,
      cost: cost ?? this.cost,
      serviceProvider: serviceProvider ?? this.serviceProvider,
      notes: notes ?? this.notes,
      receiptImagePath: receiptImagePath ?? this.receiptImagePath,
      nextMaintenanceDate: nextMaintenanceDate ?? this.nextMaintenanceDate,
      repairStatus: repairStatus ?? this.repairStatus,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MaintenanceRecord && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'MaintenanceRecord(id: $id, assetId: $assetId, type: $maintenanceType)';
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
