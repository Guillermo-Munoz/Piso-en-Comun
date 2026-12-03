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

  test('explains a profile photo that did not upload properly', () {
    expect(
      userMessageFor(
        const PostgrestException(message: 'invalid_photo_path', code: '22023'),
      ),
      'La foto no se ha subido bien. Vuelve a intentarlo.',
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

  test('each invitation problem has its own explanation', () {
    String messageFor(String key) =>
        userMessageFor(PostgrestException(message: key, code: 'P0001'));
    expect(
      messageFor('invitation_expired'),
      'Esta invitación ha caducado. Pide una nueva al propietario del piso.',
    );
    expect(
      messageFor('invitation_revoked'),
      'El propietario ha revocado esta invitación.',
    );
    expect(
      messageFor('invitation_wrong_account'),
      'Esta invitación es para otra cuenta. Inicia sesión con el correo '
      'al que se envió.',
    );
    expect(messageFor('invitation_used'), 'Esta invitación ya se ha usado.');
    expect(
      messageFor('invitation_not_found'),
      'El código no es válido. Revísalo o pide uno nuevo.',
    );
    expect(messageFor('already_member'), 'Esa persona ya es miembro del piso.');
    expect(
      messageFor('email_not_confirmed'),
      'Confirma tu correo con el enlace que te enviamos antes de unirte a un '
      'piso.',
    );
  });

  test('agenda rules have their own explanation', () {
    expect(
      userMessageFor(
        const PostgrestException(message: 'activity_outside_period'),
      ),
      'El día está fuera del periodo del piso.',
    );
    expect(
      userMessageFor(
        const PostgrestException(message: 'flat_dates_exclude_activities'),
      ),
      'Hay actividades fuera de las nuevas fechas. Muévelas o bórralas '
      'antes de cambiar el periodo.',
    );
  });

  test('expense rules have their own explanation', () {
    expect(
      userMessageFor(const PostgrestException(message: 'split_sum_mismatch')),
      'El reparto no suma el total del gasto.',
    );
    expect(
      userMessageFor(const PostgrestException(message: 'not_expense_author')),
      'Solo puedes cambiar los gastos que registraste.',
    );
  });

  test('storage problems have their own explanation', () {
    expect(
      userMessageFor(const StorageException('too big', statusCode: '413')),
      'El archivo supera los 10 MB.',
    );
    expect(
      userMessageFor(
        const StorageException('Object not found', statusCode: '400'),
      ),
      'No existe o ya no tienes acceso.',
    );
    expect(
      userMessageFor(
        const PostgrestException(message: 'document_file_missing'),
      ),
      'El archivo no llegó a subirse entero. Vuelve a intentarlo.',
    );
  });
}
