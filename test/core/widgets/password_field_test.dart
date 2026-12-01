import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/widgets/password_field.dart';

bool _obscured(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).obscureText;

void main() {
  testWidgets('the eye button shows and hides the password', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PasswordField(labelText: 'Contraseña')),
      ),
    );

    expect(_obscured(tester), isTrue);
    await tester.tap(find.byTooltip('Mostrar contraseña'));
    await tester.pump();
    expect(_obscured(tester), isFalse);

    await tester.tap(find.byTooltip('Ocultar contraseña'));
    await tester.pump();
    expect(_obscured(tester), isTrue);
  });
}
