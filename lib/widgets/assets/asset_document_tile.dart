import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/asset_document.dart';
import '../../models/asset_document_type.dart';
import '../common/app_card.dart';
import '../common/status_chip.dart';

/// List tile for an asset document attachment.
class AssetDocumentTile extends StatelessWidget {
  const AssetDocumentTile({
    super.key,
    required this.document,
    this.fileMissing = false,
    this.onOpen,
    this.onDelete,
  });

  final AssetDocument document;
  final bool fileMissing;
  final VoidCallback? onOpen;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AppCard(
      onTap: fileMissing ? null : onOpen,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          _Thumbnail(document: document, missing: fileMissing),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  document.type.label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  document.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (fileMissing) ...[
                  const SizedBox(height: 6),
                  StatusChip(
                    label: 'File missing',
                    status: ChipStatus.danger,
                  ),
                ],
              ],
            ),
          ),
          if (!fileMissing)
            IconButton(
              tooltip: 'Open',
              onPressed: onOpen,
              icon: const Icon(Icons.open_in_new_rounded),
            ),
          IconButton(
            tooltip: 'Delete',
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline, color: colors.error),
          ),
        ],
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.document, required this.missing});

  final AssetDocument document;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    Widget child;
    if (!missing && document.isImage) {
      child = Image.file(
        File(document.filePath),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Icon(
          Icons.broken_image_outlined,
          color: colors.onPrimaryContainer,
        ),
      );
    } else {
      child = Icon(
        missing
            ? Icons.link_off_rounded
            : document.isPdf
                ? Icons.picture_as_pdf_outlined
                : Icons.insert_drive_file_outlined,
        color: colors.onPrimaryContainer,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: colors.primaryContainer.withValues(alpha: 0.65),
        child: SizedBox(width: 52, height: 52, child: Center(child: child)),
      ),
    );
  }
}
