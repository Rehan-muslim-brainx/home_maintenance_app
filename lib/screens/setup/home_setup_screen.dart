import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../models/asset.dart';
import '../../models/home_system_type.dart';
import '../../models/home_type.dart';
import '../../providers/assets_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/home_tasks_provider.dart';
import '../../services/home_setup_planner.dart';
import '../../services/home_setup_service.dart';
import '../../services/maintenance_plan_service.dart';
import '../../services/reminder_scheduler.dart';
import '../../services/storage_service.dart';
import '../../storage/app_settings_service.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/form_sticky_actions.dart';
import '../../widgets/common/section_header.dart';
import '../main/main_navigation_screen.dart';
import '../plan/maintenance_plan_screen.dart';

/// Systems offered in the checklist. "Other" is left out: it has no
/// templates and would only create an asset literally named "Other".
const _checklistSystems = [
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

/// Checklist icons, kept local to this screen on purpose.
IconData _iconFor(HomeSystemType system) => switch (system) {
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

/// Three-step home setup: home type, systems, confirm.
///
/// [isFirstRun] true: shown by the startup gate; finishing or skipping
/// replaces it with [MainNavigationScreen]. False: opened from Settings,
/// pre-filled with stored answers, and pops back when done.
class HomeSetupScreen extends StatefulWidget {
  const HomeSetupScreen({super.key, this.isFirstRun = false});

  final bool isFirstRun;

  @override
  State<HomeSetupScreen> createState() => _HomeSetupScreenState();
}

class _HomeSetupScreenState extends State<HomeSetupScreen> {
  static const _lastStep = 2;

  final _pageController = PageController();
  int _step = 0;
  HomeType? _homeType;
  final Set<HomeSystemType> _systems = {};
  List<Asset> _existingAssets = const [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AppSettingsService>();
    try {
      _homeType = settings.homeType;
      _systems.addAll(
        settings.selectedSystems.where(_checklistSystems.contains),
      );
    } catch (_) {
      // Pre-fill is best effort; an empty form is fine.
    }
    _loadExistingAssets();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingAssets() async {
    try {
      final assets = await context.read<StorageService>().getAllAssets();
      if (!mounted) return;
      setState(() => _existingAssets = assets);
    } catch (_) {
      // Planner falls back to "nothing exists"; provider still validates.
    }
  }

  HomeSetupPlan get _plan => HomeSetupPlanner.planAssets(
    selected: _orderedSystems,
    existingAssets: _existingAssets,
  );

  List<HomeSystemType> get _orderedSystems =>
      _checklistSystems.where(_systems.contains).toList();

  void _goTo(int step) {
    setState(() => _step = step);
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _handleBack() {
    if (_step > 0) {
      _goTo(_step - 1);
    } else if (!widget.isFirstRun) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _skip() async {
    final settings = context.read<AppSettingsService>();
    try {
      // Never downgrade a completed setup to skipped.
      if (settings.setupStatus != HomeSetupStatus.completed) {
        await settings.setSetupStatus(HomeSetupStatus.skipped);
      }
    } catch (_) {
      // Not fatal: worst case the flow is offered again next launch.
    }
    if (!mounted) return;
    _exit();
  }

  Future<void> _createHome() async {
    setState(() => _busy = true);
    final assetsProvider = context.read<AssetsProvider>();
    final settings = context.read<AppSettingsService>();
    final dashboard = context.read<DashboardProvider>();
    final planService = MaintenancePlanService(
      storage: context.read<StorageService>(),
      settings: settings,
      homeTasks: context.read<HomeTasksProvider>(),
      reminderScheduler: context.read<ReminderScheduler>(),
    );

    // Refresh so a second run never duplicates what the first created.
    await _loadExistingAssets();
    final plan = _plan;
    var created = 0;

    for (final system in plan.toCreate) {
      final asset = await assetsProvider.addAsset(
        name: system.defaultAssetName,
        category: system.assetCategory.value,
      );
      if (asset == null) {
        if (!mounted) return;
        setState(() => _busy = false);
        await _loadExistingAssets();
        if (!mounted) return;
        AppSnackBar.show(
          context,
          assetsProvider.errorMessage ??
              'Could not create ${system.defaultAssetName}. Please try again.',
          isError: true,
        );
        return;
      }
      created++;
    }

    try {
      await settings.saveSetup(
        status: HomeSetupStatus.completed,
        homeType: _homeType,
        systems: _orderedSystems,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackBar.show(
        context,
        'Your assets were added, but setup could not be saved. Please try again.',
        isError: true,
      );
      return;
    }

    var planFailed = false;
    try {
      await HomeSetupService.onSetupCompleted(
        _homeType,
        _orderedSystems,
        plan: planService,
      );
    } catch (error) {
      debugPrint('Plan generation failed: $error');
      planFailed = true;
    }

    await dashboard.load(showLoading: false);
    if (!mounted) return;
    AppSnackBar.show(
      context,
      planFailed
          ? 'Home setup saved, but your plan could not be fully created. Use Refresh on the plan screen to try again.'
          : created == 0
          ? 'Home setup saved.'
          : 'Home setup saved. Added $created ${created == 1 ? 'asset' : 'assets'}.',
      isError: planFailed,
    );
    _openPlan();
  }

  /// After "Create my home": show the plan. On first run the dashboard sits
  /// underneath, so back from the plan lands on the dashboard. From Settings,
  /// the plan replaces this screen so back returns to Settings.
  void _openPlan() {
    final navigator = Navigator.of(context);
    final planRoute = MaterialPageRoute<void>(
      builder: (_) => const MaintenancePlanScreen(),
    );
    if (widget.isFirstRun) {
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
      );
      navigator.push(planRoute);
    } else {
      navigator.pushReplacement(planRoute);
    }
  }

  void _exit() {
    final navigator = Navigator.of(context);
    if (widget.isFirstRun) {
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
      );
    } else {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final showBackButton = _step > 0 || !widget.isFirstRun;

    // Step 0: system back behaves normally (closes the screen, or leaves the
    // app on first run without saving anything). Later steps go back a step.
    return PopScope(
      canPop: _step == 0 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Home setup · Step ${_step + 1} of 3'),
          automaticallyImplyLeading: false,
          leading: showBackButton
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: _step == 0 ? 'Close' : 'Back',
                  onPressed: _busy ? null : _handleBack,
                )
              : null,
          actions: [
            TextButton(
              onPressed: _busy ? null : _skip,
              child: const Text('Skip'),
            ),
          ],
        ),
        body: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildHomeTypeStep(context),
            _buildSystemsStep(context),
            _buildConfirmStep(context),
          ],
        ),
        bottomNavigationBar: FormStickyActions(
          label: _step == _lastStep ? 'Create my home' : 'Continue',
          isBusy: _busy,
          onPressed: _step == _lastStep ? _createHome : () => _goTo(_step + 1),
        ),
      ),
    );
  }

  Widget _buildHomeTypeStep(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(UiConstants.screenPadding),
      children: [
        Text(
          'Know what your home needs before it becomes an expensive problem.',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Everything stays on your device. No account needed.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: UiConstants.sectionGap),
        const SectionHeader(title: 'What kind of home do you live in?'),
        const SizedBox(height: UiConstants.itemGap),
        AppCard(
          padding: EdgeInsets.zero,
          child: RadioGroup<HomeType>(
            groupValue: _homeType,
            onChanged: (value) => setState(() => _homeType = value),
            child: Column(
              children: [
                for (final type in HomeType.values)
                  RadioListTile<HomeType>(value: type, title: Text(type.label)),
              ],
            ),
          ),
        ),
        const SizedBox(height: UiConstants.pageBottomPadding),
      ],
    );
  }

  Widget _buildSystemsStep(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(UiConstants.screenPadding),
      children: [
        const SectionHeader(
          title: 'What does your home have?',
          subtitle: 'Tick everything that applies. You can change this later.',
        ),
        const SizedBox(height: UiConstants.itemGap),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final system in _checklistSystems)
                CheckboxListTile(
                  value: _systems.contains(system),
                  onChanged: (checked) => setState(() {
                    if (checked == true) {
                      _systems.add(system);
                    } else {
                      _systems.remove(system);
                    }
                  }),
                  secondary: ExcludeSemantics(
                    child: Icon(_iconFor(system), color: colors.primary),
                  ),
                  title: Text(system.label),
                ),
            ],
          ),
        ),
        const SizedBox(height: UiConstants.pageBottomPadding),
      ],
    );
  }

  Widget _buildConfirmStep(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final plan = _plan;

    return ListView(
      padding: const EdgeInsets.all(UiConstants.screenPadding),
      children: [
        const SectionHeader(title: 'Your home'),
        const SizedBox(height: UiConstants.itemGap),
        AppCard(
          child: Text(
            _homeType == null ? 'Home type not set' : _homeType!.label,
            style: theme.textTheme.bodyLarge,
          ),
        ),
        const SizedBox(height: UiConstants.sectionGap),
        const SectionHeader(
          title: 'Assets we will add',
          subtitle: 'Brand, model and dates can be filled in later.',
        ),
        const SizedBox(height: UiConstants.itemGap),
        AppCard(
          child: plan.toCreate.isEmpty
              ? Text(
                  _systems.isEmpty
                      ? 'No systems selected. Nothing will be added.'
                      : 'Nothing new to add.',
                  style: muted,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final system in plan.toCreate)
                      _bullet(
                        system.defaultAssetName,
                        theme.textTheme.bodyLarge,
                      ),
                  ],
                ),
        ),
        if (plan.alreadyPresent.isNotEmpty) ...[
          const SizedBox(height: UiConstants.sectionGap),
          const SectionHeader(title: 'Already in your assets'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final system in plan.alreadyPresent)
                  _bullet(
                    '${system.defaultAssetName} (will not be added again)',
                    muted,
                  ),
              ],
            ),
          ),
        ],
        if (plan.sameCategoryAssets.isNotEmpty) ...[
          const SizedBox(height: UiConstants.sectionGap),
          const SectionHeader(
            title: 'You may already have these',
            subtitle: 'These assets are in the same categories. Go back and untick a system if it is a duplicate.',
          ),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final asset in plan.sameCategoryAssets)
                  _bullet('${asset.displayTitle} · ${asset.category}', muted),
              ],
            ),
          ),
        ],
        const SizedBox(height: UiConstants.pageBottomPadding),
      ],
    );
  }

  Widget _bullet(String text, TextStyle? style) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text('•  $text', style: style),
    );
  }
}
