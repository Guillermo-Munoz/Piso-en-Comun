import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/app/theme.dart';
import 'package:piso_en_comun/features/agenda/presentation/agenda_labels.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';

FlatMember _member(String id, DateTime joinedAt) => FlatMember(
  userId: id,
  displayName: id,
  role: FlatRole.editor,
  joinedAt: joinedAt,
);

void main() {
  test('each flatmate keeps a magnet colour by joining order', () {
    final colors = GlowColors.light.memberColorsFor([
      _member('marcos', DateTime(2026, 9, 3)),
      _member('paula', DateTime(2026, 9, 1)),
      _member('ana', DateTime(2026, 9, 2)),
    ]);

    expect(colors['paula'], GlowColors.light.memberColors[0]);
    expect(colors['ana'], GlowColors.light.memberColors[1]);
    expect(colors['marcos'], GlowColors.light.memberColors[2]);
  });

  test('both themes carry the fridge colours', () {
    for (final brightness in Brightness.values) {
      final theme = buildTheme(brightness);
      expect(theme.brightness, brightness);
      expect(theme.extension<GlowColors>(), isNotNull);
      expect(theme.textTheme.displaySmall?.fontFamily, appFont);
    }
  });

  group('relativeDayLabel', () {
    test('says today and tomorrow in words', () {
      final now = DateTime(2026, 10, 6, 22, 0);
      expect(relativeDayLabel(DateTime(2026, 10, 6), now), 'Hoy');
      expect(relativeDayLabel(DateTime(2026, 10, 7), now), 'Mañana');
    });

    test('is not fooled by the daylight-saving change', () {
      // 25 October 2026 is the day Spain turns its clocks back.
      final now = DateTime(2026, 10, 24, 23, 30);
      expect(relativeDayLabel(DateTime(2026, 10, 25), now), 'Mañana');
    });
  });
}
