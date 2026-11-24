import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/money/money.dart';
import 'package:piso_en_comun/core/widgets/glow.dart';

Widget _app(Widget child, {bool reduceMotion = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Scaffold(body: Center(child: child)),
  ),
);

double _scale(WidgetTester tester) => tester
    .widget<ScaleTransition>(
      find.descendant(
        of: find.byType(Bump),
        matching: find.byType(ScaleTransition),
      ),
    )
    .scale
    .value;

void main() {
  testWidgets('a note re-sticks when its data changes', (tester) async {
    await tester.pumpWidget(_app(const Bump(trigger: 1, child: Text('A'))));
    expect(_scale(tester), 1);

    await tester.pumpWidget(_app(const Bump(trigger: 2, child: Text('A'))));
    await tester.pump(const Duration(milliseconds: 150));
    expect(_scale(tester), greaterThan(1));

    await tester.pumpAndSettle();
    expect(_scale(tester), 1);
  });

  testWidgets('nothing moves when the system removes animations', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const Bump(trigger: 1, child: Text('A')), reduceMotion: true),
    );
    await tester.pumpWidget(
      _app(const Bump(trigger: 2, child: Text('A')), reduceMotion: true),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(_scale(tester), 1);

    await tester.pumpWidget(
      _app(const AnimatedMoney(cents: 4200), reduceMotion: true),
    );
    expect(find.text(formatCents(4200)), findsOneWidget);

    await tester.pumpWidget(
      _app(const Entrance(index: 5, child: Text('B')), reduceMotion: true),
    );
    final fade = tester
        .widgetList<FadeTransition>(
          find.ancestor(
            of: find.text('B'),
            matching: find.byType(FadeTransition),
          ),
        )
        .first;
    expect(fade.opacity.value, 1);
  });

  testWidgets('an entrance settles fully visible without timers', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const Entrance(index: 3, child: Text('B'))));
    final fade = tester
        .widgetList<FadeTransition>(
          find.ancestor(
            of: find.text('B'),
            matching: find.byType(FadeTransition),
          ),
        )
        .first;
    expect(fade.opacity.value, 0);

    await tester.pumpAndSettle();
    expect(fade.opacity.value, 1);
  });

  testWidgets('an amount counts up to its final value', (tester) async {
    await tester.pumpWidget(_app(const AnimatedMoney(cents: 11400)));
    await tester.pumpAndSettle();
    expect(find.text(formatCents(11400)), findsOneWidget);
  });

  testWidgets('a screen reader can activate a glow button', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      _app(GlowButton(onPressed: () => taps++, icon: Icons.add, label: 'Add')),
    );

    expect(
      tester.getSemantics(find.byType(GlowButton)),
      matchesSemantics(
        label: 'Add',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    tester.semantics.tap(find.semantics.byLabel('Add'));
    expect(taps, 1);
    semantics.dispose();
  });
}
