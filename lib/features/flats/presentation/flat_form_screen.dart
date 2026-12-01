import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/photos/photo_picker.dart';
import '../../../core/photos/photo_source_sheet.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../domain/flat.dart';
import 'flat_cover.dart';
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
      AsyncValue(value: final MyFlat value) => _FlatForm(
        initial: value.flat,
        canEditCover: value.permissions.canEditFlat,
      ),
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
  const _FlatForm({this.initial, this.canEditCover = false});

  final Flat? initial;

  /// The owner of an active flat changes its cover photo while editing it.
  final bool canEditCover;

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
          if (widget.initial case final flat? when widget.canEditCover)
            _CoverSection(flat: flat),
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

/// The flat's cover photo. Unlike the text fields, a change is saved at once.
class _CoverSection extends ConsumerStatefulWidget {
  const _CoverSection({required this.flat});

  final Flat flat;

  @override
  ConsumerState<_CoverSection> createState() => _CoverSectionState();
}

class _CoverSectionState extends ConsumerState<_CoverSection> {
  late String? _coverPath = widget.flat.coverPath;
  double? _progress;
  bool _removing = false;
  String? _error;

  bool get _busy => _progress != null || _removing;

  Future<void> _pick() async {
    final source = await showPhotoSourceSheet(context);
    if (source == null || !mounted) return;
    setState(() => _error = null);
    try {
      final photo = await ref.read(photoPickerProvider).pick(source);
      if (photo == null || !mounted) return;
      setState(() => _progress = 0);
      final path = await ref
          .read(flatsRepositoryProvider)
          .setCover(
            widget.flat.id,
            photo,
            onProgress: (value) {
              if (mounted) setState(() => _progress = value);
            },
          );
      if (!mounted) return;
      setState(() => _coverPath = path);
      refreshFlat(ref, widget.flat.id);
    } catch (error) {
      if (mounted) setState(() => _error = userMessageFor(error));
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  Future<void> _remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Quitar la foto de portada?'),
        content: const Text('Dejará de verse para todos los miembros.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    setState(() {
      _removing = true;
      _error = null;
    });
    try {
      await ref.read(flatsRepositoryProvider).removeCover(widget.flat.id);
      if (!mounted) return;
      setState(() => _coverPath = null);
      refreshFlat(ref, widget.flat.id);
    } catch (error) {
      if (mounted) setState(() => _error = userMessageFor(error));
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final hasCover = _coverPath != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Foto de portada', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        if (hasCover) ...[
          FlatCoverImage(flat: widget.flat.withCoverPath(_coverPath)),
          const SizedBox(height: 8),
        ],
        if (_progress case final progress?) ...[
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 4),
          Text(progress >= 1 ? 'Guardando…' : 'Subiendo foto…', style: muted),
          const SizedBox(height: 8),
        ],
        if (_error != null) ...[
          FormErrorText(_error!),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(hasCover ? 'Cambiar foto' : 'Añadir foto'),
            ),
            if (hasCover)
              TextButton.icon(
                onPressed: _busy ? null : _remove,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Quitar foto'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Se guarda al momento y la ven todos los miembros del piso.',
          style: muted,
        ),
      ],
    );
  }
}
