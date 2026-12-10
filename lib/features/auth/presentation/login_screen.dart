import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/appearance.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/password_field.dart';
import '../../../core/widgets/submit_button.dart';
import '../../../l10n/l10n.dart';
import '../domain/auth_failure.dart';
import 'auth_messages.dart';
import 'brand_header.dart';
import 'google_sign_in_button.dart';
import 'auth_providers.dart';
import 'remembered_email.dart';
import 'validators.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.sessionExpired = false});

  /// Shows why the user was sent back here.
  final bool sessionExpired;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final String? _rememberedEmail = readRememberedEmail(
    ref.read(sharedPreferencesProvider),
  );
  late final _email = TextEditingController(text: _rememberedEmail);
  final _password = TextEditingController();
  late bool _remember = _rememberedEmail != null;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    // Read before awaiting: on success the router leaves this screen.
    final prefs = ref.read(sharedPreferencesProvider);
    final remember = _remember;
    final email = _email.text.trim();
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: _email.text, password: _password.text);
      await writeRememberedEmail(prefs, remember ? email : null);
      // With the box ticked Android offers to save the password in its
      // password manager; the app itself never stores it.
      TextInput.finishAutofillContext(shouldSave: remember);
    } on AuthFailureException catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(e.failure));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: FormPage(
          title: context.l10n.authLoginTitle,
          showTitle: false,
          children: [
            if (widget.sessionExpired)
              Card(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: ListTile(
                  leading: const Icon(Icons.lock_clock),
                  title: Text(context.l10n.coreErrorSessionExpired),
                ),
              ),
            const BrandHeader(),
            TextFormField(
              key: const Key('email'),
              controller: _email,
              decoration: InputDecoration(
                labelText: context.l10n.authEmailLabel,
              ),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              validator: validateEmail,
            ),
            PasswordField(
              key: const Key('password'),
              controller: _password,
              labelText: context.l10n.authPasswordLabel,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: validatePasswordPresent,
            ),
            CheckboxListTile(
              value: _remember,
              onChanged: (value) => setState(() => _remember = value ?? false),
              title: Text(context.l10n.authRememberMe),
              subtitle: Text(context.l10n.authRememberMeHint),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            if (_error != null) FormErrorText(_error!),
            SubmitButton(
              key: const Key('submit'),
              label: context.l10n.authSignIn,
              submitting: _submitting,
              onPressed: _submit,
            ),
            const GoogleSignInButton(),
            TextButton(
              onPressed: () => context.push('/forgot-password'),
              child: Text(context.l10n.authForgotPassword),
            ),
            OutlinedButton(
              onPressed: () => context.push('/register'),
              child: Text(context.l10n.authCreateAccountLink),
            ),
          ],
        ),
      ),
    );
  }
}
