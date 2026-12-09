import '../../models/home_system_type.dart';
import '../../models/home_type.dart';
import '../../models/maintenance_template.dart';

const _detached = [HomeType.house, HomeType.villa];

/// Built-in, offline catalog of generic home maintenance templates.
///
/// Templates are const, in code, and never written to storage. The advice is
/// deliberately generic and not tied to any one country's codes; users should
/// always defer to their equipment manufacturer's instructions.
class MaintenanceTemplateCatalog {
  MaintenanceTemplateCatalog._();

  /// Every template in the catalog, in authoring order (grouped by system).
  static const List<MaintenanceTemplate> all = [
    // ── Air conditioner ────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'ac_clean_filters',
      systemType: HomeSystemType.airConditioner,
      title: 'Clean or replace air filters',
      shortDescription:
          'Dirty filters cut cooling and raise power bills, so wash or replace them regularly, more often during heavy use.',
      frequencyMonths: 3,
      priority: TemplatePriority.high,
      estimatedMinutes: 15,
    ),
    MaintenanceTemplate(
      id: 'ac_clear_condensate_drain',
      systemType: HomeSystemType.airConditioner,
      title: 'Check the condensate drain',
      shortDescription:
          'Make sure the drain line is flowing freely to prevent water leaks and mould around the indoor unit.',
      frequencyMonths: 6,
      priority: TemplatePriority.medium,
      estimatedMinutes: 15,
    ),
    MaintenanceTemplate(
      id: 'ac_clean_outdoor_unit',
      systemType: HomeSystemType.airConditioner,
      title: 'Clear around the outdoor unit',
      shortDescription:
          'Remove leaves and debris and keep plants trimmed back so the outdoor unit can move air freely.',
      frequencyMonths: 12,
      season: MaintenanceSeason.spring,
      priority: TemplatePriority.medium,
      estimatedMinutes: 30,
    ),
    MaintenanceTemplate(
      id: 'ac_professional_service',
      systemType: HomeSystemType.airConditioner,
      title: 'Professional AC service',
      shortDescription:
          'Have a technician clean the coils and check refrigerant and electrical parts before the hot season.',
      frequencyMonths: 12,
      season: MaintenanceSeason.spring,
      priority: TemplatePriority.high,
      isProfessionalRecommended: true,
    ),

    // ── HVAC ───────────────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'hvac_replace_filter',
      systemType: HomeSystemType.hvac,
      title: 'Replace the HVAC filter',
      shortDescription:
          'A fresh filter keeps air flowing, protects the system, and improves indoor air quality.',
      frequencyMonths: 3,
      priority: TemplatePriority.high,
      estimatedMinutes: 10,
    ),
    MaintenanceTemplate(
      id: 'hvac_heating_service',
      systemType: HomeSystemType.hvac,
      title: 'Heating system check-up',
      shortDescription:
          'Have a professional inspect the furnace, boiler or heat pump before the cold season starts.',
      frequencyMonths: 12,
      season: MaintenanceSeason.autumn,
      priority: TemplatePriority.high,
      isProfessionalRecommended: true,
    ),
    MaintenanceTemplate(
      id: 'hvac_cooling_service',
      systemType: HomeSystemType.hvac,
      title: 'Cooling system check-up',
      shortDescription:
          'Have a professional check the cooling side of the system before the hot season starts.',
      frequencyMonths: 12,
      season: MaintenanceSeason.spring,
      priority: TemplatePriority.medium,
      isProfessionalRecommended: true,
    ),
    MaintenanceTemplate(
      id: 'hvac_test_thermostat',
      systemType: HomeSystemType.hvac,
      title: 'Test the thermostat',
      shortDescription:
          'Confirm the thermostat switches heating and cooling correctly and replace its batteries if it uses them.',
      frequencyMonths: 12,
      season: MaintenanceSeason.autumn,
      priority: TemplatePriority.low,
      estimatedMinutes: 10,
    ),

    // ── Water heater ───────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'wh_test_relief_valve',
      systemType: HomeSystemType.waterHeater,
      title: 'Test the pressure relief valve',
      shortDescription:
          'Briefly lift the relief valve lever to confirm it releases water, as it protects the tank from over-pressure.',
      frequencyMonths: 12,
      priority: TemplatePriority.high,
      estimatedMinutes: 15,
    ),
    MaintenanceTemplate(
      id: 'wh_check_leaks',
      systemType: HomeSystemType.waterHeater,
      title: 'Check for leaks and corrosion',
      shortDescription:
          'Look around the tank, fittings and pipes for drips, rust or damp patches.',
      frequencyMonths: 6,
      priority: TemplatePriority.medium,
      estimatedMinutes: 10,
    ),
    MaintenanceTemplate(
      id: 'wh_flush_tank',
      systemType: HomeSystemType.waterHeater,
      title: 'Flush sediment from the tank',
      shortDescription:
          'Draining a few litres from the tank removes sediment that reduces efficiency and shortens its life.',
      frequencyMonths: 12,
      priority: TemplatePriority.medium,
      estimatedMinutes: 60,
    ),
    MaintenanceTemplate(
      id: 'wh_inspect_anode_rod',
      systemType: HomeSystemType.waterHeater,
      title: 'Inspect the anode rod',
      shortDescription:
          'Have the sacrificial anode rod checked and replaced when worn so the tank itself does not corrode.',
      frequencyMonths: 24,
      priority: TemplatePriority.medium,
      isProfessionalRecommended: true,
    ),

    // ── Generator ──────────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'gen_test_run',
      systemType: HomeSystemType.generator,
      title: 'Test run the generator',
      shortDescription:
          'Run the generator for a short while, ideally under load, so you know it will start when the power fails.',
      frequencyMonths: 1,
      priority: TemplatePriority.high,
      estimatedMinutes: 30,
    ),
    MaintenanceTemplate(
      id: 'gen_change_oil',
      systemType: HomeSystemType.generator,
      title: 'Change oil and oil filter',
      shortDescription:
          'Change the oil yearly or at the running hours in the manual, whichever comes first.',
      frequencyMonths: 12,
      priority: TemplatePriority.high,
      estimatedMinutes: 45,
    ),
    MaintenanceTemplate(
      id: 'gen_check_battery',
      systemType: HomeSystemType.generator,
      title: 'Check the starter battery',
      shortDescription:
          'Clean the terminals and confirm the battery holds a charge, as a flat battery is a common cause of failed starts.',
      frequencyMonths: 6,
      priority: TemplatePriority.medium,
      estimatedMinutes: 15,
    ),
    MaintenanceTemplate(
      id: 'gen_air_filter_spark_plug',
      systemType: HomeSystemType.generator,
      title: 'Service air filter and spark plug',
      shortDescription:
          'Clean or replace the air filter and inspect the spark plug so the engine starts easily and runs cleanly.',
      frequencyMonths: 12,
      priority: TemplatePriority.medium,
      estimatedMinutes: 30,
    ),

    // ── Pool ───────────────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'pool_test_chemistry',
      systemType: HomeSystemType.pool,
      title: 'Test and balance pool water',
      shortDescription:
          'Check pH, sanitiser and alkalinity and adjust them, testing more often in hot weather or heavy use.',
      frequencyMonths: 1,
      priority: TemplatePriority.high,
      estimatedMinutes: 20,
    ),
    MaintenanceTemplate(
      id: 'pool_clean_filter',
      systemType: HomeSystemType.pool,
      title: 'Clean or backwash the pool filter',
      shortDescription:
          'A clean filter keeps water clear and reduces strain on the pump.',
      frequencyMonths: 1,
      priority: TemplatePriority.high,
      estimatedMinutes: 30,
    ),
    MaintenanceTemplate(
      id: 'pool_inspect_pump',
      systemType: HomeSystemType.pool,
      title: 'Inspect the pump and fittings',
      shortDescription:
          'Look and listen for leaks, unusual noise or air in the system, and empty the pump strainer basket.',
      frequencyMonths: 6,
      priority: TemplatePriority.medium,
      estimatedMinutes: 20,
    ),
    MaintenanceTemplate(
      id: 'pool_close_for_season',
      systemType: HomeSystemType.pool,
      title: 'Prepare the pool for the off-season',
      shortDescription:
          'Balance the water, clean the pool and cover it, and protect equipment from frost where winters are cold.',
      frequencyMonths: 12,
      season: MaintenanceSeason.autumn,
      priority: TemplatePriority.medium,
      estimatedMinutes: 120,
    ),

    // ── Garden ─────────────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'garden_check_irrigation',
      systemType: HomeSystemType.garden,
      title: 'Check irrigation and sprinklers',
      shortDescription:
          'Run each zone and fix leaks, broken heads and spray hitting walls before the growing season.',
      frequencyMonths: 12,
      season: MaintenanceSeason.spring,
      priority: TemplatePriority.medium,
      estimatedMinutes: 30,
    ),
    MaintenanceTemplate(
      id: 'garden_trim_trees',
      systemType: HomeSystemType.garden,
      title: 'Trim trees and shrubs near the house',
      shortDescription:
          'Keep branches clear of the roof, walls and power lines to prevent damage and pests.',
      frequencyMonths: 12,
      season: MaintenanceSeason.winter,
      priority: TemplatePriority.medium,
      applicableHomeTypes: _detached,
      estimatedMinutes: 120,
    ),
    MaintenanceTemplate(
      id: 'garden_protect_outdoor_taps',
      systemType: HomeSystemType.garden,
      title: 'Drain hoses and protect outdoor taps',
      shortDescription:
          'Where frost is possible, drain and store hoses and cover outdoor taps so pipes do not burst.',
      frequencyMonths: 12,
      season: MaintenanceSeason.autumn,
      priority: TemplatePriority.medium,
      estimatedMinutes: 20,
    ),
    MaintenanceTemplate(
      id: 'garden_clear_drainage',
      systemType: HomeSystemType.garden,
      title: 'Clear leaves from drains and beds',
      shortDescription:
          'Clear fallen leaves from yard drains, paths and beds so rainwater can drain away from the house.',
      frequencyMonths: 12,
      season: MaintenanceSeason.autumn,
      priority: TemplatePriority.low,
      estimatedMinutes: 60,
    ),

    // ── Roof ───────────────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'roof_clean_gutters',
      systemType: HomeSystemType.roof,
      title: 'Clean gutters and downpipes',
      shortDescription:
          'Blocked gutters overflow into walls and foundations, so clear them out at least twice a year.',
      frequencyMonths: 6,
      priority: TemplatePriority.high,
      applicableHomeTypes: _detached,
      estimatedMinutes: 90,
    ),
    MaintenanceTemplate(
      id: 'roof_visual_inspection',
      systemType: HomeSystemType.roof,
      title: 'Look over the roof from the ground',
      shortDescription:
          'Use binoculars or a phone camera to spot missing, cracked or lifted tiles or shingles without climbing up.',
      frequencyMonths: 12,
      season: MaintenanceSeason.spring,
      priority: TemplatePriority.high,
      applicableHomeTypes: _detached,
      estimatedMinutes: 15,
    ),
    MaintenanceTemplate(
      id: 'roof_check_ceiling_stains',
      systemType: HomeSystemType.roof,
      title: 'Check ceilings for leak stains',
      shortDescription:
          'Look for new water stains or damp patches on top-floor ceilings and in the attic, especially after heavy rain.',
      frequencyMonths: 6,
      priority: TemplatePriority.medium,
      estimatedMinutes: 10,
    ),
    MaintenanceTemplate(
      id: 'roof_professional_inspection',
      systemType: HomeSystemType.roof,
      title: 'Professional roof inspection',
      shortDescription:
          'Have a roofer check coverings, flashing and seals so small problems are fixed before they leak.',
      frequencyMonths: 24,
      priority: TemplatePriority.medium,
      applicableHomeTypes: _detached,
      isProfessionalRecommended: true,
    ),

    // ── Plumbing ───────────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'plumb_check_leaks',
      systemType: HomeSystemType.plumbing,
      title: 'Check under sinks and around toilets',
      shortDescription:
          'Look for drips, damp cabinets and running toilets, since small leaks waste water and cause hidden damage.',
      frequencyMonths: 3,
      priority: TemplatePriority.high,
      estimatedMinutes: 20,
    ),
    MaintenanceTemplate(
      id: 'plumb_test_main_shutoff',
      systemType: HomeSystemType.plumbing,
      title: 'Locate and test the main water shut-off',
      shortDescription:
          'Make sure everyone knows where the main valve is and that it turns, so you can stop a burst pipe fast.',
      frequencyMonths: 12,
      priority: TemplatePriority.high,
      estimatedMinutes: 10,
    ),
    MaintenanceTemplate(
      id: 'plumb_clear_slow_drains',
      systemType: HomeSystemType.plumbing,
      title: 'Clear slow drains',
      shortDescription:
          'Remove hair and debris from drain stoppers and traps before they block completely.',
      frequencyMonths: 3,
      priority: TemplatePriority.low,
      estimatedMinutes: 20,
    ),
    MaintenanceTemplate(
      id: 'plumb_protect_pipes_cold',
      systemType: HomeSystemType.plumbing,
      title: 'Protect exposed pipes from frost',
      shortDescription:
          'Where freezing is possible, insulate pipes in unheated spaces before winter to prevent bursts.',
      frequencyMonths: 12,
      season: MaintenanceSeason.autumn,
      priority: TemplatePriority.medium,
      estimatedMinutes: 45,
    ),

    // ── Electrical ─────────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'elec_test_rcd_gfci',
      systemType: HomeSystemType.electrical,
      title: 'Test RCD / GFCI safety switches',
      shortDescription:
          'Press the test button on each residual-current device or GFCI outlet to confirm it trips and resets.',
      frequencyMonths: 3,
      priority: TemplatePriority.high,
      estimatedMinutes: 10,
    ),
    MaintenanceTemplate(
      id: 'elec_check_outlets_cords',
      systemType: HomeSystemType.electrical,
      title: 'Check outlets, plugs and cords',
      shortDescription:
          'Look for loose or warm outlets, scorch marks and damaged cords, and avoid overloaded power strips.',
      frequencyMonths: 6,
      priority: TemplatePriority.medium,
      estimatedMinutes: 20,
    ),
    MaintenanceTemplate(
      id: 'elec_check_panel',
      systemType: HomeSystemType.electrical,
      title: 'Look over the electrical panel',
      shortDescription:
          'Check the panel for signs of heat, rust or tripping breakers, and make sure circuits are clearly labelled.',
      frequencyMonths: 12,
      priority: TemplatePriority.medium,
      estimatedMinutes: 15,
    ),
    MaintenanceTemplate(
      id: 'elec_professional_inspection',
      systemType: HomeSystemType.electrical,
      title: 'Professional electrical inspection',
      shortDescription:
          'Have a licensed electrician inspect wiring and safety devices periodically, and sooner in older homes.',
      frequencyMonths: 36,
      priority: TemplatePriority.medium,
      isProfessionalRecommended: true,
    ),

    // ── Smoke & CO detectors ───────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'smoke_test_alarms',
      systemType: HomeSystemType.smokeCoDetectors,
      title: 'Test smoke and CO alarms',
      shortDescription:
          'Press the test button on every alarm to confirm it sounds.',
      frequencyMonths: 1,
      priority: TemplatePriority.high,
      estimatedMinutes: 10,
    ),
    MaintenanceTemplate(
      id: 'smoke_replace_batteries',
      systemType: HomeSystemType.smokeCoDetectors,
      title: 'Replace alarm batteries',
      shortDescription:
          'Fit fresh batteries in every alarm that uses replaceable ones, even if they have not started chirping.',
      frequencyMonths: 12,
      priority: TemplatePriority.high,
      estimatedMinutes: 15,
    ),
    MaintenanceTemplate(
      id: 'smoke_clean_detectors',
      systemType: HomeSystemType.smokeCoDetectors,
      title: 'Dust the detectors',
      shortDescription:
          'Gently vacuum dust and cobwebs from alarm vents, as buildup can cause false alarms or slow detection.',
      frequencyMonths: 6,
      priority: TemplatePriority.low,
      estimatedMinutes: 10,
    ),
    MaintenanceTemplate(
      id: 'smoke_check_expiry',
      systemType: HomeSystemType.smokeCoDetectors,
      title: 'Check alarm expiry dates',
      shortDescription:
          'Check the date on each alarm and replace any that are past the lifespan the manufacturer states.',
      frequencyMonths: 12,
      priority: TemplatePriority.medium,
      estimatedMinutes: 10,
    ),

    // ── Water tank & pump ──────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'tank_clean_disinfect',
      systemType: HomeSystemType.waterTankPump,
      title: 'Clean and disinfect the water tank',
      shortDescription:
          'Drain, clean and disinfect the storage tank to remove sediment and keep the water safe.',
      frequencyMonths: 6,
      priority: TemplatePriority.high,
      isProfessionalRecommended: true,
    ),
    MaintenanceTemplate(
      id: 'tank_check_lid_overflow',
      systemType: HomeSystemType.waterTankPump,
      title: 'Check the tank lid and overflow',
      shortDescription:
          'Make sure the lid seals and the overflow and vents are screened, which keeps out insects, animals and dirt.',
      frequencyMonths: 3,
      priority: TemplatePriority.medium,
      estimatedMinutes: 15,
    ),
    MaintenanceTemplate(
      id: 'pump_check_operation',
      systemType: HomeSystemType.waterTankPump,
      title: 'Check the water pump',
      shortDescription:
          'Listen for unusual noise, check for leaks, and notice whether the pump cycles on and off too often.',
      frequencyMonths: 3,
      priority: TemplatePriority.medium,
      estimatedMinutes: 10,
    ),
    MaintenanceTemplate(
      id: 'pump_professional_service',
      systemType: HomeSystemType.waterTankPump,
      title: 'Professional pump service',
      shortDescription:
          'Have the pump, pressure switch and any pressure vessel checked so it does not fail when you need it.',
      frequencyMonths: 12,
      priority: TemplatePriority.medium,
      isProfessionalRecommended: true,
    ),

    // ── Refrigerator ───────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'fridge_check_door_seals',
      systemType: HomeSystemType.refrigerator,
      title: 'Check the door seals',
      shortDescription:
          'Wipe the gaskets clean and make sure they seal all round, because leaky seals waste energy and spoil food.',
      frequencyMonths: 6,
      priority: TemplatePriority.medium,
      estimatedMinutes: 10,
    ),
    MaintenanceTemplate(
      id: 'fridge_clean_coils',
      systemType: HomeSystemType.refrigerator,
      title: 'Clean the condenser coils',
      shortDescription:
          'Unplug the fridge and vacuum dust from the coils at the back or underneath so it cools efficiently.',
      frequencyMonths: 12,
      priority: TemplatePriority.medium,
      estimatedMinutes: 30,
    ),
    MaintenanceTemplate(
      id: 'fridge_replace_water_filter',
      systemType: HomeSystemType.refrigerator,
      title: 'Replace the water filter',
      shortDescription:
          'If your fridge has a water or ice dispenser, replace its filter as the manufacturer recommends.',
      frequencyMonths: 6,
      priority: TemplatePriority.low,
      estimatedMinutes: 10,
    ),

    // ── Washing machine ────────────────────────────────────────────────────
    MaintenanceTemplate(
      id: 'wash_inspect_hoses',
      systemType: HomeSystemType.washingMachine,
      title: 'Inspect the inlet hoses',
      shortDescription:
          'Look for bulges, cracks or leaks at the fittings, since a burst hose can flood a room quickly.',
      frequencyMonths: 6,
      priority: TemplatePriority.high,
      estimatedMinutes: 10,
    ),
    MaintenanceTemplate(
      id: 'wash_clean_drain_filter',
      systemType: HomeSystemType.washingMachine,
      title: 'Clean the drain pump filter',
      shortDescription:
          'Empty lint, coins and debris from the pump filter so the machine drains properly.',
      frequencyMonths: 3,
      priority: TemplatePriority.medium,
      estimatedMinutes: 20,
    ),
    MaintenanceTemplate(
      id: 'wash_clean_drum',
      systemType: HomeSystemType.washingMachine,
      title: 'Run a drum cleaning cycle',
      shortDescription:
          'Run an empty hot or cleaning cycle and wipe the door seal and detergent drawer to prevent odours and mould.',
      frequencyMonths: 1,
      priority: TemplatePriority.low,
      estimatedMinutes: 10,
    ),
  ];

  /// All templates for [system], in authoring order.
  ///
  /// [HomeSystemType.other] has no templates and returns an empty list.
  static List<MaintenanceTemplate> templatesForSystem(HomeSystemType system) =>
      all.where((t) => t.systemType == system).toList(growable: false);

  /// All templates that apply to [homeType] (including "all home types").
  static List<MaintenanceTemplate> templatesForHomeType(HomeType homeType) =>
      all.where((t) => t.appliesTo(homeType)).toList(growable: false);

  /// Templates for the given [systems], optionally filtered by [homeType].
  ///
  /// The result is de-duplicated by [MaintenanceTemplate.id] and sorted
  /// deterministically by priority (high first), then frequency (most
  /// frequent first), then id. When [homeType] is null no home-type filter
  /// is applied.
  static List<MaintenanceTemplate> templatesFor({
    required Iterable<HomeSystemType> systems,
    HomeType? homeType,
  }) {
    final wanted = systems.toSet();
    final seen = <String>{};
    final result = <MaintenanceTemplate>[];
    for (final template in all) {
      if (!wanted.contains(template.systemType)) continue;
      if (homeType != null && !template.appliesTo(homeType)) continue;
      if (seen.add(template.id)) result.add(template);
    }
    result.sort(compareByPriorityThenFrequency);
    return List.unmodifiable(result);
  }

  /// Returns the template with [id], or null when no such template exists.
  static MaintenanceTemplate? byId(String id) {
    for (final template in all) {
      if (template.id == id) return template;
    }
    return null;
  }

  /// Calendar months (1–12) for [season]; see [MaintenanceSeasonX.months].
  ///
  /// Defaults to the northern hemisphere. Pass [southernHemisphere] = true to
  /// shift seasons by six months. No location lookup is performed.
  static List<int> monthsForSeason(
    MaintenanceSeason season, {
    bool southernHemisphere = false,
  }) =>
      season.months(southernHemisphere: southernHemisphere);

  /// Sort comparator: priority rank, then frequency (ascending), then id.
  static int compareByPriorityThenFrequency(
    MaintenanceTemplate a,
    MaintenanceTemplate b,
  ) {
    final byPriority = a.priority.rank.compareTo(b.priority.rank);
    if (byPriority != 0) return byPriority;
    final byFrequency = a.frequencyMonths.compareTo(b.frequencyMonths);
    if (byFrequency != 0) return byFrequency;
    return a.id.compareTo(b.id);
  }
}
