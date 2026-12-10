import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';

/// Full-width gradient card with the Home Health score ring.
class HealthHero extends StatelessWidget {
  const HealthHero({
    super.key,
    required this.score,
    required this.summary,
    required this.onSeeBreakdown,
  });

  /// Overall score, 0 to 100.
  final int score;

  /// One-line summary from real counts.
  final String summary;

  /// Opens the full Home Health breakdown.
  final VoidCallback onSeeBreakdown;

  @override
  Widget build(BuildContext context) {
    final band = HealthBandX.forScore(score);
    final theme = Theme.of(context);

    return _HeroShell(
      colors: band.gradient,
      onTap: onSeeBreakdown,
      semanticsLabel: 'See Home Health breakdown',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Semantics(
            label: 'Home Health score $score out of 100, ${band.label}',
            child: ExcludeSemantics(child: _AnimatedScoreRing(score: score)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  band.label,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summary,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          'See breakdown',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.white),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// New-user hero: same card in brand color, inviting Home setup.
class NewHomeHero extends StatelessWidget {
  const NewHomeHero({super.key, required this.onStartSetup});

  final VoidCallback onStartSetup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _HeroShell(
      colors: AppPalette.heroBrand,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.home_outlined, color: Colors.white, size: 32),
          const SizedBox(height: 12),
          Text(
            "Let's set up your home",
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tell us what your home has and we will build your maintenance plan.',
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppPalette.heroBrand.first,
              minimumSize: const Size(48, 48),
            ),
            onPressed: onStartSetup,
            child: const Text('Start home setup'),
          ),
        ],
      ),
    );
  }
}

class _HeroShell extends StatelessWidget {
  const _HeroShell({
    required this.colors,
    required this.child,
    this.onTap,
    this.semanticsLabel,
  });

  final List<Color> colors;
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppPalette.cardRadius);
    return Semantics(
      button: onTap != null,
      hint: semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppPalette.cardShadow,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(20), child: child),
          ),
        ),
      ),
    );
  }
}

/// Ring that animates from 0 to [score] in about 600 ms on first build.
/// Shows the final value at once when animations are disabled.
class _AnimatedScoreRing extends StatelessWidget {
  const _AnimatedScoreRing({required this.score});

  final int score;

  static const double _size = 88;

  @override
  Widget build(BuildContext context) {
    final target = score.clamp(0, 100).toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      return _ring(context, target);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => _ring(context, value),
    );
  }

  Widget _ring(BuildContext context, double value) {
    return SizedBox(
      width: _size,
      height: _size,
      child: CustomPaint(
        painter: _ScoreRingPainter(value / 100),
        child: Center(
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                '${value.round()}',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter(this.fraction);

  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final arc = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, track);
    if (fraction > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * fraction.clamp(0.0, 1.0),
        false,
        arc,
      );
    }
  }

  @override
  bool shouldRepaint(_ScoreRingPainter oldDelegate) =>
      oldDelegate.fraction != fraction;
}
