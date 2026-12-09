import 'package:flutter/material.dart';

import '../../core/constants/ui_constants.dart';
import '../../models/home_system_type.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/home_system_icons.dart';
import '../../widgets/common/section_header.dart';

/// Lets the user pick one common home system for quick add.
///
/// Pops with the chosen [HomeSystemType], or null when closed.
class CommonSystemsScreen extends StatelessWidget {
  const CommonSystemsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Common systems')),
      body: ListView(
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          const SectionHeader(
            title: 'What are you adding?',
            subtitle: 'We fill in the basics. You can change anything.',
          ),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final system in homeSystemChoices)
                  ListTile(
                    leading: ExcludeSemantics(
                      child: Icon(homeSystemIcon(system), color: colors.primary),
                    ),
                    title: Text(system.label),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).pop(system),
                  ),
              ],
            ),
          ),
          const SizedBox(height: UiConstants.pageBottomPadding),
        ],
      ),
    );
  }
}
