import 'package:flutter/material.dart';

import '../../core/constants/ui_constants.dart';

/// Sticky bottom primary action used by add/edit forms.
class FormStickyActions extends StatelessWidget {
  const FormStickyActions({
    super.key,
    required this.label,
    required this.onPressed,
    this.isBusy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Material(
      elevation: 0,
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          UiConstants.screenPadding,
          8,
          UiConstants.screenPadding,
          UiConstants.screenPadding + (bottomInset > 0 ? 0 : 4),
        ),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: isBusy ? null : onPressed,
            child: isBusy
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(label),
          ),
        ),
      ),
    );
  }
}
