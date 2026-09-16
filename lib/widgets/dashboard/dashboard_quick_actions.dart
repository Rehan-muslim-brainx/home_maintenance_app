import 'package:flutter/material.dart';

import '../../core/constants/ui_constants.dart';
import '../common/app_card.dart';

/// Compact quick-action chip/button for the dashboard.
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({
    super.key,
    required this.onAddAsset,
    required this.onLogMaintenance,
    required this.onAddRepair,
    required this.onAddHomeTask,
  });

  final VoidCallback onAddAsset;
  final VoidCallback onLogMaintenance;
  final VoidCallback onAddRepair;
  final VoidCallback onAddHomeTask;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: UiConstants.itemGap,
      runSpacing: UiConstants.itemGap,
      children: [
        _ActionButton(
          icon: Icons.add_box_outlined,
          label: 'Add asset',
          onTap: onAddAsset,
        ),
        _ActionButton(
          icon: Icons.build_outlined,
          label: 'Log maintenance',
          onTap: onLogMaintenance,
        ),
        _ActionButton(
          icon: Icons.handyman_outlined,
          label: 'Add repair',
          onTap: onAddRepair,
        ),
        _ActionButton(
          icon: Icons.checklist_outlined,
          label: 'Add home task',
          onTap: onAddHomeTask,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
