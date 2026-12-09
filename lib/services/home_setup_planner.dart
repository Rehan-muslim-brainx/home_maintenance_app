import '../models/asset.dart';
import '../models/asset_category.dart';
import '../models/home_system_type.dart';

/// Stored outcome of the home setup flow.
enum HomeSetupStatus {
  /// User finished the flow with "Create my home".
  completed,

  /// User tapped Skip.
  skipped,

  /// Detected at startup: install already had data, flow never auto-shown.
  skippedExistingUser,
}

/// Storage helpers for [HomeSetupStatus].
extension HomeSetupStatusX on HomeSetupStatus {
  /// Value written to the settings box.
  String get storageValue => switch (this) {
    HomeSetupStatus.completed => 'completed',
    HomeSetupStatus.skipped => 'skipped',
    HomeSetupStatus.skippedExistingUser => 'skipped_existing_user',
  };

  /// Parses a stored value; returns null when missing or unknown.
  static HomeSetupStatus? fromStorage(Object? raw) {
    for (final value in HomeSetupStatus.values) {
      if (value.storageValue == raw) return value;
    }
    return null;
  }
}

/// What the app should do at startup regarding home setup.
enum SetupGateDecision {
  /// Show the setup flow before the dashboard (new install).
  showSetup,

  /// Existing install with data: store "skipped_existing_user", show nothing.
  markExistingUserSkipped,

  /// Setup already decided earlier: go straight to the dashboard.
  proceed,
}

/// Result of [HomeSetupPlanner.planAssets].
class HomeSetupPlan {
  /// Creates a plan.
  const HomeSetupPlan({
    required this.toCreate,
    required this.alreadyPresent,
    required this.sameCategoryAssets,
  });

  /// Systems that need a new asset, in selection order.
  final List<HomeSystemType> toCreate;

  /// Systems skipped because an asset with the same category and default
  /// name already exists.
  final List<HomeSystemType> alreadyPresent;

  /// Existing assets in a selected system's category that are not exact
  /// duplicates. Informational only, so the user can untick a system.
  final List<Asset> sameCategoryAssets;
}

/// Pure decision logic for home setup. No Flutter or Hive imports.
class HomeSetupPlanner {
  HomeSetupPlanner._();

  /// Decides whether to show the setup flow at startup.
  ///
  /// Any stored status means the decision was already made. With no status,
  /// an install that already holds data is treated as an existing user.
  static SetupGateDecision gateDecision({
    required HomeSetupStatus? storedStatus,
    required bool hasExistingData,
  }) {
    if (storedStatus != null) return SetupGateDecision.proceed;
    if (hasExistingData) return SetupGateDecision.markExistingUserSkipped;
    return SetupGateDecision.showSetup;
  }

  /// Works out which assets to create for [selected] systems.
  ///
  /// A system is skipped only when an existing asset has the same category
  /// AND the same name as [HomeSystemTypeX.defaultAssetName] (trimmed,
  /// case-insensitive). [HomeSystemType.other] never creates an asset.
  static HomeSetupPlan planAssets({
    required Iterable<HomeSystemType> selected,
    required List<Asset> existingAssets,
  }) {
    final toCreate = <HomeSystemType>[];
    final alreadyPresent = <HomeSystemType>[];
    final exactMatchIds = <String>{};
    final selectedCategories = <String>{};

    for (final system in selected.toSet()) {
      if (system == HomeSystemType.other) continue;
      final category = system.assetCategory.value;
      selectedCategories.add(category);
      final wantedName = _key(system.defaultAssetName);

      final matches = existingAssets.where(
        (a) => _categoryOf(a) == category && _key(a.name) == wantedName,
      );
      if (matches.isEmpty) {
        toCreate.add(system);
      } else {
        alreadyPresent.add(system);
        exactMatchIds.addAll(matches.map((a) => a.id));
      }
    }

    final sameCategory = existingAssets
        .where(
          (a) =>
              selectedCategories.contains(_categoryOf(a)) &&
              !exactMatchIds.contains(a.id),
        )
        .toList(growable: false);

    return HomeSetupPlan(
      toCreate: List.unmodifiable(toCreate),
      alreadyPresent: List.unmodifiable(alreadyPresent),
      sameCategoryAssets: sameCategory,
    );
  }

  static String _key(String value) => value.trim().toLowerCase();

  static String _categoryOf(Asset asset) =>
      AssetCategory.normalize(asset.category);
}
