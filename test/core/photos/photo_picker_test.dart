import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/photos/photo_picker.dart';
import 'package:piso_en_comun/core/photos/photo_source_sheet.dart';

void main() {
  group('photoMimeType', () {
    test('keeps an accepted type the picker reports', () {
      expect(photoMimeType('image/png', 'x.jpg'), 'image/png');
    });

    test('falls back to the file name, then to JPEG', () {
      expect(photoMimeType(null, 'IMG_1.PNG'), 'image/png');
      expect(photoMimeType(null, 'foto.webp'), 'image/webp');
      expect(photoMimeType('image/heic', 'foto.heic'), 'image/jpeg');
      expect(photoMimeType(null, 'scaled_123.jpg'), 'image/jpeg');
    });
  });

  testWidgets('the source sheet returns the option tapped', (tester) async {
    PhotoSource? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => chosen = await showPhotoSourceSheet(context),
            child: const Text('Foto'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Foto'));
    await tester.pumpAndSettle();
    expect(find.text('Hacer una foto'), findsOneWidget);
    await tester.tap(find.text('Elegir de la galería'));
    await tester.pumpAndSettle();

    expect(chosen, PhotoSource.gallery);
  });
}
