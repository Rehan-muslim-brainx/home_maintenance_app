import 'dart:convert';

import '../core/utils/warranty_utils.dart';
import 'asset_category.dart';
import 'asset_status.dart';

export '../core/utils/warranty_utils.dart' show WarrantyStatus, WarrantyStatusX;

/// A physical home asset or appliance.
///
/// Warranty data lives on the asset for V1 (no separate Warranty store).
class Asset {
  final String id;
  final String name;
  final String category;
  final String? brand;
  final String? model;
  final String? serialNumber;
  final String? location;
  final DateTime? purchaseDate;
  final double? purchasePrice;

  /// Explicit warranty start; falls back to [purchaseDate] when null.
  final DateTime? warrantyStartDate;
  final DateTime? warrantyExpiryDate;
  final String? warrantyProvider;
  final String? warrantyNotes;

  /// Expected useful life in years (optional).
  final int? expectedLifespanYears;

  final String? imagePath;
  final String? notes;
  final AssetStatus status;
  final DateTime createdAt;

  const Asset({
    required this.id,
    required this.name,
    required this.category,
    this.brand,
    this.model,
    this.serialNumber,
    this.location,
    this.purchaseDate,
    this.purchasePrice,
    this.warrantyStartDate,
    this.warrantyExpiryDate,
    this.warrantyProvider,
    this.warrantyNotes,
    this.expectedLifespanYears,
    this.imagePath,
    this.notes,
    this.status = AssetStatus.active,
    required this.createdAt,
  });

  /// True when [category] is one of the predefined [AssetCategory] labels.
  bool get hasKnownCategory => AssetCategory.isValid(category);

  /// Warranty start for display: explicit start, else purchase date.
  DateTime? get effectiveWarrantyStart => warrantyStartDate ?? purchaseDate;

  /// True when a warranty date exists and has already passed.
  bool get isWarrantyExpired {
    final days = WarrantyUtils.daysRemaining(warrantyExpiryDate);
    return days != null && days < 0;
  }

  /// Warranty chip status for detail / list screens.
  WarrantyStatus get warrantyStatus => WarrantyUtils.statusFor(
        expiryDate: warrantyExpiryDate,
      );

  /// Days until expiry (negative when expired). Null when no warranty.
  int? get warrantyDaysRemaining =>
      WarrantyUtils.daysRemaining(warrantyExpiryDate);

  String get warrantyCountdownLabel =>
      WarrantyUtils.countdownLabel(warrantyExpiryDate);

  /// Approximate end-of-life date from purchase date + lifespan, if both set.
  DateTime? get expectedEndOfLife {
    final purchase = purchaseDate;
    final years = expectedLifespanYears;
    if (purchase == null || years == null || years <= 0) return null;
    return DateTime(purchase.year + years, purchase.month, purchase.day);
  }

  /// Header title preferring "Brand Name" when brand is set.
  String get displayTitle {
    final brandName = brand?.trim();
    if (brandName == null || brandName.isEmpty) return name;
    if (name.toLowerCase().startsWith(brandName.toLowerCase())) return name;
    return '$brandName $name';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'brand': brand,
      'model': model,
      'serialNumber': serialNumber,
      'location': location,
      'purchaseDate': purchaseDate?.toIso8601String(),
      'purchasePrice': purchasePrice,
      'warrantyStartDate': warrantyStartDate?.toIso8601String(),
      'warrantyExpiryDate': warrantyExpiryDate?.toIso8601String(),
      'warrantyProvider': warrantyProvider,
      'warrantyNotes': warrantyNotes,
      'expectedLifespanYears': expectedLifespanYears,
      'imagePath': imagePath,
      'notes': notes,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Asset.fromJson(Map<String, dynamic> json) {
    return Asset(
      id: json['id'] as String,
      name: json['name'] as String,
      category: AssetCategory.normalize(json['category'] as String),
      brand: json['brand'] as String?,
      model: json['model'] as String?,
      serialNumber: json['serialNumber'] as String?,
      location: json['location'] as String?,
      purchaseDate: _parseDate(json['purchaseDate']),
      purchasePrice: (json['purchasePrice'] as num?)?.toDouble(),
      warrantyStartDate: _parseDate(json['warrantyStartDate']),
      warrantyExpiryDate: _parseDate(json['warrantyExpiryDate']),
      warrantyProvider: json['warrantyProvider'] as String?,
      warrantyNotes: json['warrantyNotes'] as String?,
      expectedLifespanYears: json['expectedLifespanYears'] as int?,
      imagePath: json['imagePath'] as String?,
      notes: json['notes'] as String?,
      status: AssetStatusX.fromStorage(json['status'] as String?),
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
    );
  }

  String encodeJson() => jsonEncode(toJson());

  factory Asset.decodeJson(String source) =>
      Asset.fromJson(jsonDecode(source) as Map<String, dynamic>);

  Asset copyWith({
    String? id,
    String? name,
    String? category,
    String? brand,
    String? model,
    String? serialNumber,
    String? location,
    DateTime? purchaseDate,
    double? purchasePrice,
    DateTime? warrantyStartDate,
    DateTime? warrantyExpiryDate,
    String? warrantyProvider,
    String? warrantyNotes,
    int? expectedLifespanYears,
    String? imagePath,
    String? notes,
    AssetStatus? status,
    DateTime? createdAt,
  }) {
    return Asset(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      serialNumber: serialNumber ?? this.serialNumber,
      location: location ?? this.location,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      warrantyStartDate: warrantyStartDate ?? this.warrantyStartDate,
      warrantyExpiryDate: warrantyExpiryDate ?? this.warrantyExpiryDate,
      warrantyProvider: warrantyProvider ?? this.warrantyProvider,
      warrantyNotes: warrantyNotes ?? this.warrantyNotes,
      expectedLifespanYears:
          expectedLifespanYears ?? this.expectedLifespanYears,
      imagePath: imagePath ?? this.imagePath,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Asset && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Asset(id: $id, name: $name, category: $category)';
}

DateTime? _parseDate(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
  return null;
}
