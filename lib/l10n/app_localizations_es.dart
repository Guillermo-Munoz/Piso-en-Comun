// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get languageTitle => 'Idioma';

  @override
  String get appAppearanceTitle => 'Apariencia';

  @override
  String get appAppearanceMode => 'Modo';

  @override
  String get appAppearanceLight => 'Claro';

  @override
  String get appAppearanceDark => 'Oscuro';

  @override
  String get appAppearanceSystem => 'Sistema';

  @override
  String get appAppearancePalette => 'Paleta';

  @override
  String appPaletteSemantics(String name) {
    return 'Paleta $name';
  }

  @override
  String get appPaletteAurora => 'Aurora';

  @override
  String get appPaletteOcean => 'Océano';

  @override
  String get appPaletteEmber => 'Brasa';

  @override
  String get appPaletteJade => 'Jade';

  @override
  String get coreRetry => 'Reintentar';

  @override
  String get coreCancel => 'Cancelar';

  @override
  String get coreDelete => 'Eliminar';

  @override
  String get coreSignInAgain => 'Volver a iniciar sesión';

  @override
  String coreRefreshFailed(String message) {
    return 'No se han podido cargar los últimos cambios. $message';
  }

  @override
  String get corePhotoTake => 'Hacer una foto';

  @override
  String get corePhotoFromGallery => 'Elegir de la galería';

  @override
  String get corePhotoLoadFailed => 'No se ha podido cargar la foto';

  @override
  String get corePasswordShow => 'Mostrar contraseña';

  @override
  String get corePasswordHide => 'Ocultar contraseña';

  @override
  String get coreErrorSessionExpired =>
      'Tu sesión ha caducado. Vuelve a iniciar sesión.';

  @override
  String get coreErrorNotFound => 'No existe o ya no tienes acceso.';

  @override
  String get coreErrorNoConnection =>
      'No hay conexión. Comprueba tu red y vuelve a intentarlo.';

  @override
  String get coreErrorFileTooLarge => 'El archivo supera los 10 MB.';

  @override
  String get coreErrorFileType => 'Solo se admiten archivos PDF, JPEG o PNG.';

  @override
  String get coreErrorFileFailed =>
      'No se ha podido completar la operación con el archivo. Inténtalo de nuevo.';

  @override
  String get coreErrorInvalidData =>
      'Algún dato no cumple las reglas, por ejemplo un texto demasiado largo. Revísalo y vuelve a intentarlo.';

  @override
  String get coreErrorNoPermission =>
      'No tienes permiso para hacer este cambio.';

  @override
  String get coreErrorNotSaved =>
      'No se ha podido guardar: puede que ya no tengas permiso o que el piso se haya archivado. Vuelve a cargar la pantalla.';

  @override
  String get coreErrorUnknown => 'Algo ha fallado. Inténtalo de nuevo.';

  @override
  String get coreErrorNotAppAdmin =>
      'Esta acción es solo para la administración de la app.';

  @override
  String get coreErrorCannotBlockSelf => 'No puedes bloquear tu propia cuenta.';

  @override
  String get coreErrorCannotBlockAdmin =>
      'No se puede bloquear a otra cuenta de administración.';

  @override
  String get coreErrorCannotDeleteSelf =>
      'No puedes eliminar tu propia cuenta desde aquí.';

  @override
  String get coreErrorCannotDeleteAdmin =>
      'No se puede eliminar otra cuenta de administración.';

  @override
  String get coreErrorUserNotFound => 'Esa cuenta ya no existe.';

  @override
  String get coreErrorFlatNotFound => 'Ese piso ya no existe.';

  @override
  String get coreErrorFlatArchived =>
      'El piso está archivado: solo se puede consultar.';

  @override
  String get coreErrorInvalidDates =>
      'La fecha de fin no puede ser anterior a la de inicio.';

  @override
  String get coreErrorInvitationNotFound =>
      'El código no es válido. Revísalo o pide uno nuevo.';

  @override
  String get coreErrorInvitationWrongAccount =>
      'Esta invitación es para otra cuenta. Inicia sesión con el correo al que se envió.';

  @override
  String get coreErrorInvitationUsed => 'Esta invitación ya se ha usado.';

  @override
  String get coreErrorInvitationRevoked =>
      'El propietario ha revocado esta invitación.';

  @override
  String get coreErrorInvitationExpired =>
      'Esta invitación ha caducado. Pide una nueva al propietario del piso.';

  @override
  String get coreErrorAlreadyMember => 'Esa persona ya es miembro del piso.';

  @override
  String get coreErrorEmailNotConfirmed =>
      'Confirma tu correo con el enlace que te enviamos antes de unirte a un piso.';

  @override
  String get coreErrorInvalidEmail => 'Ese correo no es válido.';

  @override
  String get coreErrorInvalidRole =>
      'Solo se puede invitar como editor o lector.';

  @override
  String get coreErrorMemberNotFound => 'Ese miembro ya no está en el piso.';

  @override
  String get coreErrorActivityOutsidePeriod =>
      'El día está fuera del periodo del piso.';

  @override
  String get coreErrorInvalidAmount => 'El importe debe ser mayor que cero.';

  @override
  String get coreErrorSplitEmpty =>
      'Elige al menos una persona para el reparto.';

  @override
  String get coreErrorSplitDuplicate =>
      'Una persona aparece dos veces en el reparto.';

  @override
  String get coreErrorSplitNegative =>
      'Ningún importe del reparto puede ser negativo.';

  @override
  String get coreErrorSplitSumMismatch =>
      'El reparto no suma el total del gasto.';

  @override
  String get coreErrorPayerNotMember => 'Quien pagó ya no es miembro del piso.';

  @override
  String get coreErrorParticipantNotMember =>
      'Alguien del reparto ya no es miembro del piso.';

  @override
  String get coreErrorNotExpenseAuthor =>
      'Solo puedes cambiar los gastos que registraste.';

  @override
  String get coreErrorExpenseNotFound => 'Este gasto ya no existe.';

  @override
  String get coreErrorExpenseIdTaken =>
      'Ese gasto ya existe. Vuelve a cargar la pantalla y revisa la lista.';

  @override
  String get coreErrorInvalidDayOfMonth =>
      'Elige un día del mes entre el 1 y el 28.';

  @override
  String get coreErrorInvalidMonth => 'El mes elegido no es válido.';

  @override
  String get coreErrorItemsEmpty => 'Marca al menos un gasto para generar.';

  @override
  String get coreErrorTemplateNotFound => 'Esta plantilla ya no existe.';

  @override
  String get coreErrorDocumentFileMissing =>
      'El archivo no llegó a subirse entero. Vuelve a intentarlo.';

  @override
  String get coreErrorDocumentNotFound => 'Este documento ya no existe.';

  @override
  String get coreErrorPhotoUploadFailed =>
      'La foto no se ha subido bien. Vuelve a intentarlo.';

  @override
  String get coreErrorNotDocumentAuthor =>
      'Solo puedes eliminar los documentos que subiste.';

  @override
  String get coreErrorIssuePhotoMissing =>
      'La foto no llegó a subirse entera. Vuelve a intentarlo.';

  @override
  String get coreErrorIssueNotFound => 'Esta avería ya no existe.';

  @override
  String get coreErrorNotIssueAuthor =>
      'Solo puedes eliminar las averías que avisaste.';

  @override
  String get coreErrorFlatDatesExcludeActivities =>
      'Hay actividades fuera de las nuevas fechas. Muévelas o bórralas antes de cambiar el periodo.';

  @override
  String get authTagline =>
      'La agenda, los gastos y los documentos del piso, en un solo sitio.';

  @override
  String get authWelcomeStart => 'Inicio';

  @override
  String get authContinueWithGoogle => 'Continuar con Google';

  @override
  String get authLoginTitle => 'Iniciar sesión';

  @override
  String get authEmailLabel => 'Correo';

  @override
  String get authPasswordLabel => 'Contraseña';

  @override
  String get authRememberMe => 'Recordarme';

  @override
  String get authRememberMeHint =>
      'Guarda tu correo en este móvil y deja que Android guarde la contraseña en su gestor.';

  @override
  String get authSignIn => 'Entrar';

  @override
  String get authForgotPassword => '¿Has olvidado la contraseña?';

  @override
  String get authCreateAccountLink => 'Crear una cuenta';

  @override
  String get authRegisterTitle => 'Crear cuenta';

  @override
  String get authCheckEmailTitle => 'Revisa tu correo';

  @override
  String authConfirmationSent(String email) {
    return 'Te hemos enviado un enlace a $email para confirmar la cuenta. Después, inicia sesión.';
  }

  @override
  String get authGoToLogin => 'Ir a iniciar sesión';

  @override
  String get authDisplayNameLabel => 'Nombre visible';

  @override
  String get authDisplayNameHelper =>
      'Es el nombre que verán tus compañeros de piso.';

  @override
  String authPasswordHelper(int min) {
    return 'Al menos $min caracteres.';
  }

  @override
  String get authRepeatPassword => 'Repite la contraseña';

  @override
  String get authRecoverTitle => 'Recuperar contraseña';

  @override
  String get authRecoverIntro =>
      'Te enviaremos un código por correo para elegir una contraseña nueva.';

  @override
  String get authSendCode => 'Enviar código';

  @override
  String get authNewPasswordTitle => 'Nueva contraseña';

  @override
  String authCodeSentTo(String email) {
    return 'Hemos enviado un código a $email.';
  }

  @override
  String get authCodeLabel => 'Código del correo';

  @override
  String get authNewPasswordLabel => 'Contraseña nueva';

  @override
  String get authChangePassword => 'Cambiar contraseña';

  @override
  String get authResendCode => 'No me ha llegado: volver a enviar';

  @override
  String get authPasswordUpdated => 'Contraseña actualizada.';

  @override
  String get authEmailRequired => 'Introduce tu correo.';

  @override
  String get authEmailInvalid => 'Introduce un correo válido.';

  @override
  String get authPasswordRequired => 'Introduce tu contraseña.';

  @override
  String get authNewPasswordRequired => 'Introduce una contraseña.';

  @override
  String authPasswordTooShort(int min) {
    return 'La contraseña debe tener al menos $min caracteres.';
  }

  @override
  String get authPasswordsMismatch => 'Las contraseñas no coinciden.';

  @override
  String get authNameRequired => 'Introduce tu nombre.';

  @override
  String authNameTooLong(int max) {
    return 'El nombre no puede superar los $max caracteres.';
  }

  @override
  String get authCodeRequired => 'Introduce el código del correo.';

  @override
  String get authCodeInvalid => 'Revisa el código: son entre 6 y 10 números.';

  @override
  String get authFailureInvalidCredentials =>
      'El correo o la contraseña no son correctos.';

  @override
  String get authFailureEmailNotConfirmed =>
      'Confirma tu correo con el enlace que te enviamos antes de entrar.';

  @override
  String get authFailureEmailAlreadyRegistered =>
      'Ya existe una cuenta con ese correo. Inicia sesión o recupera la contraseña.';

  @override
  String get authFailureWeakPassword =>
      'La contraseña es demasiado débil. Prueba con una más larga.';

  @override
  String get authFailureSamePassword =>
      'La nueva contraseña debe ser distinta de la anterior.';

  @override
  String get authFailureInvalidOrExpiredCode =>
      'El código no es válido o ha caducado. Pide uno nuevo.';

  @override
  String get authFailureAccountBlocked =>
      'Tu cuenta está bloqueada. Escribe a la administración de la app si crees que es un error.';

  @override
  String get authFailureRateLimited =>
      'Demasiados intentos seguidos. Espera unos minutos y vuelve a probar.';

  @override
  String get authFailureGoogleFailed =>
      'No se ha podido entrar con Google. Vuelve a intentarlo o entra con tu correo.';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileNameSaved => 'Nombre guardado.';

  @override
  String get profileSaveName => 'Guardar nombre';

  @override
  String get profileInvoices => 'Mis facturas';

  @override
  String get profileSignOut => 'Cerrar sesión';

  @override
  String get profileDeleteAccount => 'Eliminar cuenta';

  @override
  String get profilePhotoChanged => 'Foto cambiada.';

  @override
  String get profilePhotoRemoved => 'Foto quitada.';

  @override
  String get profileChangePhoto => 'Cambiar foto';

  @override
  String get profileRemovePhoto => 'Quitar foto';

  @override
  String get profilePhotoVisibility => 'Solo la ven tus compañeros de piso.';

  @override
  String get profileDeleteTitle => '¿Eliminar tu cuenta?';

  @override
  String get profileDeleteBody =>
      'Se borrarán tu correo, tu contraseña, tu nombre y tu foto.\n\nLos pisos en los que estás solo se eliminarán con todo su contenido.\n\nEn los pisos compartidos, tus gastos, actividades y documentos se quedan para que los balances de tus compañeros no cambien, y aparecerás como «Cuenta eliminada». Si eres el propietario, el rol pasa a otro miembro.\n\nEsta acción no se puede deshacer.';
}
