import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/maintenance_template_catalog.dart';
import '../../core/constants/ui_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../models/home_task.dart';
import '../../models/maintenance_template.dart';
import '../../providers/home_tasks_provider.dart';
import '../../services/maintenance_plan_service.dart';
import '../../services/maintenance_planner.dart';
import '../../services/reminder_scheduler.dart';
import '../../services/storage_service.dart';
import '../../storage/app_settings_service.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/soft_empty_banner.dart';
import '../setup/home_setup_screen.dart';
import '../tasks/home_task_detail_screen.dart';

class _PlanRow {
  const _PlanRow({
    required this.task,
    required this.template,
    required this.assetName,
    required this.dueDate,
  });

  /// Null for a pending preview row (not a task yet).
  final HomeTask? task;
  final MaintenanceTemplate template;
  final String assetName;
  final DateTime dueDate;

  bool get isPreview => task == null;
}

/// Shows the maintenance plan, grouped by when items are due.
///
/// Lists HomeTasks recorded in the plan ledger, plus pending ledger items
/// (first due beyond the 90-day window) as read-only preview rows. Preview
/// rows are not tasks, so they never count in task totals or Home Health.
class MaintenancePlanScreen extends StatefulWidget {
  const MaintenancePlanScreen({super.key});

  @override
  State<MaintenancePlanScreen> createState() => _MaintenancePlanScreenState();
}

class _MaintenancePlanScreenState extends State<MaintenancePlanScreen> {
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  Map<PlanSection, List<_PlanRow>> _sections = const {};

  @override
  void initState() {
    super.initState();
    _refreshSilently();
  }

  /// Promotes pending items that entered the window, then loads. Failures
  /// are ignored here; the Refresh button reports errors.
  Future<void> _refreshSilently() async {
    try {
      await _planService().refresh();
    } catch (error) {
      debugPrint('Plan refresh on open skipped: $error');
    }
    if (mounted) await _load();
  }

  MaintenancePlanService _planService() => MaintenancePlanService(
    storage: context.read<StorageService>(),
    settings: context.read<AppSettingsService>(),
    homeTasks: context.read<HomeTasksProvider>(),
    reminderScheduler: context.read<ReminderScheduler>(),
  );

  Future<void> _load() async {
    final storage = context.read<StorageService>();
    final settings = context.read<AppSettingsService>();
    try {
      final ledger = settings.planLedger;
      if (ledger == null) {
        throw StateError('unreadable ledger');
      }
      final tasks = await storage.getAllHomeTasks();
      final assets = await storage.getAllAssets();
      final taskById = {for (final t in tasks) t.id: t};
      final assetNameById = {for (final a in assets) a.id: a.displayTitle};
      final today = DateTime.now();

      final sections = <PlanSection, List<_PlanRow>>{};
      for (final entry in ledger.entries) {
        final templateId = MaintenancePlanner.templateIdFromKey(entry.key);
        final template = templateId == null
            ? null
            : MaintenanceTemplateCatalog.byId(templateId);
        if (template == null) continue;

        final _PlanRow row;
        if (MaintenancePlanner.isPending(entry.value)) {
          final assetId = MaintenancePlanner.assetIdFromKey(entry.key);
          final assetName = assetNameById[assetId];
          if (assetName == null) continue; // asset deleted
          row = _PlanRow(
            task: null,
            template: template,
            assetName: assetName,
            dueDate: MaintenancePlanner.firstDueDate(template, today),
          );
        } else {
          final task = taskById[entry.value];
          if (task == null || !task.isActive) continue; // deleted or paused
          row = _PlanRow(
            task: task,
            template: template,
            assetName: assetNameById[task.assetId] ?? '',
            dueDate: task.nextDueDate,
          );
        }
        final section = MaintenancePlanner.sectionFor(
          dueDate: row.dueDate,
          isSeasonal: template.isSeasonal,
          today: today,
        );
        sections.putIfAbsent(section, () => []).add(row);
      }
      for (final rows in sections.values) {
        rows.sort((a, b) {
          final byDate = a.dueDate.compareTo(b.dueDate);
          if (byDate != 0) return byDate;
          return MaintenanceTemplateCatalog.compareByPriorityThenFrequency(
            a.template,
            b.template,
          );
        });
      }
      if (!mounted) return;
      setState(() {
        _sections = sections;
        _error = null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Your maintenance plan could not be loaded.';
        _loading = false;
      });
    }
  }

  Future<void> _refreshPlan() async {
    setState(() => _refreshing = true);
    final service = _planService();
    try {
      final created = await service.refresh();
      if (!mounted) return;
      AppSnackBar.show(
        context,
        created == 0
            ? 'Your plan is up to date.'
            : 'Added $created ${created == 1 ? 'task' : 'tasks'} to your plan.',
      );
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        'Could not refresh your plan. Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
    await _load();
  }

  Future<void> _openTask(HomeTask? task) async {
    if (task == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HomeTaskDetailScreen(taskId: task.id),
      ),
    );
    if (mounted) await _load();
  }

  void _openHomeSetup() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomeSetupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance plan'),
        actions: [
          _refreshing
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh my plan',
                  onPressed: _loading ? null : _refreshPlan,
                ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = _error;
    if (error != null) {
      return ListView(
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          AppCard(
            child: SoftEmptyBanner(
              icon: Icons.error_outline,
              title: 'Something went wrong',
              subtitle: error,
            ),
          ),
        ],
      );
    }

    if (_sections.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SoftEmptyBanner(
                  icon: Icons.event_note_outlined,
                  title: 'Get a maintenance plan for your home',
                  subtitle: 'Tell us what your home has and we will tell you what to look after, and when.',
                ),
                const SizedBox(height: 8),
                FilledButton.tonal(
                  onPressed: _openHomeSetup,
                  child: const Text('Go to Home setup'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    const order = [
      (PlanSection.overdue, 'Overdue', 'Past their due date'),
      (PlanSection.thisMonth, 'This month', 'Due before the month ends'),
      (PlanSection.seasonal, 'Seasonal', 'Best done at a certain time of year'),
      (PlanSection.upcoming, 'Upcoming', 'Coming up in later months'),
    ];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          for (final (section, title, subtitle) in order)
            if (_sections[section]?.isNotEmpty ?? false) ...[
              SectionHeader(
                title: '$title (${_sections[section]!.length})',
                subtitle: subtitle,
              ),
              const SizedBox(height: UiConstants.itemGap),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final row in _sections[section]!)
                      _PlanTile(
                        row: row,
                        overdue: section == PlanSection.overdue,
                        onTap: row.isPreview ? null : () => _openTask(row.task),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: UiConstants.sectionGap),
            ],
          const SizedBox(height: UiConstants.pageBottomPadding),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.row,
    required this.overdue,
    required this.onTap,
  });

  final _PlanRow row;
  final bool overdue;

  /// Null for read-only preview rows.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final template = row.template;
    final priorityColor = switch (template.priority) {
      TemplatePriority.high => colors.error,
      TemplatePriority.medium => colors.tertiary,
      TemplatePriority.low => colors.outline,
    };
    final due = row.isPreview
        ? 'Due ${DateFormat('MMMM yyyy').format(row.dueDate)}'
        : 'Due ${AppDateUtils.formatDate(row.dueDate)}';
    final subtitleParts = [if (row.assetName.isNotEmpty) row.assetName, due];

    return ListTile(
      onTap: onTap,
      // Decorative: the priority is also spoken from the label below.
      leading: ExcludeSemantics(
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: priorityColor,
            shape: BoxShape.circle,
          ),
        ),
      ),
      minLeadingWidth: 12,
      title: Text(row.task?.title ?? template.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subtitleParts.join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(
              color: overdue ? colors.error : colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _Label(
                text: '${template.priority.label} priority',
                color: priorityColor,
              ),
              if (template.isProfessionalRecommended)
                _Label(text: 'Pro recommended', color: colors.primary),
              if (row.isPreview)
                _Label(text: 'Added closer to the time', color: colors.outline),
            ],
          ),
        ],
      ),
      trailing: row.isPreview ? null : const Icon(Icons.chevron_right),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
