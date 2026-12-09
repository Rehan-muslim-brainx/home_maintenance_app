import 'home_system_type.dart';
import 'home_type.dart';

/// Season in which a template is best done.
enum MaintenanceSeason {
  /// Spring.
  spring,

  /// Summer.
  summer,

  /// Autumn / fall.
  autumn,

  /// Winter.
  winter,

  /// No seasonal preference.
  anytime,
}

/// Display helpers for [MaintenanceSeason].
extension MaintenanceSeasonX on MaintenanceSeason {
  /// Human-readable label for UI.
  String get label => switch (this) {
        MaintenanceSeason.spring => 'Spring',
        MaintenanceSeason.summer => 'Summer',
        MaintenanceSeason.autumn => 'Autumn',
        MaintenanceSeason.winter => 'Winter',
        MaintenanceSeason.anytime => 'Anytime',
      };

  /// Calendar months (1 = January … 12 = December) covered by this season.
  ///
  /// Uses meteorological seasons. Northern hemisphere: spring = Mar–May,
  /// summer = Jun–Aug, autumn = Sep–Nov, winter = Dec–Feb. When
  /// [southernHemisphere] is true each season is shifted by six months
  /// (spring = Sep–Nov, and so on). [MaintenanceSeason.anytime] returns all
  /// twelve months. Purely computed: no location lookup, no network.
  List<int> months({bool southernHemisphere = false}) {
    final northern = switch (this) {
      MaintenanceSeason.spring => const [3, 4, 5],
      MaintenanceSeason.summer => const [6, 7, 8],
      MaintenanceSeason.autumn => const [9, 10, 11],
      MaintenanceSeason.winter => const [12, 1, 2],
      MaintenanceSeason.anytime => const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
    };
    if (!southernHemisphere || this == MaintenanceSeason.anytime) {
      return northern;
    }
    return [for (final m in northern) ((m + 5) % 12) + 1];
  }
}

/// How important a template is. Lower [rank] sorts first.
enum TemplatePriority {
  /// Safety-related or prevents costly damage.
  high,

  /// Extends equipment life or efficiency.
  medium,

  /// Nice to do; low risk if delayed.
  low,
}

/// Display and sort helpers for [TemplatePriority].
extension TemplatePriorityX on TemplatePriority {
  /// Human-readable label for UI.
  String get label => switch (this) {
        TemplatePriority.high => 'High',
        TemplatePriority.medium => 'Medium',
        TemplatePriority.low => 'Low',
      };

  /// Sort rank: high = 0, medium = 1, low = 2.
  int get rank => index;
}

/// An immutable, built-in maintenance recommendation for one home system.
///
/// Templates live in code (see `MaintenanceTemplateCatalog`) and are never
/// persisted, so they add nothing to Hive. [id] is stable across app
/// versions so later features can reference a template safely.
class MaintenanceTemplate {
  /// Creates a template. All catalog entries are `const`.
  const MaintenanceTemplate({
    required this.id,
    required this.systemType,
    required this.title,
    required this.shortDescription,
    required this.frequencyMonths,
    this.season = MaintenanceSeason.anytime,
    required this.priority,
    this.applicableHomeTypes = const [],
    this.isProfessionalRecommended = false,
    this.estimatedMinutes,
  });

  /// Stable, unique identifier. Never rename once shipped.
  final String id;

  /// The system this template belongs to.
  final HomeSystemType systemType;

  /// Short action title, e.g. "Clean or replace air filters".
  final String title;

  /// One-sentence explanation of what to do and why.
  final String shortDescription;

  /// Repeat interval in whole months (1 = monthly, 12 = yearly).
  ///
  /// Seasonal tasks are expressed as `frequencyMonths: 12` together with a
  /// [season] other than [MaintenanceSeason.anytime].
  final int frequencyMonths;

  /// Best season to do it, or [MaintenanceSeason.anytime].
  final MaintenanceSeason season;

  /// Importance used for sorting and later highlighting.
  final TemplatePriority priority;

  /// Home types this applies to. Empty means all home types.
  final List<HomeType> applicableHomeTypes;

  /// True when a qualified professional should normally do this.
  final bool isProfessionalRecommended;

  /// Rough DIY time in minutes, or null when not meaningful (e.g. pro jobs).
  final int? estimatedMinutes;

  /// True when this template is seasonal.
  bool get isSeasonal => season != MaintenanceSeason.anytime;

  /// True when this template applies to [homeType] (or to all home types).
  bool appliesTo(HomeType homeType) =>
      applicableHomeTypes.isEmpty || applicableHomeTypes.contains(homeType);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MaintenanceTemplate && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'MaintenanceTemplate($id)';
}
