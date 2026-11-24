import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:piso_en_comun/core/errors/app_exceptions.dart';
import 'package:piso_en_comun/core/errors/error_messages.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('explains an expired session', () {
    expect(
      userMessageFor(const PostgrestException(message: 'x', code: 'PGRST303')),
      'Tu sesión ha caducado. Vuelve a iniciar sesión.',
    );
  });

  test('explains that the flat is archived', () {
    expect(
      userMessageFor(
        const PostgrestException(message: 'flat_archived', code: 'P0001'),
      ),
      'El piso está archivado: solo se puede consultar.',
    );
  });

  test('explains a permission error, from a function or from RLS', () {
    const expected = 'No tienes permiso para hacer este cambio.';
    expect(
      userMessageFor(
        const PostgrestException(message: 'not_flat_owner', code: '42501'),
      ),
      expected,
    );
    expect(
      userMessageFor(
        const PostgrestException(message: 'new row violates', code: '42501'),
      ),
      expected,
    );
  });

  test('an update that RLS filtered out is not reported as saved', () {
    expect(
      userMessageFor(
        const PostgrestException(message: 'no rows', code: 'PGRST116'),
      ),
      'No se ha podido guardar: puede que ya no tengas permiso o que el piso '
      'se haya archivado. Vuelve a cargar la pantalla.',
    );
  });

  test('explains invalid dates', () {
    expect(
      userMessageFor(
        const PostgrestException(message: 'invalid_dates', code: '22023'),
      ),
      'La fecha de fin no puede ser anterior a la de inicio.',
    );
  });

  test('explains a connection problem and falls back to a generic message', () {
    expect(
      userMessageFor(http.ClientException('offline')),
      'No hay conexión. Comprueba tu red y vuelve a intentarlo.',
    );
    expect(
      userMessageFor(StateError('boom')),
      'Algo ha fallado. Inténtalo de nuevo.',
    );
  });

  test('a missing or inaccessible record is not reported as a failed save', () {
    expect(
      userMessageFor(const NotFoundException()),
      'No existe o ya no tienes acceso.',
    );
  });
}
