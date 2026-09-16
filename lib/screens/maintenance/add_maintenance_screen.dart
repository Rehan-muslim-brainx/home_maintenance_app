import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/ui_constants.dart';
import '../../core/utils/currency_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../models/maintenance_record.dart';
import '../../models/maintenance_type.dart';
import '../../providers/assets_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/receipt_image_service.dart';
import '../../services/reminder_scheduler.dart';
import '../../services/storage_service.dart';
import '../../storage/storage_exception.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/form_sticky_actions.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/forms/app_date_field.dart';
import '../../widgets/forms/app_dropdown_field.dart';
import '../../widgets/forms/app_text_field.dart';
import '../../widgets/forms/receipt_image_field.dart';

/// Form to create or edit a maintenance record for an asset.
class AddMaintenanceScreen extends StatefulWidget {
  const AddMaintenanceScreen({
    super.key,
    required this.assetId,
    required this.assetName,
    this.record,
  });

  final String assetId;
  final String assetName;

  /// When non-null, the form runs in edit mode.
  final MaintenanceRecord? record;

  bool get isEditing => record != null;

  @override
  State<AddMaintenanceScreen> createState() => _AddMaintenanceScreenState();
}

class _AddMaintenanceScreenState extends State<AddMaintenanceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _providerController = TextEditingController();
  final _notesController = TextEditingController();
  final _costController = TextEditingController();
  final _receiptService = ReceiptImageService();

  String? _maintenanceType;
  DateTime _serviceDate = DateTime.now();
  DateTime? _nextMaintenanceDate;
  String? _receiptImagePath;
  bool _submitted = false;
  bool _isSaving = false;
  bool _reminderManual = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.record;
    if (existing != null) {
      _maintenanceType = MaintenanceType.normalize(existing.maintenanceType);
      _serviceDate = existing.serviceDate;
      _nextMaintenanceDate = existing.nextMaintenanceDate;
      _receiptImagePath = existing.receiptImagePath;
      _reminderManual = existing.nextMaintenanceDate != null;
      _providerController.text = existing.serviceProvider ?? '';
      _notesController.text = existing.notes ?? '';
      if (existing.cost != null) {
        _costController.text = existing.cost!.toStringAsFixed(
          existing.cost! % 1 == 0 ? 0 : 2,
        );
      }
    }
  }

  @override
  void dispose() {
    _providerController.dispose();
    _notesController.dispose();
    _costController.dispose();
    super.dispose();
  }

  void _recalculateReminder() {
    if (_reminderManual) return;
    final type = MaintenanceType.fromLabel(_maintenanceType ?? '');
    if (type == null) {
      setState(() => _nextMaintenanceDate = null);
      return;
    }
    setState(() => _nextMaintenanceDate = type.nextReminderFrom(_serviceDate));
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    final storage = context.read<StorageService>();
    final dashboard = context.read<DashboardProvider>();
    final assets = context.read<AssetsProvider>();
    final reminders = context.read<ReminderScheduler>();
    final navigator = Navigator.of(context);

    try {
      String? persistedReceipt = _receiptImagePath;
      if (_receiptImagePath != null) {
        persistedReceipt =
            await _receiptService.persistReceipt(_receiptImagePath!);
      }

      final type = MaintenanceType.fromLabel(_maintenanceType!);
      final nextDate =
          _nextMaintenanceDate ?? type?.nextReminderFrom(_serviceDate);
      final cost = CurrencyUtils.parse(_costController.text);

      final MaintenanceRecord record;
      if (widget.isEditing) {
        record = await storage.updateMaintenanceRecord(
          MaintenanceRecord(
            id: widget.record!.id,
            assetId: widget.assetId,
            maintenanceType: _maintenanceType!,
            serviceDate: _serviceDate,
            cost: cost,
            serviceProvider: _optional(_providerController),
            notes: _optional(_notesController),
            receiptImagePath: persistedReceipt,
            nextMaintenanceDate: nextDate,
            repairStatus: widget.record!.repairStatus,
          ),
        );
      } else {
        record = await storage.addMaintenanceRecord(
          assetId: widget.assetId,
          maintenanceType: _maintenanceType!,
          serviceDate: _serviceDate,
          cost: cost,
          serviceProvider: _optional(_providerController),
          notes: _optional(_notesController),
          receiptImagePath: persistedReceipt,
          nextMaintenanceDate: nextDate,
        );
      }

      await dashboard.load(showLoading: false);
      await assets.load(showLoading: false);
      try {
        await reminders.resyncAll();
      } catch (_) {
        // Native plugin may be unavailable in tests.
      }
      if (!mounted) return;
      navigator.pop(record);
    } on StorageException catch (error) {
      if (!mounted) return;
      AppSnackBar.show(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        widget.isEditing
            ? 'Could not update maintenance record.'
            : 'Could not save maintenance record.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  String? _validateCost(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = CurrencyUtils.parse(value);
    if (parsed == null) return 'Enter a valid cost';
    if (parsed < 0) return 'Cost cannot be negative';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = widget.isEditing ? 'Edit maintenance' : 'Add maintenance';
    final actionLabel =
        widget.isEditing ? 'Save changes' : 'Save maintenance';

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(title),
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
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    Text(
                      widget.assetName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppDropdownField<String>(
                      label: 'Maintenance Type *',
                      hint: 'Select type',
                      prefixIcon: Icons.build_outlined,
                      value: _maintenanceType,
                      items: MaintenanceType.labels
                          .map(
                            (label) => DropdownMenuItem(
                              value: label,
                              child: Text(label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _maintenanceType = value;
                          _reminderManual = false;
                        });
                        _recalculateReminder();
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Maintenance type is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppDateField(
                      label: 'Service Date *',
                      value: _serviceDate,
                      optional: false,
                      lastDate: DateTime.now(),
                      onChanged: (date) {
                        if (date == null) return;
                        setState(() {
                          _serviceDate = date;
                          if (!_reminderManual) {
                            final type = MaintenanceType.fromLabel(
                              _maintenanceType ?? '',
                            );
                            _nextMaintenanceDate =
                                type?.nextReminderFrom(date);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppTextField(
                      controller: _costController,
                      label: 'Cost',
                      hint: '0.00',
                      prefixIcon: Icons.attach_money,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      textInputAction: TextInputAction.next,
                      validator: _validateCost,
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppTextField(
                      controller: _providerController,
                      label: 'Service Provider',
                      hint: 'Technician or company name',
                      prefixIcon: Icons.engineering_outlined,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppTextField(
                      controller: _notesController,
                      label: 'Notes',
                      hint: 'Details about the work done',
                      prefixIcon: Icons.notes_outlined,
                      maxLines: 3,
                      maxLength: AppConstants.maxNotesLength,
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    ReceiptImageField(
                      imagePath: _receiptImagePath,
                      onChanged: (path) =>
                          setState(() => _receiptImagePath = path),
                    ),
                    const SizedBox(height: UiConstants.sectionGap),
                    const SectionHeader(title: 'Next maintenance'),
                    const SizedBox(height: 4),
                    Text(
                      _nextMaintenanceDate == null
                          ? 'Select a type to suggest the next service date.'
                          : 'Suggested: ${AppDateUtils.formatDate(_nextMaintenanceDate!)}'
                              '${_reminderManual ? ' (custom)' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppDateField(
                      label: 'Next Maintenance Date',
                      value: _nextMaintenanceDate,
                      firstDate: _serviceDate,
                      onChanged: (date) {
                        setState(() {
                          _nextMaintenanceDate = date;
                          _reminderManual = date != null;
                          if (date == null) {
                            _reminderManual = false;
                            _recalculateReminder();
                          }
                        });
                      },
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
                isBusy: _isSaving,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
