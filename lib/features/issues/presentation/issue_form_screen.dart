import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/photos/photo_picker.dart';
import '../../../core/photos/photo_source_sheet.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../../../l10n/l10n.dart';
import '../domain/issue.dart';
import 'issue_validators.dart';
import 'issues_providers.dart';

/// Reports a breakdown: what broke, optionally how, and a photo.
class IssueFormScreen extends ConsumerStatefulWidget {
  const IssueFormScreen({super.key, required this.flatId});

  final String flatId;

  @override
  ConsumerState<IssueFormScreen> createState() => _IssueFormScreenState();
}

class _IssueFormScreenState extends ConsumerState<IssueFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();

  /// Kept across retries, so a retry continues the same upload and cannot
  /// create the breakdown twice. A different photo gets a new id, so a
  /// retry never reuses a photo already stored for the previous one.
  String _id = const Uuid().v4();
  PickedPhoto? _photo;
  bool _sending = false;
  double? _progress;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final source = await showPhotoSourceSheet(context);
    if (source == null || !mounted) return;
    setState(() => _error = null);
    final PickedPhoto? photo;
    try {
      photo = await ref.read(photoPickerProvider).pick(source);
    } catch (error) {
      // For example, camera permission denied: say so instead of nothing.
      if (mounted) setState(() => _error = userMessageFor(error));
      return;
    }
    if (photo == null || !mounted) return;
    setState(() {
      _photo = photo;
      _id = const Uuid().v4();
    });
  }

  Future<void> _send() async {
    if (_sending || !_formKey.currentState!.validate()) return;
    final photo = _photo;
    setState(() {
      _sending = true;
      _progress = photo == null ? null : 0;
      _error = null;
    });
    try {
      await ref
          .read(issuesRepositoryProvider)
          .report(
            IssueDraft(
              id: _id,
              flatId: widget.flatId,
              title: _title.text,
              description: _description.text,
            ),
            photo: photo,
            onProgress: (value) {
              if (mounted && photo != null) setState(() => _progress = value);
            },
          );
      if (!mounted) return;
      ref.invalidate(issuesProvider(widget.flatId));
      final messenger = ScaffoldMessenger.of(context);
      final reported = context.l10n.issuesReported;
      context.pop();
      messenger.showSnackBar(SnackBar(content: Text(reported)));
    } catch (error) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = userMessageFor(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    final progress = _progress;
    final l10n = context.l10n;
    return Form(
      key: _formKey,
      child: FormPage(
        title: l10n.issuesReport,
        children: [
          Text(l10n.issuesFormIntro),
          TextFormField(
            controller: _title,
            enabled: !_sending,
            decoration: InputDecoration(
              labelText: l10n.issuesFieldTitle,
              hintText: l10n.issuesFieldTitleHint,
            ),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            maxLength: maxIssueTitleLength,
            validator: (value) => validateIssueTitle(value, l10n),
          ),
          TextFormField(
            controller: _description,
            enabled: !_sending,
            decoration: InputDecoration(labelText: l10n.issuesFieldDescription),
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 6,
            maxLength: maxIssueDescriptionLength,
            validator: (value) => validateIssueDescription(value, l10n),
          ),
          if (photo == null)
            OutlinedButton.icon(
              onPressed: _sending ? null : _pickPhoto,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(l10n.issuesAddPhoto),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.memory(
                  photo.bytes,
                  fit: BoxFit.cover,
                  semanticLabel: l10n.issuesPhotoSemantics,
                  errorBuilder: (context, error, stackTrace) => ColoredBox(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    child: const Center(
                      child: Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _sending ? null : _pickPhoto,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(l10n.issuesChangePhoto),
                ),
                TextButton.icon(
                  onPressed: _sending
                      ? null
                      : () => setState(() => _photo = null),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.issuesRemovePhoto),
                ),
              ],
            ),
          ],
          if (_sending && progress != null) ...[
            LinearProgressIndicator(value: progress),
            Text(
              progress >= 1
                  ? l10n.issuesSaving
                  : l10n.issuesUploadingPhoto((progress * 100).round()),
            ),
          ],
          if (_error case final error?) FormErrorText(error),
          SubmitButton(
            label: _error == null ? l10n.issuesSend : l10n.coreRetry,
            submitting: _sending,
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}
