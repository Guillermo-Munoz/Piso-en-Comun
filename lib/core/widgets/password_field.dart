import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

/// A password form field with an eye button that shows or hides what was
/// typed, so a long password can be checked before sending it.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.labelText,
    this.controller,
    this.autofillHints,
    this.textInputAction,
    this.onFieldSubmitted,
    this.validator,
    this.helperText,
  });

  final String labelText;
  final TextEditingController? controller;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldValidator<String>? validator;
  final String? helperText;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscured,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onFieldSubmitted,
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.labelText,
        helperText: widget.helperText,
        suffixIcon: IconButton(
          tooltip: _obscured
              ? context.l10n.corePasswordShow
              : context.l10n.corePasswordHide,
          icon: Icon(
            _obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _obscured = !_obscured),
        ),
      ),
    );
  }
}
