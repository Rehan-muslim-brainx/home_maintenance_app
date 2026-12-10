import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';

/// One tile in the [StatStrip].
class StatTileData {
  const StatTileData({
    required this.icon,
    required this.count,
    required this.label,
    required this.tone,
    required this.onTap,
  });

  final IconData icon;
  final int count;
  final String label;
  final StatTone tone;
  final VoidCallback onTap;
}

/// 2x2 grid of tinted count tiles.
class StatStrip extends StatelessWidget {
  const StatStrip({super.key, required this.tiles})
      : assert(tiles.length == 4);

  final List<StatTileData> tiles;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _row(tiles[0], tiles[1]),
        const SizedBox(height: AppPalette.cardGap),
        _row(tiles[2], tiles[3]),
      ],
    );
  }

  Widget _row(StatTileData a, StatTileData b) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _StatTile(data: a)),
          const SizedBox(width: AppPalette.cardGap),
          Expanded(child: _StatTile(data: b)),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.data});

  final StatTileData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = data.tone;
    final radius = BorderRadius.circular(AppPalette.cardRadius);

    return Semantics(
      button: true,
      label: '${data.label}: ${data.count}',
      excludeSemantics: true,
      child: Material(
        color: tone.background,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: data.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppPalette.card.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(data.icon, size: 20, color: tone.ink),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${data.count}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: tone.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    data.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppPalette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
