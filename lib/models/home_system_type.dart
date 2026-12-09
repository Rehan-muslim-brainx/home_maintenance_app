import 'asset_category.dart';

/// A home system or appliance that maintenance templates are written for.
///
/// This is intentionally NOT a second asset-category list. Each value maps
/// onto an existing [AssetCategory] via [HomeSystemTypeX.assetCategory], so
/// assets created from a system use the same stored category strings as
/// assets added manually. No new [AssetCategory] values are required.
enum HomeSystemType {
  /// Split / window / portable air conditioner.
  airConditioner,

  /// Central heating, ventilation and air conditioning.
  hvac,

  /// Tank or tankless water heater / boiler for hot water.
  waterHeater,

  /// Backup or standby power generator.
  generator,

  /// Swimming pool and its equipment.
  pool,

  /// Garden, lawn, and outdoor irrigation.
  garden,

  /// Roof, gutters, and downpipes.
  roof,

  /// Pipes, fixtures, valves, and drains.
  plumbing,

  /// Wiring, outlets, breakers, and the electrical panel.
  electrical,

  /// Smoke alarms and carbon monoxide detectors.
  smokeCoDetectors,

  /// Water storage tank and/or pressure pump.
  waterTankPump,

  /// Refrigerator / fridge-freezer.
  refrigerator,

  /// Washing machine.
  washingMachine,

  /// Anything not covered above. Has no templates.
  other,
}

/// Display and mapping helpers for [HomeSystemType].
extension HomeSystemTypeX on HomeSystemType {
  /// Human-readable label for checklists.
  String get label => switch (this) {
        HomeSystemType.airConditioner => 'Air conditioner',
        HomeSystemType.hvac => 'Central heating & cooling (HVAC)',
        HomeSystemType.waterHeater => 'Water heater',
        HomeSystemType.generator => 'Generator',
        HomeSystemType.pool => 'Swimming pool',
        HomeSystemType.garden => 'Garden & irrigation',
        HomeSystemType.roof => 'Roof & gutters',
        HomeSystemType.plumbing => 'Plumbing',
        HomeSystemType.electrical => 'Electrical',
        HomeSystemType.smokeCoDetectors => 'Smoke & CO detectors',
        HomeSystemType.waterTankPump => 'Water tank & pump',
        HomeSystemType.refrigerator => 'Refrigerator',
        HomeSystemType.washingMachine => 'Washing machine',
        HomeSystemType.other => 'Other',
      };

  /// Default asset name used when an asset is created for this system.
  String get defaultAssetName => switch (this) {
        HomeSystemType.airConditioner => 'Air Conditioner',
        HomeSystemType.hvac => 'HVAC System',
        HomeSystemType.waterHeater => 'Water Heater',
        HomeSystemType.generator => 'Generator',
        HomeSystemType.pool => 'Swimming Pool',
        HomeSystemType.garden => 'Garden & Irrigation',
        HomeSystemType.roof => 'Roof & Gutters',
        HomeSystemType.plumbing => 'Plumbing',
        HomeSystemType.electrical => 'Electrical System',
        HomeSystemType.smokeCoDetectors => 'Smoke & CO Detectors',
        HomeSystemType.waterTankPump => 'Water Tank & Pump',
        HomeSystemType.refrigerator => 'Refrigerator',
        HomeSystemType.washingMachine => 'Washing Machine',
        HomeSystemType.other => 'Other',
      };

  /// The existing [AssetCategory] this system is stored under.
  ///
  /// Several systems share a category (for example [HomeSystemType.hvac] and
  /// [HomeSystemType.airConditioner] both map to [AssetCategory.hvacAc]).
  AssetCategory get assetCategory => switch (this) {
        HomeSystemType.airConditioner => AssetCategory.hvacAc,
        HomeSystemType.hvac => AssetCategory.hvacAc,
        HomeSystemType.waterHeater => AssetCategory.waterSystem,
        HomeSystemType.generator => AssetCategory.generator,
        HomeSystemType.pool => AssetCategory.other,
        HomeSystemType.garden => AssetCategory.other,
        HomeSystemType.roof => AssetCategory.other,
        HomeSystemType.plumbing => AssetCategory.plumbing,
        HomeSystemType.electrical => AssetCategory.electrical,
        HomeSystemType.smokeCoDetectors => AssetCategory.security,
        HomeSystemType.waterTankPump => AssetCategory.waterSystem,
        HomeSystemType.refrigerator => AssetCategory.appliance,
        HomeSystemType.washingMachine => AssetCategory.appliance,
        HomeSystemType.other => AssetCategory.other,
      };

  /// Parses a stored value ([Enum.name]); returns null when unknown.
  static HomeSystemType? fromStorage(String? raw) {
    if (raw == null) return null;
    for (final value in HomeSystemType.values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}
