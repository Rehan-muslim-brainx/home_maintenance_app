import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../services/home_health_actions.dart';
import 'pulse_card.dart';

/// "Focus now": the top Home Health actions as color-barred rows.
///
/// Shows at most [visibleRows]; "See all (n)" opens the full list
/// (already capped by [HomeHealthActions.maxRows]) in a bottom sheet.
class FocusNow extends StatelessWidget {
  const FocusNow({
    super.key,
    required this.actions,
    required this.onActionTap,
  });

  static const int visibleRows = 3;

  final List<HealthAction> actions;
  final ValueChanged<HealthAction> onActionTap;

  static StatTone? toneFor(HealthActionKind kind) => switch (kind) {
        HealthActionKind.overdueTask ||
        HealthActionKind.overdueMaintenance =>
          AppPalette.overdue,
        HealthActionKind.taskDueSoon => AppPalette.dueThisWeek,
        HealthActionKind.warrantyExpiring => AppPalette.warranties,
        HealthActionKind.activeRepair => AppPalette.repairs,
        // Setup nudges use the brand primary.
        HealthActionKind.buildPlan || HealthActionKind.viewPlan => null,
      };

  static IconData iconFor(HealthActionKind kind) => switch (kind) {
        HealthActionKind.overdueTask => Icons.warning_amber_rounded,
        HealthActionKind.overdueMaintenance => Icons.build_outlined,
        HealthActionKind.taskDueSoon => Icons.event_outlined,
        HealthActionKind.warrantyExpiring => Icons.verified_outlined,
        HealthActionKind.activeRepair => Icons.handyman_outlined,
        HealthActionKind.buildPlan => Icons.home_outlined,
        HealthActionKind.viewPlan => Icons.event_note_outlined,
      };

  void _showAll(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppPalette.pageBackground,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppPalette.pagePadding,
            0,
            AppPalette.pagePadding,
            AppPalette.pagePadding,
          ),
          children: [
            const PulseSectionTitle('Focus now'),
            for (final action in actions) ...[
              _FocusRow(
                action: action,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onActionTap(action);
                },
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hidden = actions.length > visibleRows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PulseSectionTitle(
          'Focus now',
          trailing: hidden
              ? TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => _showAll(context),
                  child: Text('See all (${actions.length})'),
                )
              : null,
        ),
        if (actions.isEmpty)
          const _AllClearCard()
        else
          for (final (i, action) in actions.take(visibleRows).indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            _FocusRow(action: action, onTap: () => onActionTap(action)),
          ],
      ],
    );
  }
}

class _FocusRow extends StatelessWidget {
  const _FocusRow({required this.action, required this.onTap});

  final HealthAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = FocusNow.toneFor(action.kind);
    final barColor = tone?.accent ?? theme.colorScheme.primary;
    final iconColor = tone?.ink ?? theme.colorScheme.primary;

    return PulseCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: barColor),
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                  child: Row(
                    children: [
                      Icon(FocusNow.iconFor(action.kind), color: iconColor),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          action.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: AppPalette.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: AppPalette.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllClearCard extends StatelessWidget {
  const _AllClearCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PulseCard(
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: AppPalette.heroHealthy.first),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nothing needs attention',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppPalette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'No overdue tasks, expiring warranties or open repairs.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppPalette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
