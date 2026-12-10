import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../models/spending_summary.dart';
import 'pulse_card.dart';

/// Compact spending card: this month's total, with a bar showing the
/// month's share of this year's spend. No month-over-month change is shown
/// because [SpendingSummary] does not compute last month.
class SpendingSnapshot extends StatelessWidget {
  const SpendingSnapshot({
    super.key,
    required this.summary,
    required this.onTap,
  });

  final SpendingSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final month = summary.currentMonth;
    final year = summary.currentYear;
    final share = year <= 0 ? 0.0 : (month / year).clamp(0.0, 1.0);

    return Semantics(
      button: true,
      label: 'Spending this month ${CurrencyUtils.format(month)}, '
          'this year ${CurrencyUtils.format(year)}',
      excludeSemantics: true,
      child: PulseCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'This month',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppPalette.textSecondary,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppPalette.textSecondary,
                ),
              ],
            ),
            Text(
              CurrencyUtils.format(month),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: AppPalette.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: share,
                minHeight: 6,
                color: primary,
                backgroundColor: AppPalette.chipBackground,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'This year: ${CurrencyUtils.format(year)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppPalette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
