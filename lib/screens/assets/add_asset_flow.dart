import 'package:flutter/material.dart';

import '../../models/asset.dart';
import '../../models/home_system_type.dart';
import '../../widgets/common/app_snack_bar.dart';
import 'add_asset_screen.dart';
import 'common_systems_screen.dart';

/// Shared "Add asset" entry: asks Common systems or Add manually, then
/// opens the matching form. Used by the Assets tab and the dashboard.
Future<void> openAddAssetFlow(BuildContext context) async {
  final fromCommon = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.home_repair_service_outlined),
            title: const Text('Common systems'),
            subtitle: const Text('AC, water heater, generator and more'),
            onTap: () => Navigator.pop(sheetContext, true),
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Add manually'),
            subtitle: const Text('Any other asset or appliance'),
            onTap: () => Navigator.pop(sheetContext, false),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted || fromCommon == null) return;

  if (fromCommon) {
    final system = await Navigator.of(context).push<HomeSystemType>(
      MaterialPageRoute(builder: (_) => const CommonSystemsScreen()),
    );
    if (!context.mounted || system == null) return;
    // The form shows its own snackbar (with "View plan") on save.
    await Navigator.of(context).push<Asset>(
      MaterialPageRoute(
        builder: (_) => AddAssetScreen(presetSystem: system),
      ),
    );
    return;
  }

  final asset = await Navigator.of(context).push<Asset>(
    MaterialPageRoute(builder: (_) => const AddAssetScreen()),
  );

  if (!context.mounted || asset == null) return;
  AppSnackBar.show(context, '${asset.name} saved successfully');
}
