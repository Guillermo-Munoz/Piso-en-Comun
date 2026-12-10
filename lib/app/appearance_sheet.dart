import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/glow.dart';
import '../l10n/l10n.dart';
import 'appearance.dart';
import 'theme.dart';

/// App bar action that opens the appearance picker.
class AppearanceButton extends StatelessWidget {
  const AppearanceButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.appAppearanceTitle,
      icon: const Icon(Icons.palette_outlined),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => const AppearanceSheet(),
      ),
    );
  }
}

/// Picks light, dark or system mode and one of the accent palettes. Every
/// choice applies at once, so the screen behind shows the result.
class AppearanceSheet extends ConsumerWidget {
  const AppearanceSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final controller = ref.read(appearanceProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.appAppearanceTitle, style: textTheme.headlineSmall),
            const SizedBox(height: 20),
            Text(l10n.appAppearanceMode, style: textTheme.titleMedium),
            const SizedBox(height: 10),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: const Icon(Icons.light_mode_outlined),
                  label: Text(l10n.appAppearanceLight),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: const Icon(Icons.dark_mode_outlined),
                  label: Text(l10n.appAppearanceDark),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: const Icon(Icons.brightness_auto_outlined),
                  label: Text(l10n.appAppearanceSystem),
                ),
              ],
              selected: {appearance.mode},
              onSelectionChanged: (selection) =>
                  controller.setMode(selection.single),
            ),
            const SizedBox(height: 24),
            Text(l10n.appAppearancePalette, style: textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final palette in AppPalette.values)
                  Expanded(
                    child: _PaletteSwatch(
                      palette: palette,
                      selected: palette == appearance.palette,
                      onTap: () => controller.setPalette(palette),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return Semantics(
      button: true,
      selected: selected,
      label: l10n.appPaletteSemantics(palette.labelIn(l10n)),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: glowCurve,
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? colors.onSurface : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: palette.accent,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: palette.accent[1].withValues(
                          alpha: selected ? 0.55 : 0.25,
                        ),
                        blurRadius: selected ? 18 : 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: selected
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                palette.labelIn(l10n),
                style: textTheme.labelLarge?.copyWith(
                  color: selected ? colors.onSurface : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
