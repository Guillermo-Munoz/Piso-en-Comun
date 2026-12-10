import '../domain/auth_failure.dart';

String authFailureMessage(AuthFailure failure) => switch (failure) {
  AuthFailure.invalidCredentials =>
    'El correo o la contraseña no son correctos.',
  AuthFailure.emailNotConfirmed =>
    'Confirma tu correo con el enlace que te enviamos antes de entrar.',
  AuthFailure.emailAlreadyRegistered => 'Ya existe una cuenta con ese correo. Inicia sesión o recupera la contraseña.',
  AuthFailure.weakPassword =>
    'La contraseña es demasiado débil. Prueba con una más larga.',
  AuthFailure.samePassword =>
    'La nueva contraseña debe ser distinta de la anterior.',
  AuthFailure.invalidEmail => 'Ese correo no es válido.',
  AuthFailure.invalidOrExpiredCode =>
    'El código no es válido o ha caducado. Pide uno nuevo.',
  AuthFailure.accountBlocked => 'Tu cuenta está bloqueada. Escribe a la administración de la app si crees que es un error.',
  AuthFailure.rateLimited =>
    'Demasiados intentos seguidos. Espera unos minutos y vuelve a probar.',
  AuthFailure.sessionExpired =>
    'Tu sesión ha caducado. Vuelve a iniciar sesión.',
  AuthFailure.network =>
    'No hay conexión. Comprueba tu red y vuelve a intentarlo.',
  AuthFailure.googleFailed => 'No se ha podido entrar con Google. Vuelve a intentarlo o entra con tu correo.',
  AuthFailure.unknown => 'Algo ha fallado. Inténtalo de nuevo.',
};
