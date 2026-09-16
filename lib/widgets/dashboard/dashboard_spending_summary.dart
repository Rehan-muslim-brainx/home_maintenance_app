import 'package:flutter/material.dart';

import '../../core/utils/currency_utils.dart';
import '../../models/spending_summary.dart';
import '../common/app_card.dart';

/// Compact month / year spend strip for the home dashboard.
class DashboardSpendingSummary extends StatelessWidget {
  const DashboardSpendingSummary({
    super.key,
    required this.summary,
    this.onTap,
  });

  final SpendingSummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.primaryContainer.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.payments_outlined,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Spending',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  summary.hasAnySpend
                      ? 'Month ${CurrencyUtils.format(summary.currentMonth)}'
                          ' · Year ${CurrencyUtils.format(summary.currentYear)}'
                      : 'No costs logged yet',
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
