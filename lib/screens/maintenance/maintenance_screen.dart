import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../core/utils/currency_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../models/maintenance_record.dart';
import '../../models/maintenance_type.dart';
import '../../navigation/app_tab_controller.dart';
import '../../services/storage_service.dart';
import '../../storage/storage_exception.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/section_header.dart';
import 'maintenance_detail_screen.dart';

/// Maintenance tab — global service history from local storage.
class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  bool _loading = true;
  String? _error;
  List<MaintenanceRecord> _records = const [];
  Map<String, String> _assetNames = const {};
  double _totalCost = 0;
  AppTabController? _tabs;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabs = context.read<AppTabController>();
    if (_tabs != tabs) {
      _tabs?.removeListener(_onTabChanged);
      _tabs = tabs;
      _tabs!.addListener(_onTabChanged);
    }
  }

  @override
  void dispose() {
    _tabs?.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabs?.index == AppTabController.maintenance) {
      _load(showLoading: false);
    }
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
      final records = await storage.getAllMaintenanceRecords();
      final assets = await storage.getAllAssets();
      final total = await storage.getTotalHomeSpend();
      if (!mounted) return;
      setState(() {
        _records = records;
        _assetNames = {
          for (final asset in assets) asset.id: asset.displayTitle,
        };
        _totalCost = total;
        _loading = false;
        _error = null;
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
        _error = 'Could not load maintenance history.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading && _records.isEmpty) {
      return const LoadingView(message: 'Loading history…');
    }

    if (_error != null && _records.isEmpty) {
      return ErrorView(
        message: _error!,
        onRetry: _load,
      );
    }

    if (_records.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _load(showLoading: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.sizeOf(context).height * 0.5,
              ),
              child: EmptyStateWidget(
                icon: Icons.build_circle_outlined,
                title: 'No maintenance yet',
                subtitle:
                    'Log service from an asset’s detail screen to build history here.',
                actionLabel: 'Go to assets',
                actionIcon: Icons.devices_other_outlined,
                onAction: () {
                  context
                      .read<AppTabController>()
                      .goTo(AppTabController.assets);
                },
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(showLoading: false),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          UiConstants.screenPadding,
          UiConstants.screenPadding,
          UiConstants.screenPadding,
          UiConstants.pageBottomPadding,
        ),
        itemCount: _records.length + 1,
        separatorBuilder: (context, index) =>
            const SizedBox(height: UiConstants.itemGap),
        itemBuilder: (context, index) {
          if (index == 0) {
            return SectionHeader(
              title: 'All history',
              subtitle:
                  '${_records.length} record${_records.length == 1 ? '' : 's'}'
                  '${_totalCost > 0 ? ' · ${CurrencyUtils.format(_totalCost)} total' : ''}'
                  ' · newest first',
            );
          }

          final record = _records[index - 1];
          final assetName = _assetNames[record.assetId] ?? 'Unknown asset';
          final provider = record.serviceProvider?.trim();
          return AppCard(
            onTap: () async {
              final deleted = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => MaintenanceDetailScreen(
                    recordId: record.id,
                    assetName: assetName,
                  ),
                ),
              );
              if (!mounted) return;
              await _load(showLoading: false);
              if (!mounted) return;
              if (deleted == true) {
                AppSnackBar.show(this.context, 'Maintenance deleted');
              }
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        assetName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  MaintenanceType.normalize(record.maintenanceType),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    AppDateUtils.formatDate(record.serviceDate),
                    if (record.cost != null) CurrencyUtils.format(record.cost),
                    if (provider != null && provider.isNotEmpty) provider,
                  ].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
