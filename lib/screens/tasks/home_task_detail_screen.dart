import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../models/home_task.dart';
import '../../models/home_task_status.dart';
import '../../providers/home_tasks_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_confirm_dialog.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/common/info_row.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/status_chip.dart';
import 'add_home_task_screen.dart';

/// Detail view for a single home task with history and actions.
class HomeTaskDetailScreen extends StatefulWidget {
  const HomeTaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  State<HomeTaskDetailScreen> createState() => _HomeTaskDetailScreenState();
}

class _HomeTaskDetailScreenState extends State<HomeTaskDetailScreen> {
  HomeTask? _task;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final task =
          await context.read<HomeTasksProvider>().getById(widget.taskId);
      if (!mounted) return;
      setState(() {
        _task = task;
        _loading = false;
        _error = task == null ? 'Task not found.' : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load task.';
      });
    }
  }

  Future<void> _complete() async {
    final provider = context.read<HomeTasksProvider>();
    final updated = await provider.completeTask(widget.taskId);
    if (!mounted) return;
    if (updated == null) {
      AppSnackBar.show(
        context,
        provider.errorMessage ?? 'Could not complete task.',
        isError: true,
      );
      return;
    }
    setState(() => _task = updated);
    AppSnackBar.show(
      context,
      'Completed · next due ${AppDateUtils.formatDate(updated.nextDueDate)}',
    );
  }

  Future<void> _edit() async {
    final current = _task;
    if (current == null) return;
    final updated = await Navigator.of(context).push<HomeTask>(
      MaterialPageRoute(
        builder: (_) => AddHomeTaskScreen(task: current),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() => _task = updated);
    AppSnackBar.show(context, 'Task updated');
  }

  Future<void> _toggleActive() async {
    final task = _task;
    if (task == null) return;
    final provider = context.read<HomeTasksProvider>();
    final ok = await provider.setActive(task.id, !task.isActive);
    if (!mounted) return;
    if (!ok) {
      AppSnackBar.show(
        context,
        provider.errorMessage ?? 'Could not update status.',
        isError: true,
      );
      return;
    }
    await _load();
    if (!mounted) return;
    AppSnackBar.show(
      context,
      task.isActive ? 'Task deactivated' : 'Task activated',
    );
  }

  Future<void> _delete() async {
    final task = _task;
    if (task == null) return;
    final confirmed = await AppConfirmDialog.show(
      context: context,
      title: 'Delete task?',
      message: 'Delete "${task.title}" permanently?',
    );
    if (!confirmed || !mounted) return;
    final provider = context.read<HomeTasksProvider>();
    final ok = await provider.deleteTask(task.id);
    if (!mounted) return;
    if (!ok) {
      AppSnackBar.show(
        context,
        provider.errorMessage ?? 'Could not delete.',
        isError: true,
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final task = _task;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final saving = context.watch<HomeTasksProvider>().isSaving;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task'),
        actions: [
          if (task != null) ...[
            IconButton(
              tooltip: 'Edit',
              onPressed: saving ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'toggle') _toggleActive();
                if (value == 'delete') _delete();
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'toggle',
                  child: Text(task.isActive ? 'Deactivate' : 'Activate'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete'),
                ),
              ],
            ),
          ],
        ],
      ),
      body: _buildBody(context, task, theme, colors, saving),
    );
  }

  Widget _buildBody(
    BuildContext context,
    HomeTask? task,
    ThemeData theme,
    ColorScheme colors,
    bool saving,
  ) {
    if (_loading && task == null) {
      return const LoadingView(message: 'Loading task…');
    }

    if (_error != null && task == null) {
      return ErrorView(message: _error!, onRetry: _load);
    }

    final loaded = task!;
    final status = loaded.status;

    return ListView(
      padding: const EdgeInsets.all(UiConstants.screenPadding),
      children: [
        Text(
          loaded.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            StatusChip(
              label: status.label,
              status: switch (status) {
                HomeTaskStatus.overdue => ChipStatus.danger,
                HomeTaskStatus.dueToday => ChipStatus.warning,
                HomeTaskStatus.dueSoon => ChipStatus.warning,
                HomeTaskStatus.upToDate => ChipStatus.ok,
                HomeTaskStatus.inactive => ChipStatus.neutral,
              },
            ),
            StatusChip(
              label: loaded.category,
              status: ChipStatus.neutral,
            ),
          ],
        ),
        if (loaded.description != null &&
            loaded.description!.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            loaded.description!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: UiConstants.sectionGap),
        const SectionHeader(title: 'Schedule'),
        const SizedBox(height: UiConstants.itemGap),
        AppCard(
          child: Column(
            children: [
              InfoRow(
                icon: Icons.repeat_outlined,
                label: 'Frequency',
                value: loaded.frequencyLabel,
              ),
              InfoRow(
                icon: Icons.event_outlined,
                label: 'Next due',
                value: AppDateUtils.formatDate(loaded.nextDueDate),
              ),
              InfoRow(
                icon: Icons.event_available_outlined,
                label: 'Last completed',
                value: loaded.lastCompletedDate == null
                    ? '—'
                    : AppDateUtils.formatDate(loaded.lastCompletedDate!),
              ),
              if (loaded.notes != null && loaded.notes!.trim().isNotEmpty)
                InfoRow(
                  icon: Icons.sticky_note_2_outlined,
                  label: 'Notes',
                  value: loaded.notes!,
                  multiline: true,
                ),
            ],
          ),
        ),
        const SizedBox(height: UiConstants.sectionGap),
        SectionHeader(
          title: 'History',
          subtitle: loaded.completionHistory.isEmpty
              ? 'No completions yet'
              : '${loaded.completionHistory.length} recent'
                  '${loaded.completionHistory.length == 1 ? '' : 's'}',
        ),
        const SizedBox(height: UiConstants.itemGap),
        if (loaded.completionHistory.isEmpty)
          AppCard(
            child: Text(
              'Completing this task will log dates here and advance the next due date.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          )
        else
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < loaded.completionHistory.length; i++) ...[
                  if (i > 0) const Divider(height: 16),
                  InfoRow(
                    icon: Icons.check_circle_outline,
                    label: 'Completed',
                    value: AppDateUtils.formatDate(
                      loaded.completionHistory[i],
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: UiConstants.sectionGap),
        if (loaded.isActive)
          FilledButton.icon(
            onPressed: saving ? null : _complete,
            icon: const Icon(Icons.check_rounded),
            label: const Text('Mark complete'),
          ),
        const SizedBox(height: UiConstants.pageBottomPadding),
      ],
    );
  }
}
