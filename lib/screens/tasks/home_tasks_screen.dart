import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../models/home_task.dart';
import '../../providers/home_tasks_provider.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/tasks/home_task_tile.dart';
import 'add_home_task_screen.dart';
import 'home_task_detail_screen.dart';

/// Recurring household tasks — separate from asset maintenance records.
class HomeTasksScreen extends StatefulWidget {
  const HomeTasksScreen({super.key});

  @override
  State<HomeTasksScreen> createState() => _HomeTasksScreenState();
}

class _HomeTasksScreenState extends State<HomeTasksScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeTasksProvider>().load();
    });
  }

  Future<void> _addTask() async {
    final created = await Navigator.of(context).push<HomeTask>(
      MaterialPageRoute(builder: (_) => const AddHomeTaskScreen()),
    );
    if (created == null || !mounted) return;
    AppSnackBar.show(context, 'Task added');
  }

  Future<void> _openTask(HomeTask task) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HomeTaskDetailScreen(taskId: task.id),
      ),
    );
    if (!mounted) return;
    await context.read<HomeTasksProvider>().load(showLoading: false);
  }

  Future<void> _complete(HomeTask task) async {
    final provider = context.read<HomeTasksProvider>();
    final updated = await provider.completeTask(task.id);
    if (!mounted) return;
    if (updated == null) {
      AppSnackBar.show(
        context,
        provider.errorMessage ?? 'Could not complete task.',
        isError: true,
      );
      return;
    }
    AppSnackBar.show(
      context,
      'Completed · next due ${AppDateUtils.formatDate(updated.nextDueDate)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home Tasks'),
        actions: [
          Consumer<HomeTasksProvider>(
            builder: (context, tasks, _) {
              return TextButton(
                onPressed: () => tasks.setShowInactive(!tasks.showInactive),
                child: Text(
                  tasks.showInactive ? 'Hide inactive' : 'Show inactive',
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'home_tasks_fab',
        onPressed: _addTask,
        icon: const Icon(Icons.add),
        label: const Text('Add task'),
      ),
      body: Consumer<HomeTasksProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && !provider.hasLoaded) {
            return const LoadingView(message: 'Loading tasks…');
          }

          if (provider.hasError && !provider.hasLoaded) {
            return ErrorView(
              message: provider.errorMessage ?? 'Something went wrong.',
              onRetry: () => provider.load(),
            );
          }

          if (provider.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => provider.load(showLoading: false),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.sizeOf(context).height * 0.5,
                    ),
                    child: EmptyStateWidget(
                      icon: Icons.checklist_outlined,
                      title: provider.showInactive
                          ? 'No tasks yet'
                          : 'No active tasks',
                      subtitle:
                          'Add a task to get reminded before it is due, like testing smoke alarms or renewing insurance. Adding a common system in Assets can add its maintenance here.',
                      actionLabel: 'Add task',
                      onAction: _addTask,
                    ),
                  ),
                ],
              ),
            );
          }

          final tasks = provider.tasks;
          return RefreshIndicator(
            onRefresh: () => provider.load(showLoading: false),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                UiConstants.screenPadding,
                UiConstants.screenPadding,
                UiConstants.screenPadding,
                UiConstants.bottomFabClearance,
              ),
              itemCount: tasks.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  final overdue = provider.overdueCount;
                  final dueSoon = provider.dueSoonCount;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: UiConstants.itemGap),
                    child: SectionHeader(
                      title: 'Household checklist',
                      subtitle: [
                        if (overdue > 0) '$overdue overdue',
                        if (dueSoon > 0) '$dueSoon due soon',
                        '${tasks.length} task${tasks.length == 1 ? '' : 's'}',
                      ].join(' · '),
                    ),
                  );
                }

                final task = tasks[index - 1];
                return Padding(
                  padding: const EdgeInsets.only(bottom: UiConstants.itemGap),
                  child: HomeTaskTile(
                    task: task,
                    onTap: () => _openTask(task),
                    onComplete: task.isActive ? () => _complete(task) : null,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
