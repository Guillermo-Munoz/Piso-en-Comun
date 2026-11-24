import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../domain/auth_failure.dart';
import 'auth_messages.dart';
import 'auth_providers.dart';
import 'validators.dart';

/// Password recovery by emailed code: works the same on Android, iOS and web
/// without deep links.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailForm = GlobalKey<FormState>();
  final _resetForm = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _codeSent = false;
  bool _codeVerified = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_email, _code, _password, _confirmation]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await action();
    } on AuthFailureException catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(e.failure));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _sendCode() async {
    if (!_emailForm.currentState!.validate()) return;
    await _run(() async {
      await ref.read(authRepositoryProvider).requestPasswordReset(_email.text);
      if (mounted) setState(() => _codeSent = true);
    });
  }

  Future<void> _resetPassword() async {
    if (!_resetForm.currentState!.validate()) return;
    await _run(() async {
      final repository = ref.read(authRepositoryProvider);
      // The code is single use: once verified, a retry only resends the
      // password (for example after "same password" or "too weak").
      if (!_codeVerified) {
        await repository.verifyRecoveryCode(
          email: _email.text,
          code: _code.text,
        );
        _codeVerified = true;
      }
      await repository.updatePassword(_password.text);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Contraseña actualizada.')));
      context.go('/flats');
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_codeSent) {
      return Form(
        key: _emailForm,
        child: FormPage(
          title: 'Recuperar contraseña',
          children: [
            const Text(
              'Te enviaremos un código por correo para elegir una contraseña nueva.',
            ),
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Correo'),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _sendCode(),
              validator: validateEmail,
            ),
            if (_error != null) FormErrorText(_error!),
            SubmitButton(
              label: 'Enviar código',
              submitting: _submitting,
              onPressed: _sendCode,
            ),
          ],
        ),
      );
    }

    return Form(
      key: _resetForm,
      child: FormPage(
        title: 'Nueva contraseña',
        children: [
          Text('Hemos enviado un código a ${_email.text.trim()}.'),
          TextFormField(
            controller: _code,
            decoration: const InputDecoration(labelText: 'Código del correo'),
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            textInputAction: TextInputAction.next,
            validator: validateRecoveryCode,
          ),
          TextFormField(
            controller: _password,
            decoration: const InputDecoration(
              labelText: 'Contraseña nueva',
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
            onFieldSubmitted: (_) => _resetPassword(),
            validator: (value) =>
                validatePasswordConfirmation(_password.text, value),
          ),
          if (_error != null) FormErrorText(_error!),
          SubmitButton(
            label: 'Cambiar contraseña',
            submitting: _submitting,
            onPressed: _resetPassword,
          ),
          TextButton(
            onPressed: _submitting
                ? null
                : () => setState(() {
                    _codeSent = false;
                    _codeVerified = false;
                    _error = null;
                  }),
            child: const Text('No me ha llegado: volver a enviar'),
          ),
        ],
      ),
    );
  }
}
