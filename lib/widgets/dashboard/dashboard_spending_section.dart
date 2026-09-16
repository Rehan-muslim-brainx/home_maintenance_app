import 'package:flutter/material.dart';

import '../../core/constants/ui_constants.dart';
import '../../core/utils/currency_utils.dart';
import '../../models/spending_summary.dart';
import '../common/app_card.dart';

/// Month / year spend cards for the dashboard Spending section.
class DashboardSpendingSection extends StatelessWidget {
  const DashboardSpendingSection({
    super.key,
    required this.summary,
    this.onTap,
  });

  final SpendingSummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SpendCard(
            label: 'This month',
            amount: summary.currentMonth,
            icon: Icons.calendar_view_month_outlined,
            onTap: onTap,
          ),
        ),
        const SizedBox(width: UiConstants.itemGap),
        Expanded(
          child: _SpendCard(
            label: 'This year',
            amount: summary.currentYear,
            icon: Icons.calendar_today_outlined,
            onTap: onTap,
          ),
        ),
      ],
    );
  }
}

class _SpendCard extends StatelessWidget {
  const _SpendCard({
    required this.label,
    required this.amount,
    required this.icon,
    this.onTap,
  });

  final String label;
  final double amount;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colors.primary),
          const SizedBox(height: 10),
          Text(
            CurrencyUtils.format(amount),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
