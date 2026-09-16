import 'package:flutter/material.dart';

import '../../core/utils/date_utils.dart';
import '../../models/maintenance_status.dart';
import '../../models/upcoming_maintenance_item.dart';
import '../common/app_card.dart';
import '../common/status_chip.dart';

/// Card for a single upcoming / recent maintenance item on the dashboard.
class UpcomingMaintenanceCard extends StatelessWidget {
  const UpcomingMaintenanceCard({
    super.key,
    required this.item,
    this.onTap,
  });

  final UpcomingMaintenanceItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final dueLabel = item.status == MaintenanceStatus.completed
        ? AppDateUtils.formatDate(item.dueDate)
        : AppDateUtils.relativeLabel(item.dueDate);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.displayTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              StatusChip(
                label: item.status.label,
                status: _chipStatus(item.status),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DetailRow(
            label: 'Maintenance',
            value: item.maintenanceType,
            icon: Icons.build_outlined,
            colors: colors,
            theme: theme,
          ),
          const SizedBox(height: 8),
          _DetailRow(
            label: item.status == MaintenanceStatus.completed ? 'Completed' : 'Due',
            value: dueLabel,
            icon: Icons.event_outlined,
            colors: colors,
            theme: theme,
          ),
        ],
      ),
    );
  }

  ChipStatus _chipStatus(MaintenanceStatus status) => switch (status) {
        MaintenanceStatus.overdue => ChipStatus.danger,
        MaintenanceStatus.dueSoon => ChipStatus.warning,
        MaintenanceStatus.completed => ChipStatus.ok,
      };
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.colors,
    required this.theme,
  });

  final String label;
  final String value;
  final IconData icon;
  final ColorScheme colors;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: colors.onSurfaceVariant),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
