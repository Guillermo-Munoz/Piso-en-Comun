import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../../flats/presentation/flats_providers.dart';
import 'invitation_labels.dart';
import 'invitations_providers.dart';

class JoinFlatScreen extends ConsumerStatefulWidget {
  const JoinFlatScreen({super.key});

  @override
  ConsumerState<JoinFlatScreen> createState() => _JoinFlatScreenState();
}

class _JoinFlatScreenState extends ConsumerState<JoinFlatScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(invitationsRepositoryProvider)
          .accept(_code.text);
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
    return Form(
      key: _formKey,
      child: FormPage(
        title: 'Unirme a un piso',
        children: [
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
            onFieldSubmitted: (_) => _join(),
            validator: validateInvitationCode,
          ),
          if (_error != null) FormErrorText(_error!),
          SubmitButton(
            label: 'Unirme',
            submitting: _submitting,
            onPressed: _join,
          ),
        ],
      ),
    );
  }
}
