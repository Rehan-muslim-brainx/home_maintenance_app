import 'package:flutter/material.dart';

/// Compact status chip with semantic colors.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.status,
  });

  final String label;
  final ChipStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final (bg, fg) = switch (status) {
      ChipStatus.ok => (colors.secondaryContainer, colors.onSecondaryContainer),
      ChipStatus.warning => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer
        ),
      ChipStatus.danger => (colors.errorContainer, colors.onErrorContainer),
      ChipStatus.neutral => (
          colors.surfaceContainerHighest,
          colors.onSurfaceVariant
        ),
    };

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: fg,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

enum ChipStatus { ok, warning, danger, neutral }
