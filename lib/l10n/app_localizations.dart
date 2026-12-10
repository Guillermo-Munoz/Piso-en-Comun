import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// Title of the language picker and tooltip of its button.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get languageTitle;

  /// Title of the appearance picker and tooltip of its button.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get appAppearanceTitle;

  /// Section of the appearance picker: light, dark or system mode.
  ///
  /// In es, this message translates to:
  /// **'Modo'**
  String get appAppearanceMode;

  /// No description provided for @appAppearanceLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get appAppearanceLight;

  /// No description provided for @appAppearanceDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get appAppearanceDark;

  /// No description provided for @appAppearanceSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get appAppearanceSystem;

  /// Section of the appearance picker with the accent colour palettes.
  ///
  /// In es, this message translates to:
  /// **'Paleta'**
  String get appAppearancePalette;

  /// Screen reader label of a palette swatch.
  ///
  /// In es, this message translates to:
  /// **'Paleta {name}'**
  String appPaletteSemantics(String name);

  /// No description provided for @appPaletteAurora.
  ///
  /// In es, this message translates to:
  /// **'Aurora'**
  String get appPaletteAurora;

  /// No description provided for @appPaletteOcean.
  ///
  /// In es, this message translates to:
  /// **'Océano'**
  String get appPaletteOcean;

  /// No description provided for @appPaletteEmber.
  ///
  /// In es, this message translates to:
  /// **'Brasa'**
  String get appPaletteEmber;

  /// No description provided for @appPaletteJade.
  ///
  /// In es, this message translates to:
  /// **'Jade'**
  String get appPaletteJade;

  /// No description provided for @coreRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get coreRetry;

  /// No description provided for @coreCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get coreCancel;

  /// No description provided for @coreDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get coreDelete;

  /// No description provided for @coreSignInAgain.
  ///
  /// In es, this message translates to:
  /// **'Volver a iniciar sesión'**
  String get coreSignInAgain;

  /// Banner shown when a reload fails while older data stays on screen.
  ///
  /// In es, this message translates to:
  /// **'No se han podido cargar los últimos cambios. {message}'**
  String coreRefreshFailed(String message);

  /// No description provided for @corePhotoTake.
  ///
  /// In es, this message translates to:
  /// **'Hacer una foto'**
  String get corePhotoTake;

  /// No description provided for @corePhotoFromGallery.
  ///
  /// In es, this message translates to:
  /// **'Elegir de la galería'**
  String get corePhotoFromGallery;

  /// No description provided for @corePhotoLoadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se ha podido cargar la foto'**
  String get corePhotoLoadFailed;

  /// No description provided for @corePasswordShow.
  ///
  /// In es, this message translates to:
  /// **'Mostrar contraseña'**
  String get corePasswordShow;

  /// No description provided for @corePasswordHide.
  ///
  /// In es, this message translates to:
  /// **'Ocultar contraseña'**
  String get corePasswordHide;

  /// No description provided for @coreErrorSessionExpired.
  ///
  /// In es, this message translates to:
  /// **'Tu sesión ha caducado. Vuelve a iniciar sesión.'**
  String get coreErrorSessionExpired;

  /// No description provided for @coreErrorNotFound.
  ///
  /// In es, this message translates to:
  /// **'No existe o ya no tienes acceso.'**
  String get coreErrorNotFound;

  /// No description provided for @coreErrorNoConnection.
  ///
  /// In es, this message translates to:
  /// **'No hay conexión. Comprueba tu red y vuelve a intentarlo.'**
  String get coreErrorNoConnection;

  /// No description provided for @coreErrorFileTooLarge.
  ///
  /// In es, this message translates to:
  /// **'El archivo supera los 10 MB.'**
  String get coreErrorFileTooLarge;

  /// No description provided for @coreErrorFileType.
  ///
  /// In es, this message translates to:
  /// **'Solo se admiten archivos PDF, JPEG o PNG.'**
  String get coreErrorFileType;

  /// No description provided for @coreErrorFileFailed.
  ///
  /// In es, this message translates to:
  /// **'No se ha podido completar la operación con el archivo. Inténtalo de nuevo.'**
  String get coreErrorFileFailed;

  /// No description provided for @coreErrorInvalidData.
  ///
  /// In es, this message translates to:
  /// **'Algún dato no cumple las reglas, por ejemplo un texto demasiado largo. Revísalo y vuelve a intentarlo.'**
  String get coreErrorInvalidData;

  /// No description provided for @coreErrorNoPermission.
  ///
  /// In es, this message translates to:
  /// **'No tienes permiso para hacer este cambio.'**
  String get coreErrorNoPermission;

  /// No description provided for @coreErrorNotSaved.
  ///
  /// In es, this message translates to:
  /// **'No se ha podido guardar: puede que ya no tengas permiso o que el piso se haya archivado. Vuelve a cargar la pantalla.'**
  String get coreErrorNotSaved;

  /// No description provided for @coreErrorUnknown.
  ///
  /// In es, this message translates to:
  /// **'Algo ha fallado. Inténtalo de nuevo.'**
  String get coreErrorUnknown;

  /// No description provided for @coreErrorNotAppAdmin.
  ///
  /// In es, this message translates to:
  /// **'Esta acción es solo para la administración de la app.'**
  String get coreErrorNotAppAdmin;

  /// No description provided for @coreErrorCannotBlockSelf.
  ///
  /// In es, this message translates to:
  /// **'No puedes bloquear tu propia cuenta.'**
  String get coreErrorCannotBlockSelf;

  /// No description provided for @coreErrorCannotBlockAdmin.
  ///
  /// In es, this message translates to:
  /// **'No se puede bloquear a otra cuenta de administración.'**
  String get coreErrorCannotBlockAdmin;

  /// No description provided for @coreErrorCannotDeleteSelf.
  ///
  /// In es, this message translates to:
  /// **'No puedes eliminar tu propia cuenta desde aquí.'**
  String get coreErrorCannotDeleteSelf;

  /// No description provided for @coreErrorCannotDeleteAdmin.
  ///
  /// In es, this message translates to:
  /// **'No se puede eliminar otra cuenta de administración.'**
  String get coreErrorCannotDeleteAdmin;

  /// No description provided for @coreErrorUserNotFound.
  ///
  /// In es, this message translates to:
  /// **'Esa cuenta ya no existe.'**
  String get coreErrorUserNotFound;

  /// No description provided for @coreErrorFlatNotFound.
  ///
  /// In es, this message translates to:
  /// **'Ese piso ya no existe.'**
  String get coreErrorFlatNotFound;

  /// No description provided for @coreErrorFlatArchived.
  ///
  /// In es, this message translates to:
  /// **'El piso está archivado: solo se puede consultar.'**
  String get coreErrorFlatArchived;

  /// No description provided for @coreErrorInvalidDates.
  ///
  /// In es, this message translates to:
  /// **'La fecha de fin no puede ser anterior a la de inicio.'**
  String get coreErrorInvalidDates;

  /// No description provided for @coreErrorInvitationNotFound.
  ///
  /// In es, this message translates to:
  /// **'El código no es válido. Revísalo o pide uno nuevo.'**
  String get coreErrorInvitationNotFound;

  /// No description provided for @coreErrorInvitationWrongAccount.
  ///
  /// In es, this message translates to:
  /// **'Esta invitación es para otra cuenta. Inicia sesión con el correo al que se envió.'**
  String get coreErrorInvitationWrongAccount;

  /// No description provided for @coreErrorInvitationUsed.
  ///
  /// In es, this message translates to:
  /// **'Esta invitación ya se ha usado.'**
  String get coreErrorInvitationUsed;

  /// No description provided for @coreErrorInvitationRevoked.
  ///
  /// In es, this message translates to:
  /// **'El propietario ha revocado esta invitación.'**
  String get coreErrorInvitationRevoked;

  /// No description provided for @coreErrorInvitationExpired.
  ///
  /// In es, this message translates to:
  /// **'Esta invitación ha caducado. Pide una nueva al propietario del piso.'**
  String get coreErrorInvitationExpired;

  /// No description provided for @coreErrorAlreadyMember.
  ///
  /// In es, this message translates to:
  /// **'Esa persona ya es miembro del piso.'**
  String get coreErrorAlreadyMember;

  /// No description provided for @coreErrorEmailNotConfirmed.
  ///
  /// In es, this message translates to:
  /// **'Confirma tu correo con el enlace que te enviamos antes de unirte a un piso.'**
  String get coreErrorEmailNotConfirmed;

  /// No description provided for @coreErrorInvalidEmail.
  ///
  /// In es, this message translates to:
  /// **'Ese correo no es válido.'**
  String get coreErrorInvalidEmail;

  /// No description provided for @coreErrorInvalidRole.
  ///
  /// In es, this message translates to:
  /// **'Solo se puede invitar como editor o lector.'**
  String get coreErrorInvalidRole;

  /// No description provided for @coreErrorMemberNotFound.
  ///
  /// In es, this message translates to:
  /// **'Ese miembro ya no está en el piso.'**
  String get coreErrorMemberNotFound;

  /// No description provided for @coreErrorActivityOutsidePeriod.
  ///
  /// In es, this message translates to:
  /// **'El día está fuera del periodo del piso.'**
  String get coreErrorActivityOutsidePeriod;

  /// No description provided for @coreErrorInvalidAmount.
  ///
  /// In es, this message translates to:
  /// **'El importe debe ser mayor que cero.'**
  String get coreErrorInvalidAmount;

  /// No description provided for @coreErrorSplitEmpty.
  ///
  /// In es, this message translates to:
  /// **'Elige al menos una persona para el reparto.'**
  String get coreErrorSplitEmpty;

  /// No description provided for @coreErrorSplitDuplicate.
  ///
  /// In es, this message translates to:
  /// **'Una persona aparece dos veces en el reparto.'**
  String get coreErrorSplitDuplicate;

  /// No description provided for @coreErrorSplitNegative.
  ///
  /// In es, this message translates to:
  /// **'Ningún importe del reparto puede ser negativo.'**
  String get coreErrorSplitNegative;

  /// No description provided for @coreErrorSplitSumMismatch.
  ///
  /// In es, this message translates to:
  /// **'El reparto no suma el total del gasto.'**
  String get coreErrorSplitSumMismatch;

  /// No description provided for @coreErrorPayerNotMember.
  ///
  /// In es, this message translates to:
  /// **'Quien pagó ya no es miembro del piso.'**
  String get coreErrorPayerNotMember;

  /// No description provided for @coreErrorParticipantNotMember.
  ///
  /// In es, this message translates to:
  /// **'Alguien del reparto ya no es miembro del piso.'**
  String get coreErrorParticipantNotMember;

  /// No description provided for @coreErrorNotExpenseAuthor.
  ///
  /// In es, this message translates to:
  /// **'Solo puedes cambiar los gastos que registraste.'**
  String get coreErrorNotExpenseAuthor;

  /// No description provided for @coreErrorExpenseNotFound.
  ///
  /// In es, this message translates to:
  /// **'Este gasto ya no existe.'**
  String get coreErrorExpenseNotFound;

  /// No description provided for @coreErrorExpenseIdTaken.
  ///
  /// In es, this message translates to:
  /// **'Ese gasto ya existe. Vuelve a cargar la pantalla y revisa la lista.'**
  String get coreErrorExpenseIdTaken;

  /// No description provided for @coreErrorInvalidDayOfMonth.
  ///
  /// In es, this message translates to:
  /// **'Elige un día del mes entre el 1 y el 28.'**
  String get coreErrorInvalidDayOfMonth;

  /// No description provided for @coreErrorInvalidMonth.
  ///
  /// In es, this message translates to:
  /// **'El mes elegido no es válido.'**
  String get coreErrorInvalidMonth;

  /// No description provided for @coreErrorItemsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Marca al menos un gasto para generar.'**
  String get coreErrorItemsEmpty;

  /// No description provided for @coreErrorTemplateNotFound.
  ///
  /// In es, this message translates to:
  /// **'Esta plantilla ya no existe.'**
  String get coreErrorTemplateNotFound;

  /// No description provided for @coreErrorDocumentFileMissing.
  ///
  /// In es, this message translates to:
  /// **'El archivo no llegó a subirse entero. Vuelve a intentarlo.'**
  String get coreErrorDocumentFileMissing;

  /// No description provided for @coreErrorDocumentNotFound.
  ///
  /// In es, this message translates to:
  /// **'Este documento ya no existe.'**
  String get coreErrorDocumentNotFound;

  /// No description provided for @coreErrorPhotoUploadFailed.
  ///
  /// In es, this message translates to:
  /// **'La foto no se ha subido bien. Vuelve a intentarlo.'**
  String get coreErrorPhotoUploadFailed;

  /// No description provided for @coreErrorNotDocumentAuthor.
  ///
  /// In es, this message translates to:
  /// **'Solo puedes eliminar los documentos que subiste.'**
  String get coreErrorNotDocumentAuthor;

  /// No description provided for @coreErrorIssuePhotoMissing.
  ///
  /// In es, this message translates to:
  /// **'La foto no llegó a subirse entera. Vuelve a intentarlo.'**
  String get coreErrorIssuePhotoMissing;

  /// No description provided for @coreErrorIssueNotFound.
  ///
  /// In es, this message translates to:
  /// **'Esta avería ya no existe.'**
  String get coreErrorIssueNotFound;

  /// No description provided for @coreErrorNotIssueAuthor.
  ///
  /// In es, this message translates to:
  /// **'Solo puedes eliminar las averías que avisaste.'**
  String get coreErrorNotIssueAuthor;

  /// No description provided for @coreErrorFlatDatesExcludeActivities.
  ///
  /// In es, this message translates to:
  /// **'Hay actividades fuera de las nuevas fechas. Muévelas o bórralas antes de cambiar el periodo.'**
  String get coreErrorFlatDatesExcludeActivities;

  /// No description provided for @authTagline.
  ///
  /// In es, this message translates to:
  /// **'La agenda, los gastos y los documentos del piso, en un solo sitio.'**
  String get authTagline;

  /// Welcome screen button that opens the sign-in form.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get authWelcomeStart;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In es, this message translates to:
  /// **'Continuar con Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authLoginTitle.
  ///
  /// In es, this message translates to:
  /// **'Iniciar sesión'**
  String get authLoginTitle;

  /// No description provided for @authEmailLabel.
  ///
  /// In es, this message translates to:
  /// **'Correo'**
  String get authEmailLabel;

  /// No description provided for @authPasswordLabel.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get authPasswordLabel;

  /// No description provided for @authRememberMe.
  ///
  /// In es, this message translates to:
  /// **'Recordarme'**
  String get authRememberMe;

  /// No description provided for @authRememberMeHint.
  ///
  /// In es, this message translates to:
  /// **'Guarda tu correo en este móvil y deja que Android guarde la contraseña en su gestor.'**
  String get authRememberMeHint;

  /// No description provided for @authSignIn.
  ///
  /// In es, this message translates to:
  /// **'Entrar'**
  String get authSignIn;

  /// No description provided for @authForgotPassword.
  ///
  /// In es, this message translates to:
  /// **'¿Has olvidado la contraseña?'**
  String get authForgotPassword;

  /// No description provided for @authCreateAccountLink.
  ///
  /// In es, this message translates to:
  /// **'Crear una cuenta'**
  String get authCreateAccountLink;

  /// No description provided for @authRegisterTitle.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get authRegisterTitle;

  /// No description provided for @authCheckEmailTitle.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu correo'**
  String get authCheckEmailTitle;

  /// No description provided for @authConfirmationSent.
  ///
  /// In es, this message translates to:
  /// **'Te hemos enviado un enlace a {email} para confirmar la cuenta. Después, inicia sesión.'**
  String authConfirmationSent(String email);

  /// No description provided for @authGoToLogin.
  ///
  /// In es, this message translates to:
  /// **'Ir a iniciar sesión'**
  String get authGoToLogin;

  /// No description provided for @authDisplayNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre visible'**
  String get authDisplayNameLabel;

  /// No description provided for @authDisplayNameHelper.
  ///
  /// In es, this message translates to:
  /// **'Es el nombre que verán tus compañeros de piso.'**
  String get authDisplayNameHelper;

  /// No description provided for @authPasswordHelper.
  ///
  /// In es, this message translates to:
  /// **'Al menos {min} caracteres.'**
  String authPasswordHelper(int min);

  /// No description provided for @authRepeatPassword.
  ///
  /// In es, this message translates to:
  /// **'Repite la contraseña'**
  String get authRepeatPassword;

  /// No description provided for @authRecoverTitle.
  ///
  /// In es, this message translates to:
  /// **'Recuperar contraseña'**
  String get authRecoverTitle;

  /// No description provided for @authRecoverIntro.
  ///
  /// In es, this message translates to:
  /// **'Te enviaremos un código por correo para elegir una contraseña nueva.'**
  String get authRecoverIntro;

  /// No description provided for @authSendCode.
  ///
  /// In es, this message translates to:
  /// **'Enviar código'**
  String get authSendCode;

  /// No description provided for @authNewPasswordTitle.
  ///
  /// In es, this message translates to:
  /// **'Nueva contraseña'**
  String get authNewPasswordTitle;

  /// No description provided for @authCodeSentTo.
  ///
  /// In es, this message translates to:
  /// **'Hemos enviado un código a {email}.'**
  String authCodeSentTo(String email);

  /// No description provided for @authCodeLabel.
  ///
  /// In es, this message translates to:
  /// **'Código del correo'**
  String get authCodeLabel;

  /// No description provided for @authNewPasswordLabel.
  ///
  /// In es, this message translates to:
  /// **'Contraseña nueva'**
  String get authNewPasswordLabel;

  /// No description provided for @authChangePassword.
  ///
  /// In es, this message translates to:
  /// **'Cambiar contraseña'**
  String get authChangePassword;

  /// No description provided for @authResendCode.
  ///
  /// In es, this message translates to:
  /// **'No me ha llegado: volver a enviar'**
  String get authResendCode;

  /// No description provided for @authPasswordUpdated.
  ///
  /// In es, this message translates to:
  /// **'Contraseña actualizada.'**
  String get authPasswordUpdated;

  /// No description provided for @authEmailRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce tu correo.'**
  String get authEmailRequired;

  /// No description provided for @authEmailInvalid.
  ///
  /// In es, this message translates to:
  /// **'Introduce un correo válido.'**
  String get authEmailInvalid;

  /// No description provided for @authPasswordRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce tu contraseña.'**
  String get authPasswordRequired;

  /// No description provided for @authNewPasswordRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce una contraseña.'**
  String get authNewPasswordRequired;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In es, this message translates to:
  /// **'La contraseña debe tener al menos {min} caracteres.'**
  String authPasswordTooShort(int min);

  /// No description provided for @authPasswordsMismatch.
  ///
  /// In es, this message translates to:
  /// **'Las contraseñas no coinciden.'**
  String get authPasswordsMismatch;

  /// No description provided for @authNameRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce tu nombre.'**
  String get authNameRequired;

  /// No description provided for @authNameTooLong.
  ///
  /// In es, this message translates to:
  /// **'El nombre no puede superar los {max} caracteres.'**
  String authNameTooLong(int max);

  /// No description provided for @authCodeRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce el código del correo.'**
  String get authCodeRequired;

  /// No description provided for @authCodeInvalid.
  ///
  /// In es, this message translates to:
  /// **'Revisa el código: son entre 6 y 10 números.'**
  String get authCodeInvalid;

  /// No description provided for @authFailureInvalidCredentials.
  ///
  /// In es, this message translates to:
  /// **'El correo o la contraseña no son correctos.'**
  String get authFailureInvalidCredentials;

  /// No description provided for @authFailureEmailNotConfirmed.
  ///
  /// In es, this message translates to:
  /// **'Confirma tu correo con el enlace que te enviamos antes de entrar.'**
  String get authFailureEmailNotConfirmed;

  /// No description provided for @authFailureEmailAlreadyRegistered.
  ///
  /// In es, this message translates to:
  /// **'Ya existe una cuenta con ese correo. Inicia sesión o recupera la contraseña.'**
  String get authFailureEmailAlreadyRegistered;

  /// No description provided for @authFailureWeakPassword.
  ///
  /// In es, this message translates to:
  /// **'La contraseña es demasiado débil. Prueba con una más larga.'**
  String get authFailureWeakPassword;

  /// No description provided for @authFailureSamePassword.
  ///
  /// In es, this message translates to:
  /// **'La nueva contraseña debe ser distinta de la anterior.'**
  String get authFailureSamePassword;

  /// No description provided for @authFailureInvalidOrExpiredCode.
  ///
  /// In es, this message translates to:
  /// **'El código no es válido o ha caducado. Pide uno nuevo.'**
  String get authFailureInvalidOrExpiredCode;

  /// No description provided for @authFailureAccountBlocked.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está bloqueada. Escribe a la administración de la app si crees que es un error.'**
  String get authFailureAccountBlocked;

  /// No description provided for @authFailureRateLimited.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos seguidos. Espera unos minutos y vuelve a probar.'**
  String get authFailureRateLimited;

  /// No description provided for @authFailureGoogleFailed.
  ///
  /// In es, this message translates to:
  /// **'No se ha podido entrar con Google. Vuelve a intentarlo o entra con tu correo.'**
  String get authFailureGoogleFailed;

  /// No description provided for @profileTitle.
  ///
  /// In es, this message translates to:
  /// **'Perfil'**
  String get profileTitle;

  /// No description provided for @profileNameSaved.
  ///
  /// In es, this message translates to:
  /// **'Nombre guardado.'**
  String get profileNameSaved;

  /// No description provided for @profileSaveName.
  ///
  /// In es, this message translates to:
  /// **'Guardar nombre'**
  String get profileSaveName;

  /// No description provided for @profileInvoices.
  ///
  /// In es, this message translates to:
  /// **'Mis facturas'**
  String get profileInvoices;

  /// No description provided for @profileSignOut.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get profileSignOut;

  /// No description provided for @profileDeleteAccount.
  ///
  /// In es, this message translates to:
  /// **'Eliminar cuenta'**
  String get profileDeleteAccount;

  /// No description provided for @profilePhotoChanged.
  ///
  /// In es, this message translates to:
  /// **'Foto cambiada.'**
  String get profilePhotoChanged;

  /// No description provided for @profilePhotoRemoved.
  ///
  /// In es, this message translates to:
  /// **'Foto quitada.'**
  String get profilePhotoRemoved;

  /// No description provided for @profileChangePhoto.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get profileChangePhoto;

  /// No description provided for @profileRemovePhoto.
  ///
  /// In es, this message translates to:
  /// **'Quitar foto'**
  String get profileRemovePhoto;

  /// No description provided for @profilePhotoVisibility.
  ///
  /// In es, this message translates to:
  /// **'Solo la ven tus compañeros de piso.'**
  String get profilePhotoVisibility;

  /// No description provided for @profileDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar tu cuenta?'**
  String get profileDeleteTitle;

  /// No description provided for @profileDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Se borrarán tu correo, tu contraseña, tu nombre y tu foto.\n\nLos pisos en los que estás solo se eliminarán con todo su contenido.\n\nEn los pisos compartidos, tus gastos, actividades y documentos se quedan para que los balances de tus compañeros no cambien, y aparecerás como «Cuenta eliminada». Si eres el propietario, el rol pasa a otro miembro.\n\nEsta acción no se puede deshacer.'**
  String get profileDeleteBody;

  /// No description provided for @flatsRoleOwner.
  ///
  /// In es, this message translates to:
  /// **'Propietario'**
  String get flatsRoleOwner;

  /// No description provided for @flatsRoleEditor.
  ///
  /// In es, this message translates to:
  /// **'Editor'**
  String get flatsRoleEditor;

  /// No description provided for @flatsRoleReader.
  ///
  /// In es, this message translates to:
  /// **'Lector'**
  String get flatsRoleReader;

  /// No description provided for @flatsMyFlatsTitle.
  ///
  /// In es, this message translates to:
  /// **'Mis pisos'**
  String get flatsMyFlatsTitle;

  /// No description provided for @flatsJoinWithCode.
  ///
  /// In es, this message translates to:
  /// **'Unirme con código'**
  String get flatsJoinWithCode;

  /// No description provided for @flatsNewFlat.
  ///
  /// In es, this message translates to:
  /// **'Nuevo piso'**
  String get flatsNewFlat;

  /// No description provided for @flatsListRecovered.
  ///
  /// In es, this message translates to:
  /// **'Conexión recuperada: pisos actualizados.'**
  String get flatsListRecovered;

  /// No description provided for @flatsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no participas en ningún piso.\nCrea uno, o únete con el código que te pase un compañero.'**
  String get flatsEmpty;

  /// No description provided for @flatsNoActive.
  ///
  /// In es, this message translates to:
  /// **'No tienes pisos activos.'**
  String get flatsNoActive;

  /// No description provided for @flatsArchivedCount.
  ///
  /// In es, this message translates to:
  /// **'Archivados ({count})'**
  String flatsArchivedCount(int count);

  /// No description provided for @flatsAddPhoto.
  ///
  /// In es, this message translates to:
  /// **'Añadir foto'**
  String get flatsAddPhoto;

  /// Screen reader label of a flat's cover photo.
  ///
  /// In es, this message translates to:
  /// **'Foto de portada de {title}'**
  String flatsCoverSemantics(String title);

  /// App bar title while the flat loads or fails.
  ///
  /// In es, this message translates to:
  /// **'Piso'**
  String get flatsFlatTitle;

  /// No description provided for @flatsFlatRecovered.
  ///
  /// In es, this message translates to:
  /// **'Conexión recuperada: piso actualizado.'**
  String get flatsFlatRecovered;

  /// No description provided for @flatsArchivedMessage.
  ///
  /// In es, this message translates to:
  /// **'Piso archivado.'**
  String get flatsArchivedMessage;

  /// No description provided for @flatsReactivatedMessage.
  ///
  /// In es, this message translates to:
  /// **'Piso reactivado.'**
  String get flatsReactivatedMessage;

  /// No description provided for @flatsArchiveConfirmTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Archivar el piso?'**
  String get flatsArchiveConfirmTitle;

  /// No description provided for @flatsArchiveConfirmBody.
  ///
  /// In es, this message translates to:
  /// **'Los miembros podrán seguir consultando la agenda, los recibos y el balance, pero nadie podrá hacer cambios hasta que lo reactives.'**
  String get flatsArchiveConfirmBody;

  /// No description provided for @flatsArchive.
  ///
  /// In es, this message translates to:
  /// **'Archivar'**
  String get flatsArchive;

  /// No description provided for @flatsEditDetails.
  ///
  /// In es, this message translates to:
  /// **'Editar datos'**
  String get flatsEditDetails;

  /// No description provided for @flatsReactivate.
  ///
  /// In es, this message translates to:
  /// **'Reactivar piso'**
  String get flatsReactivate;

  /// No description provided for @flatsArchiveFlat.
  ///
  /// In es, this message translates to:
  /// **'Archivar piso'**
  String get flatsArchiveFlat;

  /// No description provided for @flatsNewExpense.
  ///
  /// In es, this message translates to:
  /// **'Nuevo gasto'**
  String get flatsNewExpense;

  /// No description provided for @flatsArchivedBannerTitle.
  ///
  /// In es, this message translates to:
  /// **'Piso archivado'**
  String get flatsArchivedBannerTitle;

  /// No description provided for @flatsArchivedBannerSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Solo se puede consultar.'**
  String get flatsArchivedBannerSubtitle;

  /// No description provided for @flatsViewClosing.
  ///
  /// In es, this message translates to:
  /// **'Ver el cierre del periodo'**
  String get flatsViewClosing;

  /// No description provided for @flatsYourRole.
  ///
  /// In es, this message translates to:
  /// **'Tu rol: {role}'**
  String flatsYourRole(String role);

  /// No description provided for @flatsMembersSemantics.
  ///
  /// In es, this message translates to:
  /// **'Miembros: {count}'**
  String flatsMembersSemantics(int count);

  /// No description provided for @flatsMembers.
  ///
  /// In es, this message translates to:
  /// **'Miembros'**
  String get flatsMembers;

  /// No description provided for @flatsSeeAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todos'**
  String get flatsSeeAll;

  /// Name shown for the signed in user in the member orbs.
  ///
  /// In es, this message translates to:
  /// **'Tú'**
  String get flatsYou;

  /// No description provided for @flatsNoName.
  ///
  /// In es, this message translates to:
  /// **'Sin nombre'**
  String get flatsNoName;

  /// No description provided for @flatsBalanceMustPay.
  ///
  /// In es, this message translates to:
  /// **'Debes'**
  String get flatsBalanceMustPay;

  /// No description provided for @flatsBalanceMustReceive.
  ///
  /// In es, this message translates to:
  /// **'Te deben'**
  String get flatsBalanceMustReceive;

  /// No description provided for @flatsBalanceSettled.
  ///
  /// In es, this message translates to:
  /// **'Estás al día'**
  String get flatsBalanceSettled;

  /// No description provided for @flatsYourBalance.
  ///
  /// In es, this message translates to:
  /// **'Tu balance'**
  String get flatsYourBalance;

  /// Formatted amounts.
  ///
  /// In es, this message translates to:
  /// **'Has pagado {paid} · Te corresponde {share}'**
  String flatsPaidAndShare(String paid, String share);

  /// No description provided for @flatsFlatTotal.
  ///
  /// In es, this message translates to:
  /// **'Total del piso: {total}'**
  String flatsFlatTotal(String total);

  /// No description provided for @flatsNothingScheduled.
  ///
  /// In es, this message translates to:
  /// **'Nada pendiente en la agenda.'**
  String get flatsNothingScheduled;

  /// No description provided for @flatsSectionSchedule.
  ///
  /// In es, this message translates to:
  /// **'Agenda'**
  String get flatsSectionSchedule;

  /// No description provided for @flatsSectionExpenses.
  ///
  /// In es, this message translates to:
  /// **'Gastos'**
  String get flatsSectionExpenses;

  /// No description provided for @flatsSectionDocuments.
  ///
  /// In es, this message translates to:
  /// **'Documentos'**
  String get flatsSectionDocuments;

  /// No description provided for @flatsSectionIssues.
  ///
  /// In es, this message translates to:
  /// **'Averías'**
  String get flatsSectionIssues;

  /// No description provided for @flatsPendingCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 pendiente} other{{count} pendientes}}'**
  String flatsPendingCount(int count);

  /// No description provided for @flatsFileCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 archivo} other{{count} archivos}}'**
  String flatsFileCount(int count);

  /// No description provided for @flatsEditFlat.
  ///
  /// In es, this message translates to:
  /// **'Editar piso'**
  String get flatsEditFlat;

  /// No description provided for @flatsTitleLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre del piso o periodo'**
  String get flatsTitleLabel;

  /// No description provided for @flatsAddressLabel.
  ///
  /// In es, this message translates to:
  /// **'Dirección'**
  String get flatsAddressLabel;

  /// No description provided for @flatsStartDateLabel.
  ///
  /// In es, this message translates to:
  /// **'Fecha de inicio'**
  String get flatsStartDateLabel;

  /// No description provided for @flatsEndDateLabel.
  ///
  /// In es, this message translates to:
  /// **'Fecha de fin'**
  String get flatsEndDateLabel;

  /// No description provided for @flatsDescriptionLabel.
  ///
  /// In es, this message translates to:
  /// **'Descripción (opcional)'**
  String get flatsDescriptionLabel;

  /// No description provided for @flatsSaveChanges.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get flatsSaveChanges;

  /// No description provided for @flatsCreateFlat.
  ///
  /// In es, this message translates to:
  /// **'Crear piso'**
  String get flatsCreateFlat;

  /// No description provided for @flatsRemoveCoverTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Quitar la foto de portada?'**
  String get flatsRemoveCoverTitle;

  /// No description provided for @flatsRemoveCoverBody.
  ///
  /// In es, this message translates to:
  /// **'Dejará de verse para todos los miembros.'**
  String get flatsRemoveCoverBody;

  /// No description provided for @flatsRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get flatsRemove;

  /// No description provided for @flatsCoverPhoto.
  ///
  /// In es, this message translates to:
  /// **'Foto de portada'**
  String get flatsCoverPhoto;

  /// No description provided for @flatsSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando…'**
  String get flatsSaving;

  /// No description provided for @flatsUploadingPhoto.
  ///
  /// In es, this message translates to:
  /// **'Subiendo foto…'**
  String get flatsUploadingPhoto;

  /// No description provided for @flatsCoverHint.
  ///
  /// In es, this message translates to:
  /// **'Se guarda al momento y la ven todos los miembros del piso.'**
  String get flatsCoverHint;

  /// No description provided for @flatsTitleRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce el nombre del piso o periodo.'**
  String get flatsTitleRequired;

  /// No description provided for @flatsAddressRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce la dirección.'**
  String get flatsAddressRequired;

  /// No description provided for @flatsAddressTooLong.
  ///
  /// In es, this message translates to:
  /// **'La dirección no puede superar los {max} caracteres.'**
  String flatsAddressTooLong(int max);

  /// No description provided for @flatsStartDateRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige la fecha de inicio.'**
  String get flatsStartDateRequired;

  /// No description provided for @flatsEndDateRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige la fecha de fin.'**
  String get flatsEndDateRequired;

  /// No description provided for @flatsDescriptionTooLong.
  ///
  /// In es, this message translates to:
  /// **'La descripción no puede superar los {max} caracteres.'**
  String flatsDescriptionTooLong(int max);

  /// Snackbar after a role change; role is owner, editor or reader.
  ///
  /// In es, this message translates to:
  /// **'{role, select, editor{{name} ahora es editor.} reader{{name} ahora es lector.} other{{name} ahora es propietario.}}'**
  String flatsRoleChanged(String name, String role);

  /// No description provided for @flatsMemberIsMe.
  ///
  /// In es, this message translates to:
  /// **'{name} (tú)'**
  String flatsMemberIsMe(String name);

  /// No description provided for @flatsChangeRoleOf.
  ///
  /// In es, this message translates to:
  /// **'Cambiar rol de {name}'**
  String flatsChangeRoleOf(String name);

  /// No description provided for @flatsMakeEditor.
  ///
  /// In es, this message translates to:
  /// **'Hacer editor'**
  String get flatsMakeEditor;

  /// No description provided for @flatsMakeReader.
  ///
  /// In es, this message translates to:
  /// **'Hacer lector'**
  String get flatsMakeReader;

  /// No description provided for @flatsInvite.
  ///
  /// In es, this message translates to:
  /// **'Invitar'**
  String get flatsInvite;

  /// No description provided for @flatsInvitations.
  ///
  /// In es, this message translates to:
  /// **'Invitaciones'**
  String get flatsInvitations;

  /// No description provided for @flatsNoInvitations.
  ///
  /// In es, this message translates to:
  /// **'No hay invitaciones.'**
  String get flatsNoInvitations;

  /// No description provided for @flatsInvitationExpires.
  ///
  /// In es, this message translates to:
  /// **'caduca el {date}'**
  String flatsInvitationExpires(String date);

  /// No description provided for @flatsRevoke.
  ///
  /// In es, this message translates to:
  /// **'Revocar'**
  String get flatsRevoke;

  /// No description provided for @invitationsStatusPending.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get invitationsStatusPending;

  /// No description provided for @invitationsStatusUsed.
  ///
  /// In es, this message translates to:
  /// **'Aceptada'**
  String get invitationsStatusUsed;

  /// No description provided for @invitationsStatusRevoked.
  ///
  /// In es, this message translates to:
  /// **'Revocada'**
  String get invitationsStatusRevoked;

  /// No description provided for @invitationsStatusExpired.
  ///
  /// In es, this message translates to:
  /// **'Caducada'**
  String get invitationsStatusExpired;

  /// No description provided for @invitationsCodeRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce el código de la invitación.'**
  String get invitationsCodeRequired;

  /// No description provided for @invitationsCodeInvalid.
  ///
  /// In es, this message translates to:
  /// **'El código tiene 10 letras y números, como ABCDE-23456.'**
  String get invitationsCodeInvalid;

  /// No description provided for @invitationsSomeoneJoined.
  ///
  /// In es, this message translates to:
  /// **'Alguien se ha unido al piso con el QR.'**
  String get invitationsSomeoneJoined;

  /// No description provided for @invitationsInviteTitle.
  ///
  /// In es, this message translates to:
  /// **'Invitar al piso'**
  String get invitationsInviteTitle;

  /// No description provided for @invitationsByEmail.
  ///
  /// In es, this message translates to:
  /// **'Por correo'**
  String get invitationsByEmail;

  /// No description provided for @invitationsQrTab.
  ///
  /// In es, this message translates to:
  /// **'QR'**
  String get invitationsQrTab;

  /// No description provided for @invitationsEmailIntro.
  ///
  /// In es, this message translates to:
  /// **'Le enviamos un código que solo sirve para su correo y caduca en 7 días.'**
  String get invitationsEmailIntro;

  /// No description provided for @invitationsQrIntro.
  ///
  /// In es, this message translates to:
  /// **'Para invitar a alguien que está contigo: escanea el QR con su móvil. Sirve una sola vez y caduca en 1 minuto.'**
  String get invitationsQrIntro;

  /// No description provided for @invitationsEmailLabel.
  ///
  /// In es, this message translates to:
  /// **'Correo del invitado'**
  String get invitationsEmailLabel;

  /// No description provided for @invitationsRole.
  ///
  /// In es, this message translates to:
  /// **'Rol'**
  String get invitationsRole;

  /// No description provided for @invitationsEditorHint.
  ///
  /// In es, this message translates to:
  /// **'Podrá crear actividades, gastos y documentos, y editar los suyos.'**
  String get invitationsEditorHint;

  /// No description provided for @invitationsReaderHint.
  ///
  /// In es, this message translates to:
  /// **'Podrá consultarlo todo y figurar en los gastos, sin modificar nada.'**
  String get invitationsReaderHint;

  /// No description provided for @invitationsCreate.
  ///
  /// In es, this message translates to:
  /// **'Crear invitación'**
  String get invitationsCreate;

  /// No description provided for @invitationsGenerateQr.
  ///
  /// In es, this message translates to:
  /// **'Generar QR'**
  String get invitationsGenerateQr;

  /// Text copied to share an email invitation.
  ///
  /// In es, this message translates to:
  /// **'Te invito a nuestro piso en Piso en Común. Inicia sesión con {email} y usa el código {code} en «Unirme a un piso». Caduca el {date}.'**
  String invitationsShareText(String email, String code, String date);

  /// No description provided for @invitationsCreatedTitle.
  ///
  /// In es, this message translates to:
  /// **'Invitación creada'**
  String get invitationsCreatedTitle;

  /// No description provided for @invitationsShareCodeWith.
  ///
  /// In es, this message translates to:
  /// **'Comparte este código con {email}:'**
  String invitationsShareCodeWith(String email);

  /// No description provided for @invitationsCreatedNote.
  ///
  /// In es, this message translates to:
  /// **'Es de un solo uso, solo sirve para {email} y caduca el {date}. No se podrá volver a mostrar: si se pierde, crea otra invitación.'**
  String invitationsCreatedNote(String email, String date);

  /// No description provided for @invitationsEmailSending.
  ///
  /// In es, this message translates to:
  /// **'Enviando el código por correo…'**
  String get invitationsEmailSending;

  /// No description provided for @invitationsEmailSent.
  ///
  /// In es, this message translates to:
  /// **'Te hemos enviado el código a {email}.'**
  String invitationsEmailSent(String email);

  /// No description provided for @invitationsEmailFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo enviar el correo: comparte el código a mano.'**
  String get invitationsEmailFailed;

  /// No description provided for @invitationsCopied.
  ///
  /// In es, this message translates to:
  /// **'Invitación copiada.'**
  String get invitationsCopied;

  /// No description provided for @invitationsCopy.
  ///
  /// In es, this message translates to:
  /// **'Copiar invitación'**
  String get invitationsCopy;

  /// No description provided for @invitationsInviteAnother.
  ///
  /// In es, this message translates to:
  /// **'Invitar a otra persona'**
  String get invitationsInviteAnother;

  /// Title of the QR invitation, also its row in the invitation list.
  ///
  /// In es, this message translates to:
  /// **'Invitación por QR'**
  String get invitationsQrTitle;

  /// role is editor or reader.
  ///
  /// In es, this message translates to:
  /// **'{role, select, editor{Que la otra persona lo escanee en «Unirme a un piso». Entrará como editor. Sirve una sola vez.} other{Que la otra persona lo escanee en «Unirme a un piso». Entrará como lector. Sirve una sola vez.}}'**
  String invitationsQrInstructions(String role);

  /// No description provided for @invitationsQrExpired.
  ///
  /// In es, this message translates to:
  /// **'El QR ha caducado.'**
  String get invitationsQrExpired;

  /// No description provided for @invitationsQrSemantics.
  ///
  /// In es, this message translates to:
  /// **'Código QR de la invitación'**
  String get invitationsQrSemantics;

  /// Countdown such as 0:42.
  ///
  /// In es, this message translates to:
  /// **'Caduca en {time}'**
  String invitationsExpiresIn(String time);

  /// No description provided for @invitationsGenerateAnotherQr.
  ///
  /// In es, this message translates to:
  /// **'Generar otro QR'**
  String get invitationsGenerateAnotherQr;

  /// No description provided for @invitationsBack.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get invitationsBack;

  /// No description provided for @invitationsNotInvitationQr.
  ///
  /// In es, this message translates to:
  /// **'Este QR no es una invitación de Piso en Común.'**
  String get invitationsNotInvitationQr;

  /// No description provided for @invitationsAlreadyMember.
  ///
  /// In es, this message translates to:
  /// **'Ya formabas parte de este piso.'**
  String get invitationsAlreadyMember;

  /// No description provided for @invitationsJoined.
  ///
  /// In es, this message translates to:
  /// **'Te has unido al piso.'**
  String get invitationsJoined;

  /// No description provided for @invitationsJoinTitle.
  ///
  /// In es, this message translates to:
  /// **'Unirme a un piso'**
  String get invitationsJoinTitle;

  /// No description provided for @invitationsCodeTab.
  ///
  /// In es, this message translates to:
  /// **'Código'**
  String get invitationsCodeTab;

  /// No description provided for @invitationsCodeIntro.
  ///
  /// In es, this message translates to:
  /// **'Introduce el código que te ha pasado el propietario del piso. Tienes que haber iniciado sesión con el correo al que se envió.'**
  String get invitationsCodeIntro;

  /// No description provided for @invitationsCodeLabel.
  ///
  /// In es, this message translates to:
  /// **'Código de invitación'**
  String get invitationsCodeLabel;

  /// No description provided for @invitationsJoin.
  ///
  /// In es, this message translates to:
  /// **'Unirme'**
  String get invitationsJoin;

  /// No description provided for @invitationsScanIntro.
  ///
  /// In es, this message translates to:
  /// **'Apunta la cámara al QR que te enseña el propietario del piso. El QR caduca al minuto: si ha caducado, pídele que genere otro.'**
  String get invitationsScanIntro;

  /// No description provided for @invitationsCameraDenied.
  ///
  /// In es, this message translates to:
  /// **'Sin permiso para usar la cámara. Actívalo en los ajustes del móvil o escribe el código.'**
  String get invitationsCameraDenied;

  /// No description provided for @invitationsCameraFailed.
  ///
  /// In es, this message translates to:
  /// **'No se ha podido abrir la cámara. Escribe el código.'**
  String get invitationsCameraFailed;

  /// No description provided for @expensesCategoryBills.
  ///
  /// In es, this message translates to:
  /// **'Facturas'**
  String get expensesCategoryBills;

  /// No description provided for @expensesCategoryCleaningSupplies.
  ///
  /// In es, this message translates to:
  /// **'Productos de limpieza'**
  String get expensesCategoryCleaningSupplies;

  /// No description provided for @expensesCategoryGroceries.
  ///
  /// In es, this message translates to:
  /// **'Compras de supermercado'**
  String get expensesCategoryGroceries;

  /// No description provided for @expensesCategoryRepairs.
  ///
  /// In es, this message translates to:
  /// **'Pequeñas reparaciones'**
  String get expensesCategoryRepairs;

  /// No description provided for @expensesCategoryOther.
  ///
  /// In es, this message translates to:
  /// **'Otros'**
  String get expensesCategoryOther;

  /// Member balance status; amount is signed, such as +72,00 €.
  ///
  /// In es, this message translates to:
  /// **'Debe recibir {amount}'**
  String expensesBalanceMustReceive(String amount);

  /// Member balance status; amount is signed, such as −42,00 €.
  ///
  /// In es, this message translates to:
  /// **'Debe aportar {amount}'**
  String expensesBalanceMustPay(String amount);

  /// No description provided for @expensesBalanceSettled.
  ///
  /// In es, this message translates to:
  /// **'Al día'**
  String get expensesBalanceSettled;

  /// No description provided for @expensesSplitMatches.
  ///
  /// In es, this message translates to:
  /// **'El reparto cuadra con el total.'**
  String get expensesSplitMatches;

  /// No description provided for @expensesSplitRemaining.
  ///
  /// In es, this message translates to:
  /// **'Faltan {amount} por repartir.'**
  String expensesSplitRemaining(String amount);

  /// No description provided for @expensesSplitExceeds.
  ///
  /// In es, this message translates to:
  /// **'Sobran {amount}: el reparto supera el total.'**
  String expensesSplitExceeds(String amount);

  /// No description provided for @expensesTitle.
  ///
  /// In es, this message translates to:
  /// **'Gastos'**
  String get expensesTitle;

  /// No description provided for @expensesRecurringTitle.
  ///
  /// In es, this message translates to:
  /// **'Gastos recurrentes'**
  String get expensesRecurringTitle;

  /// No description provided for @expensesTabSummary.
  ///
  /// In es, this message translates to:
  /// **'Resumen'**
  String get expensesTabSummary;

  /// No description provided for @expensesTabStats.
  ///
  /// In es, this message translates to:
  /// **'Estadísticas'**
  String get expensesTabStats;

  /// No description provided for @expensesNewExpense.
  ///
  /// In es, this message translates to:
  /// **'Nuevo gasto'**
  String get expensesNewExpense;

  /// No description provided for @expensesRecovered.
  ///
  /// In es, this message translates to:
  /// **'Conexión recuperada: gastos actualizados.'**
  String get expensesRecovered;

  /// No description provided for @expensesPaidByAll.
  ///
  /// In es, this message translates to:
  /// **'Pagado por: todos'**
  String get expensesPaidByAll;

  /// No description provided for @expensesPaidByMember.
  ///
  /// In es, this message translates to:
  /// **'Pagado por: {name}'**
  String expensesPaidByMember(String name);

  /// No description provided for @expensesEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay gastos.'**
  String get expensesEmpty;

  /// No description provided for @expensesEmptyFiltered.
  ///
  /// In es, this message translates to:
  /// **'No hay gastos con estos filtros.'**
  String get expensesEmptyFiltered;

  /// Subtitle of an expense in the list: its date and who paid it.
  ///
  /// In es, this message translates to:
  /// **'{date} · Pagó {name}'**
  String expensesListSubtitle(String date, String name);

  /// No description provided for @expensesTotalSpent.
  ///
  /// In es, this message translates to:
  /// **'Total gastado'**
  String get expensesTotalSpent;

  /// No description provided for @expensesPaidAndShare.
  ///
  /// In es, this message translates to:
  /// **'Ha pagado {paid} · Le corresponde {share}'**
  String expensesPaidAndShare(String paid, String share);

  /// No description provided for @expensesBalanceExplanation.
  ///
  /// In es, this message translates to:
  /// **'Saldo = lo que ha pagado − lo que le corresponde. La suma de todos los saldos es siempre cero.'**
  String get expensesBalanceExplanation;

  /// No description provided for @expensesEditExpense.
  ///
  /// In es, this message translates to:
  /// **'Editar gasto'**
  String get expensesEditExpense;

  /// No description provided for @expensesNotFound.
  ///
  /// In es, this message translates to:
  /// **'Este gasto ya no existe o no tienes acceso.'**
  String get expensesNotFound;

  /// No description provided for @expensesAmountRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce el importe.'**
  String get expensesAmountRequired;

  /// example is a sample amount such as 12,50.
  ///
  /// In es, this message translates to:
  /// **'Escribe un importe como {example}.'**
  String expensesAmountInvalid(String example);

  /// No description provided for @expensesAmountTooLarge.
  ///
  /// In es, this message translates to:
  /// **'El importe no puede superar {max}.'**
  String expensesAmountTooLarge(String max);

  /// No description provided for @expensesSaved.
  ///
  /// In es, this message translates to:
  /// **'Gasto guardado.'**
  String get expensesSaved;

  /// No description provided for @expensesConceptLabel.
  ///
  /// In es, this message translates to:
  /// **'Concepto'**
  String get expensesConceptLabel;

  /// No description provided for @expensesConceptRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce el concepto.'**
  String get expensesConceptRequired;

  /// No description provided for @expensesAmountLabel.
  ///
  /// In es, this message translates to:
  /// **'Importe (€)'**
  String get expensesAmountLabel;

  /// No description provided for @expensesDateLabel.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get expensesDateLabel;

  /// No description provided for @expensesDateRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige la fecha.'**
  String get expensesDateRequired;

  /// No description provided for @expensesCategoryLabel.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get expensesCategoryLabel;

  /// No description provided for @expensesPaidByLabel.
  ///
  /// In es, this message translates to:
  /// **'Pagado por'**
  String get expensesPaidByLabel;

  /// No description provided for @expensesPaidByHint.
  ///
  /// In es, this message translates to:
  /// **'Elige quién pagó'**
  String get expensesPaidByHint;

  /// No description provided for @expensesPaidByRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige quién pagó.'**
  String get expensesPaidByRequired;

  /// No description provided for @expensesSplitEqual.
  ///
  /// In es, this message translates to:
  /// **'A partes iguales'**
  String get expensesSplitEqual;

  /// No description provided for @expensesSplitCustom.
  ///
  /// In es, this message translates to:
  /// **'Personalizado'**
  String get expensesSplitCustom;

  /// No description provided for @expensesSplitEqualHint.
  ///
  /// In es, this message translates to:
  /// **'Marca quién participa. Si sobran céntimos, se asignan en el orden en que marques a las personas.'**
  String get expensesSplitEqualHint;

  /// No description provided for @expensesSplitCustomHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe lo que corresponde a cada persona. Deja vacío a quien no participa.'**
  String get expensesSplitCustomHint;

  /// No description provided for @expensesSaveExpense.
  ///
  /// In es, this message translates to:
  /// **'Guardar gasto'**
  String get expensesSaveExpense;

  /// No description provided for @expensesDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar el gasto?'**
  String get expensesDeleteTitle;

  /// No description provided for @expensesDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'«{title}» y su reparto desaparecerán y el balance se recalculará.'**
  String expensesDeleteBody(String title);

  /// No description provided for @expensesDetailTitle.
  ///
  /// In es, this message translates to:
  /// **'Gasto'**
  String get expensesDetailTitle;

  /// No description provided for @expensesPaidByName.
  ///
  /// In es, this message translates to:
  /// **'Pagó {name}'**
  String expensesPaidByName(String name);

  /// No description provided for @expensesRecordedBy.
  ///
  /// In es, this message translates to:
  /// **'Registrado por {name}'**
  String expensesRecordedBy(String name);

  /// No description provided for @expensesSplitEqualTitle.
  ///
  /// In es, this message translates to:
  /// **'Reparto a partes iguales'**
  String get expensesSplitEqualTitle;

  /// No description provided for @expensesSplitCustomTitle.
  ///
  /// In es, this message translates to:
  /// **'Reparto por importes'**
  String get expensesSplitCustomTitle;

  /// No description provided for @expensesEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get expensesEdit;

  /// No description provided for @expensesDeleteExpense.
  ///
  /// In es, this message translates to:
  /// **'Eliminar gasto'**
  String get expensesDeleteExpense;

  /// No description provided for @expensesStatsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay gastos que analizar.'**
  String get expensesStatsEmpty;

  /// No description provided for @expensesStatsExpenseCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 gasto} other{{count} gastos}}'**
  String expensesStatsExpenseCount(int count);

  /// No description provided for @expensesStatsMonthCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 mes} other{{count} meses}}'**
  String expensesStatsMonthCount(int count);

  /// Such as «3 gastos en 2 meses»; both parts come from expensesStatsExpenseCount and expensesStatsMonthCount.
  ///
  /// In es, this message translates to:
  /// **'{expenses} en {months}'**
  String expensesStatsCountSummary(String expenses, String months);

  /// No description provided for @expensesStatsByMonth.
  ///
  /// In es, this message translates to:
  /// **'Gasto por mes'**
  String get expensesStatsByMonth;

  /// No description provided for @expensesStatsTapBar.
  ///
  /// In es, this message translates to:
  /// **'Toca una barra para ver el importe.'**
  String get expensesStatsTapBar;

  /// No description provided for @expensesStatsByCategory.
  ///
  /// In es, this message translates to:
  /// **'Por categoría'**
  String get expensesStatsByCategory;

  /// No description provided for @expensesStatsWhoPaid.
  ///
  /// In es, this message translates to:
  /// **'Quién ha pagado'**
  String get expensesStatsWhoPaid;

  /// No description provided for @expensesFormerMember.
  ///
  /// In es, this message translates to:
  /// **'Antiguo miembro'**
  String get expensesFormerMember;

  /// Whole euros on the chart axis.
  ///
  /// In es, this message translates to:
  /// **'{amount} €'**
  String expensesChartAxisAmount(String amount);

  /// No description provided for @expensesDeleteTemplateTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar la plantilla?'**
  String get expensesDeleteTemplateTitle;

  /// No description provided for @expensesDeleteTemplateBody.
  ///
  /// In es, this message translates to:
  /// **'«{title}» dejará de generarse cada mes. Los gastos ya generados se conservan.'**
  String expensesDeleteTemplateBody(String title);

  /// No description provided for @expensesTemplateDeleted.
  ///
  /// In es, this message translates to:
  /// **'Plantilla eliminada.'**
  String get expensesTemplateDeleted;

  /// No description provided for @expensesNewTemplate.
  ///
  /// In es, this message translates to:
  /// **'Nueva plantilla'**
  String get expensesNewTemplate;

  /// No description provided for @expensesRecurringEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay gastos recurrentes.'**
  String get expensesRecurringEmpty;

  /// No description provided for @expensesGenerateMonth.
  ///
  /// In es, this message translates to:
  /// **'Generar gastos del mes'**
  String get expensesGenerateMonth;

  /// No description provided for @expensesTemplateSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Día {day} de cada mes · Paga {name}'**
  String expensesTemplateSubtitle(String day, String name);

  /// No description provided for @expensesDeleteTemplate.
  ///
  /// In es, this message translates to:
  /// **'Eliminar plantilla'**
  String get expensesDeleteTemplate;

  /// No description provided for @expensesEditTemplate.
  ///
  /// In es, this message translates to:
  /// **'Editar plantilla'**
  String get expensesEditTemplate;

  /// No description provided for @expensesTemplateNotFound.
  ///
  /// In es, this message translates to:
  /// **'Esta plantilla ya no existe o no tienes acceso.'**
  String get expensesTemplateNotFound;

  /// No description provided for @expensesTemplateSaved.
  ///
  /// In es, this message translates to:
  /// **'Plantilla guardada.'**
  String get expensesTemplateSaved;

  /// No description provided for @expensesDayOfMonthLabel.
  ///
  /// In es, this message translates to:
  /// **'Día del mes'**
  String get expensesDayOfMonthLabel;

  /// No description provided for @expensesDayOfMonthHint.
  ///
  /// In es, this message translates to:
  /// **'Elige el día'**
  String get expensesDayOfMonthHint;

  /// No description provided for @expensesDayOfMonthHelper.
  ///
  /// In es, this message translates to:
  /// **'Del 1 al 28, para que exista en todos los meses.'**
  String get expensesDayOfMonthHelper;

  /// No description provided for @expensesDayOption.
  ///
  /// In es, this message translates to:
  /// **'Día {day}'**
  String expensesDayOption(String day);

  /// No description provided for @expensesDayOfMonthRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige el día del mes.'**
  String get expensesDayOfMonthRequired;

  /// No description provided for @expensesPayerHint.
  ///
  /// In es, this message translates to:
  /// **'Elige quién paga'**
  String get expensesPayerHint;

  /// No description provided for @expensesPayerRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige quién paga.'**
  String get expensesPayerRequired;

  /// No description provided for @expensesSaveTemplate.
  ///
  /// In es, this message translates to:
  /// **'Guardar plantilla'**
  String get expensesSaveTemplate;

  /// Snackbar after generating the month's recurring expenses; count is how many were created.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Ya estaban generados.} =1{Se generó 1 gasto.} other{Se generaron {count} gastos.}}'**
  String expensesGeneratedCount(int count);

  /// No description provided for @expensesPreviousMonth.
  ///
  /// In es, this message translates to:
  /// **'Mes anterior'**
  String get expensesPreviousMonth;

  /// No description provided for @expensesNextMonth.
  ///
  /// In es, this message translates to:
  /// **'Mes siguiente'**
  String get expensesNextMonth;

  /// No description provided for @expensesGenerateIntro.
  ///
  /// In es, this message translates to:
  /// **'Revisa cada gasto y ajusta el importe de este mes si hace falta. El importe de la plantilla no cambia.'**
  String get expensesGenerateIntro;

  /// No description provided for @expensesGenerate.
  ///
  /// In es, this message translates to:
  /// **'Generar gastos'**
  String get expensesGenerate;

  /// No description provided for @expensesAlreadyGenerated.
  ///
  /// In es, this message translates to:
  /// **'Ya generado este mes'**
  String get expensesAlreadyGenerated;

  /// No description provided for @expensesPlanItemSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Paga {name} · {date}'**
  String expensesPlanItemSubtitle(String name, String date);

  /// No description provided for @expensesMonthAmountLabel.
  ///
  /// In es, this message translates to:
  /// **'Importe de este mes'**
  String get expensesMonthAmountLabel;

  /// No description provided for @expensesTemplateAmount.
  ///
  /// In es, this message translates to:
  /// **'En la plantilla: {amount}'**
  String expensesTemplateAmount(String amount);

  /// No description provided for @expensesClosingTitle.
  ///
  /// In es, this message translates to:
  /// **'Cierre del periodo'**
  String get expensesClosingTitle;

  /// No description provided for @expensesClosingUnavailable.
  ///
  /// In es, this message translates to:
  /// **'El cierre estará disponible cuando se archive el piso.'**
  String get expensesClosingUnavailable;

  /// No description provided for @expensesClosedOn.
  ///
  /// In es, this message translates to:
  /// **'Cerrado el {date}'**
  String expensesClosedOn(String date);

  /// No description provided for @expensesRecordedCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 gasto registrado} other{{count} gastos registrados}}'**
  String expensesRecordedCount(int count);

  /// No description provided for @expensesNobodyOwes.
  ///
  /// In es, this message translates to:
  /// **'Nadie debe nada: el piso está en paz.'**
  String get expensesNobodyOwes;

  /// A transfer that settles the balances: who pays how much to whom.
  ///
  /// In es, this message translates to:
  /// **'{from} paga {amount} a {to}'**
  String expensesTransfer(String from, String amount, String to);

  /// No description provided for @expensesBalancesCheck.
  ///
  /// In es, this message translates to:
  /// **'Los saldos suman {sum}: el balance cuadra al céntimo.'**
  String expensesBalancesCheck(String sum);

  /// No description provided for @expensesFinalBalances.
  ///
  /// In es, this message translates to:
  /// **'Saldos finales'**
  String get expensesFinalBalances;

  /// No description provided for @expensesToSettleUp.
  ///
  /// In es, this message translates to:
  /// **'Para quedar en paz'**
  String get expensesToSettleUp;

  /// No description provided for @expensesTablePerson.
  ///
  /// In es, this message translates to:
  /// **'Persona'**
  String get expensesTablePerson;

  /// No description provided for @expensesTablePaid.
  ///
  /// In es, this message translates to:
  /// **'Ha pagado'**
  String get expensesTablePaid;

  /// No description provided for @expensesTableShare.
  ///
  /// In es, this message translates to:
  /// **'Le corresponde'**
  String get expensesTableShare;

  /// No description provided for @expensesTableBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo'**
  String get expensesTableBalance;

  /// Start of the closing PDF's file name: lowercase letters only, no spaces or accents.
  ///
  /// In es, this message translates to:
  /// **'cierre'**
  String get expensesClosingFilePrefix;

  /// No description provided for @expensesSharePdf.
  ///
  /// In es, this message translates to:
  /// **'Compartir en PDF'**
  String get expensesSharePdf;

  /// No description provided for @expensesSharePdfFailed.
  ///
  /// In es, this message translates to:
  /// **'No se ha podido compartir el PDF. Vuelve a intentarlo.'**
  String get expensesSharePdfFailed;

  /// No description provided for @agendaTitle.
  ///
  /// In es, this message translates to:
  /// **'Agenda'**
  String get agendaTitle;

  /// No description provided for @agendaPickDay.
  ///
  /// In es, this message translates to:
  /// **'Elegir día'**
  String get agendaPickDay;

  /// No description provided for @agendaNewActivity.
  ///
  /// In es, this message translates to:
  /// **'Nueva actividad'**
  String get agendaNewActivity;

  /// No description provided for @agendaEditActivity.
  ///
  /// In es, this message translates to:
  /// **'Editar actividad'**
  String get agendaEditActivity;

  /// No description provided for @agendaShowAllDays.
  ///
  /// In es, this message translates to:
  /// **'Ver todos los días'**
  String get agendaShowAllDays;

  /// No description provided for @agendaEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay actividades en la agenda.'**
  String get agendaEmpty;

  /// No description provided for @agendaEmptyCategory.
  ///
  /// In es, this message translates to:
  /// **'No hay actividades de {category}.'**
  String agendaEmptyCategory(String category);

  /// No description provided for @agendaEmptyDay.
  ///
  /// In es, this message translates to:
  /// **'No hay actividades el {day}.'**
  String agendaEmptyDay(String day);

  /// No description provided for @agendaEmptyCategoryDay.
  ///
  /// In es, this message translates to:
  /// **'No hay actividades de {category} el {day}.'**
  String agendaEmptyCategoryDay(String category, String day);

  /// No description provided for @agendaRecovered.
  ///
  /// In es, this message translates to:
  /// **'Conexión recuperada: agenda actualizada.'**
  String get agendaRecovered;

  /// No description provided for @agendaCanEdit.
  ///
  /// In es, this message translates to:
  /// **'Puedes editarla'**
  String get agendaCanEdit;

  /// No description provided for @agendaArea.
  ///
  /// In es, this message translates to:
  /// **'Zona: {area}'**
  String agendaArea(String area);

  /// No description provided for @agendaEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get agendaEdit;

  /// No description provided for @agendaActivityNotFound.
  ///
  /// In es, this message translates to:
  /// **'Esta actividad ya no existe o no tienes acceso.'**
  String get agendaActivityNotFound;

  /// No description provided for @agendaDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar la actividad?'**
  String get agendaDeleteTitle;

  /// No description provided for @agendaDeleteMessage.
  ///
  /// In es, this message translates to:
  /// **'«{title}» desaparecerá de la agenda.'**
  String agendaDeleteMessage(String title);

  /// No description provided for @agendaFieldTitle.
  ///
  /// In es, this message translates to:
  /// **'Título'**
  String get agendaFieldTitle;

  /// No description provided for @agendaFieldCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get agendaFieldCategory;

  /// No description provided for @agendaChooseCategory.
  ///
  /// In es, this message translates to:
  /// **'Elige una categoría.'**
  String get agendaChooseCategory;

  /// No description provided for @agendaFieldDay.
  ///
  /// In es, this message translates to:
  /// **'Día'**
  String get agendaFieldDay;

  /// No description provided for @agendaFieldStart.
  ///
  /// In es, this message translates to:
  /// **'Hora de inicio'**
  String get agendaFieldStart;

  /// No description provided for @agendaFieldEnd.
  ///
  /// In es, this message translates to:
  /// **'Hora de fin (opcional)'**
  String get agendaFieldEnd;

  /// No description provided for @agendaFieldArea.
  ///
  /// In es, this message translates to:
  /// **'Zona del piso (opcional)'**
  String get agendaFieldArea;

  /// No description provided for @agendaFieldAreaHint.
  ///
  /// In es, this message translates to:
  /// **'Por ejemplo, cocina o baño'**
  String get agendaFieldAreaHint;

  /// No description provided for @agendaFieldNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas (opcional)'**
  String get agendaFieldNotes;

  /// No description provided for @agendaSaveChanges.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get agendaSaveChanges;

  /// No description provided for @agendaCreateActivity.
  ///
  /// In es, this message translates to:
  /// **'Crear actividad'**
  String get agendaCreateActivity;

  /// No description provided for @agendaDeleteActivity.
  ///
  /// In es, this message translates to:
  /// **'Eliminar actividad'**
  String get agendaDeleteActivity;

  /// No description provided for @agendaClearField.
  ///
  /// In es, this message translates to:
  /// **'Quitar {label}'**
  String agendaClearField(String label);

  /// No description provided for @agendaCategoryCleaning.
  ///
  /// In es, this message translates to:
  /// **'Limpieza'**
  String get agendaCategoryCleaning;

  /// No description provided for @agendaCategoryShopping.
  ///
  /// In es, this message translates to:
  /// **'Compras'**
  String get agendaCategoryShopping;

  /// No description provided for @agendaCategoryTechnician.
  ///
  /// In es, this message translates to:
  /// **'Técnico'**
  String get agendaCategoryTechnician;

  /// No description provided for @agendaCategoryMeetings.
  ///
  /// In es, this message translates to:
  /// **'Reuniones'**
  String get agendaCategoryMeetings;

  /// No description provided for @agendaCategoryCleaningLong.
  ///
  /// In es, this message translates to:
  /// **'Turnos de limpieza'**
  String get agendaCategoryCleaningLong;

  /// No description provided for @agendaCategoryShoppingLong.
  ///
  /// In es, this message translates to:
  /// **'Compras comunes'**
  String get agendaCategoryShoppingLong;

  /// No description provided for @agendaCategoryTechnicianLong.
  ///
  /// In es, this message translates to:
  /// **'Visitas del técnico'**
  String get agendaCategoryTechnicianLong;

  /// No description provided for @agendaToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get agendaToday;

  /// No description provided for @agendaTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Mañana'**
  String get agendaTomorrow;

  /// No description provided for @agendaTitleRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce un título.'**
  String get agendaTitleRequired;

  /// No description provided for @agendaTitleTooLong.
  ///
  /// In es, this message translates to:
  /// **'El título no puede superar los {max} caracteres.'**
  String agendaTitleTooLong(int max);

  /// No description provided for @agendaDayRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige el día.'**
  String get agendaDayRequired;

  /// No description provided for @agendaDayOutsidePeriod.
  ///
  /// In es, this message translates to:
  /// **'El día debe estar entre el {start} y el {end}.'**
  String agendaDayOutsidePeriod(String start, String end);

  /// No description provided for @agendaStartRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige la hora de inicio.'**
  String get agendaStartRequired;

  /// No description provided for @agendaEndBeforeStart.
  ///
  /// In es, this message translates to:
  /// **'La hora de fin debe ser posterior a la de inicio.'**
  String get agendaEndBeforeStart;

  /// No description provided for @agendaAreaTooLong.
  ///
  /// In es, this message translates to:
  /// **'La zona no puede superar los {max} caracteres.'**
  String agendaAreaTooLong(int max);

  /// No description provided for @agendaNotesTooLong.
  ///
  /// In es, this message translates to:
  /// **'Las notas no pueden superar los {max} caracteres.'**
  String agendaNotesTooLong(int max);

  /// No description provided for @documentsTitle.
  ///
  /// In es, this message translates to:
  /// **'Documentos'**
  String get documentsTitle;

  /// No description provided for @documentsUpload.
  ///
  /// In es, this message translates to:
  /// **'Subir documento'**
  String get documentsUpload;

  /// No description provided for @documentsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay documentos.'**
  String get documentsEmpty;

  /// No description provided for @documentsImage.
  ///
  /// In es, this message translates to:
  /// **'Imagen'**
  String get documentsImage;

  /// No description provided for @documentsPdf.
  ///
  /// In es, this message translates to:
  /// **'PDF'**
  String get documentsPdf;

  /// No description provided for @documentsDeleteTooltip.
  ///
  /// In es, this message translates to:
  /// **'Eliminar {title}'**
  String documentsDeleteTooltip(String title);

  /// No description provided for @documentsRecovered.
  ///
  /// In es, this message translates to:
  /// **'Conexión recuperada: documentos actualizados.'**
  String get documentsRecovered;

  /// No description provided for @documentsDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar el documento?'**
  String get documentsDeleteTitle;

  /// No description provided for @documentsDeleteMessage.
  ///
  /// In es, this message translates to:
  /// **'«{title}» dejará de estar disponible.'**
  String documentsDeleteMessage(String title);

  /// No description provided for @documentsUploaded.
  ///
  /// In es, this message translates to:
  /// **'Documento subido.'**
  String get documentsUploaded;

  /// No description provided for @documentsFileEmpty.
  ///
  /// In es, this message translates to:
  /// **'El archivo está vacío.'**
  String get documentsFileEmpty;

  /// No description provided for @documentsUploadIntro.
  ///
  /// In es, this message translates to:
  /// **'Contratos, recibos, inventarios o fotos: PDF, JPEG o PNG de hasta 10 MB. Solo los miembros del piso podrán abrirlo.'**
  String get documentsUploadIntro;

  /// No description provided for @documentsPickFile.
  ///
  /// In es, this message translates to:
  /// **'Elegir archivo'**
  String get documentsPickFile;

  /// No description provided for @documentsPickOtherFile.
  ///
  /// In es, this message translates to:
  /// **'Elegir otro archivo'**
  String get documentsPickOtherFile;

  /// No description provided for @documentsVisibleTitle.
  ///
  /// In es, this message translates to:
  /// **'Título visible'**
  String get documentsVisibleTitle;

  /// No description provided for @documentsSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando…'**
  String get documentsSaving;

  /// No description provided for @documentsUploading.
  ///
  /// In es, this message translates to:
  /// **'Subiendo… {percent} %'**
  String documentsUploading(int percent);

  /// No description provided for @documentsUploadButton.
  ///
  /// In es, this message translates to:
  /// **'Subir'**
  String get documentsUploadButton;

  /// No description provided for @documentsTitleRequired.
  ///
  /// In es, this message translates to:
  /// **'Introduce un título.'**
  String get documentsTitleRequired;

  /// No description provided for @documentsTitleTooLong.
  ///
  /// In es, this message translates to:
  /// **'El título no puede superar los {max} caracteres.'**
  String documentsTitleTooLong(int max);

  /// No description provided for @issuesTitle.
  ///
  /// In es, this message translates to:
  /// **'Averías'**
  String get issuesTitle;

  /// No description provided for @issuesReport.
  ///
  /// In es, this message translates to:
  /// **'Avisar de una avería'**
  String get issuesReport;

  /// No description provided for @issuesEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay averías avisadas.'**
  String get issuesEmpty;

  /// No description provided for @issuesStatusPending.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get issuesStatusPending;

  /// No description provided for @issuesStatusFixed.
  ///
  /// In es, this message translates to:
  /// **'Arreglada'**
  String get issuesStatusFixed;

  /// No description provided for @issuesDetailTitle.
  ///
  /// In es, this message translates to:
  /// **'Avería'**
  String get issuesDetailTitle;

  /// No description provided for @issuesNotFound.
  ///
  /// In es, this message translates to:
  /// **'Esta avería ya no existe o no tienes acceso.'**
  String get issuesNotFound;

  /// No description provided for @issuesDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar la avería?'**
  String get issuesDeleteTitle;

  /// No description provided for @issuesDeleteMessage.
  ///
  /// In es, this message translates to:
  /// **'«{title}» y su foto dejarán de estar disponibles.'**
  String issuesDeleteMessage(String title);

  /// No description provided for @issuesPhotoOf.
  ///
  /// In es, this message translates to:
  /// **'Foto de {title}'**
  String issuesPhotoOf(String title);

  /// No description provided for @issuesReportedBy.
  ///
  /// In es, this message translates to:
  /// **'Avisó {name} el {date}'**
  String issuesReportedBy(String name, String date);

  /// No description provided for @issuesFixedOn.
  ///
  /// In es, this message translates to:
  /// **'Arreglada el {date} por {name}'**
  String issuesFixedOn(String date, String name);

  /// No description provided for @issuesMarkPending.
  ///
  /// In es, this message translates to:
  /// **'Volver a pendiente'**
  String get issuesMarkPending;

  /// No description provided for @issuesMarkFixed.
  ///
  /// In es, this message translates to:
  /// **'Marcar como arreglada'**
  String get issuesMarkFixed;

  /// No description provided for @issuesScheduleTechnician.
  ///
  /// In es, this message translates to:
  /// **'Programar visita del técnico'**
  String get issuesScheduleTechnician;

  /// No description provided for @issuesReported.
  ///
  /// In es, this message translates to:
  /// **'Avería avisada.'**
  String get issuesReported;

  /// No description provided for @issuesFormIntro.
  ///
  /// In es, this message translates to:
  /// **'Cuenta qué se ha roto para que el resto del piso lo sepa. Una foto ayuda a explicarlo, por ejemplo al técnico.'**
  String get issuesFormIntro;

  /// No description provided for @issuesFieldTitle.
  ///
  /// In es, this message translates to:
  /// **'Qué se ha roto'**
  String get issuesFieldTitle;

  /// No description provided for @issuesFieldTitleHint.
  ///
  /// In es, this message translates to:
  /// **'Por ejemplo, el grifo de la cocina'**
  String get issuesFieldTitleHint;

  /// No description provided for @issuesFieldDescription.
  ///
  /// In es, this message translates to:
  /// **'Descripción (opcional)'**
  String get issuesFieldDescription;

  /// No description provided for @issuesAddPhoto.
  ///
  /// In es, this message translates to:
  /// **'Añadir foto'**
  String get issuesAddPhoto;

  /// No description provided for @issuesPhotoSemantics.
  ///
  /// In es, this message translates to:
  /// **'Foto de la avería'**
  String get issuesPhotoSemantics;

  /// No description provided for @issuesChangePhoto.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get issuesChangePhoto;

  /// No description provided for @issuesRemovePhoto.
  ///
  /// In es, this message translates to:
  /// **'Quitar foto'**
  String get issuesRemovePhoto;

  /// No description provided for @issuesSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando…'**
  String get issuesSaving;

  /// No description provided for @issuesUploadingPhoto.
  ///
  /// In es, this message translates to:
  /// **'Subiendo la foto… {percent} %'**
  String issuesUploadingPhoto(int percent);

  /// No description provided for @issuesSend.
  ///
  /// In es, this message translates to:
  /// **'Enviar aviso'**
  String get issuesSend;

  /// No description provided for @issuesTitleRequired.
  ///
  /// In es, this message translates to:
  /// **'Di qué se ha roto.'**
  String get issuesTitleRequired;

  /// No description provided for @issuesTitleTooLong.
  ///
  /// In es, this message translates to:
  /// **'El título no puede superar los {max} caracteres.'**
  String issuesTitleTooLong(int max);

  /// No description provided for @issuesDescriptionTooLong.
  ///
  /// In es, this message translates to:
  /// **'La descripción no puede superar los {max} caracteres.'**
  String issuesDescriptionTooLong(int max);

  /// No description provided for @adminSignInTitle.
  ///
  /// In es, this message translates to:
  /// **'Acceso de administración'**
  String get adminSignInTitle;

  /// No description provided for @adminNotAdmin.
  ///
  /// In es, this message translates to:
  /// **'Esta cuenta no es de administración.'**
  String get adminNotAdmin;

  /// No description provided for @adminSectionOverview.
  ///
  /// In es, this message translates to:
  /// **'Resumen'**
  String get adminSectionOverview;

  /// No description provided for @adminSectionUsers.
  ///
  /// In es, this message translates to:
  /// **'Usuarios'**
  String get adminSectionUsers;

  /// No description provided for @adminSectionFlats.
  ///
  /// In es, this message translates to:
  /// **'Pisos'**
  String get adminSectionFlats;

  /// No description provided for @adminSectionInvoices.
  ///
  /// In es, this message translates to:
  /// **'Facturas'**
  String get adminSectionInvoices;

  /// No description provided for @adminSectionActivity.
  ///
  /// In es, this message translates to:
  /// **'Actividad'**
  String get adminSectionActivity;

  /// No description provided for @adminRefresh.
  ///
  /// In es, this message translates to:
  /// **'Actualizar'**
  String get adminRefresh;

  /// No description provided for @adminSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Administración'**
  String get adminSubtitle;

  /// No description provided for @adminTrendUp.
  ///
  /// In es, this message translates to:
  /// **'+{percent} %'**
  String adminTrendUp(int percent);

  /// No description provided for @adminTrendDown.
  ///
  /// In es, this message translates to:
  /// **'−{percent} %'**
  String adminTrendDown(int percent);

  /// No description provided for @adminSignupCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 alta} other{{count} altas}}'**
  String adminSignupCount(int count);

  /// No description provided for @adminChartEuroAxis.
  ///
  /// In es, this message translates to:
  /// **'{euros} €'**
  String adminChartEuroAxis(int euros);

  /// No description provided for @adminChartSignups.
  ///
  /// In es, this message translates to:
  /// **'Altas por mes'**
  String get adminChartSignups;

  /// No description provided for @adminChartExpenses.
  ///
  /// In es, this message translates to:
  /// **'Gastos por mes'**
  String get adminChartExpenses;

  /// No description provided for @adminChartLast12Months.
  ///
  /// In es, this message translates to:
  /// **'Últimos 12 meses'**
  String get adminChartLast12Months;

  /// No description provided for @adminKpiNewUsers.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 nuevo en 30 días} other{{count} nuevos en 30 días}}'**
  String adminKpiNewUsers(int count);

  /// No description provided for @adminKpiFlatsActive.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 activo} other{{count} activos}}'**
  String adminKpiFlatsActive(int count);

  /// No description provided for @adminKpiFlatsUpcoming.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 próximo} other{{count} próximos}}'**
  String adminKpiFlatsUpcoming(int count);

  /// No description provided for @adminKpiFlatsArchived.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 archivado} other{{count} archivados}}'**
  String adminKpiFlatsArchived(int count);

  /// No description provided for @adminKpiExpensesMonth.
  ///
  /// In es, this message translates to:
  /// **'Gastos este mes'**
  String get adminKpiExpensesMonth;

  /// No description provided for @adminKpiNoExpensesLastMonth.
  ///
  /// In es, this message translates to:
  /// **'Sin gastos el mes anterior'**
  String get adminKpiNoExpensesLastMonth;

  /// No description provided for @adminKpiVsLastMonth.
  ///
  /// In es, this message translates to:
  /// **'{trend} frente al mes anterior'**
  String adminKpiVsLastMonth(String trend);

  /// No description provided for @adminKpiOpenIssues.
  ///
  /// In es, this message translates to:
  /// **'Averías abiertas'**
  String get adminKpiOpenIssues;

  /// No description provided for @adminKpiExpensesTotal.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, other{{count} gastos registrados en total}}'**
  String adminKpiExpensesTotal(int count);

  /// No description provided for @adminKpiBlocked.
  ///
  /// In es, this message translates to:
  /// **'Cuentas bloqueadas'**
  String get adminKpiBlocked;

  /// No description provided for @adminKpiNobodyBlocked.
  ///
  /// In es, this message translates to:
  /// **'Nadie bloqueado'**
  String get adminKpiNobodyBlocked;

  /// No description provided for @adminKpiBlockedDetail.
  ///
  /// In es, this message translates to:
  /// **'Sin acceso hasta que las desbloquees'**
  String get adminKpiBlockedDetail;

  /// No description provided for @adminRecentActivity.
  ///
  /// In es, this message translates to:
  /// **'Actividad reciente'**
  String get adminRecentActivity;

  /// No description provided for @adminViewAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todo'**
  String get adminViewAll;

  /// No description provided for @adminNoModeration.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay acciones de moderación.'**
  String get adminNoModeration;

  /// No description provided for @adminActivityLoadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se ha podido cargar la actividad.'**
  String get adminActivityLoadFailed;

  /// No description provided for @adminAuditBlockUser.
  ///
  /// In es, this message translates to:
  /// **'Bloqueó a {name}'**
  String adminAuditBlockUser(String name);

  /// No description provided for @adminAuditUnblockUser.
  ///
  /// In es, this message translates to:
  /// **'Desbloqueó a {name}'**
  String adminAuditUnblockUser(String name);

  /// No description provided for @adminAuditDeleteUser.
  ///
  /// In es, this message translates to:
  /// **'Eliminó la cuenta de {name}'**
  String adminAuditDeleteUser(String name);

  /// No description provided for @adminAuditArchiveFlat.
  ///
  /// In es, this message translates to:
  /// **'Archivó «{name}»'**
  String adminAuditArchiveFlat(String name);

  /// No description provided for @adminAuditReopenFlat.
  ///
  /// In es, this message translates to:
  /// **'Reabrió «{name}»'**
  String adminAuditReopenFlat(String name);

  /// No description provided for @adminAuditDeleteFlat.
  ///
  /// In es, this message translates to:
  /// **'Eliminó «{name}»'**
  String adminAuditDeleteFlat(String name);

  /// No description provided for @adminDeletedAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta eliminada'**
  String get adminDeletedAccount;

  /// No description provided for @adminFilterAll.
  ///
  /// In es, this message translates to:
  /// **'Todos ({count})'**
  String adminFilterAll(int count);

  /// No description provided for @adminFilterActive.
  ///
  /// In es, this message translates to:
  /// **'Activos ({count})'**
  String adminFilterActive(int count);

  /// No description provided for @adminFilterBlocked.
  ///
  /// In es, this message translates to:
  /// **'Bloqueados ({count})'**
  String adminFilterBlocked(int count);

  /// No description provided for @adminFilterUpcoming.
  ///
  /// In es, this message translates to:
  /// **'Próximos ({count})'**
  String adminFilterUpcoming(int count);

  /// No description provided for @adminFilterArchived.
  ///
  /// In es, this message translates to:
  /// **'Archivados ({count})'**
  String adminFilterArchived(int count);

  /// No description provided for @adminUsersSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar por nombre o correo'**
  String get adminUsersSearch;

  /// No description provided for @adminUsersNoMatch.
  ///
  /// In es, this message translates to:
  /// **'Ningún usuario coincide.'**
  String get adminUsersNoMatch;

  /// No description provided for @adminBlockTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Bloquear a {name}?'**
  String adminBlockTitle(String name);

  /// No description provided for @adminBlockBody.
  ///
  /// In es, this message translates to:
  /// **'No podrá iniciar sesión ni abrir sus pisos hasta que lo desbloquees. Sus datos se conservan.'**
  String get adminBlockBody;

  /// No description provided for @adminBlock.
  ///
  /// In es, this message translates to:
  /// **'Bloquear'**
  String get adminBlock;

  /// No description provided for @adminUnblock.
  ///
  /// In es, this message translates to:
  /// **'Desbloquear'**
  String get adminUnblock;

  /// No description provided for @adminDeleteUserTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar la cuenta de {name}?'**
  String adminDeleteUserTitle(String name);

  /// No description provided for @adminDeleteUserBody.
  ///
  /// In es, this message translates to:
  /// **'No podrá volver a entrar. Los pisos que comparte se quedan con sus compañeros y conservan sus gastos; los pisos donde está solo se borran. No se puede deshacer.'**
  String get adminDeleteUserBody;

  /// No description provided for @adminDeleteAccount.
  ///
  /// In es, this message translates to:
  /// **'Eliminar cuenta'**
  String get adminDeleteAccount;

  /// No description provided for @adminStatusAdmin.
  ///
  /// In es, this message translates to:
  /// **'Admin'**
  String get adminStatusAdmin;

  /// No description provided for @adminStatusBlocked.
  ///
  /// In es, this message translates to:
  /// **'Bloqueado'**
  String get adminStatusBlocked;

  /// No description provided for @adminStatusActive.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get adminStatusActive;

  /// No description provided for @adminStatusUpcoming.
  ///
  /// In es, this message translates to:
  /// **'Próximo'**
  String get adminStatusUpcoming;

  /// No description provided for @adminStatusArchived.
  ///
  /// In es, this message translates to:
  /// **'Archivado'**
  String get adminStatusArchived;

  /// No description provided for @adminFlatCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 piso} other{{count} pisos}}'**
  String adminFlatCount(int count);

  /// No description provided for @adminMemberCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 miembro} other{{count} miembros}}'**
  String adminMemberCount(int count);

  /// No description provided for @adminColumnName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get adminColumnName;

  /// No description provided for @adminColumnJoined.
  ///
  /// In es, this message translates to:
  /// **'Alta'**
  String get adminColumnJoined;

  /// No description provided for @adminColumnLastSignIn.
  ///
  /// In es, this message translates to:
  /// **'Último acceso'**
  String get adminColumnLastSignIn;

  /// No description provided for @adminColumnStatus.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get adminColumnStatus;

  /// No description provided for @adminColumnFlat.
  ///
  /// In es, this message translates to:
  /// **'Piso'**
  String get adminColumnFlat;

  /// No description provided for @adminColumnOwner.
  ///
  /// In es, this message translates to:
  /// **'Dueño'**
  String get adminColumnOwner;

  /// No description provided for @adminColumnMembers.
  ///
  /// In es, this message translates to:
  /// **'Miembros'**
  String get adminColumnMembers;

  /// No description provided for @adminColumnExpenses.
  ///
  /// In es, this message translates to:
  /// **'Gastos'**
  String get adminColumnExpenses;

  /// No description provided for @adminColumnAmount.
  ///
  /// In es, this message translates to:
  /// **'Importe'**
  String get adminColumnAmount;

  /// No description provided for @adminColumnPeriod.
  ///
  /// In es, this message translates to:
  /// **'Periodo'**
  String get adminColumnPeriod;

  /// No description provided for @adminNever.
  ///
  /// In es, this message translates to:
  /// **'Nunca'**
  String get adminNever;

  /// No description provided for @adminFlatsSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar por piso o dueño'**
  String get adminFlatsSearch;

  /// No description provided for @adminFlatsNoMatch.
  ///
  /// In es, this message translates to:
  /// **'Ningún piso coincide.'**
  String get adminFlatsNoMatch;

  /// No description provided for @adminDeleteFlatTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar «{title}»?'**
  String adminDeleteFlatTitle(String title);

  /// No description provided for @adminDeleteFlatBody.
  ///
  /// In es, this message translates to:
  /// **'Se borran el piso, sus miembros, gastos, agenda, averías y documentos. No se puede deshacer.'**
  String get adminDeleteFlatBody;

  /// No description provided for @adminActions.
  ///
  /// In es, this message translates to:
  /// **'Acciones'**
  String get adminActions;

  /// No description provided for @adminReopen.
  ///
  /// In es, this message translates to:
  /// **'Reabrir'**
  String get adminReopen;

  /// No description provided for @adminArchive.
  ///
  /// In es, this message translates to:
  /// **'Archivar'**
  String get adminArchive;

  /// No description provided for @adminNoOwner.
  ///
  /// In es, this message translates to:
  /// **'Sin dueño'**
  String get adminNoOwner;

  /// No description provided for @adminInvoiceEmailed.
  ///
  /// In es, this message translates to:
  /// **'{status} · enviada por correo'**
  String adminInvoiceEmailed(String status);

  /// No description provided for @adminInvoicesSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar por número, nombre o correo'**
  String get adminInvoicesSearch;

  /// No description provided for @adminInvoicesSummary.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, other{{count} facturas}} · cobrado {amount}. Las facturas emitidas no se pueden borrar.'**
  String adminInvoicesSummary(int count, String amount);

  /// No description provided for @adminNoInvoices.
  ///
  /// In es, this message translates to:
  /// **'No hay facturas.'**
  String get adminNoInvoices;

  /// No description provided for @invoicesTitle.
  ///
  /// In es, this message translates to:
  /// **'Mis facturas'**
  String get invoicesTitle;

  /// No description provided for @invoicesIntro.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos cada factura por correo cuando se paga. Aquí las tienes todas.'**
  String get invoicesIntro;

  /// No description provided for @invoicesEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes facturas. Aparecerán aquí cuando pagues la suscripción Premium.'**
  String get invoicesEmpty;

  /// No description provided for @invoicesInvoiceNumber.
  ///
  /// In es, this message translates to:
  /// **'Factura {number}'**
  String invoicesInvoiceNumber(String number);

  /// No description provided for @invoicesDownloadPdf.
  ///
  /// In es, this message translates to:
  /// **'Descargar PDF'**
  String get invoicesDownloadPdf;

  /// No description provided for @invoicesStatusOpen.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get invoicesStatusOpen;

  /// No description provided for @invoicesStatusPaid.
  ///
  /// In es, this message translates to:
  /// **'Pagada'**
  String get invoicesStatusPaid;

  /// No description provided for @invoicesStatusVoid.
  ///
  /// In es, this message translates to:
  /// **'Anulada'**
  String get invoicesStatusVoid;

  /// No description provided for @invoicesStatusUncollectible.
  ///
  /// In es, this message translates to:
  /// **'Impagada'**
  String get invoicesStatusUncollectible;

  /// No description provided for @subscriptionTrialTitle.
  ///
  /// In es, this message translates to:
  /// **'Prueba los extras gratis'**
  String get subscriptionTrialTitle;

  /// No description provided for @subscriptionTrialBody.
  ///
  /// In es, this message translates to:
  /// **'Los extras, como el cierre del periodo, son gratis durante 30 días. Después cuestan 1 € al mes y puedes cancelar cuando quieras.'**
  String get subscriptionTrialBody;

  /// No description provided for @subscriptionTrialAction.
  ///
  /// In es, this message translates to:
  /// **'Empezar la prueba gratis'**
  String get subscriptionTrialAction;

  /// No description provided for @subscriptionPausedTitle.
  ///
  /// In es, this message translates to:
  /// **'La suscripción está en pausa'**
  String get subscriptionPausedTitle;

  /// No description provided for @subscriptionPausedBody.
  ///
  /// In es, this message translates to:
  /// **'Reanúdala en Stripe para volver a usar los extras.'**
  String get subscriptionPausedBody;

  /// No description provided for @subscriptionPausedAction.
  ///
  /// In es, this message translates to:
  /// **'Gestionar la suscripción'**
  String get subscriptionPausedAction;

  /// No description provided for @subscriptionPaymentFailedTitle.
  ///
  /// In es, this message translates to:
  /// **'No se ha podido cobrar la suscripción'**
  String get subscriptionPaymentFailedTitle;

  /// No description provided for @subscriptionPaymentFailedBody.
  ///
  /// In es, this message translates to:
  /// **'Actualiza la tarjeta para volver a usar los extras.'**
  String get subscriptionPaymentFailedBody;

  /// No description provided for @subscriptionPaymentFailedAction.
  ///
  /// In es, this message translates to:
  /// **'Actualizar la tarjeta'**
  String get subscriptionPaymentFailedAction;

  /// No description provided for @subscriptionTrialEndedTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu prueba ha terminado'**
  String get subscriptionTrialEndedTitle;

  /// No description provided for @subscriptionEndedTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu suscripción ha terminado'**
  String get subscriptionEndedTitle;

  /// No description provided for @subscriptionSubscribeBody.
  ///
  /// In es, this message translates to:
  /// **'Suscríbete por 1 € al mes para seguir usando los extras. Puedes cancelar cuando quieras.'**
  String get subscriptionSubscribeBody;

  /// No description provided for @subscriptionSubscribeAction.
  ///
  /// In es, this message translates to:
  /// **'Suscribirme por 1 € al mes'**
  String get subscriptionSubscribeAction;

  /// No description provided for @subscriptionSummaryNone.
  ///
  /// In es, this message translates to:
  /// **'Sin suscripción'**
  String get subscriptionSummaryNone;

  /// No description provided for @subscriptionSummaryInactive.
  ///
  /// In es, this message translates to:
  /// **'Inactiva'**
  String get subscriptionSummaryInactive;

  /// No description provided for @subscriptionSummaryTrial.
  ///
  /// In es, this message translates to:
  /// **'Prueba gratis hasta el {date}'**
  String subscriptionSummaryTrial(String date);

  /// No description provided for @subscriptionSummaryRenews.
  ///
  /// In es, this message translates to:
  /// **'Activa · 1 € al mes, se renueva el {date}'**
  String subscriptionSummaryRenews(String date);

  /// No description provided for @subscriptionSummaryActive.
  ///
  /// In es, this message translates to:
  /// **'Activa'**
  String get subscriptionSummaryActive;

  /// No description provided for @subscriptionAlreadySubscribed.
  ///
  /// In es, this message translates to:
  /// **'Ya tienes una suscripción.'**
  String get subscriptionAlreadySubscribed;

  /// No description provided for @subscriptionStripeNote.
  ///
  /// In es, this message translates to:
  /// **'El pago se hace en Stripe, en modo de prueba.'**
  String get subscriptionStripeNote;

  /// No description provided for @subscriptionTileTitle.
  ///
  /// In es, this message translates to:
  /// **'Extras'**
  String get subscriptionTileTitle;

  /// No description provided for @subscriptionTryFree.
  ///
  /// In es, this message translates to:
  /// **'Probar gratis'**
  String get subscriptionTryFree;

  /// No description provided for @subscriptionSubscribe.
  ///
  /// In es, this message translates to:
  /// **'Suscribirme'**
  String get subscriptionSubscribe;

  /// No description provided for @subscriptionManage.
  ///
  /// In es, this message translates to:
  /// **'Gestionar'**
  String get subscriptionManage;

  /// No description provided for @extrasPlanTitle.
  ///
  /// In es, this message translates to:
  /// **'Qué incluyen los Extras'**
  String get extrasPlanTitle;

  /// No description provided for @extrasPlanIncluded.
  ///
  /// In es, this message translates to:
  /// **'Incluido'**
  String get extrasPlanIncluded;

  /// No description provided for @extrasPlanClosingTitle.
  ///
  /// In es, this message translates to:
  /// **'Cierre del periodo'**
  String get extrasPlanClosingTitle;

  /// No description provided for @extrasPlanClosingBody.
  ///
  /// In es, this message translates to:
  /// **'Saldos finales, quién paga a quién y el resumen en PDF al archivar un piso.'**
  String get extrasPlanClosingBody;

  /// No description provided for @extrasPlanComingSoon.
  ///
  /// In es, this message translates to:
  /// **'Próximamente'**
  String get extrasPlanComingSoon;

  /// No description provided for @extrasPlanReceiptsTitle.
  ///
  /// In es, this message translates to:
  /// **'Escanear tickets'**
  String get extrasPlanReceiptsTitle;

  /// No description provided for @extrasPlanReceiptsBody.
  ///
  /// In es, this message translates to:
  /// **'Haz una foto del ticket y el gasto se rellena solo: importe, fecha y categoría.'**
  String get extrasPlanReceiptsBody;

  /// No description provided for @extrasPlanRemindersTitle.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get extrasPlanRemindersTitle;

  /// No description provided for @extrasPlanRemindersBody.
  ///
  /// In es, this message translates to:
  /// **'Avisos de los turnos de limpieza, las facturas que llegan y lo que debes a tus compañeros.'**
  String get extrasPlanRemindersBody;

  /// No description provided for @extrasPlanSettleTitle.
  ///
  /// In es, this message translates to:
  /// **'Liquidar deudas'**
  String get extrasPlanSettleTitle;

  /// No description provided for @extrasPlanSettleBody.
  ///
  /// In es, this message translates to:
  /// **'Registra lo que ya has pagado, por ejemplo por Bizum, y el saldo se actualiza con su historial.'**
  String get extrasPlanSettleBody;

  /// No description provided for @extrasPlanPerFlatTitle.
  ///
  /// In es, this message translates to:
  /// **'Un solo pago por piso'**
  String get extrasPlanPerFlatTitle;

  /// No description provided for @extrasPlanPerFlatBody.
  ///
  /// In es, this message translates to:
  /// **'Paga una persona y todo el piso disfruta de los Extras.'**
  String get extrasPlanPerFlatBody;

  /// No description provided for @expensesCsvExport.
  ///
  /// In es, this message translates to:
  /// **'Exportar CSV'**
  String get expensesCsvExport;

  /// No description provided for @expensesCsvSaved.
  ///
  /// In es, this message translates to:
  /// **'CSV guardado.'**
  String get expensesCsvSaved;

  /// No description provided for @expensesCsvFailed.
  ///
  /// In es, this message translates to:
  /// **'No se ha podido guardar el CSV.'**
  String get expensesCsvFailed;

  /// No description provided for @expensesCsvFilePrefix.
  ///
  /// In es, this message translates to:
  /// **'gastos'**
  String get expensesCsvFilePrefix;

  /// No description provided for @expensesCsvBalancesTitle.
  ///
  /// In es, this message translates to:
  /// **'Resumen de saldos'**
  String get expensesCsvBalancesTitle;

  /// No description provided for @expensesCsvDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get expensesCsvDate;

  /// No description provided for @expensesCsvConcept.
  ///
  /// In es, this message translates to:
  /// **'Concepto'**
  String get expensesCsvConcept;

  /// No description provided for @expensesCsvCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get expensesCsvCategory;

  /// No description provided for @expensesCsvAmount.
  ///
  /// In es, this message translates to:
  /// **'Importe (€)'**
  String get expensesCsvAmount;

  /// No description provided for @expensesCsvPaidBy.
  ///
  /// In es, this message translates to:
  /// **'Pagado por'**
  String get expensesCsvPaidBy;

  /// No description provided for @expensesCsvSplit.
  ///
  /// In es, this message translates to:
  /// **'Reparto'**
  String get expensesCsvSplit;

  /// No description provided for @expensesCsvParticipants.
  ///
  /// In es, this message translates to:
  /// **'Participantes'**
  String get expensesCsvParticipants;

  /// No description provided for @expensesCsvMember.
  ///
  /// In es, this message translates to:
  /// **'Miembro'**
  String get expensesCsvMember;

  /// No description provided for @expensesCsvPaid.
  ///
  /// In es, this message translates to:
  /// **'Ha pagado (€)'**
  String get expensesCsvPaid;

  /// No description provided for @expensesCsvShare.
  ///
  /// In es, this message translates to:
  /// **'Le corresponde (€)'**
  String get expensesCsvShare;

  /// No description provided for @expensesCsvBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo (€)'**
  String get expensesCsvBalance;

  /// No description provided for @expensesCsvStatus.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get expensesCsvStatus;

  /// No description provided for @expensesCsvMustReceive.
  ///
  /// In es, this message translates to:
  /// **'Debe recibir'**
  String get expensesCsvMustReceive;

  /// No description provided for @expensesCsvMustPay.
  ///
  /// In es, this message translates to:
  /// **'Debe aportar'**
  String get expensesCsvMustPay;

  /// No description provided for @expensesCsvTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get expensesCsvTotal;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
