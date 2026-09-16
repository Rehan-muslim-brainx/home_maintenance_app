import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/ui_constants.dart';
import '../../core/utils/currency_utils.dart';
import '../../models/repair_record.dart';
import '../../models/repair_status.dart';
import '../../providers/assets_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/receipt_image_service.dart';
import '../../services/storage_service.dart';
import '../../storage/storage_exception.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/form_sticky_actions.dart';
import '../../widgets/forms/app_date_field.dart';
import '../../widgets/forms/app_dropdown_field.dart';
import '../../widgets/forms/app_text_field.dart';
import '../../widgets/forms/receipt_image_field.dart';

/// Form to create or edit a repair record for an asset.
class AddRepairScreen extends StatefulWidget {
  const AddRepairScreen({
    super.key,
    required this.assetId,
    required this.assetName,
    this.repair,
  });

  final String assetId;
  final String assetName;
  final RepairRecord? repair;

  bool get isEditing => repair != null;

  @override
  State<AddRepairScreen> createState() => _AddRepairScreenState();
}

class _AddRepairScreenState extends State<AddRepairScreen> {
  final _formKey = GlobalKey<FormState>();
  final _issueController = TextEditingController();
  final _providerController = TextEditingController();
  final _notesController = TextEditingController();
  final _costController = TextEditingController();
  final _receiptService = ReceiptImageService();

  DateTime _reportedDate = DateTime.now();
  DateTime? _completedDate;
  RepairStatus _status = RepairStatus.reported;
  String? _receiptImagePath;
  bool _submitted = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.repair;
    if (existing != null) {
      _issueController.text = existing.issue;
      _providerController.text = existing.serviceProvider ?? '';
      _notesController.text = existing.notes ?? '';
      _reportedDate = existing.reportedDate;
      _completedDate = existing.completedDate;
      _status = existing.status;
      _receiptImagePath = existing.receiptImagePath;
      if (existing.cost != null) {
        _costController.text = existing.cost!.toStringAsFixed(
          existing.cost! % 1 == 0 ? 0 : 2,
        );
      }
    }
  }

  @override
  void dispose() {
    _issueController.dispose();
    _providerController.dispose();
    _notesController.dispose();
    _costController.dispose();
    super.dispose();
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
    final navigator = Navigator.of(context);

    try {
      String? persistedReceipt = _receiptImagePath;
      if (_receiptImagePath != null) {
        persistedReceipt =
            await _receiptService.persistReceipt(_receiptImagePath!);
      }

      final cost = CurrencyUtils.parse(_costController.text);
      final RepairRecord repair;

      if (widget.isEditing) {
        repair = await storage.updateRepairRecord(
          RepairRecord(
            id: widget.repair!.id,
            assetId: widget.assetId,
            issue: _issueController.text.trim(),
            reportedDate: _reportedDate,
            status: _status,
            completedDate:
                _status == RepairStatus.completed ? _completedDate : null,
            cost: cost,
            serviceProvider: _optional(_providerController),
            notes: _optional(_notesController),
            receiptImagePath: persistedReceipt,
            createdAt: widget.repair!.createdAt,
          ),
        );
      } else {
        repair = await storage.addRepairRecord(
          assetId: widget.assetId,
          issue: _issueController.text.trim(),
          reportedDate: _reportedDate,
          status: _status,
          completedDate:
              _status == RepairStatus.completed ? _completedDate : null,
          cost: cost,
          serviceProvider: _optional(_providerController),
          notes: _optional(_notesController),
          receiptImagePath: persistedReceipt,
        );
      }

      await dashboard.load(showLoading: false);
      await assets.load(showLoading: false);
      if (!mounted) return;
      navigator.pop(repair);
    } on StorageException catch (error) {
      if (!mounted) return;
      AppSnackBar.show(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        widget.isEditing
            ? 'Could not update repair.'
            : 'Could not save repair.',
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

  String? _validateIssue(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Describe the issue';
    }
    return null;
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
    final title = widget.isEditing ? 'Edit repair' : 'Add repair';
    final actionLabel = widget.isEditing ? 'Save changes' : 'Save repair';

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: Text(title)),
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
                    AppTextField(
                      controller: _issueController,
                      label: 'Issue *',
                      hint: 'What is wrong with this asset?',
                      prefixIcon: Icons.report_problem_outlined,
                      maxLines: 3,
                      maxLength: AppConstants.maxNotesLength,
                      validator: _validateIssue,
                      autofocus: !widget.isEditing,
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppDateField(
                      label: 'Reported Date *',
                      value: _reportedDate,
                      optional: false,
                      lastDate: DateTime.now(),
                      onChanged: (date) {
                        if (date == null) return;
                        setState(() => _reportedDate = date);
                      },
                    ),
                    const SizedBox(height: UiConstants.itemGap),
                    AppDropdownField<String>(
                      label: 'Status *',
                      hint: 'Select status',
                      prefixIcon: Icons.flag_outlined,
                      value: _status.label,
                      items: RepairStatusX.labels
                          .map(
                            (label) => DropdownMenuItem(
                              value: label,
                              child: Text(label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        final parsed = RepairStatusX.fromLabel(value ?? '');
                        if (parsed == null) return;
                        setState(() {
                          _status = parsed;
                          if (parsed == RepairStatus.completed) {
                            _completedDate ??= DateTime.now();
                          } else {
                            _completedDate = null;
                          }
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Status is required';
                        }
                        return null;
                      },
                    ),
                    if (_status == RepairStatus.completed) ...[
                      const SizedBox(height: UiConstants.itemGap),
                      AppDateField(
                        label: 'Completed Date',
                        value: _completedDate,
                        firstDate: _reportedDate,
                        lastDate: DateTime.now(),
                        onChanged: (date) =>
                            setState(() => _completedDate = date),
                      ),
                    ],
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
                      hint: 'Extra details about the repair',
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
