import 'package:flutter/material.dart';

import '../../models/home_system_type.dart';

/// Systems offered in the setup checklist and the quick-add picker.
/// "Other" is left out: it has no templates and would only create an asset
/// literally named "Other".
const homeSystemChoices = [
  HomeSystemType.airConditioner,
  HomeSystemType.hvac,
  HomeSystemType.waterHeater,
  HomeSystemType.generator,
  HomeSystemType.pool,
  HomeSystemType.garden,
  HomeSystemType.roof,
  HomeSystemType.plumbing,
  HomeSystemType.electrical,
  HomeSystemType.smokeCoDetectors,
  HomeSystemType.waterTankPump,
  HomeSystemType.refrigerator,
  HomeSystemType.washingMachine,
];

/// Icon for each system, shared by setup and quick add.
IconData homeSystemIcon(HomeSystemType system) => switch (system) {
  HomeSystemType.airConditioner => Icons.ac_unit_outlined,
  HomeSystemType.hvac => Icons.thermostat_outlined,
  HomeSystemType.waterHeater => Icons.water_drop_outlined,
  HomeSystemType.generator => Icons.bolt_outlined,
  HomeSystemType.pool => Icons.pool_outlined,
  HomeSystemType.garden => Icons.yard_outlined,
  HomeSystemType.roof => Icons.roofing_outlined,
  HomeSystemType.plumbing => Icons.plumbing_outlined,
  HomeSystemType.electrical => Icons.electrical_services_outlined,
  HomeSystemType.smokeCoDetectors => Icons.sensors_outlined,
  HomeSystemType.waterTankPump => Icons.propane_tank_outlined,
  HomeSystemType.refrigerator => Icons.kitchen_outlined,
  HomeSystemType.washingMachine => Icons.local_laundry_service_outlined,
  HomeSystemType.other => Icons.devices_other_outlined,
};
