import 'dart:convert';

import 'package:hive/hive.dart';

import '../../core/constants/hive_constants.dart';
import '../../models/asset.dart';

/// Hive [TypeAdapter] for [Asset], storing JSON for stable field evolution.
class AssetAdapter extends TypeAdapter<Asset> {
  @override
  final int typeId = HiveConstants.assetTypeId;

  @override
  Asset read(BinaryReader reader) {
    final raw = reader.readString();
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return Asset.fromJson(map);
  }

  @override
  void write(BinaryWriter writer, Asset obj) {
    writer.writeString(jsonEncode(obj.toJson()));
  }
}
