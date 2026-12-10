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

  @override
  String get flatsRoleOwner => 'Propietario';

  @override
  String get flatsRoleEditor => 'Editor';

  @override
  String get flatsRoleReader => 'Lector';

  @override
  String get flatsMyFlatsTitle => 'Mis pisos';

  @override
  String get flatsJoinWithCode => 'Unirme con código';

  @override
  String get flatsNewFlat => 'Nuevo piso';

  @override
  String get flatsListRecovered => 'Conexión recuperada: pisos actualizados.';

  @override
  String get flatsEmpty =>
      'Todavía no participas en ningún piso.\nCrea uno, o únete con el código que te pase un compañero.';

  @override
  String get flatsNoActive => 'No tienes pisos activos.';

  @override
  String flatsArchivedCount(int count) {
    return 'Archivados ($count)';
  }

  @override
  String get flatsAddPhoto => 'Añadir foto';

  @override
  String flatsCoverSemantics(String title) {
    return 'Foto de portada de $title';
  }

  @override
  String get flatsFlatTitle => 'Piso';

  @override
  String get flatsFlatRecovered => 'Conexión recuperada: piso actualizado.';

  @override
  String get flatsArchivedMessage => 'Piso archivado.';

  @override
  String get flatsReactivatedMessage => 'Piso reactivado.';

  @override
  String get flatsArchiveConfirmTitle => '¿Archivar el piso?';

  @override
  String get flatsArchiveConfirmBody =>
      'Los miembros podrán seguir consultando la agenda, los recibos y el balance, pero nadie podrá hacer cambios hasta que lo reactives.';

  @override
  String get flatsArchive => 'Archivar';

  @override
  String get flatsEditDetails => 'Editar datos';

  @override
  String get flatsReactivate => 'Reactivar piso';

  @override
  String get flatsArchiveFlat => 'Archivar piso';

  @override
  String get flatsNewExpense => 'Nuevo gasto';

  @override
  String get flatsArchivedBannerTitle => 'Piso archivado';

  @override
  String get flatsArchivedBannerSubtitle => 'Solo se puede consultar.';

  @override
  String get flatsViewClosing => 'Ver el cierre del periodo';

  @override
  String flatsYourRole(String role) {
    return 'Tu rol: $role';
  }

  @override
  String flatsMembersSemantics(int count) {
    return 'Miembros: $count';
  }

  @override
  String get flatsMembers => 'Miembros';

  @override
  String get flatsSeeAll => 'Ver todos';

  @override
  String get flatsYou => 'Tú';

  @override
  String get flatsNoName => 'Sin nombre';

  @override
  String get flatsBalanceMustPay => 'Debes';

  @override
  String get flatsBalanceMustReceive => 'Te deben';

  @override
  String get flatsBalanceSettled => 'Estás al día';

  @override
  String get flatsYourBalance => 'Tu balance';

  @override
  String flatsPaidAndShare(String paid, String share) {
    return 'Has pagado $paid · Te corresponde $share';
  }

  @override
  String flatsFlatTotal(String total) {
    return 'Total del piso: $total';
  }

  @override
  String get flatsNothingScheduled => 'Nada pendiente en la agenda.';

  @override
  String get flatsSectionSchedule => 'Agenda';

  @override
  String get flatsSectionExpenses => 'Gastos';

  @override
  String get flatsSectionDocuments => 'Documentos';

  @override
  String get flatsSectionIssues => 'Averías';

  @override
  String flatsPendingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pendientes',
      one: '1 pendiente',
    );
    return '$_temp0';
  }

  @override
  String flatsFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos',
      one: '1 archivo',
    );
    return '$_temp0';
  }

  @override
  String get flatsEditFlat => 'Editar piso';

  @override
  String get flatsTitleLabel => 'Nombre del piso o periodo';

  @override
  String get flatsAddressLabel => 'Dirección';

  @override
  String get flatsStartDateLabel => 'Fecha de inicio';

  @override
  String get flatsEndDateLabel => 'Fecha de fin';

  @override
  String get flatsDescriptionLabel => 'Descripción (opcional)';

  @override
  String get flatsSaveChanges => 'Guardar cambios';

  @override
  String get flatsCreateFlat => 'Crear piso';

  @override
  String get flatsRemoveCoverTitle => '¿Quitar la foto de portada?';

  @override
  String get flatsRemoveCoverBody => 'Dejará de verse para todos los miembros.';

  @override
  String get flatsRemove => 'Quitar';

  @override
  String get flatsCoverPhoto => 'Foto de portada';

  @override
  String get flatsSaving => 'Guardando…';

  @override
  String get flatsUploadingPhoto => 'Subiendo foto…';

  @override
  String get flatsCoverHint =>
      'Se guarda al momento y la ven todos los miembros del piso.';

  @override
  String get flatsTitleRequired => 'Introduce el nombre del piso o periodo.';

  @override
  String get flatsAddressRequired => 'Introduce la dirección.';

  @override
  String flatsAddressTooLong(int max) {
    return 'La dirección no puede superar los $max caracteres.';
  }

  @override
  String get flatsStartDateRequired => 'Elige la fecha de inicio.';

  @override
  String get flatsEndDateRequired => 'Elige la fecha de fin.';

  @override
  String flatsDescriptionTooLong(int max) {
    return 'La descripción no puede superar los $max caracteres.';
  }

  @override
  String flatsRoleChanged(String name, String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'editor': '$name ahora es editor.',
      'reader': '$name ahora es lector.',
      'other': '$name ahora es propietario.',
    });
    return '$_temp0';
  }

  @override
  String flatsMemberIsMe(String name) {
    return '$name (tú)';
  }

  @override
  String flatsChangeRoleOf(String name) {
    return 'Cambiar rol de $name';
  }

  @override
  String get flatsMakeEditor => 'Hacer editor';

  @override
  String get flatsMakeReader => 'Hacer lector';

  @override
  String get flatsInvite => 'Invitar';

  @override
  String get flatsInvitations => 'Invitaciones';

  @override
  String get flatsNoInvitations => 'No hay invitaciones.';

  @override
  String flatsInvitationExpires(String date) {
    return 'caduca el $date';
  }

  @override
  String get flatsRevoke => 'Revocar';

  @override
  String get invitationsStatusPending => 'Pendiente';

  @override
  String get invitationsStatusUsed => 'Aceptada';

  @override
  String get invitationsStatusRevoked => 'Revocada';

  @override
  String get invitationsStatusExpired => 'Caducada';

  @override
  String get invitationsCodeRequired => 'Introduce el código de la invitación.';

  @override
  String get invitationsCodeInvalid =>
      'El código tiene 10 letras y números, como ABCDE-23456.';

  @override
  String get invitationsSomeoneJoined =>
      'Alguien se ha unido al piso con el QR.';

  @override
  String get invitationsInviteTitle => 'Invitar al piso';

  @override
  String get invitationsByEmail => 'Por correo';

  @override
  String get invitationsQrTab => 'QR';

  @override
  String get invitationsEmailIntro =>
      'Le enviamos un código que solo sirve para su correo y caduca en 7 días.';

  @override
  String get invitationsQrIntro =>
      'Para invitar a alguien que está contigo: escanea el QR con su móvil. Sirve una sola vez y caduca en 1 minuto.';

  @override
  String get invitationsEmailLabel => 'Correo del invitado';

  @override
  String get invitationsRole => 'Rol';

  @override
  String get invitationsEditorHint =>
      'Podrá crear actividades, gastos y documentos, y editar los suyos.';

  @override
  String get invitationsReaderHint =>
      'Podrá consultarlo todo y figurar en los gastos, sin modificar nada.';

  @override
  String get invitationsCreate => 'Crear invitación';

  @override
  String get invitationsGenerateQr => 'Generar QR';

  @override
  String invitationsShareText(String email, String code, String date) {
    return 'Te invito a nuestro piso en Piso en Común. Inicia sesión con $email y usa el código $code en «Unirme a un piso». Caduca el $date.';
  }

  @override
  String get invitationsCreatedTitle => 'Invitación creada';

  @override
  String invitationsShareCodeWith(String email) {
    return 'Comparte este código con $email:';
  }

  @override
  String invitationsCreatedNote(String email, String date) {
    return 'Es de un solo uso, solo sirve para $email y caduca el $date. No se podrá volver a mostrar: si se pierde, crea otra invitación.';
  }

  @override
  String get invitationsEmailSending => 'Enviando el código por correo…';

  @override
  String invitationsEmailSent(String email) {
    return 'Te hemos enviado el código a $email.';
  }

  @override
  String get invitationsEmailFailed =>
      'No se pudo enviar el correo: comparte el código a mano.';

  @override
  String get invitationsCopied => 'Invitación copiada.';

  @override
  String get invitationsCopy => 'Copiar invitación';

  @override
  String get invitationsInviteAnother => 'Invitar a otra persona';

  @override
  String get invitationsQrTitle => 'Invitación por QR';

  @override
  String invitationsQrInstructions(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'editor': 'Que la otra persona lo escanee en «Unirme a un piso». Entrará como editor. Sirve una sola vez.',
      'other': 'Que la otra persona lo escanee en «Unirme a un piso». Entrará como lector. Sirve una sola vez.',
    });
    return '$_temp0';
  }

  @override
  String get invitationsQrExpired => 'El QR ha caducado.';

  @override
  String get invitationsQrSemantics => 'Código QR de la invitación';

  @override
  String invitationsExpiresIn(String time) {
    return 'Caduca en $time';
  }

  @override
  String get invitationsGenerateAnotherQr => 'Generar otro QR';

  @override
  String get invitationsBack => 'Volver';

  @override
  String get invitationsNotInvitationQr =>
      'Este QR no es una invitación de Piso en Común.';

  @override
  String get invitationsAlreadyMember => 'Ya formabas parte de este piso.';

  @override
  String get invitationsJoined => 'Te has unido al piso.';

  @override
  String get invitationsJoinTitle => 'Unirme a un piso';

  @override
  String get invitationsCodeTab => 'Código';

  @override
  String get invitationsCodeIntro =>
      'Introduce el código que te ha pasado el propietario del piso. Tienes que haber iniciado sesión con el correo al que se envió.';

  @override
  String get invitationsCodeLabel => 'Código de invitación';

  @override
  String get invitationsJoin => 'Unirme';

  @override
  String get invitationsScanIntro =>
      'Apunta la cámara al QR que te enseña el propietario del piso. El QR caduca al minuto: si ha caducado, pídele que genere otro.';

  @override
  String get invitationsCameraDenied =>
      'Sin permiso para usar la cámara. Actívalo en los ajustes del móvil o escribe el código.';

  @override
  String get invitationsCameraFailed =>
      'No se ha podido abrir la cámara. Escribe el código.';

  @override
  String get expensesCategoryBills => 'Facturas';

  @override
  String get expensesCategoryCleaningSupplies => 'Productos de limpieza';

  @override
  String get expensesCategoryGroceries => 'Compras de supermercado';

  @override
  String get expensesCategoryRepairs => 'Pequeñas reparaciones';

  @override
  String get expensesCategoryOther => 'Otros';

  @override
  String expensesBalanceMustReceive(String amount) {
    return 'Debe recibir $amount';
  }

  @override
  String expensesBalanceMustPay(String amount) {
    return 'Debe aportar $amount';
  }

  @override
  String get expensesBalanceSettled => 'Al día';

  @override
  String get expensesSplitMatches => 'El reparto cuadra con el total.';

  @override
  String expensesSplitRemaining(String amount) {
    return 'Faltan $amount por repartir.';
  }

  @override
  String expensesSplitExceeds(String amount) {
    return 'Sobran $amount: el reparto supera el total.';
  }

  @override
  String get expensesTitle => 'Gastos';

  @override
  String get expensesRecurringTitle => 'Gastos recurrentes';

  @override
  String get expensesTabSummary => 'Resumen';

  @override
  String get expensesTabStats => 'Estadísticas';

  @override
  String get expensesNewExpense => 'Nuevo gasto';

  @override
  String get expensesRecovered => 'Conexión recuperada: gastos actualizados.';

  @override
  String get expensesPaidByAll => 'Pagado por: todos';

  @override
  String expensesPaidByMember(String name) {
    return 'Pagado por: $name';
  }

  @override
  String get expensesEmpty => 'Todavía no hay gastos.';

  @override
  String get expensesEmptyFiltered => 'No hay gastos con estos filtros.';

  @override
  String expensesListSubtitle(String date, String name) {
    return '$date · Pagó $name';
  }

  @override
  String get expensesTotalSpent => 'Total gastado';

  @override
  String expensesPaidAndShare(String paid, String share) {
    return 'Ha pagado $paid · Le corresponde $share';
  }

  @override
  String get expensesBalanceExplanation =>
      'Saldo = lo que ha pagado − lo que le corresponde. La suma de todos los saldos es siempre cero.';

  @override
  String get expensesEditExpense => 'Editar gasto';

  @override
  String get expensesNotFound => 'Este gasto ya no existe o no tienes acceso.';

  @override
  String get expensesAmountRequired => 'Introduce el importe.';

  @override
  String expensesAmountInvalid(String example) {
    return 'Escribe un importe como $example.';
  }

  @override
  String expensesAmountTooLarge(String max) {
    return 'El importe no puede superar $max.';
  }

  @override
  String get expensesSaved => 'Gasto guardado.';

  @override
  String get expensesConceptLabel => 'Concepto';

  @override
  String get expensesConceptRequired => 'Introduce el concepto.';

  @override
  String get expensesAmountLabel => 'Importe (€)';

  @override
  String get expensesDateLabel => 'Fecha';

  @override
  String get expensesDateRequired => 'Elige la fecha.';

  @override
  String get expensesCategoryLabel => 'Categoría';

  @override
  String get expensesPaidByLabel => 'Pagado por';

  @override
  String get expensesPaidByHint => 'Elige quién pagó';

  @override
  String get expensesPaidByRequired => 'Elige quién pagó.';

  @override
  String get expensesSplitEqual => 'A partes iguales';

  @override
  String get expensesSplitCustom => 'Personalizado';

  @override
  String get expensesSplitEqualHint =>
      'Marca quién participa. Si sobran céntimos, se asignan en el orden en que marques a las personas.';

  @override
  String get expensesSplitCustomHint =>
      'Escribe lo que corresponde a cada persona. Deja vacío a quien no participa.';

  @override
  String get expensesSaveExpense => 'Guardar gasto';

  @override
  String get expensesDeleteTitle => '¿Eliminar el gasto?';

  @override
  String expensesDeleteBody(String title) {
    return '«$title» y su reparto desaparecerán y el balance se recalculará.';
  }

  @override
  String get expensesDetailTitle => 'Gasto';

  @override
  String expensesPaidByName(String name) {
    return 'Pagó $name';
  }

  @override
  String expensesRecordedBy(String name) {
    return 'Registrado por $name';
  }

  @override
  String get expensesSplitEqualTitle => 'Reparto a partes iguales';

  @override
  String get expensesSplitCustomTitle => 'Reparto por importes';

  @override
  String get expensesEdit => 'Editar';

  @override
  String get expensesDeleteExpense => 'Eliminar gasto';

  @override
  String get expensesStatsEmpty => 'Aún no hay gastos que analizar.';

  @override
  String expensesStatsExpenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gastos',
      one: '1 gasto',
    );
    return '$_temp0';
  }

  @override
  String expensesStatsMonthCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '1 mes',
    );
    return '$_temp0';
  }

  @override
  String expensesStatsCountSummary(String expenses, String months) {
    return '$expenses en $months';
  }

  @override
  String get expensesStatsByMonth => 'Gasto por mes';

  @override
  String get expensesStatsTapBar => 'Toca una barra para ver el importe.';

  @override
  String get expensesStatsByCategory => 'Por categoría';

  @override
  String get expensesStatsWhoPaid => 'Quién ha pagado';

  @override
  String get expensesFormerMember => 'Antiguo miembro';

  @override
  String expensesChartAxisAmount(String amount) {
    return '$amount €';
  }

  @override
  String get expensesDeleteTemplateTitle => '¿Eliminar la plantilla?';

  @override
  String expensesDeleteTemplateBody(String title) {
    return '«$title» dejará de generarse cada mes. Los gastos ya generados se conservan.';
  }

  @override
  String get expensesTemplateDeleted => 'Plantilla eliminada.';

  @override
  String get expensesNewTemplate => 'Nueva plantilla';

  @override
  String get expensesRecurringEmpty => 'Aún no hay gastos recurrentes.';

  @override
  String get expensesGenerateMonth => 'Generar gastos del mes';

  @override
  String expensesTemplateSubtitle(String day, String name) {
    return 'Día $day de cada mes · Paga $name';
  }

  @override
  String get expensesDeleteTemplate => 'Eliminar plantilla';

  @override
  String get expensesEditTemplate => 'Editar plantilla';

  @override
  String get expensesTemplateNotFound =>
      'Esta plantilla ya no existe o no tienes acceso.';

  @override
  String get expensesTemplateSaved => 'Plantilla guardada.';

  @override
  String get expensesDayOfMonthLabel => 'Día del mes';

  @override
  String get expensesDayOfMonthHint => 'Elige el día';

  @override
  String get expensesDayOfMonthHelper =>
      'Del 1 al 28, para que exista en todos los meses.';

  @override
  String expensesDayOption(String day) {
    return 'Día $day';
  }

  @override
  String get expensesDayOfMonthRequired => 'Elige el día del mes.';

  @override
  String get expensesPayerHint => 'Elige quién paga';

  @override
  String get expensesPayerRequired => 'Elige quién paga.';

  @override
  String get expensesSaveTemplate => 'Guardar plantilla';

  @override
  String expensesGeneratedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se generaron $count gastos.',
      one: 'Se generó 1 gasto.',
      zero: 'Ya estaban generados.',
    );
    return '$_temp0';
  }

  @override
  String get expensesPreviousMonth => 'Mes anterior';

  @override
  String get expensesNextMonth => 'Mes siguiente';

  @override
  String get expensesGenerateIntro =>
      'Revisa cada gasto y ajusta el importe de este mes si hace falta. El importe de la plantilla no cambia.';

  @override
  String get expensesGenerate => 'Generar gastos';

  @override
  String get expensesAlreadyGenerated => 'Ya generado este mes';

  @override
  String expensesPlanItemSubtitle(String name, String date) {
    return 'Paga $name · $date';
  }

  @override
  String get expensesMonthAmountLabel => 'Importe de este mes';

  @override
  String expensesTemplateAmount(String amount) {
    return 'En la plantilla: $amount';
  }

  @override
  String get expensesClosingTitle => 'Cierre del periodo';

  @override
  String get expensesClosingUnavailable =>
      'El cierre estará disponible cuando se archive el piso.';

  @override
  String expensesClosedOn(String date) {
    return 'Cerrado el $date';
  }

  @override
  String expensesRecordedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gastos registrados',
      one: '1 gasto registrado',
    );
    return '$_temp0';
  }

  @override
  String get expensesNobodyOwes => 'Nadie debe nada: el piso está en paz.';

  @override
  String expensesTransfer(String from, String amount, String to) {
    return '$from paga $amount a $to';
  }

  @override
  String expensesBalancesCheck(String sum) {
    return 'Los saldos suman $sum: el balance cuadra al céntimo.';
  }

  @override
  String get expensesFinalBalances => 'Saldos finales';

  @override
  String get expensesToSettleUp => 'Para quedar en paz';

  @override
  String get expensesTablePerson => 'Persona';

  @override
  String get expensesTablePaid => 'Ha pagado';

  @override
  String get expensesTableShare => 'Le corresponde';

  @override
  String get expensesTableBalance => 'Saldo';

  @override
  String get expensesClosingFilePrefix => 'cierre';

  @override
  String get expensesSharePdf => 'Compartir en PDF';

  @override
  String get expensesSharePdfFailed =>
      'No se ha podido compartir el PDF. Vuelve a intentarlo.';

  @override
  String get agendaTitle => 'Agenda';

  @override
  String get agendaPickDay => 'Elegir día';

  @override
  String get agendaNewActivity => 'Nueva actividad';

  @override
  String get agendaEditActivity => 'Editar actividad';

  @override
  String get agendaShowAllDays => 'Ver todos los días';

  @override
  String get agendaEmpty => 'Todavía no hay actividades en la agenda.';

  @override
  String agendaEmptyCategory(String category) {
    return 'No hay actividades de $category.';
  }

  @override
  String agendaEmptyDay(String day) {
    return 'No hay actividades el $day.';
  }

  @override
  String agendaEmptyCategoryDay(String category, String day) {
    return 'No hay actividades de $category el $day.';
  }

  @override
  String get agendaRecovered => 'Conexión recuperada: agenda actualizada.';

  @override
  String get agendaCanEdit => 'Puedes editarla';

  @override
  String agendaArea(String area) {
    return 'Zona: $area';
  }

  @override
  String get agendaEdit => 'Editar';

  @override
  String get agendaActivityNotFound =>
      'Esta actividad ya no existe o no tienes acceso.';

  @override
  String get agendaDeleteTitle => '¿Eliminar la actividad?';

  @override
  String agendaDeleteMessage(String title) {
    return '«$title» desaparecerá de la agenda.';
  }

  @override
  String get agendaFieldTitle => 'Título';

  @override
  String get agendaFieldCategory => 'Categoría';

  @override
  String get agendaChooseCategory => 'Elige una categoría.';

  @override
  String get agendaFieldDay => 'Día';

  @override
  String get agendaFieldStart => 'Hora de inicio';

  @override
  String get agendaFieldEnd => 'Hora de fin (opcional)';

  @override
  String get agendaFieldArea => 'Zona del piso (opcional)';

  @override
  String get agendaFieldAreaHint => 'Por ejemplo, cocina o baño';

  @override
  String get agendaFieldNotes => 'Notas (opcional)';

  @override
  String get agendaSaveChanges => 'Guardar cambios';

  @override
  String get agendaCreateActivity => 'Crear actividad';

  @override
  String get agendaDeleteActivity => 'Eliminar actividad';

  @override
  String agendaClearField(String label) {
    return 'Quitar $label';
  }

  @override
  String get agendaCategoryCleaning => 'Limpieza';

  @override
  String get agendaCategoryShopping => 'Compras';

  @override
  String get agendaCategoryTechnician => 'Técnico';

  @override
  String get agendaCategoryMeetings => 'Reuniones';

  @override
  String get agendaCategoryCleaningLong => 'Turnos de limpieza';

  @override
  String get agendaCategoryShoppingLong => 'Compras comunes';

  @override
  String get agendaCategoryTechnicianLong => 'Visitas del técnico';

  @override
  String get agendaToday => 'Hoy';

  @override
  String get agendaTomorrow => 'Mañana';

  @override
  String get agendaTitleRequired => 'Introduce un título.';

  @override
  String agendaTitleTooLong(int max) {
    return 'El título no puede superar los $max caracteres.';
  }

  @override
  String get agendaDayRequired => 'Elige el día.';

  @override
  String agendaDayOutsidePeriod(String start, String end) {
    return 'El día debe estar entre el $start y el $end.';
  }

  @override
  String get agendaStartRequired => 'Elige la hora de inicio.';

  @override
  String get agendaEndBeforeStart =>
      'La hora de fin debe ser posterior a la de inicio.';

  @override
  String agendaAreaTooLong(int max) {
    return 'La zona no puede superar los $max caracteres.';
  }

  @override
  String agendaNotesTooLong(int max) {
    return 'Las notas no pueden superar los $max caracteres.';
  }

  @override
  String get documentsTitle => 'Documentos';

  @override
  String get documentsUpload => 'Subir documento';

  @override
  String get documentsEmpty => 'Todavía no hay documentos.';

  @override
  String get documentsImage => 'Imagen';

  @override
  String get documentsPdf => 'PDF';

  @override
  String documentsDeleteTooltip(String title) {
    return 'Eliminar $title';
  }

  @override
  String get documentsRecovered =>
      'Conexión recuperada: documentos actualizados.';

  @override
  String get documentsDeleteTitle => '¿Eliminar el documento?';

  @override
  String documentsDeleteMessage(String title) {
    return '«$title» dejará de estar disponible.';
  }

  @override
  String get documentsUploaded => 'Documento subido.';

  @override
  String get documentsFileEmpty => 'El archivo está vacío.';

  @override
  String get documentsUploadIntro =>
      'Contratos, recibos, inventarios o fotos: PDF, JPEG o PNG de hasta 10 MB. Solo los miembros del piso podrán abrirlo.';

  @override
  String get documentsPickFile => 'Elegir archivo';

  @override
  String get documentsPickOtherFile => 'Elegir otro archivo';

  @override
  String get documentsVisibleTitle => 'Título visible';

  @override
  String get documentsSaving => 'Guardando…';

  @override
  String documentsUploading(int percent) {
    return 'Subiendo… $percent %';
  }

  @override
  String get documentsUploadButton => 'Subir';

  @override
  String get documentsTitleRequired => 'Introduce un título.';

  @override
  String documentsTitleTooLong(int max) {
    return 'El título no puede superar los $max caracteres.';
  }

  @override
  String get issuesTitle => 'Averías';

  @override
  String get issuesReport => 'Avisar de una avería';

  @override
  String get issuesEmpty => 'No hay averías avisadas.';

  @override
  String get issuesStatusPending => 'Pendiente';

  @override
  String get issuesStatusFixed => 'Arreglada';

  @override
  String get issuesDetailTitle => 'Avería';

  @override
  String get issuesNotFound => 'Esta avería ya no existe o no tienes acceso.';

  @override
  String get issuesDeleteTitle => '¿Eliminar la avería?';

  @override
  String issuesDeleteMessage(String title) {
    return '«$title» y su foto dejarán de estar disponibles.';
  }

  @override
  String issuesPhotoOf(String title) {
    return 'Foto de $title';
  }

  @override
  String issuesReportedBy(String name, String date) {
    return 'Avisó $name el $date';
  }

  @override
  String issuesFixedOn(String date, String name) {
    return 'Arreglada el $date por $name';
  }

  @override
  String get issuesMarkPending => 'Volver a pendiente';

  @override
  String get issuesMarkFixed => 'Marcar como arreglada';

  @override
  String get issuesScheduleTechnician => 'Programar visita del técnico';

  @override
  String get issuesReported => 'Avería avisada.';

  @override
  String get issuesFormIntro =>
      'Cuenta qué se ha roto para que el resto del piso lo sepa. Una foto ayuda a explicarlo, por ejemplo al técnico.';

  @override
  String get issuesFieldTitle => 'Qué se ha roto';

  @override
  String get issuesFieldTitleHint => 'Por ejemplo, el grifo de la cocina';

  @override
  String get issuesFieldDescription => 'Descripción (opcional)';

  @override
  String get issuesAddPhoto => 'Añadir foto';

  @override
  String get issuesPhotoSemantics => 'Foto de la avería';

  @override
  String get issuesChangePhoto => 'Cambiar foto';

  @override
  String get issuesRemovePhoto => 'Quitar foto';

  @override
  String get issuesSaving => 'Guardando…';

  @override
  String issuesUploadingPhoto(int percent) {
    return 'Subiendo la foto… $percent %';
  }

  @override
  String get issuesSend => 'Enviar aviso';

  @override
  String get issuesTitleRequired => 'Di qué se ha roto.';

  @override
  String issuesTitleTooLong(int max) {
    return 'El título no puede superar los $max caracteres.';
  }

  @override
  String issuesDescriptionTooLong(int max) {
    return 'La descripción no puede superar los $max caracteres.';
  }

  @override
  String get adminSignInTitle => 'Acceso de administración';

  @override
  String get adminNotAdmin => 'Esta cuenta no es de administración.';

  @override
  String get adminSectionOverview => 'Resumen';

  @override
  String get adminSectionUsers => 'Usuarios';

  @override
  String get adminSectionFlats => 'Pisos';

  @override
  String get adminSectionInvoices => 'Facturas';

  @override
  String get adminSectionActivity => 'Actividad';

  @override
  String get adminRefresh => 'Actualizar';

  @override
  String get adminSubtitle => 'Administración';

  @override
  String adminTrendUp(int percent) {
    return '+$percent %';
  }

  @override
  String adminTrendDown(int percent) {
    return '−$percent %';
  }

  @override
  String adminSignupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count altas',
      one: '1 alta',
    );
    return '$_temp0';
  }

  @override
  String adminChartEuroAxis(int euros) {
    return '$euros €';
  }

  @override
  String get adminChartSignups => 'Altas por mes';

  @override
  String get adminChartExpenses => 'Gastos por mes';

  @override
  String get adminChartLast12Months => 'Últimos 12 meses';

  @override
  String adminKpiNewUsers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuevos en 30 días',
      one: '1 nuevo en 30 días',
    );
    return '$_temp0';
  }

  @override
  String adminKpiFlatsActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count activos',
      one: '1 activo',
    );
    return '$_temp0';
  }

  @override
  String adminKpiFlatsUpcoming(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count próximos',
      one: '1 próximo',
    );
    return '$_temp0';
  }

  @override
  String adminKpiFlatsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivados',
      one: '1 archivado',
    );
    return '$_temp0';
  }

  @override
  String get adminKpiExpensesMonth => 'Gastos este mes';

  @override
  String get adminKpiNoExpensesLastMonth => 'Sin gastos el mes anterior';

  @override
  String adminKpiVsLastMonth(String trend) {
    return '$trend frente al mes anterior';
  }

  @override
  String get adminKpiOpenIssues => 'Averías abiertas';

  @override
  String adminKpiExpensesTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gastos registrados en total',
    );
    return '$_temp0';
  }

  @override
  String get adminKpiBlocked => 'Cuentas bloqueadas';

  @override
  String get adminKpiNobodyBlocked => 'Nadie bloqueado';

  @override
  String get adminKpiBlockedDetail => 'Sin acceso hasta que las desbloquees';

  @override
  String get adminRecentActivity => 'Actividad reciente';

  @override
  String get adminViewAll => 'Ver todo';

  @override
  String get adminNoModeration => 'Todavía no hay acciones de moderación.';

  @override
  String get adminActivityLoadFailed => 'No se ha podido cargar la actividad.';

  @override
  String adminAuditBlockUser(String name) {
    return 'Bloqueó a $name';
  }

  @override
  String adminAuditUnblockUser(String name) {
    return 'Desbloqueó a $name';
  }

  @override
  String adminAuditDeleteUser(String name) {
    return 'Eliminó la cuenta de $name';
  }

  @override
  String adminAuditArchiveFlat(String name) {
    return 'Archivó «$name»';
  }

  @override
  String adminAuditReopenFlat(String name) {
    return 'Reabrió «$name»';
  }

  @override
  String adminAuditDeleteFlat(String name) {
    return 'Eliminó «$name»';
  }

  @override
  String get adminDeletedAccount => 'Cuenta eliminada';

  @override
  String adminFilterAll(int count) {
    return 'Todos ($count)';
  }

  @override
  String adminFilterActive(int count) {
    return 'Activos ($count)';
  }

  @override
  String adminFilterBlocked(int count) {
    return 'Bloqueados ($count)';
  }

  @override
  String adminFilterUpcoming(int count) {
    return 'Próximos ($count)';
  }

  @override
  String adminFilterArchived(int count) {
    return 'Archivados ($count)';
  }

  @override
  String get adminUsersSearch => 'Buscar por nombre o correo';

  @override
  String get adminUsersNoMatch => 'Ningún usuario coincide.';

  @override
  String adminBlockTitle(String name) {
    return '¿Bloquear a $name?';
  }

  @override
  String get adminBlockBody =>
      'No podrá iniciar sesión ni abrir sus pisos hasta que lo desbloquees. Sus datos se conservan.';

  @override
  String get adminBlock => 'Bloquear';

  @override
  String get adminUnblock => 'Desbloquear';

  @override
  String adminDeleteUserTitle(String name) {
    return '¿Eliminar la cuenta de $name?';
  }

  @override
  String get adminDeleteUserBody =>
      'No podrá volver a entrar. Los pisos que comparte se quedan con sus compañeros y conservan sus gastos; los pisos donde está solo se borran. No se puede deshacer.';

  @override
  String get adminDeleteAccount => 'Eliminar cuenta';

  @override
  String get adminStatusAdmin => 'Admin';

  @override
  String get adminStatusBlocked => 'Bloqueado';

  @override
  String get adminStatusActive => 'Activo';

  @override
  String get adminStatusUpcoming => 'Próximo';

  @override
  String get adminStatusArchived => 'Archivado';

  @override
  String adminFlatCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pisos',
      one: '1 piso',
    );
    return '$_temp0';
  }

  @override
  String adminMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miembros',
      one: '1 miembro',
    );
    return '$_temp0';
  }

  @override
  String get adminColumnName => 'Nombre';

  @override
  String get adminColumnJoined => 'Alta';

  @override
  String get adminColumnLastSignIn => 'Último acceso';

  @override
  String get adminColumnStatus => 'Estado';

  @override
  String get adminColumnFlat => 'Piso';

  @override
  String get adminColumnOwner => 'Dueño';

  @override
  String get adminColumnMembers => 'Miembros';

  @override
  String get adminColumnExpenses => 'Gastos';

  @override
  String get adminColumnAmount => 'Importe';

  @override
  String get adminColumnPeriod => 'Periodo';

  @override
  String get adminNever => 'Nunca';

  @override
  String get adminFlatsSearch => 'Buscar por piso o dueño';

  @override
  String get adminFlatsNoMatch => 'Ningún piso coincide.';

  @override
  String adminDeleteFlatTitle(String title) {
    return '¿Eliminar «$title»?';
  }

  @override
  String get adminDeleteFlatBody =>
      'Se borran el piso, sus miembros, gastos, agenda, averías y documentos. No se puede deshacer.';

  @override
  String get adminActions => 'Acciones';

  @override
  String get adminReopen => 'Reabrir';

  @override
  String get adminArchive => 'Archivar';

  @override
  String get adminNoOwner => 'Sin dueño';

  @override
  String adminInvoiceEmailed(String status) {
    return '$status · enviada por correo';
  }

  @override
  String get adminInvoicesSearch => 'Buscar por número, nombre o correo';

  @override
  String adminInvoicesSummary(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count facturas',
    );
    return '$_temp0 · cobrado $amount. Las facturas emitidas no se pueden borrar.';
  }

  @override
  String get adminNoInvoices => 'No hay facturas.';

  @override
  String get invoicesTitle => 'Mis facturas';

  @override
  String get invoicesIntro =>
      'Te enviamos cada factura por correo cuando se paga. Aquí las tienes todas.';

  @override
  String get invoicesEmpty =>
      'Todavía no tienes facturas. Aparecerán aquí cuando pagues la suscripción Premium.';

  @override
  String invoicesInvoiceNumber(String number) {
    return 'Factura $number';
  }

  @override
  String get invoicesDownloadPdf => 'Descargar PDF';

  @override
  String get invoicesStatusOpen => 'Pendiente';

  @override
  String get invoicesStatusPaid => 'Pagada';

  @override
  String get invoicesStatusVoid => 'Anulada';

  @override
  String get invoicesStatusUncollectible => 'Impagada';

  @override
  String get subscriptionTrialTitle => 'Prueba los extras gratis';

  @override
  String get subscriptionTrialBody =>
      'Los extras, como el cierre del periodo, son gratis durante 30 días. Después cuestan 1 € al mes y puedes cancelar cuando quieras.';

  @override
  String get subscriptionTrialAction => 'Empezar la prueba gratis';

  @override
  String get subscriptionPausedTitle => 'La suscripción está en pausa';

  @override
  String get subscriptionPausedBody =>
      'Reanúdala en Stripe para volver a usar los extras.';

  @override
  String get subscriptionPausedAction => 'Gestionar la suscripción';

  @override
  String get subscriptionPaymentFailedTitle =>
      'No se ha podido cobrar la suscripción';

  @override
  String get subscriptionPaymentFailedBody =>
      'Actualiza la tarjeta para volver a usar los extras.';

  @override
  String get subscriptionPaymentFailedAction => 'Actualizar la tarjeta';

  @override
  String get subscriptionTrialEndedTitle => 'Tu prueba ha terminado';

  @override
  String get subscriptionEndedTitle => 'Tu suscripción ha terminado';

  @override
  String get subscriptionSubscribeBody =>
      'Suscríbete por 1 € al mes para seguir usando los extras. Puedes cancelar cuando quieras.';

  @override
  String get subscriptionSubscribeAction => 'Suscribirme por 1 € al mes';

  @override
  String get subscriptionSummaryNone => 'Sin suscripción';

  @override
  String get subscriptionSummaryInactive => 'Inactiva';

  @override
  String subscriptionSummaryTrial(String date) {
    return 'Prueba gratis hasta el $date';
  }

  @override
  String subscriptionSummaryRenews(String date) {
    return 'Activa · 1 € al mes, se renueva el $date';
  }

  @override
  String get subscriptionSummaryActive => 'Activa';

  @override
  String get subscriptionAlreadySubscribed => 'Ya tienes una suscripción.';

  @override
  String get subscriptionStripeNote =>
      'El pago se hace en Stripe, en modo de prueba.';

  @override
  String get subscriptionTileTitle => 'Extras';

  @override
  String get subscriptionTryFree => 'Probar gratis';

  @override
  String get subscriptionSubscribe => 'Suscribirme';

  @override
  String get subscriptionManage => 'Gestionar';

  @override
  String get extrasPlanTitle => 'Qué incluyen los Extras';

  @override
  String get extrasPlanIncluded => 'Incluido';

  @override
  String get extrasPlanClosingTitle => 'Cierre del periodo';

  @override
  String get extrasPlanClosingBody =>
      'Saldos finales, quién paga a quién y el resumen en PDF al archivar un piso.';

  @override
  String get extrasPlanComingSoon => 'Próximamente';

  @override
  String get extrasPlanReceiptsTitle => 'Escanear tickets';

  @override
  String get extrasPlanReceiptsBody =>
      'Haz una foto del ticket y el gasto se rellena solo: importe, fecha y categoría.';

  @override
  String get extrasPlanRemindersTitle => 'Recordatorios';

  @override
  String get extrasPlanRemindersBody =>
      'Avisos de los turnos de limpieza, las facturas que llegan y lo que debes a tus compañeros.';

  @override
  String get extrasPlanSettleTitle => 'Liquidar deudas';

  @override
  String get extrasPlanSettleBody =>
      'Registra lo que ya has pagado, por ejemplo por Bizum, y el saldo se actualiza con su historial.';

  @override
  String get extrasPlanPerFlatTitle => 'Un solo pago por piso';

  @override
  String get extrasPlanPerFlatBody =>
      'Paga una persona y todo el piso disfruta de los Extras.';

  @override
  String get expensesCsvExport => 'Exportar CSV';

  @override
  String get expensesCsvSaved => 'CSV guardado.';

  @override
  String get expensesCsvFailed => 'No se ha podido guardar el CSV.';

  @override
  String get expensesCsvFilePrefix => 'gastos';

  @override
  String get expensesCsvBalancesTitle => 'Resumen de saldos';

  @override
  String get expensesCsvDate => 'Fecha';

  @override
  String get expensesCsvConcept => 'Concepto';

  @override
  String get expensesCsvCategory => 'Categoría';

  @override
  String get expensesCsvAmount => 'Importe (€)';

  @override
  String get expensesCsvPaidBy => 'Pagado por';

  @override
  String get expensesCsvSplit => 'Reparto';

  @override
  String get expensesCsvParticipants => 'Participantes';

  @override
  String get expensesCsvMember => 'Miembro';

  @override
  String get expensesCsvPaid => 'Ha pagado (€)';

  @override
  String get expensesCsvShare => 'Le corresponde (€)';

  @override
  String get expensesCsvBalance => 'Saldo (€)';

  @override
  String get expensesCsvStatus => 'Estado';

  @override
  String get expensesCsvMustReceive => 'Debe recibir';

  @override
  String get expensesCsvMustPay => 'Debe aportar';

  @override
  String get expensesCsvTotal => 'Total';
}
