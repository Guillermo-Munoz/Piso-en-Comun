import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../domain/flat.dart';
import 'flat_validators.dart';
import 'flats_providers.dart';

/// Creates a flat, or edits it when [flatId] is given.
class FlatFormScreen extends ConsumerWidget {
  const FlatFormScreen({super.key, this.flatId});

  final String? flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = flatId;
    if (id == null) return const _FlatForm();

    return switch (ref.watch(flatProvider(id))) {
      AsyncValue(value: final MyFlat value) => _FlatForm(initial: value.flat),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(title: const Text('Editar piso')),
        body: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(flatProvider(id)),
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: const Text('Editar piso')),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _FlatForm extends ConsumerStatefulWidget {
  const _FlatForm({this.initial});

  final Flat? initial;

  @override
  ConsumerState<_FlatForm> createState() => _FlatFormState();
}

class _FlatFormState extends ConsumerState<_FlatForm> {
  final _formKey = GlobalKey<FormState>();
  // Generated once per form: a double tap or a retry reuses it, so the
  // server returns the same flat instead of creating another.
  late final String _id = widget.initial?.id ?? const Uuid().v4();
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _address = TextEditingController(text: widget.initial?.address);
  late final _description = TextEditingController(
    text: widget.initial?.description,
  );
  late DateTime? _start = widget.initial?.startDate;
  late DateTime? _end = widget.initial?.endDate;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  @override
  void dispose() {
    _title.dispose();
    _address.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final draft = FlatDraft(
      id: _id,
      title: _title.text.trim(),
      address: _address.text.trim(),
      startDate: _start!,
      endDate: _end!,
      description: _description.text.trim(),
    );
    try {
      final repository = ref.read(flatsRepositoryProvider);
      final flat = _isEditing
          ? await repository.updateFlat(draft)
          : await repository.createFlat(draft);
      if (!mounted) return;
      refreshFlat(ref, flat.id);
      if (_isEditing) {
        context.pop();
      } else {
        context.pushReplacement('/flats/${flat.id}');
      }
    } catch (error) {
      if (mounted) setState(() => _error = userMessageFor(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: FormPage(
        title: _isEditing ? 'Editar piso' : 'Nuevo piso',
        children: [
          TextFormField(
            controller: _title,
            decoration: const InputDecoration(
              labelText: 'Nombre del piso o periodo',
            ),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            maxLength: maxFlatTitleLength,
            validator: validateFlatTitle,
          ),
          TextFormField(
            controller: _address,
            decoration: const InputDecoration(labelText: 'Dirección'),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            maxLength: maxFlatAddressLength,
            validator: validateFlatAddress,
          ),
          DateField(
            label: 'Fecha de inicio',
            value: _start,
            validator: validateStartDate,
            onChanged: (date) => setState(() => _start = date),
          ),
          DateField(
            label: 'Fecha de fin',
            value: _end,
            firstDate: _start,
            validator: (end) => validateEndDate(_start, end),
            onChanged: (date) => setState(() => _end = date),
          ),
          TextFormField(
            controller: _description,
            decoration: const InputDecoration(
              labelText: 'Descripción (opcional)',
            ),
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 5,
            maxLength: maxFlatDescriptionLength,
            validator: validateFlatDescription,
          ),
          if (_error != null) FormErrorText(_error!),
          SubmitButton(
            label: _isEditing ? 'Guardar cambios' : 'Crear piso',
            submitting: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
