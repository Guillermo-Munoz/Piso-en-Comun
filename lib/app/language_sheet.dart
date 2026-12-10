import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import 'language.dart';

Future<void> showLanguageSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const LanguageSheet(),
    );

/// Opens the language picker: a filled pill with a globe and the current
/// language's code, so it stands out over any background, such as the
/// welcome illustration.
class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    return Tooltip(
      message: context.l10n.languageTitle,
      child: FilledButton.tonalIcon(
        onPressed: () => showLanguageSheet(context),
        icon: const Icon(Icons.language),
        label: Text(language.name.toUpperCase()),
      ),
    );
  }
}

/// Lists the app's languages, each by its own name. A choice applies at
/// once, so the screen behind changes language while the sheet is open.
class LanguageSheet extends ConsumerWidget {
  const LanguageSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(languageProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.languageTitle,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            RadioGroup<AppLanguage>(
              groupValue: current,
              onChanged: (language) {
                if (language != null) {
                  ref.read(languageProvider.notifier).set(language);
                }
              },
              child: Column(
                children: [
                  for (final language in AppLanguage.values)
                    RadioListTile<AppLanguage>(
                      contentPadding: EdgeInsets.zero,
                      value: language,
                      title: Text(language.nativeName),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
