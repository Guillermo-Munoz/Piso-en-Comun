import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/error_messages.dart';
import '../../../l10n/l10n.dart';
import 'admin_providers.dart';

/// "1 sept 2026" ("Sep 1, 2026" in English), in the app's language at the
/// time of the call.
DateFormat get adminDateFormat =>
    DateFormat(isEnglishChosen ? 'MMM d, y' : 'd MMM y', formatLocale);

/// "1 sept 2026, 09:30" ("Sep 1, 2026, 09:30" in English).
DateFormat get adminDateTimeFormat => DateFormat(
  isEnglishChosen ? 'MMM d, y, HH:mm' : 'd MMM y, HH:mm',
  formatLocale,
);

/// Space around a dashboard section, wider on large windows.
EdgeInsets adminPadding(BuildContext context) {
  final wide = MediaQuery.sizeOf(context).width >= 840;
  return EdgeInsets.fromLTRB(wide ? 32 : 16, 16, wide ? 32 : 16, 32);
}

/// Runs a moderation action, refreshes every list and figure, and shows the
/// server's reason when it refuses.
Future<void> moderate(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(userMessageFor(error))));
  } finally {
    ref
      ..invalidate(adminUsersProvider)
      ..invalidate(adminFlatsProvider)
      ..invalidate(adminStatsProvider)
      ..invalidate(adminAuditLogProvider);
  }
}

/// Asks before an action that hurts someone; true when confirmed.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final colors = Theme.of(context).colorScheme;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.coreCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// A short state label with its own colour, readable without the colour.
class StatusLabel extends StatelessWidget {
  const StatusLabel(this.text, {super.key, this.tone = StatusTone.neutral});

  final String text;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (tone) {
      StatusTone.good => (colors.primaryContainer, colors.onPrimaryContainer),
      StatusTone.danger => (colors.errorContainer, colors.onErrorContainer),
      StatusTone.info => (colors.tertiaryContainer, colors.onTertiaryContainer),
      StatusTone.neutral => (
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: foreground),
        ),
      ),
    );
  }
}

enum StatusTone { good, danger, info, neutral }

/// Search box plus filter chips above a list.
class ListToolbar extends StatelessWidget {
  const ListToolbar({
    super.key,
    required this.hint,
    required this.onSearch,
    required this.filters,
  });

  final String hint;
  final ValueChanged<String> onSearch;
  final List<Widget> filters;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: TextField(
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: const Icon(Icons.search),
              isDense: true,
            ),
            onChanged: onSearch,
          ),
        ),
        ...filters,
      ],
    );
  }
}

/// The message a list shows when nothing matches.
class EmptyListMessage extends StatelessWidget {
  const EmptyListMessage(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Center(
      child: Text(
        text,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ),
  );
}
