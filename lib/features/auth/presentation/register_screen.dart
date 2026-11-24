import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import 'auth_messages.dart';
import 'auth_providers.dart';
import 'validators.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _submitting = false;
  bool _confirmationSent = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_name, _email, _password, _confirmation]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .signUp(
            email: _email.text,
            password: _password.text,
            displayName: _name.text,
          );
      // signedIn: the router takes the user to "Mis pisos".
      if (result == SignUpResult.needsEmailConfirmation && mounted) {
        setState(() => _confirmationSent = true);
      }
    } on AuthFailureException catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(e.failure));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_confirmationSent) {
      return FormPage(
        title: 'Revisa tu correo',
        children: [
          const Icon(Icons.mark_email_read_outlined, size: 56),
          Text(
            'Te hemos enviado un enlace a ${_email.text.trim()} para '
            'confirmar la cuenta. Después, inicia sesión.',
            textAlign: TextAlign.center,
          ),
          FilledButton(
            onPressed: () => context.go('/login'),
            child: const Text('Ir a iniciar sesión'),
          ),
        ],
      );
    }

    return Form(
      key: _formKey,
      child: FormPage(
        title: 'Crear cuenta',
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Nombre visible',
              helperText: 'Es el nombre que verán tus compañeros de piso.',
            ),
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            textInputAction: TextInputAction.next,
            maxLength: maxDisplayNameLength,
            validator: validateDisplayName,
          ),
          TextFormField(
            controller: _email,
            decoration: const InputDecoration(labelText: 'Correo'),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            validator: validateEmail,
          ),
          TextFormField(
            controller: _password,
            decoration: const InputDecoration(
              labelText: 'Contraseña',
              helperText: 'Al menos $minPasswordLength caracteres.',
            ),
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.next,
            validator: validateNewPassword,
          ),
          TextFormField(
            controller: _confirmation,
            decoration: const InputDecoration(
              labelText: 'Repite la contraseña',
            ),
            obscureText: true,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            validator: (value) =>
                validatePasswordConfirmation(_password.text, value),
          ),
          if (_error != null) FormErrorText(_error!),
          SubmitButton(
            label: 'Crear cuenta',
            submitting: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
