import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../../auth/presentation/validators.dart';
import '../../flats/domain/flat.dart';
import '../domain/invitation.dart';
import 'invitations_providers.dart';

class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key, required this.flatId});

  final String flatId;

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  FlatRole _role = FlatRole.editor;
  bool _submitting = false;
  String? _error;
  CreatedInvitation? _created;
  String? _invitedEmail;

  /// Null while the email is being sent.
  bool? _emailSent;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final created = await ref
          .read(invitationsRepositoryProvider)
          .create(flatId: widget.flatId, email: _email.text, role: _role);
      if (!mounted) return;
      ref.invalidate(flatInvitationsProvider(widget.flatId));
      setState(() {
        _created = created;
        _invitedEmail = _email.text.trim().toLowerCase();
        _emailSent = null;
      });
      unawaited(_sendEmail(created));
    } catch (error) {
      if (mounted) setState(() => _error = userMessageFor(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// Best effort: the invitation already exists and its code is on screen,
  /// so a failed email only asks the owner to share the code by hand.
  Future<void> _sendEmail(CreatedInvitation created) async {
    bool sent;
    try {
      await ref
          .read(invitationsRepositoryProvider)
          .sendInvitationEmail(
            invitationId: created.invitationId,
            code: created.code,
          );
      sent = true;
    } catch (_) {
      sent = false;
    }
    // Ignore the result if the owner already moved on to another invitation.
    if (mounted && identical(_created, created)) {
      setState(() => _emailSent = sent);
    }
  }

  void _inviteAnother() => setState(() {
    _created = null;
    _emailSent = null;
    _email.clear();
  });

  @override
  Widget build(BuildContext context) {
    if (_created case final created?) {
      return _CreatedInvitationView(
        created: created,
        email: _invitedEmail!,
        emailSent: _emailSent,
        onInviteAnother: _inviteAnother,
      );
    }

    return Form(
      key: _formKey,
      child: FormPage(
        title: 'Invitar al piso',
        children: [
          TextFormField(
            controller: _email,
            decoration: const InputDecoration(labelText: 'Correo del invitado'),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: validateEmail,
          ),
          const Text('Rol'),
          SegmentedButton<FlatRole>(
            segments: const [
              ButtonSegment(
                value: FlatRole.editor,
                label: Text('Editor'),
                icon: Icon(Icons.edit_outlined),
              ),
              ButtonSegment(
                value: FlatRole.reader,
                label: Text('Lector'),
                icon: Icon(Icons.visibility_outlined),
              ),
            ],
            selected: {_role},
            onSelectionChanged: (selection) =>
                setState(() => _role = selection.first),
          ),
          Text(
            _role == FlatRole.editor
                ? 'Podrá crear actividades, gastos y documentos, y editar los suyos.'
                : 'Podrá consultarlo todo y figurar en los gastos, sin modificar nada.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (_error != null) FormErrorText(_error!),
          SubmitButton(
            label: 'Crear invitación',
            submitting: _submitting,
            onPressed: _create,
          ),
        ],
      ),
    );
  }
}

enum _ShareMode { code, qr }

class _CreatedInvitationView extends StatefulWidget {
  const _CreatedInvitationView({
    required this.created,
    required this.email,
    required this.emailSent,
    required this.onInviteAnother,
  });

  final CreatedInvitation created;
  final String email;
  final bool? emailSent;
  final VoidCallback onInviteAnother;

  @override
  State<_CreatedInvitationView> createState() => _CreatedInvitationViewState();
}

class _CreatedInvitationViewState extends State<_CreatedInvitationView> {
  _ShareMode _mode = _ShareMode.code;

  CreatedInvitation get created => widget.created;
  String get email => widget.email;
  bool? get emailSent => widget.emailSent;
  VoidCallback get onInviteAnother => widget.onInviteAnother;

  String get _shareText =>
      'Te invito a nuestro piso en Piso en Común. Inicia sesión con $email '
      'y usa el código ${created.code} en «Unirme a un piso». '
      'Caduca el ${formatDate(created.expiresAt)}.';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return FormPage(
      title: 'Invitación creada',
      children: [
        SegmentedButton<_ShareMode>(
          segments: const [
            ButtonSegment(
              value: _ShareMode.code,
              label: Text('Código'),
              icon: Icon(Icons.pin_outlined),
            ),
            ButtonSegment(
              value: _ShareMode.qr,
              label: Text('QR'),
              icon: Icon(Icons.qr_code_2),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (selection) =>
              setState(() => _mode = selection.first),
        ),
        Text(switch (_mode) {
          _ShareMode.code => 'Comparte este código con $email:',
          _ShareMode.qr =>
            'Enseña este QR a $email para que lo escanee en «Unirme a un piso»:',
        }),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: switch (_mode) {
              _ShareMode.code => SelectableText(
                created.code,
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium?.copyWith(letterSpacing: 4),
              ),
              // Dark modules on white whatever the theme: scanners read
              // that best.
              _ShareMode.qr => Center(
                child: QrImageView(
                  data: invitationQrPayload(created.code),
                  size: 220,
                  backgroundColor: Colors.white,
                  semanticsLabel: 'Código QR de la invitación para $email',
                ),
              ),
            },
          ),
        ),
        Text(
          'Es de un solo uso, solo sirve para $email y caduca el '
          '${formatDate(created.expiresAt)}. No se podrá volver a mostrar: '
          'si se pierde, crea otra invitación.',
          style: textTheme.bodySmall,
        ),
        Text(switch (emailSent) {
          null => 'Enviando el código por correo…',
          true => 'Te hemos enviado el código a $email.',
          false => 'No se pudo enviar el correo: comparte el código a mano.',
        }),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: _shareText));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Invitación copiada.')),
              );
            }
          },
          icon: const Icon(Icons.copy),
          label: const Text('Copiar invitación'),
        ),
        OutlinedButton(
          onPressed: onInviteAnother,
          child: const Text('Invitar a otra persona'),
        ),
      ],
    );
  }
}
