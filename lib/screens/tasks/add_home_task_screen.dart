import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/ui_constants.dart';
import '../../models/home_task.dart';
import '../../models/home_task_category.dart';
import '../../models/task_frequency.dart';
import '../../providers/home_tasks_provider.dart';
import '../../storage/storage_exception.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/form_sticky_actions.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/forms/app_date_field.dart';
import '../../widgets/forms/app_dropdown_field.dart';
import '../../widgets/forms/app_text_field.dart';

/// Create or edit a recurring home task (not asset maintenance).
class AddHomeTaskScreen extends StatefulWidget {
  const AddHomeTaskScreen({super.key, this.task});

  final HomeTask? task;

  bool get isEditing => task != null;

  @override
  State<AddHomeTaskScreen> createState() => _AddHomeTaskScreenState();
}

class _AddHomeTaskScreenState extends State<AddHomeTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  final _customDaysController = TextEditingController();

  String? _category;
  TaskFrequency _frequency = TaskFrequency.monthly;
  DateTime? _nextDueDate;
  DateTime? _lastCompletedDate;
  bool _isActive = true;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.task;
    if (existing != null) {
      _titleController.text = existing.title;
      _descriptionController.text = existing.description ?? '';
      _notesController.text = existing.notes ?? '';
      _category = HomeTaskCategory.normalize(existing.category);
      _frequency = existing.frequency;
      _nextDueDate = existing.nextDueDate;
      _lastCompletedDate = existing.lastCompletedDate;
      _isActive = existing.isActive;
      if (existing.frequency == TaskFrequency.custom) {
        _customDaysController.text = '${existing.effectiveIntervalDays}';
      }
    } else {
      _nextDueDate = DateTime.now().add(const Duration(days: 7));
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    _customDaysController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    FocusScope.of(context).unfocus();
    final provider = context.read<HomeTasksProvider>();
    final navigator = Navigator.of(context);

    final customDays = _frequency == TaskFrequency.custom
        ? int.tryParse(_customDaysController.text.trim())
        : null;

    try {
      final HomeTask? result;
      if (widget.isEditing) {
        final existing = widget.task!;
        result = await provider.updateTask(
          HomeTask(
            id: existing.id,
            title: _titleController.text.trim(),
            category: _category!,
            description: _optional(_descriptionController),
            assetId: existing.assetId,
            frequency: _frequency,
            customIntervalDays:
                _frequency == TaskFrequency.custom ? customDays : null,
            intervalDays: _frequency == TaskFrequency.custom
                ? customDays
                : _frequency.presetIntervalDays,
            nextDueDate: _nextDueDate!,
            lastCompletedDate: _lastCompletedDate,
            notes: _optional(_notesController),
            isActive: _isActive,
            createdAt: existing.createdAt,
            completionHistory: existing.completionHistory,
          ),
        );
      } else {
        result = await provider.addTask(
          title: _titleController.text.trim(),
          category: _category!,
          description: _optional(_descriptionController),
          frequency: _frequency,
          customIntervalDays: customDays,
          nextDueDate: _nextDueDate!,
          lastCompletedDate: _lastCompletedDate,
          notes: _optional(_notesController),
          isActive: _isActive,
        );
      }

      if (!mounted) return;
      if (result == null) {
        AppSnackBar.show(
          context,
          provider.errorMessage ??
              (widget.isEditing
                  ? 'Could not update task.'
                  : 'Could not save task.'),
          isError: true,
        );
        return;
      }
      navigator.pop(result);
    } on StorageException catch (error) {
      if (!mounted) return;
      AppSnackBar.show(context, error.message, isError: true);
    }
  }

  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  String? _validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) return 'Title is required';
    return null;
  }

  String? _validateCategory(String? value) {
    if (value == null || value.isEmpty) return 'Category is required';
    return null;
  }

  String? _validateCustomDays(String? value) {
    if (_frequency != TaskFrequency.custom) return null;
    final days = int.tryParse(value?.trim() ?? '');
    if (days == null || days <= 0) return 'Enter days greater than 0';
    return null;
  }

  String? _validateNextDue(DateTime? value) {
    if (value == null) return 'Next due date is required';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaving = context.watch<HomeTasksProvider>().isSaving;
    final actionLabel = widget.isEditing ? 'Save changes' : 'Add task';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit task' : 'Add task'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(UiConstants.screenPadding),
                  children: [
                    Text(
                      'Home tasks are household chores — separate from asset maintenance records.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: UiConstants.sectionGap),
                    AppTextField(
                      controller: _titleController,
                      label: 'Title',
                      hint: 'e.g. Check smoke detectors',
                      prefixIcon: Icons.task_alt_outlined,
                      textInputAction: TextInputAction.next,
                      maxLength: AppConstants.maxNameLength,
                      validator: _validateTitle,
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppDropdownField<String>(
                      label: 'Category',
                      value: _category,
                      prefixIcon: Icons.category_outlined,
                      items: HomeTaskCategory.labels
                          .map(
                            (label) => DropdownMenuItem(
                              value: label,
                              child: Text(label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _category = value),
                      validator: _validateCategory,
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppTextField(
                      controller: _descriptionController,
                      label: 'Description',
                      hint: 'Optional details',
                      prefixIcon: Icons.notes_outlined,
                      maxLines: 3,
                      maxLength: AppConstants.maxNotesLength,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: UiConstants.sectionGap),
                    const SectionHeader(title: 'Schedule'),
                    const SizedBox(height: UiConstants.itemGap),
                    AppDropdownField<TaskFrequency>(
                      label: 'Frequency',
                      value: _frequency,
                      prefixIcon: Icons.repeat_outlined,
                      items: TaskFrequency.values
                          .map(
                            (freq) => DropdownMenuItem(
                              value: freq,
                              child: Text(freq.label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _frequency = value);
                      },
                    ),
                    if (_frequency == TaskFrequency.custom) ...[
                      const SizedBox(height: UiConstants.itemGap),
                      AppTextField(
                        controller: _customDaysController,
                        label: 'Custom interval (days)',
                        hint: 'e.g. 45',
                        prefixIcon: Icons.timelapse_outlined,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: _validateCustomDays,
                      ),
                    ],
                    const SizedBox(height: UiConstants.itemGap),
                    FormField<DateTime>(
                      initialValue: _nextDueDate,
                      validator: (_) => _validateNextDue(_nextDueDate),
                      builder: (state) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppDateField(
                              label: 'Next due date',
                              value: _nextDueDate,
                              optional: false,
                              onChanged: (date) {
                                setState(() => _nextDueDate = date);
                                state.didChange(date);
                              },
                            ),
                            if (state.hasError)
                              Padding(
                                padding: const EdgeInsets.only(top: 6, left: 12),
                                child: Text(
                                  state.errorText!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppDateField(
                      label: 'Last completed',
                      value: _lastCompletedDate,
                      lastDate: DateTime.now(),
                      onChanged: (date) =>
                          setState(() => _lastCompletedDate = date),
                    ),
                    const SizedBox(height: UiConstants.sectionGap),
                    AppTextField(
                      controller: _notesController,
                      label: 'Notes',
                      hint: 'Reminders, tips, contacts…',
                      prefixIcon: Icons.sticky_note_2_outlined,
                      maxLines: 3,
                      maxLength: AppConstants.maxNotesLength,
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active'),
                      subtitle: Text(
                        _isActive
                            ? 'Task appears in the due list'
                            : 'Task is paused / hidden from active list',
                      ),
                      value: _isActive,
                      onChanged: (value) => setState(() => _isActive = value),
                    ),
                    SizedBox(
                      height: MediaQuery.viewInsetsOf(context).bottom + 24,
                    ),
                  ],
                ),
              ),
              FormStickyActions(
                label: actionLabel,
                onPressed: _save,
                isBusy: isSaving,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
