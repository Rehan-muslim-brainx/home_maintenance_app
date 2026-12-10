import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../core/theme/app_palette.dart';
import '../../models/asset.dart';
import '../../models/dashboard_item.dart';
import '../../models/home_health_score.dart';
import '../../navigation/app_tab_controller.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/home_health_actions.dart';
import '../../storage/app_settings_service.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/dashboard/pulse/focus_now.dart';
import '../../widgets/dashboard/pulse/health_hero.dart';
import '../../widgets/dashboard/pulse/pulse_card.dart';
import '../../widgets/dashboard/pulse/pulse_header.dart';
import '../../widgets/dashboard/pulse/quick_action_row.dart';
import '../../widgets/dashboard/pulse/spending_snapshot.dart';
import '../../widgets/dashboard/pulse/stat_strip.dart';
import '../../widgets/dashboard/pulse/this_week_row.dart';
import '../assets/add_asset_flow.dart';
import '../assets/asset_detail_screen.dart';
import '../maintenance/add_maintenance_screen.dart';
import '../maintenance/maintenance_detail_screen.dart';
import 'home_health_detail_screen.dart';
import '../plan/maintenance_plan_screen.dart';
import '../repairs/add_repair_screen.dart';
import '../repairs/repair_detail_screen.dart';
import '../setup/home_setup_screen.dart';
import '../tasks/add_home_task_screen.dart';
import '../tasks/home_task_detail_screen.dart';

/// Home dashboard ("Home Pulse"): attention-first overview from local data.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().load();
    });
  }

  Future<void> _onRefresh() {
    return context.read<DashboardProvider>().load(showLoading: false);
  }

  Future<void> _openItem(DashboardItem item) async {
    final navigator = Navigator.of(context);
    switch (item.kind) {
      case DashboardItemKind.overdueMaintenance:
      case DashboardItemKind.upcomingMaintenance:
        if (item.detailId != null) {
          await navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => MaintenanceDetailScreen(recordId: item.detailId!),
            ),
          );
        } else if (item.assetId != null) {
          await navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => AssetDetailScreen(assetId: item.assetId!),
            ),
          );
        }
      case DashboardItemKind.overdueTask:
      case DashboardItemKind.upcomingTask:
        if (item.detailId != null) {
          await navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => HomeTaskDetailScreen(taskId: item.detailId!),
            ),
          );
        } else {
          context.read<AppTabController>().goTo(AppTabController.tasks);
          return;
        }
      case DashboardItemKind.activeRepair:
        if (item.detailId != null) {
          await navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => RepairDetailScreen(repairId: item.detailId!),
            ),
          );
        } else if (item.assetId != null) {
          await navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => AssetDetailScreen(assetId: item.assetId!),
            ),
          );
        }
      case DashboardItemKind.warrantyExpiring:
      case DashboardItemKind.upcomingWarranty:
        if (item.assetId != null) {
          await navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => AssetDetailScreen(assetId: item.assetId!),
            ),
          );
        }
    }
    if (!mounted) return;
    await context.read<DashboardProvider>().load(showLoading: false);
  }

  Future<void> _openHealthAction(HealthAction action) async {
    final id = action.targetId;
    final Widget screen = switch (action.kind) {
      HealthActionKind.overdueTask ||
      HealthActionKind.taskDueSoon =>
        HomeTaskDetailScreen(taskId: id!),
      HealthActionKind.overdueMaintenance =>
        MaintenanceDetailScreen(recordId: id!),
      HealthActionKind.warrantyExpiring => AssetDetailScreen(assetId: id!),
      HealthActionKind.activeRepair => RepairDetailScreen(repairId: id!),
      HealthActionKind.buildPlan => const HomeSetupScreen(),
      HealthActionKind.viewPlan => const MaintenancePlanScreen(),
    };
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (!mounted) return;
    await context.read<DashboardProvider>().load(showLoading: false);
  }

  /// Full Home Health card (area bars and recommendations) on its own
  /// screen. A recommendation tap closes it, then opens the target as before.
  Future<void> _openHealthDetail(DashboardProvider dashboard) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HomeHealthDetailScreen(
          score: dashboard.healthScore,
          onRecommendationTap: (rec) {
            Navigator.of(context).pop();
            _openRecommendation(rec);
          },
        ),
      ),
    );
  }

  /// Counts and Focus Now actions from the same pure helpers as before.
  (HomeHealthCounts, List<HealthAction>) _healthData(
    DashboardProvider dashboard,
  ) {
    final today = DateTime.now();
    final counts = HomeHealthActions.counts(
      tasks: dashboard.tasks,
      maintenance: dashboard.maintenance,
      assets: dashboard.assets,
      repairs: dashboard.repairs,
      today: today,
    );

    var actions = const <HealthAction>[];
    try {
      final settings = context.read<AppSettingsService>();
      final ledger = settings.planLedger;
      actions = HomeHealthActions.build(
        tasks: dashboard.tasks,
        maintenance: dashboard.maintenance,
        assets: dashboard.assets,
        repairs: dashboard.repairs,
        setupStatus: settings.setupStatus,
        // Unreadable ledger: assume a plan exists rather than nudge.
        hasPlan: ledger == null || ledger.isNotEmpty,
        today: today,
      );
    } catch (_) {
      // Settings unavailable: show the list without setup nudges.
      actions = HomeHealthActions.build(
        tasks: dashboard.tasks,
        maintenance: dashboard.maintenance,
        assets: dashboard.assets,
        repairs: dashboard.repairs,
        setupStatus: null,
        hasPlan: true,
        today: today,
      );
    }
    return (counts, actions);
  }

  Future<void> _openHomeSetup() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const HomeSetupScreen()),
    );
    if (!mounted) return;
    await context.read<DashboardProvider>().load(showLoading: false);
  }

  /// Home Pulse sections, top to bottom.
  List<Widget> _buildPulse(DashboardProvider dashboard) {
    final (counts, actions) = _healthData(dashboard);
    final tabs = context.read<AppTabController>();
    final isNewUser = dashboard.assets.isEmpty && dashboard.tasks.isEmpty;
    const sectionGap = SizedBox(height: AppPalette.sectionGap);

    return [
      const PulseHeader(),
      const SizedBox(height: AppPalette.cardGap),
      if (isNewUser)
        NewHomeHero(onStartSetup: _openHomeSetup)
      else
        HealthHero(
          score: dashboard.healthScore.overall,
          summary: HomeHealthActions.summaryLine(counts),
          onSeeBreakdown: () => _openHealthDetail(dashboard),
        ),
      const SizedBox(height: AppPalette.cardGap),
      StatStrip(
        tiles: [
          StatTileData(
            icon: Icons.warning_amber_rounded,
            count: counts.overdue,
            label: 'Overdue',
            tone: AppPalette.overdue,
            onTap: () => tabs.goTo(
              counts.overdueTasks == 0 && counts.overdueMaintenance > 0
                  ? AppTabController.maintenance
                  : AppTabController.tasks,
            ),
          ),
          StatTileData(
            icon: Icons.event_outlined,
            count: counts.dueThisWeek,
            label: 'Due this week',
            tone: AppPalette.dueThisWeek,
            onTap: () => tabs.goTo(AppTabController.tasks),
          ),
          StatTileData(
            icon: Icons.verified_outlined,
            count: counts.warrantiesExpiring,
            label: 'Warranties',
            tone: AppPalette.warranties,
            onTap: () => tabs.goTo(AppTabController.assets),
          ),
          StatTileData(
            icon: Icons.handyman_outlined,
            count: counts.activeRepairs,
            label: 'Repairs',
            tone: AppPalette.repairs,
            onTap: () => tabs.goTo(AppTabController.assets),
          ),
        ],
      ),
      sectionGap,
      FocusNow(actions: actions, onActionTap: _openHealthAction),
      if (dashboard.upcomingItems.isNotEmpty) ...[
        sectionGap,
        // Upcoming spans the provider's near-term window, not just 7 days.
        ThisWeekRow(
          title: 'Coming up',
          items: dashboard.upcomingItems,
          onItemTap: _openItem,
        ),
      ],
      if (!dashboard.isEmpty) ...[
        sectionGap,
        const PulseSectionTitle('Spending'),
        SpendingSnapshot(
          summary: dashboard.spendingSummary,
          onTap: () => tabs.goTo(AppTabController.spending),
        ),
      ],
      sectionGap,
      const PulseSectionTitle('Quick actions'),
      QuickActionRow(
        onAddAsset: _addAsset,
        onLogMaintenance: _logMaintenance,
        onAddRepair: _addRepair,
        onAddHomeTask: _addHomeTask,
      ),
    ];
  }

  Future<Asset?> _pickAsset(String title) async {
    final assets = context.read<DashboardProvider>().assets;
    if (assets.isEmpty) {
      AppSnackBar.show(
        context,
        'Add an asset first.',
        isError: true,
      );
      return null;
    }
    if (assets.length == 1) return assets.first;

    return showModalBottomSheet<Asset>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(title),
                subtitle: const Text('Choose an asset'),
              ),
              ...assets.map(
                (asset) => ListTile(
                  leading: const Icon(Icons.devices_other_outlined),
                  title: Text(asset.displayTitle),
                  subtitle: asset.location == null || asset.location!.isEmpty
                      ? Text(asset.category)
                      : Text('${asset.location} · ${asset.category}'),
                  onTap: () => Navigator.pop(context, asset),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openRecommendation(HomeHealthRecommendation rec) async {
    final navigator = Navigator.of(context);
    if (rec.detailId != null &&
        rec.message.toLowerCase().contains('repair')) {
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => RepairDetailScreen(repairId: rec.detailId!),
        ),
      );
    } else if (rec.detailId != null &&
        rec.message.toLowerCase().contains('task')) {
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => HomeTaskDetailScreen(taskId: rec.detailId!),
        ),
      );
    } else if (rec.assetId != null) {
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => AssetDetailScreen(assetId: rec.assetId!),
        ),
      );
    } else if (rec.message.toLowerCase().contains('maintenance')) {
      context.read<AppTabController>().goTo(AppTabController.maintenance);
      return;
    } else if (rec.message.toLowerCase().contains('task')) {
      context.read<AppTabController>().goTo(AppTabController.tasks);
      return;
    } else if (rec.message.toLowerCase().contains('asset')) {
      await _addAsset();
      return;
    }
    if (!mounted) return;
    await context.read<DashboardProvider>().load(showLoading: false);
  }

  Future<void> _addAsset() async {
    await openAddAssetFlow(context);
    if (!mounted) return;
    await context.read<DashboardProvider>().load(showLoading: false);
  }

  Future<void> _logMaintenance() async {
    final asset = await _pickAsset('Log maintenance');
    if (asset == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddMaintenanceScreen(
          assetId: asset.id,
          assetName: asset.displayTitle,
        ),
      ),
    );
    if (!mounted) return;
    await context.read<DashboardProvider>().load(showLoading: false);
  }

  Future<void> _addRepair() async {
    final asset = await _pickAsset('Add repair');
    if (asset == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddRepairScreen(
          assetId: asset.id,
          assetName: asset.displayTitle,
        ),
      ),
    );
    if (!mounted) return;
    await context.read<DashboardProvider>().load(showLoading: false);
  }

  Future<void> _addHomeTask() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AddHomeTaskScreen()),
    );
    if (!mounted) return;
    await context.read<DashboardProvider>().load(showLoading: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.pageBackground,
      body: SafeArea(
        child: Consumer<DashboardProvider>(
          builder: (context, dashboard, _) {
            if (dashboard.isLoading && !dashboard.hasLoaded) {
              return const LoadingView(message: 'Loading home…');
            }

            if (dashboard.hasError && !dashboard.hasLoaded) {
              return ErrorView(
                message: dashboard.errorMessage ?? 'Something went wrong.',
                onRetry: () => dashboard.load(),
              );
            }

            return RefreshIndicator(
              onRefresh: _onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppPalette.pagePadding,
                  AppPalette.pagePadding,
                  AppPalette.pagePadding,
                  UiConstants.pageBottomPadding,
                ),
                children: [
                  ..._buildPulse(dashboard),
                  if (dashboard.hasError && !dashboard.isEmpty) ...[
                    const SizedBox(height: 12),
                    Material(
                      color: Theme.of(context)
                          .colorScheme
                          .errorContainer
                          .withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 20,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                dashboard.errorMessage!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onErrorContainer,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
