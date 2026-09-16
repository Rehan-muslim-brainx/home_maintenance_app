import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../core/utils/currency_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../models/asset.dart';
import '../../models/asset_document_type.dart';
import '../../models/asset_maintenance_status.dart';
import '../../models/asset_status.dart';
import '../../models/maintenance_record.dart';
import '../../models/maintenance_type.dart';
import '../../models/repair_record.dart';
import '../../providers/asset_detail_provider.dart';
import '../../providers/assets_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/document_open_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/assets/asset_document_tile.dart';
import '../../widgets/assets/maintenance_history_tile.dart';
import '../../widgets/assets/repair_history_tile.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_confirm_dialog.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/common/info_row.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/status_chip.dart';
import '../maintenance/add_maintenance_screen.dart';
import '../maintenance/maintenance_detail_screen.dart';
import '../repairs/add_repair_screen.dart';
import '../repairs/repair_detail_screen.dart';
import 'add_asset_screen.dart';

/// Full asset profile: info, warranty, next maintenance, history, and actions.
class AssetDetailScreen extends StatelessWidget {
  const AssetDetailScreen({
    super.key,
    required this.assetId,
  });

  final String assetId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AssetDetailProvider(
        context.read<StorageService>(),
        assetId,
      )..load(),
      child: const _AssetDetailView(),
    );
  }
}

class _AssetDetailView extends StatelessWidget {
  const _AssetDetailView();

  Future<void> _addMaintenance(BuildContext context) async {
    final detail = context.read<AssetDetailProvider>();
    final asset = detail.asset;
    if (asset == null) return;

    final record = await Navigator.of(context).push<MaintenanceRecord>(
      MaterialPageRoute(
        builder: (_) => AddMaintenanceScreen(
          assetId: asset.id,
          assetName: asset.displayTitle,
        ),
      ),
    );

    if (record == null || !context.mounted) return;
    await detail.load(showLoading: false);
    if (!context.mounted) return;
    AppSnackBar.show(
      context,
      record.nextMaintenanceDate == null
          ? 'Maintenance saved'
          : 'Maintenance saved · next reminder '
              '${AppDateUtils.formatDate(record.nextMaintenanceDate!)}',
    );
  }

  Future<void> _addRepair(BuildContext context) async {
    final detail = context.read<AssetDetailProvider>();
    final asset = detail.asset;
    if (asset == null) return;

    final repair = await Navigator.of(context).push<RepairRecord>(
      MaterialPageRoute(
        builder: (_) => AddRepairScreen(
          assetId: asset.id,
          assetName: asset.displayTitle,
        ),
      ),
    );

    if (repair == null || !context.mounted) return;
    final assetsProvider = context.read<AssetsProvider>();
    await detail.load(showLoading: false);
    await assetsProvider.load(showLoading: false);
    if (!context.mounted) return;
    AppSnackBar.show(context, 'Repair saved');
  }

  Future<void> _attachDocument(BuildContext context) async {
    final detail = context.read<AssetDetailProvider>();
    if (detail.asset == null) return;

    final type = await showModalBottomSheet<AssetDocumentType>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(
                title: Text('Document type'),
                subtitle: Text('Choose what you are attaching'),
              ),
              ...AssetDocumentType.values.map(
                (type) => ListTile(
                  leading: const Icon(Icons.attach_file_outlined),
                  title: Text(type.label),
                  onTap: () => Navigator.pop(context, type),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (type == null || !context.mounted) return;

    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.folder_open_outlined),
                title: const Text('Choose file'),
                onTap: () => Navigator.pop(context, 'file'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose photo'),
                onTap: () => Navigator.pop(context, 'gallery'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take photo'),
                onTap: () => Navigator.pop(context, 'camera'),
              ),
            ],
          ),
        );
      },
    );
    if (source == null || !context.mounted) return;

    String? path;
    String? fileName;
    String? mimeType;

    try {
      if (source == 'file') {
        final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: const [
            'pdf',
            'jpg',
            'jpeg',
            'png',
            'webp',
            'gif',
            'heic',
            'doc',
            'docx',
            'txt',
          ],
        );
        path = file?.path;
        fileName = file?.name;
        mimeType = file?.extension == 'pdf' ? 'application/pdf' : null;
      } else {
        final picker = ImagePicker();
        final image = await picker.pickImage(
          source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
          imageQuality: 85,
          maxWidth: 2000,
          requestFullMetadata: false,
        );
        path = image?.path;
        fileName = image?.name;
        mimeType = 'image/jpeg';
      }
    } catch (_) {
      if (!context.mounted) return;
      AppSnackBar.show(context, 'Could not pick a file.', isError: true);
      return;
    }

    if (path == null || !context.mounted) return;

    final document = await detail.addDocument(
      type: type,
      sourcePath: path,
      fileName: fileName,
      mimeType: mimeType,
    );
    if (!context.mounted) return;
    if (document == null) {
      AppSnackBar.show(
        context,
        detail.errorMessage ?? 'Could not attach document.',
        isError: true,
      );
      return;
    }
    AppSnackBar.show(context, 'Document attached');
  }

  Future<void> _deleteDocument(
    BuildContext context,
    String documentId,
    String label,
  ) async {
    final confirmed = await AppConfirmDialog.show(
      context: context,
      title: 'Delete document?',
      message: 'Remove "$label" from this asset?',
    );
    if (!confirmed || !context.mounted) return;

    final detail = context.read<AssetDetailProvider>();
    final ok = await detail.deleteDocument(documentId);
    if (!context.mounted) return;
    AppSnackBar.show(
      context,
      ok ? 'Document deleted' : (detail.errorMessage ?? 'Could not delete.'),
      isError: !ok,
    );
  }

  Future<void> _editAsset(BuildContext context) async {
    final detail = context.read<AssetDetailProvider>();
    final asset = detail.asset;
    if (asset == null) return;

    final updated = await Navigator.of(context).push<Asset>(
      MaterialPageRoute(
        builder: (_) => AddAssetScreen(asset: asset),
      ),
    );

    if (updated == null || !context.mounted) return;
    await detail.load(showLoading: false);
    if (!context.mounted) return;
    AppSnackBar.show(context, 'Asset updated');
  }

  Future<void> _deleteAsset(BuildContext context) async {
    final detail = context.read<AssetDetailProvider>();
    final asset = detail.asset;
    if (asset == null) return;

    final confirmed = await AppConfirmDialog.show(
      context: context,
      title: 'Delete asset?',
      message:
          'Delete "${asset.displayTitle}" and all of its maintenance history '
          'and attachments? This cannot be undone.',
    );

    if (!confirmed || !context.mounted) return;

    final assetsProvider = context.read<AssetsProvider>();
    final ok = await assetsProvider.deleteAsset(asset.id);
    if (!context.mounted) return;

    if (!ok) {
      AppSnackBar.show(
        context,
        assetsProvider.errorMessage ?? 'Could not delete asset.',
        isError: true,
      );
      return;
    }

    await context.read<DashboardProvider>().load(showLoading: false);
    if (!context.mounted) return;

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<AssetDetailProvider>();
    final isDeleting = context.watch<AssetsProvider>().isDeleting;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asset details'),
        actions: [
          if (detail.asset != null) ...[
            IconButton(
              tooltip: 'Edit',
              onPressed: isDeleting ? null : () => _editAsset(context),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete',
              onPressed: isDeleting ? null : () => _deleteAsset(context),
              icon: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
      body: _buildBody(context, detail, isDeleting),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AssetDetailProvider detail,
    bool isDeleting,
  ) {
    if (detail.isLoading && !detail.hasLoaded) {
      return const LoadingView(message: 'Loading asset…');
    }

    if (detail.asset == null) {
      return ErrorView(
        message: detail.errorMessage ?? 'Asset not found.',
        onRetry: () => detail.load(),
      );
    }

    final asset = detail.asset!;
    final nextDate = detail.nextMaintenanceDate;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: () => detail.load(showLoading: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          _PhotoHeader(asset: asset),
          const SizedBox(height: UiConstants.sectionGap),

          Text(
            asset.displayTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusChip(
                label: detail.displayStatus.label,
                status: switch (detail.displayStatus) {
                  AssetStatus.active => ChipStatus.ok,
                  AssetStatus.needsRepair => ChipStatus.warning,
                  AssetStatus.replaced => ChipStatus.neutral,
                },
              ),
              if (detail.hasActiveRepair)
                const StatusChip(
                  label: 'Active Repair',
                  status: ChipStatus.warning,
                ),
              StatusChip(
                label: asset.warrantyStatus.label,
                status: switch (asset.warrantyStatus) {
                  WarrantyStatus.active => ChipStatus.ok,
                  WarrantyStatus.expiringSoon => ChipStatus.warning,
                  WarrantyStatus.expired => ChipStatus.danger,
                  WarrantyStatus.none => ChipStatus.neutral,
                },
              ),
              StatusChip(
                label: detail.maintenanceStatus.label,
                status: switch (detail.maintenanceStatus) {
                  AssetMaintenanceStatus.overdue => ChipStatus.danger,
                  AssetMaintenanceStatus.dueToday => ChipStatus.warning,
                  AssetMaintenanceStatus.dueSoon => ChipStatus.warning,
                  AssetMaintenanceStatus.upToDate => ChipStatus.ok,
                  AssetMaintenanceStatus.none => ChipStatus.neutral,
                },
              ),
            ],
          ),
          if (asset.location != null && asset.location!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.place_outlined,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    asset.location!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: UiConstants.sectionGap),

          const SectionHeader(title: 'Information'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            child: Column(
              children: [
                InfoRow(
                  icon: Icons.category_outlined,
                  label: 'Category',
                  value: asset.category,
                ),
                InfoRow(
                  icon: Icons.business_outlined,
                  label: 'Brand',
                  value: _displayOrDash(asset.brand),
                ),
                InfoRow(
                  icon: Icons.memory_outlined,
                  label: 'Model',
                  value: _displayOrDash(asset.model),
                ),
                InfoRow(
                  icon: Icons.qr_code_2_outlined,
                  label: 'Serial Number',
                  value: _displayOrDash(asset.serialNumber),
                ),
                InfoRow(
                  icon: Icons.place_outlined,
                  label: 'Location',
                  value: _displayOrDash(asset.location),
                ),
                InfoRow(
                  icon: Icons.flag_outlined,
                  label: 'Status',
                  value: detail.displayStatus.label,
                ),
              ],
            ),
          ),
          const SizedBox(height: UiConstants.sectionGap),

          const SectionHeader(title: 'Purchase'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            child: Column(
              children: [
                InfoRow(
                  icon: Icons.event_outlined,
                  label: 'Purchase Date',
                  value: asset.purchaseDate == null
                      ? '—'
                      : AppDateUtils.formatDate(asset.purchaseDate!),
                ),
                InfoRow(
                  icon: Icons.attach_money_rounded,
                  label: 'Purchase Price',
                  value: CurrencyUtils.format(asset.purchasePrice),
                ),
                InfoRow(
                  icon: Icons.hourglass_bottom_outlined,
                  label: 'Expected Lifespan',
                  value: asset.expectedLifespanYears == null
                      ? '—'
                      : '${asset.expectedLifespanYears} years',
                ),
                if (asset.expectedEndOfLife != null)
                  InfoRow(
                    icon: Icons.event_busy_outlined,
                    label: 'Est. End of Life',
                    value: AppDateUtils.formatDate(asset.expectedEndOfLife!),
                  ),
              ],
            ),
          ),
          const SizedBox(height: UiConstants.sectionGap),

          const SectionHeader(title: 'Warranty'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Warranty Status',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    StatusChip(
                      label: asset.warrantyStatus.label,
                      status: switch (asset.warrantyStatus) {
                        WarrantyStatus.active => ChipStatus.ok,
                        WarrantyStatus.expiringSoon => ChipStatus.warning,
                        WarrantyStatus.expired => ChipStatus.danger,
                        WarrantyStatus.none => ChipStatus.neutral,
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                InfoRow(
                  icon: Icons.event_available_outlined,
                  label: 'Start / Purchase',
                  value: asset.effectiveWarrantyStart == null
                      ? '—'
                      : AppDateUtils.formatDate(asset.effectiveWarrantyStart!),
                ),
                InfoRow(
                  icon: Icons.event_outlined,
                  label: 'Expiry',
                  value: asset.warrantyExpiryDate == null
                      ? '—'
                      : AppDateUtils.formatDate(asset.warrantyExpiryDate!),
                ),
                InfoRow(
                  icon: Icons.timelapse_outlined,
                  label: 'Countdown',
                  value: asset.warrantyCountdownLabel,
                ),
                if (asset.warrantyStatus == WarrantyStatus.expired ||
                    asset.warrantyStatus == WarrantyStatus.expiringSoon)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: asset.warrantyStatus == WarrantyStatus.expired
                            ? colors.errorContainer.withValues(alpha: 0.7)
                            : colors.tertiaryContainer.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        asset.warrantyStatus == WarrantyStatus.expired
                            ? 'This warranty has expired. Keep documents for claims history.'
                            : 'Warranty is expiring soon. Review coverage and documents.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: asset.warrantyStatus == WarrantyStatus.expired
                              ? colors.onErrorContainer
                              : colors.onTertiaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                if (asset.warrantyProvider != null &&
                    asset.warrantyProvider!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  InfoRow(
                    icon: Icons.support_agent_outlined,
                    label: 'Provider',
                    value: asset.warrantyProvider!,
                  ),
                ],
                if (asset.warrantyNotes != null &&
                    asset.warrantyNotes!.trim().isNotEmpty)
                  InfoRow(
                    icon: Icons.notes_outlined,
                    label: 'Notes',
                    value: asset.warrantyNotes!,
                    multiline: true,
                  ),
              ],
            ),
          ),
          const SizedBox(height: UiConstants.sectionGap),

          SectionHeader(
            title: 'Documents',
            subtitle: detail.documents.isEmpty
                ? 'No files attached'
                : '${detail.documents.length} attachment${detail.documents.length == 1 ? '' : 's'}',
            trailing: TextButton.icon(
              onPressed: isDeleting ? null : () => _attachDocument(context),
              icon: const Icon(Icons.attach_file, size: 18),
              label: const Text('Add'),
            ),
          ),
          const SizedBox(height: UiConstants.itemGap),
          if (detail.documents.isEmpty)
            AppCard(
              child: Text(
                'Attach purchase receipts, warranty PDFs, invoices, manuals, and more. Files stay on this device.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            ...detail.documents.map(
              (document) => Padding(
                padding: const EdgeInsets.only(bottom: UiConstants.itemGap),
                child: FutureBuilder<bool>(
                  future: document.exists,
                  builder: (context, snapshot) {
                    final missing = snapshot.hasData && snapshot.data == false;
                    return AssetDocumentTile(
                      document: document,
                      fileMissing: missing,
                      onOpen: () => DocumentOpenService.open(context, document),
                      onDelete: () => _deleteDocument(
                        context,
                        document.id,
                        document.fileName,
                      ),
                    );
                  },
                ),
              ),
            ),
          const SizedBox(height: UiConstants.sectionGap),

          const SectionHeader(title: 'Maintenance'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoRow(
                  icon: Icons.payments_outlined,
                  label: 'Total Spend',
                  value: CurrencyUtils.format(
                    detail.totalSpend == 0 ? null : detail.totalSpend,
                  ),
                ),
                if (detail.totalRepairCost > 0)
                  InfoRow(
                    icon: Icons.build_circle_outlined,
                    label: 'Repair Cost',
                    value: CurrencyUtils.format(detail.totalRepairCost),
                  ),
                if (detail.totalMaintenanceCost > 0)
                  InfoRow(
                    icon: Icons.handyman_outlined,
                    label: 'Maintenance Cost',
                    value: CurrencyUtils.format(detail.totalMaintenanceCost),
                  ),
                if (nextDate == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'No upcoming maintenance scheduled.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  )
                else ...[
                  const SizedBox(height: 4),
                  Text(
                    'Next Maintenance',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InfoRow(
                    icon: Icons.event_outlined,
                    label: 'Date',
                    value: AppDateUtils.formatDate(nextDate),
                  ),
                  InfoRow(
                    icon: Icons.timelapse_outlined,
                    label: 'Remaining',
                    value: _daysRemainingLabel(nextDate),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: UiConstants.sectionGap),

          if (asset.notes != null && asset.notes!.trim().isNotEmpty) ...[
            const SectionHeader(title: 'Notes'),
            const SizedBox(height: UiConstants.itemGap),
            AppCard(
              child: InfoRow(
                icon: Icons.notes_outlined,
                label: 'Notes',
                value: asset.notes!,
                multiline: true,
              ),
            ),
            const SizedBox(height: UiConstants.sectionGap),
          ],

          const SizedBox(height: UiConstants.sectionGap),

          SectionHeader(
            title: 'Repairs',
            subtitle: detail.repairs.isEmpty
                ? 'No repairs logged'
                : '${detail.activeRepairs.length} active · '
                    '${detail.completedRepairs.length} completed',
          ),
          const SizedBox(height: UiConstants.itemGap),
          if (detail.repairs.isEmpty)
            AppCard(
              child: Text(
                'Report a problem to track repairs separately from routine service.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            ...detail.repairs.map(
              (repair) => Padding(
                padding: const EdgeInsets.only(bottom: UiConstants.itemGap),
                child: RepairHistoryTile(
                  repair: repair,
                  onTap: () async {
                    final assetsProvider = context.read<AssetsProvider>();
                    final deleted = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => RepairDetailScreen(
                          repairId: repair.id,
                          assetName: asset.displayTitle,
                        ),
                      ),
                    );
                    if (!context.mounted) return;
                    await detail.load(showLoading: false);
                    await assetsProvider.load(showLoading: false);
                    if (!context.mounted) return;
                    if (deleted == true) {
                      AppSnackBar.show(context, 'Repair deleted');
                    }
                  },
                ),
              ),
            ),
          const SizedBox(height: UiConstants.sectionGap),

          SectionHeader(
            title: 'History',
            subtitle: detail.history.isEmpty
                ? 'No maintenance records yet'
                : '${detail.history.length} record${detail.history.length == 1 ? '' : 's'} · newest first',
          ),
          if (detail.history.isNotEmpty) ...[
            const SizedBox(height: UiConstants.itemGap),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('Latest'),
                  selected:
                      detail.historySort == MaintenanceHistorySort.latest,
                  onSelected: (_) => detail.setHistorySort(
                    MaintenanceHistorySort.latest,
                  ),
                ),
                FilterChip(
                  label: const Text('Highest cost'),
                  selected: detail.historySort ==
                      MaintenanceHistorySort.highestCost,
                  onSelected: (_) => detail.setHistorySort(
                    MaintenanceHistorySort.highestCost,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: UiConstants.itemGap),
          if (detail.history.isEmpty)
            AppCard(
              child: Text(
                'Log your first service visit to build history for this asset.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            ...detail.history.map(
              (record) => Padding(
                padding: const EdgeInsets.only(bottom: UiConstants.itemGap),
                child: MaintenanceHistoryTile(
                  record: record,
                  onTap: () async {
                    final deleted = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => MaintenanceDetailScreen(
                          recordId: record.id,
                          assetName: asset.displayTitle,
                        ),
                      ),
                    );
                    if (!context.mounted) return;
                    await detail.load(showLoading: false);
                    if (!context.mounted) return;
                    if (deleted == true) {
                      AppSnackBar.show(context, 'Maintenance deleted');
                    }
                  },
                ),
              ),
            ),
          const SizedBox(height: UiConstants.sectionGap),

          FilledButton.icon(
            onPressed: isDeleting ? null : () => _addMaintenance(context),
            icon: const Icon(Icons.add),
            label: const Text('Add maintenance'),
          ),
          const SizedBox(height: UiConstants.itemGap),
          FilledButton.tonalIcon(
            onPressed: isDeleting ? null : () => _addRepair(context),
            icon: const Icon(Icons.report_problem_outlined),
            label: const Text('Add repair'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  static String _displayOrDash(String? value) {
    if (value == null || value.trim().isEmpty) return '—';
    return value.trim();
  }

  static String _daysRemainingLabel(DateTime date) {
    final days = AppDateUtils.daysUntil(date);
    if (days < 0) {
      return 'Overdue by ${days.abs()} day${days.abs() == 1 ? '' : 's'}';
    }
    if (days == 0) return 'Due today';
    if (days == 1) return '1 day remaining';
    return '$days days remaining';
  }
}

class _PhotoHeader extends StatelessWidget {
  const _PhotoHeader({required this.asset});

  final Asset asset;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final path = asset.imagePath;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: path == null || path.isEmpty
            ? ColoredBox(
                color: colors.primaryContainer.withValues(alpha: 0.55),
                child: Center(
                  child: Icon(
                    Icons.devices_other_rounded,
                    size: 56,
                    color: colors.onPrimaryContainer.withValues(alpha: 0.85),
                  ),
                ),
              )
            : Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => ColoredBox(
                  color: colors.errorContainer,
                  child: Icon(
                    Icons.broken_image_outlined,
                    size: 48,
                    color: colors.onErrorContainer,
                  ),
                ),
              ),
      ),
    );
  }
}
