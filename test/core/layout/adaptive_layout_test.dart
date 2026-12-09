import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/layout/adaptive_layout.dart';

void main() {
  group('window size classes', () {
    test('follow the Material breakpoints', () {
      expect(windowSizeFor(360), WindowSize.compact);
      expect(windowSizeFor(599), WindowSize.compact);
      expect(windowSizeFor(600), WindowSize.medium);
      expect(windowSizeFor(839), WindowSize.medium);
      expect(windowSizeFor(840), WindowSize.expanded);
      expect(windowSizeFor(1600), WindowSize.expanded);
    });
  });

  group('centred content inset', () {
    test('a phone keeps the usual side margin', () {
      expect(centeredInset(360), 16);
      expect(centeredInset(360, minSide: 0), 0);
    });

    test('a wide window centres a readable column', () {
      expect(centeredInset(1600), (1600 - readableContentWidth) / 2);
      expect(centeredInset(1600, maxWidth: 1000), 300);
    });

    test('never drops below the side margin', () {
      expect(centeredInset(740), 16);
    });
  });

  testWidgets('centeredPadding reads the window width', (tester) async {
    tester.view
      ..physicalSize = const Size(1600, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late EdgeInsets padding;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            padding = centeredPadding(context, top: 8, bottom: 112);
            return const SizedBox();
          },
        ),
      ),
    );

    final side = (1600 - readableContentWidth) / 2;
    expect(padding, EdgeInsets.fromLTRB(side, 8, side, 112));
  });
}
