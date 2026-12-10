import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/language.dart';
import '../../../app/language_sheet.dart';
import '../../../app/theme.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/photos/photo_picker.dart';
import '../../../core/photos/photo_source_sheet.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../../../l10n/l10n.dart';
import '../../auth/domain/auth_failure.dart';
import '../../auth/presentation/auth_messages.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/validators.dart';
import '../../flats/presentation/flats_providers.dart';
import '../../subscription/presentation/subscription_tile.dart';
import '../domain/profile.dart';
import 'member_avatar.dart';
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
          _ProfilePhoto(profile: widget.profile),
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
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.translate),
            title: Text(context.l10n.languageTitle),
            subtitle: Text(ref.watch(languageProvider).nativeName),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLanguageSheet(context),
          ),
          const SubscriptionTile(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Mis facturas'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/invoices'),
          ),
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

/// The user's disc, with their photo when they have one, and the actions to
/// change or remove it.
class _ProfilePhoto extends ConsumerStatefulWidget {
  const _ProfilePhoto({required this.profile});

  final Profile profile;

  @override
  ConsumerState<_ProfilePhoto> createState() => _ProfilePhotoState();
}

class _ProfilePhotoState extends ConsumerState<_ProfilePhoto> {
  /// Upload progress while a new photo goes up; null when idle.
  double? _progress;
  bool _removing = false;

  bool get _busy => _progress != null || _removing;

  /// Shows the change everywhere: this screen and the member lists.
  void _refresh() {
    ref.invalidate(currentProfileProvider);
    ref.invalidate(flatMembersProvider);
  }

  Future<void> _change() async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final source = await showPhotoSourceSheet(context);
      if (source == null || !mounted) return;
      final photo = await ref.read(avatarPhotoPickerProvider).pick(source);
      if (photo == null || !mounted) return;
      setState(() => _progress = 0);
      await ref
          .read(profileRepositoryProvider)
          .setPhoto(
            widget.profile.id,
            photo,
            onProgress: (value) {
              if (mounted) setState(() => _progress = value);
            },
          );
      _refresh();
      messenger.showSnackBar(const SnackBar(content: Text('Foto cambiada.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(userMessageFor(error))));
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  Future<void> _remove() async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _removing = true);
    try {
      await ref.read(profileRepositoryProvider).removePhoto();
      _refresh();
      messenger.showSnackBar(const SnackBar(content: Text('Foto quitada.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(userMessageFor(error))));
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final hasPhoto = profile.avatarPath != null;
    return Column(
      children: [
        MemberAvatar(
          color: GlowColors.of(context).memberColors.first,
          name: profile.displayName,
          avatarPath: profile.avatarPath,
          size: 96,
        ),
        const SizedBox(height: 8),
        if (_progress case final progress?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 48),
            child: LinearProgressIndicator(value: progress),
          ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: _busy ? null : _change,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Cambiar foto'),
            ),
            if (hasPhoto)
              TextButton.icon(
                onPressed: _busy ? null : _remove,
                icon: _removing
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.no_photography_outlined),
                label: const Text('Quitar foto'),
              ),
          ],
        ),
        Text(
          'Solo la ven tus compañeros de piso.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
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
          'Se borrarán tu correo, tu contraseña, tu nombre y tu foto.\n\n'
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
