import 'dart:convert';

import 'package:hive/hive.dart';

import '../../core/constants/hive_constants.dart';
import '../../models/maintenance_record.dart';

/// Hive [TypeAdapter] for [MaintenanceRecord], storing JSON for stable field evolution.
class MaintenanceRecordAdapter extends TypeAdapter<MaintenanceRecord> {
  @override
  final int typeId = HiveConstants.maintenanceRecordTypeId;

  @override
  MaintenanceRecord read(BinaryReader reader) {
    final raw = reader.readString();
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return MaintenanceRecord.fromJson(map);
  }

  @override
  void write(BinaryWriter writer, MaintenanceRecord obj) {
    writer.writeString(jsonEncode(obj.toJson()));
  }
}
