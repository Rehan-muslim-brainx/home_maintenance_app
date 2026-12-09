import '../models/home_system_type.dart';
import '../models/home_type.dart';
import 'maintenance_plan_service.dart';

/// Extension points for the home setup flow.
class HomeSetupService {
  HomeSetupService._();

  /// Called once after the user taps "Create my home", after setup answers
  /// are saved and assets are created. Generates the maintenance plan.
  ///
  /// Idempotent: running setup again only adds templates not yet in the plan
  /// ledger. Not called when the user skips setup. Returns tasks created.
  static Future<int> onSetupCompleted(
    HomeType? homeType,
    List<HomeSystemType> systems, {
    required MaintenancePlanService plan,
  }) {
    return plan.generate(homeType: homeType, systems: systems);
  }
}
