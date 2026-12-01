import 'package:shared_preferences/shared_preferences.dart';

/// Device storage key for the email of "Recordarme". Only the email is kept:
/// the password is offered to Android's password manager instead, which
/// stores it encrypted behind the phone's lock.
const rememberedEmailKey = 'auth.rememberedEmail';

String? readRememberedEmail(SharedPreferences? prefs) =>
    prefs?.getString(rememberedEmailKey);

/// Keeps [email] for the next login, or forgets it when null.
Future<void> writeRememberedEmail(SharedPreferences? prefs, String? email) {
  if (prefs == null) return Future.value();
  return email == null
      ? prefs.remove(rememberedEmailKey)
      : prefs.setString(rememberedEmailKey, email);
}
