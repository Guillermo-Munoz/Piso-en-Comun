import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/password_field.dart';
import '../../../core/widgets/submit_button.dart';
import '../../../l10n/l10n.dart';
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
      ).showSnackBar(SnackBar(content: Text(context.l10n.authPasswordUpdated)));
      context.go('/flats');
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_codeSent) {
      return Form(
        key: _emailForm,
        child: FormPage(
          title: context.l10n.authRecoverTitle,
          children: [
            Text(context.l10n.authRecoverIntro),
            TextFormField(
              controller: _email,
              decoration: InputDecoration(
                labelText: context.l10n.authEmailLabel,
              ),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _sendCode(),
              validator: validateEmail,
            ),
            if (_error != null) FormErrorText(_error!),
            SubmitButton(
              label: context.l10n.authSendCode,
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
        title: context.l10n.authNewPasswordTitle,
        children: [
          Text(context.l10n.authCodeSentTo(_email.text.trim())),
          TextFormField(
            controller: _code,
            decoration: InputDecoration(labelText: context.l10n.authCodeLabel),
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            textInputAction: TextInputAction.next,
            validator: validateRecoveryCode,
          ),
          PasswordField(
            controller: _password,
            labelText: context.l10n.authNewPasswordLabel,
            helperText: context.l10n.authPasswordHelper(minPasswordLength),
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.next,
            validator: validateNewPassword,
          ),
          PasswordField(
            controller: _confirmation,
            labelText: context.l10n.authRepeatPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _resetPassword(),
            validator: (value) =>
                validatePasswordConfirmation(_password.text, value),
          ),
          if (_error != null) FormErrorText(_error!),
          SubmitButton(
            label: context.l10n.authChangePassword,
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
            child: Text(context.l10n.authResendCode),
          ),
        ],
      ),
    );
  }
}
