import 'package:flutter/material.dart';

/// Consistent floating snackbars across the app.
class AppSnackBar {
  AppSnackBar._();

  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    final colors = Theme.of(context).colorScheme;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          message,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: isError
              ? TextStyle(color: colors.onError)
              : null,
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? colors.error : null,
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
