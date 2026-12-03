import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/widgets/glow.dart';

Widget _app(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('without a photo the orb carries the initial', (tester) async {
    await tester.pumpWidget(
      _app(const MemberOrb(color: Colors.teal, name: 'paula')),
    );

    expect(find.text('P'), findsOneWidget);
    expect(find.byType(ClipOval), findsNothing);
  });

  testWidgets('a photo replaces the initial inside the coloured ring', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const MemberOrb(
          color: Colors.teal,
          name: 'paula',
          size: 40,
          photo: ColoredBox(key: Key('photo'), color: Colors.red),
        ),
      ),
    );

    expect(find.text('P'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ClipOval),
        matching: find.byKey(const Key('photo')),
      ),
      findsOneWidget,
    );
    // The ring of the member's colour stays around the photo.
    expect(tester.getSize(find.byType(ClipOval)).width, lessThan(40));
    expect(tester.getSize(find.byType(MemberOrb)), const Size(40, 40));
    // Screen readers still hear the member's name.
    expect(find.bySemanticsLabel('paula'), findsOneWidget);
  });

  testWidgets('an author row can show a custom orb', (tester) async {
    await tester.pumpWidget(
      _app(
        const AuthorRow(
          memberColor: Colors.teal,
          author: 'Paula',
          orb: SizedBox(key: Key('orb'), width: 30, height: 30),
          child: Text('Compra'),
        ),
      ),
    );

    expect(find.byKey(const Key('orb')), findsOneWidget);
    expect(find.byType(MemberOrb), findsNothing);
  });
}
