import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/errors/error_messages.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('each breakdown problem raised by the database is explained', () {
    String messageFor(String key, String code) =>
        userMessageFor(PostgrestException(message: key, code: code));

    expect(
      messageFor('issue_photo_not_found', 'P0001'),
      'La foto no llegó a subirse entera. Vuelve a intentarlo.',
    );
    expect(messageFor('issue_not_found', 'P0001'), 'Esta avería ya no existe.');
    expect(
      messageFor('not_issue_author', '42501'),
      'Solo puedes eliminar las averías que avisaste.',
    );
  });
}
