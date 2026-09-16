/// A single actionable suggestion derived from home health scoring.
class HomeHealthRecommendation {
  const HomeHealthRecommendation({
    required this.message,
    required this.priority,
    this.assetId,
    this.detailId,
  });

  final String message;

  /// Lower = show first.
  final int priority;

  final String? assetId;
  final String? detailId;
}

/// Result of [HomeHealthScoreService.calculate].
///
/// [overall] is 0–100. Area fields are 0–100 component scores (not weights).
class HomeHealthScore {
  const HomeHealthScore({
    required this.overall,
    required this.maintenancePercent,
    required this.tasksPercent,
    required this.repairsPercent,
    required this.warrantyPercent,
    required this.informationPercent,
    required this.recommendations,
    this.previousOverall,
    this.changeExplanation,
  });

  const HomeHealthScore.empty()
      : overall = 100,
        maintenancePercent = 100,
        tasksPercent = 100,
        repairsPercent = 100,
        warrantyPercent = 100,
        informationPercent = 100,
        recommendations = const [],
        previousOverall = null,
        changeExplanation = null;

  /// Weighted home health score, 0–100.
  final int overall;

  final int maintenancePercent;
  final int tasksPercent;
  final int repairsPercent;
  final int warrantyPercent;
  final int informationPercent;

  final List<HomeHealthRecommendation> recommendations;

  /// Prior overall when available (for change explanation).
  final int? previousOverall;

  /// Human-readable reason the score moved, if it changed.
  final String? changeExplanation;

  int? get scoreDelta {
    final previous = previousOverall;
    if (previous == null) return null;
    return overall - previous;
  }

  bool get hasMeaningfulData => recommendations.isNotEmpty || overall < 100;

  HomeHealthScore withPrevious(int? previous) {
    if (previous == null || previous == overall) {
      return HomeHealthScore(
        overall: overall,
        maintenancePercent: maintenancePercent,
        tasksPercent: tasksPercent,
        repairsPercent: repairsPercent,
        warrantyPercent: warrantyPercent,
        informationPercent: informationPercent,
        recommendations: recommendations,
        previousOverall: previous,
        changeExplanation: null,
      );
    }

    final delta = overall - previous;
    final direction = delta > 0 ? 'improved' : 'dropped';
    final points = delta.abs();
    final top = recommendations.isEmpty
        ? 'Review the areas below for details.'
        : recommendations.first.message;

    return HomeHealthScore(
      overall: overall,
      maintenancePercent: maintenancePercent,
      tasksPercent: tasksPercent,
      repairsPercent: repairsPercent,
      warrantyPercent: warrantyPercent,
      informationPercent: informationPercent,
      recommendations: recommendations,
      previousOverall: previous,
      changeExplanation: delta > 0
          ? 'Score $direction by $points — progress on: $top'
          : 'Score $direction by $points — $top',
    );
  }
}
