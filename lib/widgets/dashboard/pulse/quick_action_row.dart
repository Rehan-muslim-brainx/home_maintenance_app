import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';

/// One row of four circular quick actions with labels underneath.
class QuickActionRow extends StatelessWidget {
  const QuickActionRow({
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _QuickAction(
            icon: Icons.add_box_outlined,
            label: 'Add asset',
            onTap: onAddAsset,
          ),
        ),
        Expanded(
          child: _QuickAction(
            icon: Icons.build_outlined,
            label: 'Log maintenance',
            onTap: onLogMaintenance,
          ),
        ),
        Expanded(
          child: _QuickAction(
            icon: Icons.handyman_outlined,
            label: 'Add repair',
            onTap: onAddRepair,
          ),
        ),
        Expanded(
          child: _QuickAction(
            icon: Icons.checklist_outlined,
            label: 'Add home task',
            onTap: onAddHomeTask,
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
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
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppPalette.card,
                  shape: BoxShape.circle,
                  boxShadow: AppPalette.cardShadow,
                ),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Icon(icon, color: theme.colorScheme.primary),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppPalette.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
