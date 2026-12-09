import 'package:flutter/material.dart';

import '../../core/constants/ui_constants.dart';
import '../../models/home_health_score.dart';
import '../../widgets/dashboard/dashboard_health_score_card.dart';

/// Shows the full Home Health card (score, five area bars and
/// recommendations), opened from the dashboard hero.
class HomeHealthDetailScreen extends StatelessWidget {
  const HomeHealthDetailScreen({
    super.key,
    required this.score,
    this.onRecommendationTap,
  });

  final HomeHealthScore score;
  final void Function(HomeHealthRecommendation recommendation)?
      onRecommendationTap;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home Health')),
      body: ListView(
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          DashboardHealthScoreCard(
            score: score,
            onRecommendationTap: onRecommendationTap,
          ),
          const SizedBox(height: UiConstants.pageBottomPadding),
        ],
      ),
    );
  }
}
