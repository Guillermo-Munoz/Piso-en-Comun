import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/documents/domain/document.dart';
import 'package:piso_en_comun/features/documents/presentation/document_labels.dart';

void main() {
  test('PDF, JPEG and PNG are accepted by extension, in any case', () {
    expect(documentMimeType('contrato.pdf'), 'application/pdf');
    expect(documentMimeType('foto.JPG'), 'image/jpeg');
    expect(documentMimeType('foto.jpeg'), 'image/jpeg');
    expect(documentMimeType('plano.png'), 'image/png');
    expect(documentMimeType('nota.txt'), isNull);
    expect(documentMimeType('sin_extension'), isNull);
  });

  test('files must be PDF, JPEG or PNG, not empty and at most 10 MB', () {
    expect(checkDocumentFile('contrato.pdf', 52000), isNull);
    expect(checkDocumentFile('contrato.pdf', maxDocumentBytes), isNull);
    expect(
      checkDocumentFile('contrato.pdf', maxDocumentBytes + 1),
      DocumentFileProblem.tooLarge,
    );
    expect(
      checkDocumentFile('animacion.gif', 100),
      DocumentFileProblem.unsupportedType,
    );
    expect(checkDocumentFile('vacio.pdf', 0), DocumentFileProblem.empty);
  });

  test('the file lives at <flat>/<document>', () {
    expect(documentStoragePath('flat-1', 'doc-1'), 'flat-1/doc-1');
  });

  test('the suggested title is the file name without extension', () {
    expect(
      suggestedDocumentTitle('Contrato alquiler.pdf'),
      'Contrato alquiler',
    );
    expect(suggestedDocumentTitle('foto'), 'foto');
  });

  test('sizes are shown in a readable unit', () {
    expect(formatFileSize(900), '900 B');
    expect(formatFileSize(52000), '50,8 KB');
    expect(formatFileSize(3 * 1024 * 1024), '3,0 MB');
  });

  test('titles are measured like the database does, in code points', () {
    final emoji = '🏠' * 100;
    expect(validateDocumentTitle(emoji), isNull);
    expect(
      validateDocumentTitle('$emoji!'),
      'El título no puede superar los 100 caracteres.',
    );
    expect(suggestedDocumentTitle('$emoji$emoji.pdf').runes.length, 100);
    expect(validateDocumentTitle('  '), 'Introduce un título.');
  });
}
