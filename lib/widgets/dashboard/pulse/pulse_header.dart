import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utils/date_utils.dart';
import '../../../screens/settings/privacy_screen.dart';

/// Compact dashboard header: greeting, subtitle line, storage chip. No card.
class PulseHeader extends StatelessWidget {
  const PulseHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppDateUtils.greeting(),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: AppPalette.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Know what your home needs before it becomes an expensive problem.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppPalette.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        ActionChip(
          avatar: const Icon(
            Icons.lock_outline,
            size: 16,
            color: AppPalette.chipText,
          ),
          label: const Text('Stored on this device'),
          labelStyle: theme.textTheme.labelMedium?.copyWith(
            color: AppPalette.chipText,
            fontWeight: FontWeight.w600,
          ),
          backgroundColor: AppPalette.chipBackground,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          tooltip: 'How your data is stored',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()),
          ),
        ),
      ],
    );
  }
}
