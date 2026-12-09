import 'package:flutter/material.dart';

import '../../core/constants/ui_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../screens/settings/privacy_screen.dart';

/// Dashboard greeting: attention-first framing.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppDateUtils.greeting(),
          style: theme.textTheme.titleMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'My Home',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Know what your home needs before it becomes an expensive problem.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        ActionChip(
          avatar: Icon(Icons.lock_outline, size: 16, color: colors.primary),
          label: const Text('Stored on this device'),
          tooltip: 'How your data is stored',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()),
          ),
        ),
        const SizedBox(height: UiConstants.itemGap / 2),
      ],
    );
  }
}
