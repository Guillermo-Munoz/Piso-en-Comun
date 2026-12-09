import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../../auth/presentation/validators.dart';
import '../../flats/domain/flat.dart';
import '../../flats/presentation/flats_providers.dart';
import '../domain/invitation.dart';
import 'invitations_providers.dart';

/// By email: bound to the address, code mailed, seven days. By QR: no
/// email, scanned in person, one minute.
enum _InviteMethod { email, qr }

class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key, required this.flatId});

  final String flatId;

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  _InviteMethod _method = _InviteMethod.email;
  FlatRole _role = FlatRole.editor;
  bool _submitting = false;
  String? _error;
  CreatedInvitation? _created;
  String? _invitedEmail;
  CreatedInvitation? _qr;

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

  Future<void> _createQr() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final qr = await ref
          .read(invitationsRepositoryProvider)
          .createQr(flatId: widget.flatId, role: _role);
      if (!mounted) return;
      ref.invalidate(flatInvitationsProvider(widget.flatId));
      setState(() => _qr = qr);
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

  /// Whether someone has already joined with [qr]. A failed check counts as
  /// not yet: the next one tries again.
  Future<bool> _qrUsed(CreatedInvitation qr) async {
    try {
      final invitations = await ref
          .read(invitationsRepositoryProvider)
          .fetchInvitations(widget.flatId);
      return invitations.any(
        (i) => i.id == qr.invitationId && i.usedAt != null,
      );
    } catch (_) {
      return false;
    }
  }

  /// The QR did its job: back to the flat, which now lists the new member.
  void _onQrUsed() {
    refreshFlat(ref, widget.flatId);
    ref.invalidate(flatInvitationsProvider(widget.flatId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alguien se ha unido al piso con el QR.')),
    );
    context.go('/flats/${widget.flatId}');
  }

  void _inviteAnother() => setState(() {
    _created = null;
    _qr = null;
    _emailSent = null;
    _error = null;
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
    if (_qr case final qr?) {
      return _QrInvitationView(
        // A new QR starts a new countdown.
        key: ValueKey(qr.invitationId),
        qr: qr,
        role: _role,
        regenerating: _submitting,
        error: _error,
        onRegenerate: _createQr,
        checkUsed: () => _qrUsed(qr),
        onUsed: _onQrUsed,
        onDone: _inviteAnother,
      );
    }

    return Form(
      key: _formKey,
      child: FormPage(
        title: 'Invitar al piso',
        children: [
          SegmentedButton<_InviteMethod>(
            segments: const [
              ButtonSegment(
                value: _InviteMethod.email,
                label: Text('Por correo'),
                icon: Icon(Icons.mail_outline),
              ),
              ButtonSegment(
                value: _InviteMethod.qr,
                label: Text('QR'),
                icon: Icon(Icons.qr_code_2),
              ),
            ],
            selected: {_method},
            onSelectionChanged: (selection) => setState(() {
              _method = selection.first;
              _error = null;
            }),
          ),
          Text(switch (_method) {
            _InviteMethod.email =>
              'Le enviamos un código que solo sirve para su correo y caduca '
                  'en 7 días.',
            _InviteMethod.qr =>
              'Para invitar a alguien que está contigo: escanea el QR con su '
                  'móvil. Sirve una sola vez y caduca en 1 minuto.',
          }, style: Theme.of(context).textTheme.bodySmall),
          if (_method == _InviteMethod.email)
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(
                labelText: 'Correo del invitado',
              ),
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
          switch (_method) {
            _InviteMethod.email => SubmitButton(
              label: 'Crear invitación',
              submitting: _submitting,
              onPressed: _create,
            ),
            _InviteMethod.qr => SubmitButton(
              label: 'Generar QR',
              submitting: _submitting,
              onPressed: _createQr,
            ),
          },
        ],
      ),
    );
  }
}

class _CreatedInvitationView extends StatelessWidget {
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
        Text('Comparte este código con $email:'),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: SelectableText(
              created.code,
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(letterSpacing: 4),
            ),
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

const _usePollInterval = Duration(seconds: 2);

/// The QR with a countdown. The server decides when it expires; the
/// countdown starts when the QR arrives, so it ends a moment after the
/// server's minute, never before.
class _QrInvitationView extends StatefulWidget {
  const _QrInvitationView({
    super.key,
    required this.qr,
    required this.role,
    required this.regenerating,
    required this.error,
    required this.onRegenerate,
    required this.checkUsed,
    required this.onUsed,
    required this.onDone,
  });

  final CreatedInvitation qr;
  final FlatRole role;
  final bool regenerating;
  final String? error;
  final VoidCallback onRegenerate;

  /// Asked every [_usePollInterval] while the QR is live.
  final Future<bool> Function() checkUsed;
  final VoidCallback onUsed;
  final VoidCallback onDone;

  @override
  State<_QrInvitationView> createState() => _QrInvitationViewState();
}

class _QrInvitationViewState extends State<_QrInvitationView> {
  late int _secondsLeft = qrInvitationLifetime.inSeconds;
  Timer? _timer;

  /// Checks whether someone has used the QR; at most 30 requests a minute.
  Timer? _pollTimer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        timer.cancel();
        _pollTimer?.cancel();
      }
    });
    _pollTimer = Timer.periodic(_usePollInterval, (_) => _checkUsed());
  }

  Future<void> _checkUsed() async {
    if (_checking) return;
    _checking = true;
    final used = await widget.checkUsed();
    _checking = false;
    if (!mounted || !used) return;
    _timer?.cancel();
    _pollTimer?.cancel();
    widget.onUsed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  String get _countdown =>
      '${_secondsLeft ~/ 60}:${(_secondsLeft % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final expired = _secondsLeft <= 0;
    final roleName = widget.role == FlatRole.editor ? 'editor' : 'lector';
    return FormPage(
      title: 'Invitación por QR',
      children: [
        Text(
          'Que la otra persona lo escanee en «Unirme a un piso». Entrará como '
          '$roleName. Sirve una sola vez.',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: expired
                  ? const SizedBox(
                      height: 220,
                      child: Center(child: Text('El QR ha caducado.')),
                    )
                  // Dark modules on white whatever the theme: scanners read
                  // that best.
                  : QrImageView(
                      data: invitationQrPayload(widget.qr.code),
                      size: 220,
                      backgroundColor: Colors.white,
                      semanticsLabel: 'Código QR de la invitación',
                    ),
            ),
          ),
        ),
        if (!expired)
          Text(
            'Caduca en $_countdown',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        if (widget.error != null) FormErrorText(widget.error!),
        if (expired)
          SubmitButton(
            label: 'Generar otro QR',
            submitting: widget.regenerating,
            onPressed: widget.onRegenerate,
          ),
        OutlinedButton(onPressed: widget.onDone, child: const Text('Volver')),
      ],
    );
  }
}
