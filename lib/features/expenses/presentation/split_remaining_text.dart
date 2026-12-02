import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/money/money.dart';

/// Custom split status: whether the typed shares add up to the total.
class SplitRemainingText extends StatelessWidget {
  const SplitRemainingText({super.key, required this.remainingCents});

  final int remainingCents;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (text, color) = switch (remainingCents) {
      0 => ('El reparto cuadra con el total.', GlowColors.of(context).credit),
      > 0 => (
        'Faltan ${formatCents(remainingCents)} por repartir.',
        colors.error,
      ),
      _ => (
        'Sobran ${formatCents(-remainingCents)}: el reparto supera el total.',
        colors.error,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Text(text, style: TextStyle(color: color)),
    );
  }
}
