import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../../flats/presentation/flats_providers.dart';
import '../domain/invitation.dart';
import 'invitation_labels.dart';
import 'invitations_providers.dart';
import 'qr_scanner.dart';

enum _JoinMode { code, qr }

class JoinFlatScreen extends ConsumerStatefulWidget {
  const JoinFlatScreen({super.key});

  @override
  ConsumerState<JoinFlatScreen> createState() => _JoinFlatScreenState();
}

class _JoinFlatScreenState extends ConsumerState<JoinFlatScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  _JoinMode _mode = _JoinMode.code;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _joinWithTypedCode() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    await _join(_code.text);
  }

  Future<void> _joinWithScannedQr(String raw) async {
    if (_submitting) return;
    final code = invitationCodeFromQr(raw);
    if (code == null) {
      setState(() => _error = 'Este QR no es una invitación de Piso en Común.');
      return;
    }
    await _join(code);
  }

  Future<void> _join(String code) async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await ref.read(invitationsRepositoryProvider).accept(code);
      if (!mounted) return;
      refreshFlat(ref, result.flatId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.alreadyMember
                ? 'Ya formabas parte de este piso.'
                : 'Te has unido al piso.',
          ),
        ),
      );
      context.go('/flats/${result.flatId}');
    } catch (error) {
      if (mounted) setState(() => _error = userMessageFor(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canScan = ref.watch(qrScanAvailableProvider);
    final mode = canScan ? _mode : _JoinMode.code;
    return Form(
      key: _formKey,
      child: FormPage(
        title: 'Unirme a un piso',
        children: [
          if (canScan)
            SegmentedButton<_JoinMode>(
              segments: const [
                ButtonSegment(
                  value: _JoinMode.code,
                  label: Text('Código'),
                  icon: Icon(Icons.keyboard_outlined),
                ),
                ButtonSegment(
                  value: _JoinMode.qr,
                  label: Text('QR'),
                  icon: Icon(Icons.qr_code_scanner),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (selection) => setState(() {
                _mode = selection.first;
                _error = null;
              }),
            ),
          ...switch (mode) {
            _JoinMode.code => _codeFields(),
            _JoinMode.qr => _qrFields(),
          },
        ],
      ),
    );
  }

  List<Widget> _codeFields() => [
    const Text(
      'Introduce el código que te ha pasado el propietario del piso. '
      'Tienes que haber iniciado sesión con el correo al que se envió.',
    ),
    TextFormField(
      controller: _code,
      decoration: const InputDecoration(
        labelText: 'Código de invitación',
        hintText: 'ABCDE-23456',
      ),
      textCapitalization: TextCapitalization.characters,
      autocorrect: false,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _joinWithTypedCode(),
      validator: validateInvitationCode,
    ),
    if (_error != null) FormErrorText(_error!),
    SubmitButton(
      label: 'Unirme',
      submitting: _submitting,
      onPressed: _joinWithTypedCode,
    ),
  ];

  List<Widget> _qrFields() => [
    const Text(
      'Apunta la cámara al QR que te enseña el propietario del piso. '
      'El QR caduca al minuto: si ha caducado, pídele que genere otro.',
    ),
    AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ref.watch(qrScannerBuilderProvider)(_joinWithScannedQr),
      ),
    ),
    if (_submitting) const Center(child: CircularProgressIndicator()),
    if (_error != null) FormErrorText(_error!),
  ];
}
