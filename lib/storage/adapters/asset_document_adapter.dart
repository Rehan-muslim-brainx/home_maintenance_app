import 'dart:convert';

import 'package:hive/hive.dart';

import '../../core/constants/hive_constants.dart';
import '../../models/asset_document.dart';

/// Hive [TypeAdapter] for [AssetDocument], storing JSON for stable evolution.
class AssetDocumentAdapter extends TypeAdapter<AssetDocument> {
  @override
  final int typeId = HiveConstants.assetDocumentTypeId;

  @override
  AssetDocument read(BinaryReader reader) {
    final raw = reader.readString();
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return AssetDocument.fromJson(map);
  }

  @override
  void write(BinaryWriter writer, AssetDocument obj) {
    writer.writeString(jsonEncode(obj.toJson()));
  }
}
