import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../models/asset.dart';
import '../../models/dashboard_item.dart';
import '../../models/home_health_score.dart';
import '../../navigation/app_tab_controller.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/home_health_actions.dart';
import '../../storage/app_settings_service.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/soft_empty_banner.dart';
import '../../widgets/dashboard/dashboard_header.dart';
import '../../widgets/dashboard/dashboard_health_score_card.dart';
import '../../widgets/dashboard/dashboard_item_card.dart';
import '../../widgets/dashboard/dashboard_quick_actions.dart';
import '../../widgets/dashboard/dashboard_spending_section.dart';
import '../../widgets/dashboard/dashboard_stat_card.dart';
import '../assets/add_asset_screen.dart';
import '../assets/asset_detail_screen.dart';
import '../maintenance/add_maintenance_screen.dart';
import '../maintenance/maintenance_detail_screen.dart';
import '../plan/maintenance_plan_screen.dart';
import '../repairs/add_repair_screen.dart';
import '../repairs/repair_detail_screen.dart';
import '../setup/home_setup_screen.dart';
import '../tasks/add_home_task_screen.dart';
import '../tasks/home_task_detail_screen.dart';

/// Home dashboard — attention-first overview from local data.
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

  /// Home Health top section: hero, "Needs attention", summary tiles.
  List<Widget> _buildHealthSection(DashboardProvider dashboard) {
    final today = DateTime.now();
    final counts = HomeHealthActions.counts(
      tasks: dashboard.tasks,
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
        assets: dashboard.assets,
        repairs: dashboard.repairs,
        setupStatus: null,
        hasPlan: true,
        today: today,
      );
    }

    final colors = Theme.of(context).colorScheme;
    final tabs = context.read<AppTabController>();

    return [
      DashboardHealthScoreCard(
        score: dashboard.healthScore,
        compact: true,
        rangeLabel: HomeHealthActions.scoreLabel(dashboard.healthScore.overall),
        summary: HomeHealthActions.summaryLine(counts),
      ),
      const SizedBox(height: UiConstants.sectionGap),
      const SectionHeader(title: 'Needs attention'),
      const SizedBox(height: UiConstants.itemGap),
      if (actions.isEmpty)
        const AppCard(
          child: SoftEmptyBanner(
            icon: Icons.check_circle_outline,
            title: 'Nothing needs attention',
            subtitle: 'No overdue tasks, expiring warranties or open repairs.',
          ),
        )
      else
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final action in actions)
                ListTile(
                  leading: Icon(
                    _healthActionIcon(action.kind),
                    color: action.kind == HealthActionKind.overdueTask
                        ? colors.error
                        : colors.primary,
                  ),
                  title: Text(
                    action.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openHealthAction(action),
                ),
            ],
          ),
        ),
      const SizedBox(height: UiConstants.itemGap),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: DashboardStatCard(
              icon: Icons.warning_amber_rounded,
              value: '${counts.overdueTasks}',
              label: 'Overdue',
              emphasize: counts.overdueTasks > 0,
              onTap: () => tabs.goTo(AppTabController.tasks),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DashboardStatCard(
              icon: Icons.event_outlined,
              value: '${counts.dueThisWeek}',
              label: 'Due this week',
              onTap: () => tabs.goTo(AppTabController.tasks),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DashboardStatCard(
              icon: Icons.verified_outlined,
              value: '${counts.warrantiesExpiring}',
              label: 'Warranties',
              onTap: () => tabs.goTo(AppTabController.assets),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DashboardStatCard(
              icon: Icons.handyman_outlined,
              value: '${counts.activeRepairs}',
              label: 'Repairs',
              emphasize: counts.activeRepairs > 0,
              onTap: () => tabs.goTo(AppTabController.assets),
            ),
          ),
        ],
      ),
      const SizedBox(height: UiConstants.sectionGap),
    ];
  }

  static IconData _healthActionIcon(HealthActionKind kind) => switch (kind) {
        HealthActionKind.overdueTask => Icons.warning_amber_rounded,
        HealthActionKind.taskDueSoon => Icons.event_outlined,
        HealthActionKind.warrantyExpiring => Icons.verified_outlined,
        HealthActionKind.activeRepair => Icons.handyman_outlined,
        HealthActionKind.buildPlan => Icons.home_outlined,
        HealthActionKind.viewPlan => Icons.event_note_outlined,
      };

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
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AddAssetScreen()),
    );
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

            if (dashboard.isEmpty) {
              return RefreshIndicator(
                onRefresh: _onRefresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(UiConstants.screenPadding),
                  children: [
                    const DashboardHeader(),
                    const SizedBox(height: UiConstants.itemGap),
                    ..._buildHealthSection(dashboard),
                    DashboardHealthScoreCard(
                      score: dashboard.healthScore,
                      onRecommendationTap: _openRecommendation,
                    ),
                    const SizedBox(height: UiConstants.emptyStateTopGap),
                    EmptyStateWidget(
                      icon: Icons.home_outlined,
                      title: 'Your home is ready to track',
                      subtitle:
                          'Add an asset or home task to see what needs attention.',
                      actionLabel: 'Add asset',
                      onAction: _addAsset,
                    ),
                    const SizedBox(height: UiConstants.sectionGap),
                    const SectionHeader(title: 'Quick Actions'),
                    const SizedBox(height: UiConstants.itemGap),
                    DashboardQuickActions(
                      onAddAsset: _addAsset,
                      onLogMaintenance: _logMaintenance,
                      onAddRepair: _addRepair,
                      onAddHomeTask: _addHomeTask,
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: _onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  UiConstants.screenPadding,
                  UiConstants.screenPadding,
                  UiConstants.screenPadding,
                  UiConstants.pageBottomPadding,
                ),
                children: [
                  const DashboardHeader(),
                  const SizedBox(height: UiConstants.itemGap),
                  ..._buildHealthSection(dashboard),
                  DashboardHealthScoreCard(
                    score: dashboard.healthScore,
                    onRecommendationTap: _openRecommendation,
                  ),
                  const SizedBox(height: UiConstants.sectionGap),
                  const SectionHeader(
                    title: 'Home Overview',
                    subtitle: 'Snapshot of your home',
                  ),
                  const SizedBox(height: UiConstants.itemGap),
                  _OverviewGrid(dashboard: dashboard),
                  const SizedBox(height: UiConstants.sectionGap),
                  SectionHeader(
                    title: 'Attention Required',
                    subtitle: dashboard.attentionItems.isEmpty
                        ? 'Nothing urgent right now'
                        : 'Most important items first',
                  ),
                  const SizedBox(height: UiConstants.itemGap),
                  if (dashboard.attentionItems.isEmpty)
                    const SoftEmptyBanner(
                      icon: Icons.check_circle_outline,
                      title: 'You\'re caught up',
                      subtitle: 'No overdue items or active repairs.',
                    )
                  else
                    ...dashboard.attentionItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(
                          bottom: UiConstants.itemGap,
                        ),
                        child: DashboardItemCard(
                          item: item,
                          onTap: () => _openItem(item),
                        ),
                      ),
                    ),
                  const SizedBox(height: UiConstants.sectionGap),
                  SectionHeader(
                    title: 'Upcoming',
                    subtitle: dashboard.upcomingItems.isEmpty
                        ? 'Nothing due soon'
                        : 'Maintenance, tasks, and warranties',
                  ),
                  const SizedBox(height: UiConstants.itemGap),
                  if (dashboard.upcomingItems.isEmpty)
                    const SoftEmptyBanner(
                      icon: Icons.event_available_outlined,
                      title: 'All clear ahead',
                      subtitle: 'No upcoming items in the near term.',
                    )
                  else
                    ...dashboard.upcomingItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(
                          bottom: UiConstants.itemGap,
                        ),
                        child: DashboardItemCard(
                          item: item,
                          onTap: () => _openItem(item),
                        ),
                      ),
                    ),
                  const SizedBox(height: UiConstants.sectionGap),
                  SectionHeader(
                    title: 'Spending',
                    subtitle: 'From maintenance and repairs',
                    trailing: TextButton(
                      onPressed: () {
                        context
                            .read<AppTabController>()
                            .goTo(AppTabController.spending);
                      },
                      child: const Text('Details'),
                    ),
                  ),
                  const SizedBox(height: UiConstants.itemGap),
                  DashboardSpendingSection(
                    summary: dashboard.spendingSummary,
                    onTap: () {
                      context
                          .read<AppTabController>()
                          .goTo(AppTabController.spending);
                    },
                  ),
                  const SizedBox(height: UiConstants.sectionGap),
                  const SectionHeader(
                    title: 'Quick Actions',
                    subtitle: 'Jump into common tasks',
                  ),
                  const SizedBox(height: UiConstants.itemGap),
                  DashboardQuickActions(
                    onAddAsset: _addAsset,
                    onLogMaintenance: _logMaintenance,
                    onAddRepair: _addRepair,
                    onAddHomeTask: _addHomeTask,
                  ),
                  if (dashboard.hasError) ...[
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

class _OverviewGrid extends StatelessWidget {
  const _OverviewGrid({required this.dashboard});

  final DashboardProvider dashboard;

  @override
  Widget build(BuildContext context) {
    final tabs = context.read<AppTabController>();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DashboardStatCard(
                icon: Icons.devices_other_rounded,
                value: '${dashboard.totalAssets}',
                label: 'Total Assets',
                onTap: () => tabs.goTo(AppTabController.assets),
              ),
            ),
            const SizedBox(width: UiConstants.itemGap),
            Expanded(
              child: DashboardStatCard(
                icon: Icons.build_outlined,
                value: '${dashboard.maintenanceDueCount}',
                label: 'Maintenance Due',
                emphasize: dashboard.maintenanceDueCount > 0,
                onTap: () => tabs.goTo(AppTabController.maintenance),
              ),
            ),
          ],
        ),
        const SizedBox(height: UiConstants.itemGap),
        Row(
          children: [
            Expanded(
              child: DashboardStatCard(
                icon: Icons.warning_amber_rounded,
                value: '${dashboard.overdueItemsCount}',
                label: 'Overdue Items',
                emphasize: dashboard.overdueItemsCount > 0,
                onTap: () {
                  if (dashboard.overdueItemsCount > 0) {
                    tabs.goTo(AppTabController.maintenance);
                  } else {
                    tabs.goTo(AppTabController.tasks);
                  }
                },
              ),
            ),
            const SizedBox(width: UiConstants.itemGap),
            Expanded(
              child: DashboardStatCard(
                icon: Icons.verified_outlined,
                value: '${dashboard.warrantyExpiringCount}',
                label: 'Warranties Expiring',
                emphasize: dashboard.warrantyExpiringCount > 0,
                onTap: () => tabs.goTo(AppTabController.assets),
              ),
            ),
          ],
        ),
        const SizedBox(height: UiConstants.itemGap),
        DashboardStatCard(
          icon: Icons.handyman_outlined,
          value: '${dashboard.activeRepairsCount}',
          label: 'Active Repairs',
          emphasize: dashboard.activeRepairsCount > 0,
          onTap: () => tabs.goTo(AppTabController.assets),
        ),
      ],
    );
  }
}
