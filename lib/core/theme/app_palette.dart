import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Score band for the Health Hero gradient.
enum HealthBand {
  /// Score 80 to 100.
  healthy,

  /// Score 60 to 79.
  fair,

  /// Score below 60.
  needsCare,
}

/// Display helpers for [HealthBand].
extension HealthBandX on HealthBand {
  /// Band for a 0 to 100 score.
  static HealthBand forScore(int score) {
    if (score >= 80) return HealthBand.healthy;
    if (score >= 60) return HealthBand.fair;
    return HealthBand.needsCare;
  }

  /// Short label shown on the hero.
  String get label => switch (this) {
        HealthBand.healthy => 'Healthy',
        HealthBand.fair => 'Fair',
        HealthBand.needsCare => 'Needs care',
      };

  /// Hero gradient (white text passes 4.5:1 on both stops).
  List<Color> get gradient => switch (this) {
        HealthBand.healthy => AppPalette.heroHealthy,
        HealthBand.fair => AppPalette.heroFair,
        HealthBand.needsCare => AppPalette.heroNeedsCare,
      };
}

/// Colors for one tinted stat tile / item type.
class StatTone {
  /// Creates a tone.
  const StatTone({
    required this.background,
    required this.accent,
    required this.ink,
  });

  /// Pastel tile background.
  final Color background;

  /// Spec accent, used for color bars on white cards.
  final Color accent;

  /// Icon and number color on [background]; at least 4.5:1 against it.
  final Color ink;
}

/// Dashboard ("Home Pulse") design tokens. Widgets use these instead of hex.
///
/// The brand primary stays [AppTheme.seedColor]; these are surfaces and
/// accents for the dashboard only. Contrast was checked (WCAG 2.1):
/// [textSecondary] is #5F6F87 rather than #64748B, which measured 4.45:1 on
/// [pageBackground]. Tile [StatTone.ink] colors are one shade deeper than
/// the accents where the accent fell below 4.5:1 on its pastel background.
class AppPalette {
  AppPalette._();

  // ── Surfaces ────────────────────────────────────────────────────────────
  static const Color pageBackground = Color(0xFFF6F7FB);
  static const Color card = Color(0xFFFFFFFF);
  static const double cardRadius = 20;
  static const double pagePadding = 16;
  static const double cardGap = 12;
  static const double sectionGap = 24;
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0F000000), // black at 6%
      offset: Offset(0, 8),
      blurRadius: 24,
    ),
  ];

  // ── Text ────────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF0F172A);

  /// Adjusted from #64748B for 4.5:1 on [pageBackground].
  static const Color textSecondary = Color(0xFF5F6F87);

  // ── Health Hero ─────────────────────────────────────────────────────────
  static const List<Color> heroHealthy = [Color(0xFF047857), Color(0xFF0F766E)];
  static const List<Color> heroFair = [Color(0xFFB45309), Color(0xFFC2410C)];
  static const List<Color> heroNeedsCare = [
    Color(0xFFBE123C),
    Color(0xFF9F1239),
  ];

  /// New-user hero in brand color.
  static const List<Color> heroBrand = [AppTheme.seedColor, Color(0xFF174F4F)];

  // ── Stat tiles / item types ─────────────────────────────────────────────
  static const StatTone overdue = StatTone(
    background: Color(0xFFFFE4E6),
    accent: Color(0xFFE11D48),
    ink: Color(0xFFBE123C),
  );
  static const StatTone dueThisWeek = StatTone(
    background: Color(0xFFFEF3C7),
    accent: Color(0xFFD97706),
    ink: Color(0xFFB45309),
  );
  static const StatTone warranties = StatTone(
    background: Color(0xFFE0F2FE),
    accent: Color(0xFF0284C7),
    ink: Color(0xFF0369A1),
  );
  static const StatTone repairs = StatTone(
    background: Color(0xFFEDE9FE),
    accent: Color(0xFF7C3AED),
    ink: Color(0xFF7C3AED),
  );

  // ── Chips ───────────────────────────────────────────────────────────────
  static const Color chipBackground = Color(0xFFEEF2F7);
  static const Color chipText = Color(0xFF334155);
}
