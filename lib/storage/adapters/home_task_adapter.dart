import 'dart:convert';

import 'package:hive/hive.dart';

import '../../core/constants/hive_constants.dart';
import '../../models/home_task.dart';

/// Hive [TypeAdapter] for [HomeTask], storing JSON for stable field evolution.
class HomeTaskAdapter extends TypeAdapter<HomeTask> {
  @override
  final int typeId = HiveConstants.homeTaskTypeId;

  @override
  HomeTask read(BinaryReader reader) {
    final raw = reader.readString();
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return HomeTask.fromJson(map);
  }

  @override
  void write(BinaryWriter writer, HomeTask obj) {
    writer.writeString(jsonEncode(obj.toJson()));
  }
}
