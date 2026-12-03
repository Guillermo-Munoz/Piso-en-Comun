import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/appearance.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/password_field.dart';
import '../../../core/widgets/submit_button.dart';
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
          title: 'Iniciar sesión',
          showTitle: false,
          children: [
            if (widget.sessionExpired)
              Card(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: const ListTile(
                  leading: Icon(Icons.lock_clock),
                  title: Text(sessionExpiredMessage),
                ),
              ),
            const BrandHeader(),
            TextFormField(
              key: const Key('email'),
              controller: _email,
              decoration: const InputDecoration(labelText: 'Correo'),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              validator: validateEmail,
            ),
            PasswordField(
              key: const Key('password'),
              controller: _password,
              labelText: 'Contraseña',
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: validatePasswordPresent,
            ),
            CheckboxListTile(
              value: _remember,
              onChanged: (value) => setState(() => _remember = value ?? false),
              title: const Text('Recordarme'),
              subtitle: const Text(
                'Guarda tu correo en este móvil y deja que Android guarde la '
                'contraseña en su gestor.',
              ),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            if (_error != null) FormErrorText(_error!),
            SubmitButton(
              key: const Key('submit'),
              label: 'Entrar',
              submitting: _submitting,
              onPressed: _submit,
            ),
            const GoogleSignInButton(),
            TextButton(
              onPressed: () => context.push('/forgot-password'),
              child: const Text('¿Has olvidado la contraseña?'),
            ),
            OutlinedButton(
              onPressed: () => context.push('/register'),
              child: const Text('Crear una cuenta'),
            ),
          ],
        ),
      ),
    );
  }
}
