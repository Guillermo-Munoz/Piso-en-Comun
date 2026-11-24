import 'package:flutter/material.dart';

import '../formatting/dates.dart';

/// Read-only form field that opens a date picker. Validation messages show
/// under the field like any other input.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.validator,
    this.firstDate,
    this.lastDate,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String? Function(DateTime?) validator;
  final DateTime? firstDate;
  final DateTime? lastDate;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: ValueKey('$label-$value'),
      initialValue: value == null ? '' : formatDate(value!),
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.calendar_today_outlined),
      ),
      validator: (_) => validator(value),
      onTap: () async {
        final bounds = datePickerBounds(
          value: value,
          firstDate: firstDate,
          lastDate: lastDate,
          now: DateTime.now(),
        );
        final picked = await showDatePicker(
          context: context,
          initialDate: bounds.initial,
          firstDate: bounds.first,
          lastDate: bounds.last,
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}
