/// The kind of home the user lives in.
///
/// Used to filter maintenance templates (for example, roof and gutter work
/// is usually not the occupant's job in an apartment or condo).
enum HomeType {
  /// A standalone or semi-detached house.
  house,

  /// A unit in a multi-storey residential building.
  apartment,

  /// A larger standalone home, often with grounds, pool, or generator.
  villa,

  /// A privately owned unit where the building is managed collectively.
  condo,
}

/// Display helpers for [HomeType].
extension HomeTypeX on HomeType {
  /// Human-readable label for UI.
  String get label => switch (this) {
        HomeType.house => 'House',
        HomeType.apartment => 'Apartment',
        HomeType.villa => 'Villa',
        HomeType.condo => 'Condo',
      };

  /// Parses a stored value ([Enum.name]); returns null when unknown.
  static HomeType? fromStorage(String? raw) {
    if (raw == null) return null;
    for (final value in HomeType.values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}
