import 'date_utils.dart';

/// Warranty state for asset inventory and reminders.
enum WarrantyStatus {
  active,
  expiringSoon,
  expired,
  none,
}

extension WarrantyStatusX on WarrantyStatus {
  String get label => switch (this) {
        WarrantyStatus.active => 'Active',
        WarrantyStatus.expiringSoon => 'Expiring Soon',
        WarrantyStatus.expired => 'Expired',
        WarrantyStatus.none => 'No Warranty',
      };
}

/// Shared warranty calculations (expiry window defaults to 30 days).
class WarrantyUtils {
  WarrantyUtils._();

  static const int expiringSoonDays = 30;

  static WarrantyStatus statusFor({
    DateTime? expiryDate,
    int expiringSoonDays = expiringSoonDays,
  }) {
    if (expiryDate == null) return WarrantyStatus.none;
    final days = AppDateUtils.daysUntil(expiryDate);
    if (days < 0) return WarrantyStatus.expired;
    if (days <= expiringSoonDays) return WarrantyStatus.expiringSoon;
    return WarrantyStatus.active;
  }

  /// Days until expiry. Null when no warranty date. Negative = expired.
  static int? daysRemaining(DateTime? expiryDate) {
    if (expiryDate == null) return null;
    return AppDateUtils.daysUntil(expiryDate);
  }

  static String countdownLabel(DateTime? expiryDate) {
    final days = daysRemaining(expiryDate);
    if (days == null) return 'No warranty on file';
    if (days < 0) {
      final n = days.abs();
      return 'Expired $n day${n == 1 ? '' : 's'} ago';
    }
    if (days == 0) return 'Expires today';
    if (days == 1) return '1 day remaining';
    return '$days days remaining';
  }
}
