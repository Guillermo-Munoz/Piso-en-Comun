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
import '../../../l10n/l10n.dart';
import '../../auth/presentation/validators.dart';
import '../../flats/domain/flat.dart';
import '../../flats/presentation/flat_labels.dart';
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
      SnackBar(content: Text(context.l10n.invitationsSomeoneJoined)),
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
        title: context.l10n.invitationsInviteTitle,
        children: [
          SegmentedButton<_InviteMethod>(
            segments: [
              ButtonSegment(
                value: _InviteMethod.email,
                label: Text(context.l10n.invitationsByEmail),
                icon: const Icon(Icons.mail_outline),
              ),
              ButtonSegment(
                value: _InviteMethod.qr,
                label: Text(context.l10n.invitationsQrTab),
                icon: const Icon(Icons.qr_code_2),
              ),
            ],
            selected: {_method},
            onSelectionChanged: (selection) => setState(() {
              _method = selection.first;
              _error = null;
            }),
          ),
          Text(switch (_method) {
            _InviteMethod.email => context.l10n.invitationsEmailIntro,
            _InviteMethod.qr => context.l10n.invitationsQrIntro,
          }, style: Theme.of(context).textTheme.bodySmall),
          if (_method == _InviteMethod.email)
            TextFormField(
              controller: _email,
              decoration: InputDecoration(
                labelText: context.l10n.invitationsEmailLabel,
              ),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              validator: validateEmail,
            ),
          Text(context.l10n.invitationsRole),
          SegmentedButton<FlatRole>(
            segments: [
              ButtonSegment(
                value: FlatRole.editor,
                label: Text(roleLabel(FlatRole.editor, context.l10n)),
                icon: const Icon(Icons.edit_outlined),
              ),
              ButtonSegment(
                value: FlatRole.reader,
                label: Text(roleLabel(FlatRole.reader, context.l10n)),
                icon: const Icon(Icons.visibility_outlined),
              ),
            ],
            selected: {_role},
            onSelectionChanged: (selection) =>
                setState(() => _role = selection.first),
          ),
          Text(
            _role == FlatRole.editor
                ? context.l10n.invitationsEditorHint
                : context.l10n.invitationsReaderHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (_error != null) FormErrorText(_error!),
          switch (_method) {
            _InviteMethod.email => SubmitButton(
              label: context.l10n.invitationsCreate,
              submitting: _submitting,
              onPressed: _create,
            ),
            _InviteMethod.qr => SubmitButton(
              label: context.l10n.invitationsGenerateQr,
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

  String _shareText(AppLocalizations l10n) => l10n.invitationsShareText(
    email,
    created.code,
    formatDate(created.expiresAt),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return FormPage(
      title: l10n.invitationsCreatedTitle,
      children: [
        Text(l10n.invitationsShareCodeWith(email)),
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
          l10n.invitationsCreatedNote(email, formatDate(created.expiresAt)),
          style: textTheme.bodySmall,
        ),
        Text(switch (emailSent) {
          null => l10n.invitationsEmailSending,
          true => l10n.invitationsEmailSent(email),
          false => l10n.invitationsEmailFailed,
        }),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: _shareText(l10n)));
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.invitationsCopied)));
            }
          },
          icon: const Icon(Icons.copy),
          label: Text(l10n.invitationsCopy),
        ),
        OutlinedButton(
          onPressed: onInviteAnother,
          child: Text(l10n.invitationsInviteAnother),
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
    final l10n = context.l10n;
    return FormPage(
      title: l10n.invitationsQrTitle,
      children: [
        Text(l10n.invitationsQrInstructions(widget.role.name)),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: expired
                  ? SizedBox(
                      height: 220,
                      child: Center(child: Text(l10n.invitationsQrExpired)),
                    )
                  // Dark modules on white whatever the theme: scanners read
                  // that best.
                  : QrImageView(
                      data: invitationQrPayload(widget.qr.code),
                      size: 220,
                      backgroundColor: Colors.white,
                      semanticsLabel: l10n.invitationsQrSemantics,
                    ),
            ),
          ),
        ),
        if (!expired)
          Text(
            l10n.invitationsExpiresIn(_countdown),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        if (widget.error != null) FormErrorText(widget.error!),
        if (expired)
          SubmitButton(
            label: l10n.invitationsGenerateAnotherQr,
            submitting: widget.regenerating,
            onPressed: widget.onRegenerate,
          ),
        OutlinedButton(
          onPressed: widget.onDone,
          child: Text(l10n.invitationsBack),
        ),
      ],
    );
  }
}
