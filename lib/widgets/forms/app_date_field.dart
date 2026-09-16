import 'package:flutter/material.dart';

import '../../core/utils/date_utils.dart';

/// Tap-to-open date picker field for forms.
class AppDateField extends StatelessWidget {
  const AppDateField({
    super.key,
    required this.label,
    required this.onChanged,
    this.value,
    this.hint,
    this.prefixIcon = Icons.event_outlined,
    this.firstDate,
    this.lastDate,
    this.validator,
    this.optional = true,
  });

  final String label;
  final DateTime? value;
  final String? hint;
  final IconData? prefixIcon;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final ValueChanged<DateTime?> onChanged;
  final String? Function(DateTime?)? validator;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return FormField<DateTime>(
      initialValue: value,
      validator: validator,
      builder: (state) {
        // Keep FormField in sync when parent updates [value].
        if (state.value != value) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (state.mounted) state.didChange(value);
          });
        }

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () async {
            FocusScope.of(context).unfocus();
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: value ?? now,
              firstDate: firstDate ?? DateTime(1970),
              lastDate: lastDate ?? DateTime(now.year + 30),
            );
            if (picked == null) return;
            state.didChange(picked);
            onChanged(picked);
          },
          child: InputDecorator(
            isEmpty: value == null,
            decoration: InputDecoration(
              labelText: label,
              hintText: hint ?? 'Select date',
              prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
              errorText: state.errorText,
              suffixIcon: value != null && optional
                  ? IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        state.didChange(null);
                        onChanged(null);
                      },
                    )
                  : const Icon(Icons.calendar_today_outlined, size: 18),
            ),
            child: Text(
              value != null ? AppDateUtils.formatDate(value!) : '',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        );
      },
    );
  }
}
