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
  bool _deleting = false;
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

  Future<void> _deleteAccount() async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const _DeleteAccountDialog(),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      // On success the session ends and the router leaves this screen.
      await ref.read(authControllerProvider).deleteAccount();
    } catch (error) {
      if (mounted) {
        final message = error is AuthFailureException
            ? authFailureMessage(error.failure)
            : userMessageFor(error);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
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
          TextButton.icon(
            onPressed: _deleting ? null : _deleteAccount,
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            icon: _deleting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_forever_outlined),
            label: const Text('Eliminar cuenta'),
          ),
        ],
      ),
    );
  }
}

class _DeleteAccountDialog extends StatelessWidget {
  const _DeleteAccountDialog();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('¿Eliminar tu cuenta?'),
      content: const SingleChildScrollView(
        child: Text(
          'Se borrarán tu correo, tu contraseña y tu nombre.\n\n'
          'Los pisos en los que estás solo se eliminarán con todo su '
          'contenido.\n\n'
          'En los pisos compartidos, tus gastos, actividades y documentos se '
          'quedan para que los balances de tus compañeros no cambien, y '
          'aparecerás como «Cuenta eliminada». Si eres el propietario, el '
          'rol pasa a otro miembro.\n\n'
          'Esta acción no se puede deshacer.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Eliminar'),
        ),
      ],
    );
  }
}
