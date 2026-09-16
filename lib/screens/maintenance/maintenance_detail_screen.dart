import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../core/utils/currency_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/maintenance_status_utils.dart';
import '../../models/asset_maintenance_status.dart';
import '../../models/maintenance_record.dart';
import '../../models/maintenance_type.dart';
import '../../providers/assets_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/reminder_scheduler.dart';
import '../../services/storage_service.dart';
import '../../storage/storage_exception.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_confirm_dialog.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/common/info_row.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/status_chip.dart';
import 'add_maintenance_screen.dart';

/// View / edit / delete a single maintenance record.
class MaintenanceDetailScreen extends StatefulWidget {
  const MaintenanceDetailScreen({
    super.key,
    required this.recordId,
    this.assetName,
  });

  final String recordId;
  final String? assetName;

  @override
  State<MaintenanceDetailScreen> createState() =>
      _MaintenanceDetailScreenState();
}

class _MaintenanceDetailScreenState extends State<MaintenanceDetailScreen> {
  bool _loading = true;
  bool _deleting = false;
  String? _error;
  MaintenanceRecord? _record;
  String? _assetName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final storage = context.read<StorageService>();
      final record = await storage.getMaintenanceRecordById(widget.recordId);
      String? name = widget.assetName;
      if (record != null && (name == null || name.isEmpty)) {
        final asset = await storage.getAssetById(record.assetId);
        name = asset?.displayTitle;
      }
      if (!mounted) return;
      setState(() {
        _record = record;
        _assetName = name;
        _loading = false;
        _error = record == null ? 'Maintenance record not found.' : null;
      });
    } on StorageException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load maintenance record.';
      });
    }
  }

  Future<void> _edit() async {
    final record = _record;
    if (record == null) return;

    final updated = await Navigator.of(context).push<MaintenanceRecord>(
      MaterialPageRoute(
        builder: (_) => AddMaintenanceScreen(
          assetId: record.assetId,
          assetName: _assetName ?? 'Asset',
          record: record,
        ),
      ),
    );

    if (updated == null || !mounted) return;
    await _load(showLoading: false);
    if (!mounted) return;
    AppSnackBar.show(context, 'Maintenance updated');
  }

  Future<void> _delete() async {
    final record = _record;
    if (record == null) return;

    final confirmed = await AppConfirmDialog.show(
      context: context,
      title: 'Delete maintenance?',
      message:
          'Delete this ${MaintenanceType.normalize(record.maintenanceType)} '
          'record from ${_assetName ?? 'the asset'}? This cannot be undone.',
    );

    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    final storage = context.read<StorageService>();
    final dashboard = context.read<DashboardProvider>();
    final assets = context.read<AssetsProvider>();
    final reminders = context.read<ReminderScheduler>();
    final navigator = Navigator.of(context);

    try {
      await storage.deleteMaintenanceRecord(record.id);
      await dashboard.load(showLoading: false);
      await assets.load(showLoading: false);
      try {
        await reminders.resyncAll();
      } catch (_) {}
      if (!mounted) return;
      navigator.pop(true);
    } on StorageException catch (error) {
      if (!mounted) return;
      AppSnackBar.show(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        'Could not delete maintenance record.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance'),
        actions: [
          if (_record != null) ...[
            IconButton(
              tooltip: 'Edit',
              onPressed: _deleting ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete',
              onPressed: _deleting ? null : _delete,
              icon: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading && _record == null) {
      return const LoadingView(message: 'Loading maintenance…');
    }

    if (_error != null && _record == null) {
      return ErrorView(message: _error!, onRetry: _load);
    }

    final record = _record!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final nextStatus = MaintenanceStatusUtils.fromDueDate(
      record.nextMaintenanceDate,
    );
    final hasReceipt = record.receiptImagePath != null &&
        record.receiptImagePath!.trim().isNotEmpty;
    final notes = record.notes?.trim();
    final provider = record.serviceProvider?.trim();

    return RefreshIndicator(
      onRefresh: () => _load(showLoading: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          Text(
            MaintenanceType.normalize(record.maintenanceType),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (_assetName != null) ...[
            const SizedBox(height: 6),
            Text(
              _assetName!,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (record.nextMaintenanceDate != null) ...[
            const SizedBox(height: 12),
            StatusChip(
              label: nextStatus.label,
              status: switch (nextStatus) {
                AssetMaintenanceStatus.overdue => ChipStatus.danger,
                AssetMaintenanceStatus.dueToday => ChipStatus.warning,
                AssetMaintenanceStatus.dueSoon => ChipStatus.warning,
                AssetMaintenanceStatus.upToDate => ChipStatus.ok,
                AssetMaintenanceStatus.none => ChipStatus.neutral,
              },
            ),
          ],
          const SizedBox(height: UiConstants.sectionGap),
          const SectionHeader(title: 'Service details'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            child: Column(
              children: [
                InfoRow(
                  icon: Icons.event_outlined,
                  label: 'Service Date',
                  value: AppDateUtils.formatDate(record.serviceDate),
                ),
                InfoRow(
                  icon: Icons.build_outlined,
                  label: 'Type',
                  value: MaintenanceType.normalize(record.maintenanceType),
                ),
                InfoRow(
                  icon: Icons.attach_money,
                  label: 'Cost',
                  value: CurrencyUtils.format(record.cost),
                ),
                InfoRow(
                  icon: Icons.engineering_outlined,
                  label: 'Provider',
                  value: (provider == null || provider.isEmpty) ? '—' : provider,
                ),
                InfoRow(
                  icon: Icons.event_repeat_outlined,
                  label: 'Next Maintenance',
                  value: record.nextMaintenanceDate == null
                      ? '—'
                      : AppDateUtils.formatDate(record.nextMaintenanceDate!),
                ),
              ],
            ),
          ),
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: UiConstants.sectionGap),
            const SectionHeader(title: 'Notes'),
            const SizedBox(height: UiConstants.itemGap),
            AppCard(
              child: InfoRow(
                icon: Icons.notes_outlined,
                label: 'Notes',
                value: notes,
                multiline: true,
              ),
            ),
          ],
          if (hasReceipt) ...[
            const SizedBox(height: UiConstants.sectionGap),
            const SectionHeader(title: 'Receipt'),
            const SizedBox(height: UiConstants.itemGap),
            AppCard(
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  File(record.receiptImagePath!),
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Receipt image unavailable',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
