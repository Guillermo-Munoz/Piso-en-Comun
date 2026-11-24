import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../../auth/domain/auth_failure.dart';
import '../../auth/presentation/auth_messages.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/validators.dart';
import '../domain/profile.dart';
import 'profile_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    // A refresh keeps the previous value, so the form stays on screen (and
    // keeps focus) while the saved name is reloaded.
    return switch (profile) {
      AsyncValue(value: final Profile value) => _ProfileForm(profile: value),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(title: const Text('Perfil')),
        body: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(currentProfileProvider),
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: const Text('Perfil')),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.profile});

  final Profile profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.displayName);
  bool _saving = false;
  bool _signingOut = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateDisplayName(widget.profile.id, _name.text);
      if (!mounted) return;
      ref.invalidate(currentProfileProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nombre guardado.')));
    } catch (error) {
      if (mounted) setState(() => _error = userMessageFor(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await ref.read(authControllerProvider).signOut();
    } on AuthFailureException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(authFailureMessage(e.failure))));
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(currentUserProvider)?.email ?? '';
    return Form(
      key: _formKey,
      child: FormPage(
        title: 'Perfil',
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.alternate_email),
            title: const Text('Correo'),
            subtitle: Text(email),
          ),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Nombre visible',
              helperText: 'Es el nombre que verán tus compañeros de piso.',
            ),
            textCapitalization: TextCapitalization.words,
            maxLength: maxDisplayNameLength,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _save(),
            validator: validateDisplayName,
          ),
          if (_error != null) FormErrorText(_error!),
          SubmitButton(
            label: 'Guardar nombre',
            submitting: _saving,
            onPressed: _save,
          ),
          const Divider(),
          OutlinedButton.icon(
            onPressed: _signingOut ? null : _signOut,
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}
