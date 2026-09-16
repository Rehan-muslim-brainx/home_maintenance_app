import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/ui_constants.dart';
import '../../models/asset.dart';
import '../../providers/assets_provider.dart';
import '../../widgets/assets/asset_list_tile.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/common/loading_view.dart';
import 'add_asset_screen.dart';
import 'asset_detail_screen.dart';

/// Assets tab — inventory list with Add Asset entry point.
class AssetsScreen extends StatefulWidget {
  const AssetsScreen({super.key});

  @override
  State<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends State<AssetsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AssetsProvider>().load();
    });
  }

  Future<void> _openAddAsset() async {
    final asset = await Navigator.of(context).push<Asset>(
      MaterialPageRoute(builder: (_) => const AddAssetScreen()),
    );

    if (!mounted || asset == null) return;
    AppSnackBar.show(context, '${asset.name} saved successfully');
  }

  Future<void> _onRefresh() {
    return context.read<AssetsProvider>().load(showLoading: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assets'),
      ),
      body: Consumer<AssetsProvider>(
        builder: (context, assetsProvider, _) {
          if (assetsProvider.isLoading && !assetsProvider.hasLoaded) {
            return const LoadingView(message: 'Loading assets…');
          }

          if (assetsProvider.errorMessage != null &&
              assetsProvider.assets.isEmpty &&
              assetsProvider.hasLoaded) {
            return ErrorView(
              message: assetsProvider.errorMessage!,
              onRetry: () => assetsProvider.load(),
            );
          }

          if (assetsProvider.isEmpty) {
            return RefreshIndicator(
              onRefresh: _onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.sizeOf(context).height * 0.5,
                    ),
                    child: EmptyStateWidget(
                      icon: Icons.home_work_outlined,
                      title: 'No assets yet',
                      subtitle:
                          'Add appliances and home systems to track warranties, '
                          'maintenance, and repair history.',
                      actionLabel: 'Add asset',
                      onAction: _openAddAsset,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                UiConstants.screenPadding,
                UiConstants.screenPadding,
                UiConstants.screenPadding,
                UiConstants.bottomFabClearance,
              ),
              itemCount: assetsProvider.assets.length + 1,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: UiConstants.itemGap),
              itemBuilder: (context, index) {
                if (index == 0) {
                  final count = assetsProvider.assets.length;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '$count ${count == 1 ? 'asset' : 'assets'} in your home',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }

                final asset = assetsProvider.assets[index - 1];
                return AssetListTile(
                  asset: asset,
                  displayStatus: assetsProvider.displayStatusFor(asset),
                  maintenanceStatus:
                      assetsProvider.maintenanceStatusFor(asset.id),
                  onTap: () async {
                    final name = asset.displayTitle;
                    final navigator = Navigator.of(context);
                    final deleted = await navigator.push<bool>(
                      MaterialPageRoute(
                        builder: (_) => AssetDetailScreen(assetId: asset.id),
                      ),
                    );
                    if (!mounted) return;
                    await assetsProvider.load(showLoading: false);
                    if (!mounted) return;
                    if (deleted == true) {
                      AppSnackBar.show(this.context, '$name deleted');
                    }
                  },
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'assets_fab',
        onPressed: _openAddAsset,
        icon: const Icon(Icons.add),
        label: const Text('Add asset'),
      ),
    );
  }
}
