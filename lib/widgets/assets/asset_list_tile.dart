import 'package:flutter/material.dart';

import '../../models/asset.dart';
import '../../models/asset_maintenance_status.dart';
import '../../models/asset_status.dart';
import '../common/app_card.dart';
import '../common/status_chip.dart';
import 'asset_thumbnail.dart';

/// Inventory card for a single home asset with warranty + maintenance summary.
class AssetListTile extends StatelessWidget {
  const AssetListTile({
    super.key,
    required this.asset,
    required this.maintenanceStatus,
    this.displayStatus,
    this.onTap,
  });

  final Asset asset;
  final AssetMaintenanceStatus maintenanceStatus;

  /// When set, overrides [asset.status] for the status chip (e.g. active repair).
  final AssetStatus? displayStatus;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = displayStatus ?? asset.status;

    final metaParts = <String>[
      asset.category,
      if (asset.location != null && asset.location!.trim().isNotEmpty)
        asset.location!.trim(),
    ];

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AssetThumbnail(imagePath: asset.imagePath, size: 64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        asset.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusChip(
                      label: status.label,
                      status: _assetStatusChip(status),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  metaParts.join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusChip(
                      label: 'Warranty: ${asset.warrantyStatus.label}',
                      status: switch (asset.warrantyStatus) {
                        WarrantyStatus.active => ChipStatus.ok,
                        WarrantyStatus.expiringSoon => ChipStatus.warning,
                        WarrantyStatus.expired => ChipStatus.danger,
                        WarrantyStatus.none => ChipStatus.neutral,
                      },
                    ),
                    StatusChip(
                      label: maintenanceStatus.label,
                      status: switch (maintenanceStatus) {
                        AssetMaintenanceStatus.overdue => ChipStatus.danger,
                        AssetMaintenanceStatus.dueToday => ChipStatus.warning,
                        AssetMaintenanceStatus.dueSoon => ChipStatus.warning,
                        AssetMaintenanceStatus.upToDate => ChipStatus.ok,
                        AssetMaintenanceStatus.none => ChipStatus.neutral,
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Icon(
              Icons.chevron_right_rounded,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  static ChipStatus _assetStatusChip(AssetStatus status) => switch (status) {
        AssetStatus.active => ChipStatus.ok,
        AssetStatus.needsRepair => ChipStatus.warning,
        AssetStatus.replaced => ChipStatus.neutral,
      };
}
