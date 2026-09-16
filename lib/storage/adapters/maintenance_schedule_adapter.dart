import 'dart:convert';

import 'package:hive/hive.dart';

import '../../core/constants/hive_constants.dart';
import '../../models/maintenance_schedule.dart';

/// Hive [TypeAdapter] for [MaintenanceSchedule], storing JSON for stable field evolution.
class MaintenanceScheduleAdapter extends TypeAdapter<MaintenanceSchedule> {
  @override
  final int typeId = HiveConstants.maintenanceScheduleTypeId;

  @override
  MaintenanceSchedule read(BinaryReader reader) {
    final raw = reader.readString();
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return MaintenanceSchedule.fromJson(map);
  }

  @override
  void write(BinaryWriter writer, MaintenanceSchedule obj) {
    writer.writeString(jsonEncode(obj.toJson()));
  }
}
