import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/utils/currency_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../models/maintenance_record.dart';
import '../../models/maintenance_type.dart';
import '../common/app_card.dart';
import '../common/info_row.dart';

/// History card showing Date, Type, Cost, Provider, and Notes.
class MaintenanceHistoryTile extends StatelessWidget {
  const MaintenanceHistoryTile({
    super.key,
    required this.record,
    this.onTap,
  });

  final MaintenanceRecord record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasReceipt = record.receiptImagePath != null &&
        record.receiptImagePath!.trim().isNotEmpty;
    final notes = record.notes?.trim();
    final provider = record.serviceProvider?.trim();
    final typeLabel = MaintenanceType.normalize(record.maintenanceType);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  typeLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (hasReceipt)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Icon(
                    Icons.receipt_long_outlined,
                    size: 18,
                    color: colors.primary,
                  ),
                ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.onSurfaceVariant,
                ),
            ],
          ),
          const SizedBox(height: 8),
          InfoRow(
            icon: Icons.event_outlined,
            label: 'Date',
            value: AppDateUtils.formatDate(record.serviceDate),
          ),
          InfoRow(
            icon: Icons.build_outlined,
            label: 'Type',
            value: typeLabel,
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
          if (notes != null && notes.isNotEmpty)
            InfoRow(
              icon: Icons.notes_outlined,
              label: 'Notes',
              value: notes,
            ),
          if (hasReceipt) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(record.receiptImagePath!),
                height: 96,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
