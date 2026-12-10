import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_exceptions.dart';
import 'session_errors.dart';

const sessionExpiredMessage = 'Tu sesión ha caducado. Vuelve a iniciar sesión.';

/// Turns any error from a repository into a message the user understands.
///
/// Database functions raise short keys (`flat_archived`, `not_flat_owner`,
/// ...) as the exception message, so the rule and its wording stay apart.
String userMessageFor(Object error) {
  if (isSessionExpiredError(error)) return sessionExpiredMessage;
  if (error is NotFoundException) return 'No existe o ya no tienes acceso.';
  if (error is http.ClientException) {
    return 'No hay conexión. Comprueba tu red y vuelve a intentarlo.';
  }
  if (error is StorageException) {
    return switch (error.statusCode) {
      '413' => 'El archivo supera los 10 MB.',
      '415' => 'Solo se admiten archivos PDF, JPEG o PNG.',
      // Storage answers 400/403/404 for a file outside your flats too, so
      // an outsider learns nothing about it.
      '400' || '403' || '404' => 'No existe o ya no tienes acceso.',
      _ =>
        'No se ha podido completar la operación con el archivo. '
            'Inténtalo de nuevo.',
    };
  }
  if (error is PostgrestException) {
    final byKey = _messagesByKey[error.message];
    if (byKey != null) return byKey;
    if (error.code == '23514') {
      return 'Algún dato no cumple las reglas, por ejemplo un texto demasiado '
          'largo. Revísalo y vuelve a intentarlo.';
    }
    if (error.code == '42501') {
      return 'No tienes permiso para hacer este cambio.';
    }
    // `.single()` after an update that RLS filtered out: nothing was saved.
    if (error.code == 'PGRST116') {
      return 'No se ha podido guardar: puede que ya no tengas permiso o que el '
          'piso se haya archivado. Vuelve a cargar la pantalla.';
    }
  }
  return 'Algo ha fallado. Inténtalo de nuevo.';
}

const _messagesByKey = {
  'not_app_admin': 'Esta acción es solo para la administración de la app.',
  'cannot_block_self': 'No puedes bloquear tu propia cuenta.',
  'cannot_block_admin': 'No se puede bloquear a otra cuenta de administración.',
  'cannot_delete_self': 'No puedes eliminar tu propia cuenta desde aquí.',
  'cannot_delete_admin': 'No se puede eliminar otra cuenta de administración.',
  'user_not_found': 'Esa cuenta ya no existe.',
  'flat_not_found': 'Ese piso ya no existe.',
  'flat_archived': 'El piso está archivado: solo se puede consultar.',
  'not_flat_owner': 'No tienes permiso para hacer este cambio.',
  'invalid_dates': 'La fecha de fin no puede ser anterior a la de inicio.',
  'invitation_not_found': 'El código no es válido. Revísalo o pide uno nuevo.',
  'invitation_wrong_account':
      'Esta invitación es para otra cuenta. Inicia sesión con el correo '
      'al que se envió.',
  'invitation_used': 'Esta invitación ya se ha usado.',
  'invitation_revoked': 'El propietario ha revocado esta invitación.',
  'invitation_expired':
      'Esta invitación ha caducado. Pide una nueva al propietario del piso.',
  'already_member': 'Esa persona ya es miembro del piso.',
  'email_not_confirmed':
      'Confirma tu correo con el enlace que te enviamos antes de unirte a un '
      'piso.',
  'invalid_email': 'Ese correo no es válido.',
  'invalid_role': 'Solo se puede invitar como editor o lector.',
  'member_not_found': 'Ese miembro ya no está en el piso.',
  'activity_outside_period': 'El día está fuera del periodo del piso.',
  'invalid_amount': 'El importe debe ser mayor que cero.',
  'split_empty': 'Elige al menos una persona para el reparto.',
  'split_duplicate': 'Una persona aparece dos veces en el reparto.',
  'split_negative': 'Ningún importe del reparto puede ser negativo.',
  'split_sum_mismatch': 'El reparto no suma el total del gasto.',
  'payer_not_member': 'Quien pagó ya no es miembro del piso.',
  'participant_not_member': 'Alguien del reparto ya no es miembro del piso.',
  'not_expense_author': 'Solo puedes cambiar los gastos que registraste.',
  'not_allowed': 'No tienes permiso para hacer este cambio.',
  'expense_not_found': 'Este gasto ya no existe.',
  'expense_id_taken':
      'Ese gasto ya existe. Vuelve a cargar la pantalla y revisa la lista.',
  'invalid_day_of_month': 'Elige un día del mes entre el 1 y el 28.',
  'invalid_month': 'El mes elegido no es válido.',
  'items_empty': 'Marca al menos un gasto para generar.',
  'template_not_found': 'Esta plantilla ya no existe.',
  'document_file_missing':
      'El archivo no llegó a subirse entero. Vuelve a intentarlo.',
  'document_not_found': 'Este documento ya no existe.',
  'cover_not_found': 'La foto no se ha subido bien. Vuelve a intentarlo.',
  'invalid_photo_path': 'La foto no se ha subido bien. Vuelve a intentarlo.',
  'not_document_author': 'Solo puedes eliminar los documentos que subiste.',
  'issue_photo_not_found':
      'La foto no llegó a subirse entera. Vuelve a intentarlo.',
  'issue_not_found': 'Esta avería ya no existe.',
  'not_issue_author': 'Solo puedes eliminar las averías que avisaste.',
  'flat_dates_exclude_activities':
      'Hay actividades fuera de las nuevas fechas. Muévelas o bórralas '
      'antes de cambiar el periodo.',
};
