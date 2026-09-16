/// Types of files that can be attached to an asset.
enum AssetDocumentType {
  purchaseReceipt,
  warrantyDocument,
  invoice,
  serviceReceipt,
  manual,
  other,
}

extension AssetDocumentTypeX on AssetDocumentType {
  String get label => switch (this) {
        AssetDocumentType.purchaseReceipt => 'Purchase Receipt',
        AssetDocumentType.warrantyDocument => 'Warranty Document',
        AssetDocumentType.invoice => 'Invoice',
        AssetDocumentType.serviceReceipt => 'Service Receipt',
        AssetDocumentType.manual => 'Manual',
        AssetDocumentType.other => 'Other',
      };

  static List<String> get labels =>
      AssetDocumentType.values.map((t) => t.label).toList(growable: false);

  static AssetDocumentType fromStorage(String? raw) {
    if (raw == null || raw.isEmpty) return AssetDocumentType.other;
    for (final value in AssetDocumentType.values) {
      if (value.name == raw) return value;
    }
    for (final value in AssetDocumentType.values) {
      if (value.label == raw) return value;
    }
    return AssetDocumentType.other;
  }

  static AssetDocumentType? fromLabel(String label) {
    for (final value in AssetDocumentType.values) {
      if (value.label == label) return value;
    }
    return null;
  }
}
