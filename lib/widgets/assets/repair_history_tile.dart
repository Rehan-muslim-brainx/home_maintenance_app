import 'package:flutter/material.dart';

import '../../core/utils/currency_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../models/repair_record.dart';
import '../../models/repair_status.dart';
import '../common/app_card.dart';
import '../common/info_row.dart';
import '../common/status_chip.dart';

/// Card summarizing a repair in asset history.
class RepairHistoryTile extends StatelessWidget {
  const RepairHistoryTile({
    super.key,
    required this.repair,
    this.onTap,
  });

  final RepairRecord repair;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final provider = repair.serviceProvider?.trim();
    final notes = repair.notes?.trim();

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  repair.issue,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: repair.status.label,
                status: switch (repair.status) {
                  RepairStatus.reported => ChipStatus.warning,
                  RepairStatus.inProgress => ChipStatus.warning,
                  RepairStatus.completed => ChipStatus.ok,
                },
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          InfoRow(
            icon: Icons.event_outlined,
            label: 'Reported',
            value: AppDateUtils.formatDate(repair.reportedDate),
          ),
          InfoRow(
            icon: Icons.attach_money,
            label: 'Cost',
            value: CurrencyUtils.format(repair.cost),
          ),
          InfoRow(
            icon: Icons.engineering_outlined,
            label: 'Provider',
            value: (provider == null || provider.isEmpty) ? '—' : provider,
          ),
          if (notes != null && notes.isNotEmpty)
            InfoRow(
              icon: Icons.notes_outlined,
              label: 'Notes',
              value: notes,
            ),
        ],
      ),
    );
  }
}
