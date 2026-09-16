import 'package:flutter_test/flutter_test.dart';
import 'package:home_maintenance_app/core/utils/warranty_utils.dart';
import 'package:home_maintenance_app/models/asset.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/asset_status.dart';

void main() {
  group('WarrantyUtils.statusFor', () {
    test('returns none when expiry is missing', () {
      expect(WarrantyUtils.statusFor(expiryDate: null), WarrantyStatus.none);
    });

    test('returns expired when past expiry', () {
      final expiry = DateTime.now().subtract(const Duration(days: 2));
      expect(
        WarrantyUtils.statusFor(expiryDate: expiry),
        WarrantyStatus.expired,
      );
    });

    test('returns expiringSoon within window', () {
      final expiry = DateTime.now().add(const Duration(days: 10));
      expect(
        WarrantyUtils.statusFor(expiryDate: expiry),
        WarrantyStatus.expiringSoon,
      );
    });

    test('returns active beyond window', () {
      final expiry = DateTime.now().add(const Duration(days: 90));
      expect(
        WarrantyUtils.statusFor(expiryDate: expiry),
        WarrantyStatus.active,
      );
    });
  });

  group('Asset warranty helpers', () {
    test('effectiveWarrantyStart prefers start over purchase', () {
      final asset = Asset(
        id: '1',
        name: 'Fridge',
        category: AssetCategory.appliance.value,
        purchaseDate: DateTime(2024, 1, 1),
        warrantyStartDate: DateTime(2024, 6, 1),
        warrantyExpiryDate: DateTime(2026, 6, 1),
        status: AssetStatus.active,
        createdAt: DateTime(2024, 1, 1),
      );
      expect(asset.effectiveWarrantyStart, DateTime(2024, 6, 1));
      expect(asset.warrantyCountdownLabel, isNotEmpty);
    });

    test('countdown label for no warranty', () {
      final asset = Asset(
        id: '2',
        name: 'Table',
        category: AssetCategory.other.value,
        status: AssetStatus.active,
        createdAt: DateTime(2024, 1, 1),
      );
      expect(asset.warrantyStatus, WarrantyStatus.none);
      expect(asset.warrantyCountdownLabel, 'No warranty on file');
    });
  });
}
