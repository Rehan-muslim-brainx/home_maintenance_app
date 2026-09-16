import 'package:flutter/material.dart';

import '../../providers/home_tasks_provider.dart';
import '../common/app_card.dart';

/// Compact home-tasks strip for the dashboard.
class DashboardTasksSummary extends StatelessWidget {
  const DashboardTasksSummary({
    super.key,
    required this.provider,
    this.onTap,
  });

  final HomeTasksProvider provider;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final overdue = provider.overdueCount;
    final dueSoon = provider.dueSoonCount;
    final active = provider.allTasks.where((t) => t.isActive).length;

    final subtitle = !provider.hasLoaded
        ? 'Household checklist'
        : active == 0
            ? 'No active home tasks'
            : [
                if (overdue > 0) '$overdue overdue',
                if (dueSoon > 0) '$dueSoon due soon',
                if (overdue == 0 && dueSoon == 0) '$active active',
              ].join(' · ');

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (overdue > 0
                      ? colors.errorContainer
                      : colors.primaryContainer)
                  .withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.checklist_outlined,
              color: overdue > 0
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
                  'Home Tasks',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }
}
