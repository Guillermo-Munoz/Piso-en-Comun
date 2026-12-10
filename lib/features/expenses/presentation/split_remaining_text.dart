import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/money/money.dart';
import '../../../l10n/l10n.dart';

/// Custom split status: whether the typed shares add up to the total.
class SplitRemainingText extends StatelessWidget {
  const SplitRemainingText({super.key, required this.remainingCents});

  final int remainingCents;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final (text, color) = switch (remainingCents) {
      0 => (l10n.expensesSplitMatches, GlowColors.of(context).credit),
      > 0 => (
        l10n.expensesSplitRemaining(formatCents(remainingCents)),
        colors.error,
      ),
      _ => (
        l10n.expensesSplitExceeds(formatCents(-remainingCents)),
        colors.error,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Text(text, style: TextStyle(color: color)),
    );
  }
}
