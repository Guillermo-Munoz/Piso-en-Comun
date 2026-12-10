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

/// App bar action that opens the language picker.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l10n.languageTitle,
    icon: const Icon(Icons.translate),
    onPressed: () => showLanguageSheet(context),
  );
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
