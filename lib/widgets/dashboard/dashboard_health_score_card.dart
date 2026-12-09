import 'package:flutter/material.dart';

import '../../core/constants/ui_constants.dart';
import '../../models/home_health_score.dart';
import '../common/app_card.dart';

/// Home Health score card with area breakdown and recommendations.
class DashboardHealthScoreCard extends StatelessWidget {
  const DashboardHealthScoreCard({
    super.key,
    required this.score,
    this.onRecommendationTap,
    this.onTap,
    this.compact = false,
    this.rangeLabel,
    this.summary,
  });

  final HomeHealthScore score;
  final void Function(HomeHealthRecommendation recommendation)?
      onRecommendationTap;

  /// Makes the whole card tappable (used by the dashboard hero).
  final VoidCallback? onTap;

  /// Hero mode: score, [rangeLabel] and [summary] only, without the area
  /// breakdown and recommendations. Default false keeps the full card.
  final bool compact;

  /// Plain label for the score range (e.g. "In good shape"). Optional.
  final String? rangeLabel;

  /// One-line summary built from real counts. Optional.
  final String? summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tone = _toneFor(score.overall, colors);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Home Health',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (rangeLabel != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        rangeLabel!,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    if (summary != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        summary!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (!compact) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Based on maintenance, tasks, repairs, warranties, and records.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: tone.background,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${score.overall}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tone.foreground,
                        height: 1,
                      ),
                    ),
                    Text(
                      '/ 100',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tone.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (score.changeExplanation != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                score.changeExplanation!,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (!compact) ...[
          const SizedBox(height: 16),
          _AreaRow(label: 'Maintenance', percent: score.maintenancePercent),
          _AreaRow(label: 'Tasks', percent: score.tasksPercent),
          _AreaRow(label: 'Repairs', percent: score.repairsPercent),
          _AreaRow(label: 'Warranty', percent: score.warrantyPercent),
          _AreaRow(label: 'Information', percent: score.informationPercent),
          ],
          if (!compact && score.recommendations.isNotEmpty) ...[
            const SizedBox(height: UiConstants.sectionGap),
            Text(
              'Recommended next steps',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ...score.recommendations.map(
              (rec) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onRecommendationTap == null
                      ? null
                      : () => onRecommendationTap!(rec),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.arrow_right_alt_rounded,
                        size: 18,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          rec.message,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  ({Color background, Color foreground}) _toneFor(
    int overall,
    ColorScheme colors,
  ) {
    if (overall >= 80) {
      return (
        background: colors.secondaryContainer,
        foreground: colors.onSecondaryContainer,
      );
    }
    if (overall >= 55) {
      return (
        background: colors.tertiaryContainer,
        foreground: colors.onTertiaryContainer,
      );
    }
    return (
      background: colors.errorContainer,
      foreground: colors.onErrorContainer,
    );
  }
}

class _AreaRow extends StatelessWidget {
  const _AreaRow({required this.label, required this.percent});

  final String label;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final value = (percent.clamp(0, 100)) / 100;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 8,
              backgroundColor: colors.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}
