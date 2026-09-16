import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../models/asset_document.dart';
import '../widgets/common/app_snack_bar.dart';

/// Opens a local asset document with graceful fallbacks.
class DocumentOpenService {
  DocumentOpenService._();

  static Future<void> open(
    BuildContext context,
    AssetDocument document,
  ) async {
    final file = File(document.filePath);
    if (!await file.exists()) {
      if (!context.mounted) return;
      AppSnackBar.show(
        context,
        'File is missing or inaccessible on this device.',
        isError: true,
      );
      return;
    }

    if (document.isImage && context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (context) {
          return Dialog(
            insetPadding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppBar(
                  title: Text(document.fileName),
                  automaticallyImplyLeading: false,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                Flexible(
                  child: InteractiveViewer(
                    child: Image.file(
                      file,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not display this image.',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _openExternally(context, document.filePath),
                  child: const Text('Open with another app'),
                ),
              ],
            ),
          );
        },
      );
      return;
    }

    if (!context.mounted) return;
    await _openExternally(context, document.filePath);
  }

  static Future<void> _openExternally(
    BuildContext context,
    String path,
  ) async {
    try {
      final result = await OpenFilex.open(path);
      if (!context.mounted) return;
      if (result.type != ResultType.done) {
        AppSnackBar.show(
          context,
          result.message.isNotEmpty
              ? result.message
              : 'Could not open this file on the device.',
          isError: true,
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      AppSnackBar.show(
        context,
        'Could not open this file on the device.',
        isError: true,
      );
    }
  }
}
