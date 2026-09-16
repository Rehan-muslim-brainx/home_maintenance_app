import 'dart:convert';
import 'dart:io';

import 'asset_document_type.dart';

/// A local file attached to an [Asset] (receipt, warranty PDF, manual, etc.).
class AssetDocument {
  final String id;
  final String assetId;
  final AssetDocumentType type;
  final String fileName;
  final String filePath;
  final String? mimeType;
  final DateTime createdAt;

  const AssetDocument({
    required this.id,
    required this.assetId,
    required this.type,
    required this.fileName,
    required this.filePath,
    this.mimeType,
    required this.createdAt,
  });

  bool get isImage {
    final lower = fileName.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.heic') ||
        (mimeType?.startsWith('image/') ?? false);
  }

  bool get isPdf {
    final lower = fileName.toLowerCase();
    return lower.endsWith('.pdf') || mimeType == 'application/pdf';
  }

  /// True when the file still exists on disk.
  Future<bool> get exists async => File(filePath).exists();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assetId': assetId,
      'type': type.name,
      'fileName': fileName,
      'filePath': filePath,
      'mimeType': mimeType,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AssetDocument.fromJson(Map<String, dynamic> json) {
    return AssetDocument(
      id: json['id'] as String,
      assetId: json['assetId'] as String,
      type: AssetDocumentTypeX.fromStorage(json['type'] as String?),
      fileName: json['fileName'] as String,
      filePath: json['filePath'] as String,
      mimeType: json['mimeType'] as String?,
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
    );
  }

  String encodeJson() => jsonEncode(toJson());

  factory AssetDocument.decodeJson(String source) =>
      AssetDocument.fromJson(jsonDecode(source) as Map<String, dynamic>);

  AssetDocument copyWith({
    String? id,
    String? assetId,
    AssetDocumentType? type,
    String? fileName,
    String? filePath,
    String? mimeType,
    DateTime? createdAt,
  }) {
    return AssetDocument(
      id: id ?? this.id,
      assetId: assetId ?? this.assetId,
      type: type ?? this.type,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      mimeType: mimeType ?? this.mimeType,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is AssetDocument && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'AssetDocument(id: $id, assetId: $assetId, type: ${type.name})';
}

DateTime? _parseDate(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
  return null;
}
