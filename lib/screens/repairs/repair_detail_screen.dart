import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../core/utils/currency_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../models/repair_record.dart';
import '../../models/repair_status.dart';
import '../../providers/assets_provider.dart';
import '../../providers/dashboard_provider.dart';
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
import 'add_repair_screen.dart';

/// View / edit / delete a single repair record.
class RepairDetailScreen extends StatefulWidget {
  const RepairDetailScreen({
    super.key,
    required this.repairId,
    this.assetName,
  });

  final String repairId;
  final String? assetName;

  @override
  State<RepairDetailScreen> createState() => _RepairDetailScreenState();
}

class _RepairDetailScreenState extends State<RepairDetailScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  RepairRecord? _repair;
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
      final repair = await storage.getRepairRecordById(widget.repairId);
      String? name = widget.assetName;
      if (repair != null && (name == null || name.isEmpty)) {
        final asset = await storage.getAssetById(repair.assetId);
        name = asset?.displayTitle;
      }
      if (!mounted) return;
      setState(() {
        _repair = repair;
        _assetName = name;
        _loading = false;
        _error = repair == null ? 'Repair not found.' : null;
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
        _error = 'Could not load repair.';
      });
    }
  }

  Future<void> _edit() async {
    final repair = _repair;
    if (repair == null) return;

    final updated = await Navigator.of(context).push<RepairRecord>(
      MaterialPageRoute(
        builder: (_) => AddRepairScreen(
          assetId: repair.assetId,
          assetName: _assetName ?? 'Asset',
          repair: repair,
        ),
      ),
    );

    if (updated == null || !mounted) return;
    await _load(showLoading: false);
    if (!mounted) return;
    AppSnackBar.show(context, 'Repair updated');
  }

  Future<void> _changeStatus(RepairStatus status) async {
    final repair = _repair;
    if (repair == null || repair.status == status) return;

    setState(() => _busy = true);
    try {
      final storage = context.read<StorageService>();
      final assetsProvider = context.read<AssetsProvider>();
      final dashboard = context.read<DashboardProvider>();
      final updated = await storage.updateRepairRecord(
        repair.copyWith(
          status: status,
          completedDate:
              status == RepairStatus.completed ? DateTime.now() : null,
          clearCompletedDate: status != RepairStatus.completed,
        ),
      );
      await assetsProvider.load(showLoading: false);
      await dashboard.load(showLoading: false);
      if (!mounted) return;
      setState(() => _repair = updated);
      AppSnackBar.show(context, 'Status updated to ${status.label}');
    } on StorageException catch (error) {
      if (!mounted) return;
      AppSnackBar.show(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(context, 'Could not update status.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final repair = _repair;
    if (repair == null) return;

    final confirmed = await AppConfirmDialog.show(
      context: context,
      title: 'Delete repair?',
      message:
          'Delete "${repair.issue}" from ${_assetName ?? 'this asset'}? '
          'This cannot be undone.',
    );

    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    final storage = context.read<StorageService>();
    final assetsProvider = context.read<AssetsProvider>();
    final dashboard = context.read<DashboardProvider>();
    final navigator = Navigator.of(context);

    try {
      await storage.deleteRepairRecord(repair.id);
      await assetsProvider.load(showLoading: false);
      await dashboard.load(showLoading: false);
      if (!mounted) return;
      navigator.pop(true);
    } on StorageException catch (error) {
      if (!mounted) return;
      AppSnackBar.show(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(context, 'Could not delete repair.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Repair'),
        actions: [
          if (_repair != null) ...[
            IconButton(
              tooltip: 'Edit',
              onPressed: _busy ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete',
              onPressed: _busy ? null : _delete,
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
    if (_loading && _repair == null) {
      return const LoadingView(message: 'Loading repair…');
    }
    if (_error != null && _repair == null) {
      return ErrorView(message: _error!, onRetry: _load);
    }

    final repair = _repair!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final notes = repair.notes?.trim();
    final provider = repair.serviceProvider?.trim();
    final hasReceipt = repair.receiptImagePath != null &&
        repair.receiptImagePath!.trim().isNotEmpty;

    return RefreshIndicator(
      onRefresh: () => _load(showLoading: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          Text(
            repair.issue,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
            maxLines: 3,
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
          const SizedBox(height: 12),
          StatusChip(
            label: repair.status.label,
            status: switch (repair.status) {
              RepairStatus.reported => ChipStatus.warning,
              RepairStatus.inProgress => ChipStatus.warning,
              RepairStatus.completed => ChipStatus.ok,
            },
          ),
          const SizedBox(height: UiConstants.sectionGap),
          const SectionHeader(title: 'Details'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            child: Column(
              children: [
                InfoRow(
                  icon: Icons.event_outlined,
                  label: 'Reported',
                  value: AppDateUtils.formatDate(repair.reportedDate),
                ),
                InfoRow(
                  icon: Icons.flag_outlined,
                  label: 'Status',
                  value: repair.status.label,
                ),
                InfoRow(
                  icon: Icons.event_available_outlined,
                  label: 'Completed',
                  value: repair.completedDate == null
                      ? '—'
                      : AppDateUtils.formatDate(repair.completedDate!),
                ),
                InfoRow(
                  icon: Icons.attach_money,
                  label: 'Cost',
                  value: CurrencyUtils.format(repair.cost),
                ),
                InfoRow(
                  icon: Icons.engineering_outlined,
                  label: 'Provider',
                  value: (provider == null || provider.isEmpty) ? '—' : provider,
                ),
              ],
            ),
          ),
          const SizedBox(height: UiConstants.sectionGap),
          const SectionHeader(title: 'Update status'),
          const SizedBox(height: UiConstants.itemGap),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: RepairStatus.values.map((status) {
              final selected = repair.status == status;
              return FilterChip(
                label: Text(status.label),
                selected: selected,
                onSelected: _busy
                    ? null
                    : (_) {
                        if (!selected) _changeStatus(status);
                      },
              );
            }).toList(),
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
                  File(repair.receiptImagePath!),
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
