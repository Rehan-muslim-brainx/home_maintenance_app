import 'dart:convert';

import 'package:hive/hive.dart';

import '../../core/constants/hive_constants.dart';
import '../../models/repair_record.dart';

/// Hive [TypeAdapter] for [RepairRecord], storing JSON for stable field evolution.
class RepairRecordAdapter extends TypeAdapter<RepairRecord> {
  @override
  final int typeId = HiveConstants.repairRecordTypeId;

  @override
  RepairRecord read(BinaryReader reader) {
    final raw = reader.readString();
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return RepairRecord.fromJson(map);
  }

  @override
  void write(BinaryWriter writer, RepairRecord obj) {
    writer.writeString(jsonEncode(obj.toJson()));
  }
}
