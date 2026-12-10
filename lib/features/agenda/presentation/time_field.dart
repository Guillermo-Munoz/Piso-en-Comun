import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import '../domain/activity.dart';

/// Read-only form field that opens a time picker. When [onCleared] is given
/// the value is optional and can be removed.
class TimeField extends StatelessWidget {
  const TimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.validator,
    this.onCleared,
  });

  final String label;
  final LocalTime? value;
  final ValueChanged<LocalTime> onChanged;
  final String? Function(LocalTime?) validator;
  final VoidCallback? onCleared;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: ValueKey('$label-$value'),
      initialValue: value?.format() ?? '',
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: value != null && onCleared != null
            ? IconButton(
                tooltip: context.l10n.agendaClearField(label),
                icon: const Icon(Icons.clear),
                onPressed: onCleared,
              )
            : const Icon(Icons.schedule),
      ),
      validator: (_) => validator(value),
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(
            hour: value?.hour ?? 10,
            minute: value?.minute ?? 0,
          ),
        );
        if (picked != null) onChanged(LocalTime(picked.hour, picked.minute));
      },
    );
  }
}
