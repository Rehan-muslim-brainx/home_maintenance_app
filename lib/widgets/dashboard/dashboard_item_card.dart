import 'package:flutter/material.dart';

import '../../models/dashboard_item.dart';
import '../common/app_card.dart';
import '../common/status_chip.dart';

/// Tappable attention / upcoming row on the home dashboard.
class DashboardItemCard extends StatelessWidget {
  const DashboardItemCard({
    super.key,
    required this.item,
    this.onTap,
  });

  final DashboardItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final urgent = item.kind.isUrgent;
    final chip = _chipFor(item.kind);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (urgent ? colors.errorContainer : colors.primaryContainer)
                  .withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _iconFor(item.kind),
              size: 20,
              color: urgent
                  ? colors.onErrorContainer
                  : colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusChip(label: chip.$1, status: chip.$2),
                    Text(
                      item.relativeDateLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: urgent ? FontWeight.w700 : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }

  IconData _iconFor(DashboardItemKind kind) => switch (kind) {
        DashboardItemKind.overdueMaintenance ||
        DashboardItemKind.upcomingMaintenance =>
          Icons.build_outlined,
        DashboardItemKind.overdueTask || DashboardItemKind.upcomingTask =>
          Icons.checklist_outlined,
        DashboardItemKind.activeRepair => Icons.handyman_outlined,
        DashboardItemKind.warrantyExpiring ||
        DashboardItemKind.upcomingWarranty =>
          Icons.verified_outlined,
      };

  (String, ChipStatus) _chipFor(DashboardItemKind kind) => switch (kind) {
        DashboardItemKind.overdueMaintenance ||
        DashboardItemKind.overdueTask =>
          ('Overdue', ChipStatus.danger),
        DashboardItemKind.activeRepair => ('Active', ChipStatus.warning),
        DashboardItemKind.warrantyExpiring => ('Expiring', ChipStatus.warning),
        DashboardItemKind.upcomingMaintenance ||
        DashboardItemKind.upcomingTask =>
          ('Due Soon', ChipStatus.warning),
        DashboardItemKind.upcomingWarranty => ('Warranty', ChipStatus.neutral),
      };
}
