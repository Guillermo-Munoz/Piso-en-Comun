import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../../flats/domain/flat.dart';
import '../../flats/presentation/flats_providers.dart';
import '../../../l10n/l10n.dart';
import '../domain/activity.dart';
import 'activity_validators.dart';
import 'agenda_labels.dart';
import 'agenda_providers.dart';
import 'time_field.dart';

/// Creates an activity, or edits it when [activityId] is given.
class ActivityFormScreen extends ConsumerWidget {
  const ActivityFormScreen({
    super.key,
    required this.flatId,
    this.activityId,
    this.initialTitle,
    this.initialCategory,
  });

  final String flatId;
  final String? activityId;

  /// Seed a new activity (for example a breakdown's technician visit).
  /// Ignored when editing.
  final String? initialTitle;
  final ActivityCategory? initialCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flat = ref.watch(flatProvider(flatId));
    final activities = ref.watch(activitiesProvider(flatId));
    final l10n = context.l10n;
    final title = activityId == null
        ? l10n.agendaNewActivity
        : l10n.agendaEditActivity;

    // Errors first; while either is still loading, a spinner.
    final failed = flat.hasError
        ? flat
        : activities.hasError
        ? activities
        : null;
    final loading = Scaffold(
      appBar: AppBar(title: Text(title)),
      body: failed == null
          ? const Center(child: CircularProgressIndicator())
          : AsyncContent(
              value: failed,
              onRetry: () {
                ref.invalidate(flatProvider(flatId));
                ref.invalidate(activitiesProvider(flatId));
              },
              builder: (_) => const SizedBox.shrink(),
            ),
    );
    final myFlat = flat.value;
    final list = activities.value;
    if (myFlat == null || list == null) return loading;

    Activity? initial;
    if (activityId case final id?) {
      initial = list.where((a) => a.id == id).firstOrNull;
      if (initial == null) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: Center(child: Text(l10n.agendaActivityNotFound)),
        );
      }
    }
    if (initial != null) return _ActivityForm(myFlat: myFlat, initial: initial);
    return _ActivityForm(
      myFlat: myFlat,
      initialTitle: initialTitle,
      initialCategory: initialCategory,
    );
  }
}

class _ActivityForm extends ConsumerStatefulWidget {
  const _ActivityForm({
    required this.myFlat,
    this.initial,
    this.initialTitle,
    this.initialCategory,
  });

  final MyFlat myFlat;
  final Activity? initial;
  final String? initialTitle;
  final ActivityCategory? initialCategory;

  @override
  ConsumerState<_ActivityForm> createState() => _ActivityFormState();
}

class _ActivityFormState extends ConsumerState<_ActivityForm> {
  final _formKey = GlobalKey<FormState>();
  // Generated once per form: a double tap or a retry reuses it.
  late final String _id = widget.initial?.id ?? const Uuid().v4();
  late final _title = TextEditingController(
    text: widget.initial?.title ?? widget.initialTitle,
  );
  late final _area = TextEditingController(text: widget.initial?.area);
  late final _notes = TextEditingController(text: widget.initial?.notes);
  late DateTime? _date = widget.initial?.date;
  late LocalTime? _start = widget.initial?.startTime;
  late LocalTime? _end = widget.initial?.endTime;
  late ActivityCategory? _category =
      widget.initial?.category ?? widget.initialCategory;
  bool _saving = false;
  String? _error;

  Flat get _flat => widget.myFlat.flat;
  bool get _isEditing => widget.initial != null;

  @override
  void dispose() {
    _title.dispose();
    _area.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      ref.invalidate(activitiesProvider(_flat.id));
      context.pop();
    } catch (error) {
      if (mounted) setState(() => _error = userMessageFor(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final draft = ActivityDraft(
      id: _id,
      flatId: _flat.id,
      title: _title.text,
      date: _date!,
      startTime: _start!,
      endTime: _end,
      category: _category!,
      area: _area.text,
      notes: _notes.text,
    );
    final repository = ref.read(agendaRepositoryProvider);
    await _run(
      () => _isEditing ? repository.update(draft) : repository.create(draft),
    );
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.agendaDeleteTitle),
        content: Text(l10n.agendaDeleteMessage(widget.initial!.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.coreCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.coreDelete),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await _run(() => ref.read(agendaRepositoryProvider).delete(_id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Form(
      key: _formKey,
      child: FormPage(
        title: _isEditing ? l10n.agendaEditActivity : l10n.agendaNewActivity,
        children: [
          TextFormField(
            controller: _title,
            decoration: InputDecoration(labelText: l10n.agendaFieldTitle),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            maxLength: maxActivityTitleLength,
            validator: validateActivityTitle,
          ),
          DropdownButtonFormField<ActivityCategory>(
            // Long option labels must not widen the form on small screens.
            isExpanded: true,
            initialValue: _category,
            decoration: InputDecoration(labelText: l10n.agendaFieldCategory),
            items: [
              for (final category in ActivityCategory.values)
                DropdownMenuItem(
                  value: category,
                  child: Text(categoryLabel(category, l10n)),
                ),
            ],
            validator: (value) =>
                value == null ? l10n.agendaChooseCategory : null,
            onChanged: (value) => setState(() => _category = value),
          ),
          DateField(
            label: l10n.agendaFieldDay,
            value: _date,
            firstDate: _flat.startDate,
            lastDate: _flat.endDate,
            validator: (date) =>
                validateActivityDate(date, _flat.startDate, _flat.endDate),
            onChanged: (date) => setState(() => _date = date),
          ),
          TimeField(
            label: l10n.agendaFieldStart,
            value: _start,
            validator: validateStartTime,
            onChanged: (time) => setState(() => _start = time),
          ),
          TimeField(
            label: l10n.agendaFieldEnd,
            value: _end,
            validator: (end) => validateEndTime(_start, end),
            onChanged: (time) => setState(() => _end = time),
            onCleared: () => setState(() => _end = null),
          ),
          TextFormField(
            controller: _area,
            decoration: InputDecoration(
              labelText: l10n.agendaFieldArea,
              hintText: l10n.agendaFieldAreaHint,
            ),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            maxLength: maxActivityAreaLength,
            validator: validateActivityArea,
          ),
          TextFormField(
            controller: _notes,
            decoration: InputDecoration(labelText: l10n.agendaFieldNotes),
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 5,
            maxLength: maxActivityNotesLength,
            validator: validateActivityNotes,
          ),
          if (_error != null) FormErrorText(_error!),
          SubmitButton(
            label: _isEditing
                ? l10n.agendaSaveChanges
                : l10n.agendaCreateActivity,
            submitting: _saving,
            onPressed: _save,
          ),
          if (_isEditing)
            TextButton.icon(
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
              label: Text(l10n.agendaDeleteActivity),
            ),
        ],
      ),
    );
  }
}
