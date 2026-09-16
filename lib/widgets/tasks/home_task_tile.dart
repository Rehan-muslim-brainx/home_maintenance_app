import 'package:flutter/material.dart';

import '../../core/utils/date_utils.dart';
import '../../models/home_task.dart';
import '../../models/home_task_status.dart';
import '../common/app_card.dart';
import '../common/status_chip.dart';

/// List row for a recurring home task.
class HomeTaskTile extends StatelessWidget {
  const HomeTaskTile({
    super.key,
    required this.task,
    this.onTap,
    this.onComplete,
  });

  final HomeTask task;
  final VoidCallback? onTap;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = task.status;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (task.isActive && onComplete != null)
            IconButton(
              tooltip: 'Mark complete',
              onPressed: onComplete,
              icon: Icon(
                Icons.check_circle_outline,
                color: colors.primary,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 8, left: 8),
              child: Icon(
                task.isActive
                    ? Icons.task_alt_outlined
                    : Icons.pause_circle_outline,
                color: colors.onSurfaceVariant,
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${task.category} · ${task.frequencyLabel}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusChip(
                      label: status.label,
                      status: switch (status) {
                        HomeTaskStatus.overdue => ChipStatus.danger,
                        HomeTaskStatus.dueToday => ChipStatus.warning,
                        HomeTaskStatus.dueSoon => ChipStatus.warning,
                        HomeTaskStatus.upToDate => ChipStatus.ok,
                        HomeTaskStatus.inactive => ChipStatus.neutral,
                      },
                    ),
                    Text(
                      'Due ${AppDateUtils.formatDate(task.nextDueDate)}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
