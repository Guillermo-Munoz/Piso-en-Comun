import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/app/router.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';

void main() {
  const signedIn = SignedIn(AppUser(id: 'u1', email: 'paula@test.local'));
  const signedOut = SignedOut();
  const expired = SignedOut(reason: SessionEndReason.expired);

  test('a valid session opening the app lands on "Mis pisos"', () {
    expect(authRedirect(signedIn, Uri.parse('/login')), '/flats');
    expect(authRedirect(signedIn, Uri.parse('/register')), '/flats');
    expect(authRedirect(signedIn, Uri.parse('/welcome')), '/flats');
  });

  test('a signed in user stays on private screens', () {
    expect(authRedirect(signedIn, Uri.parse('/flats')), isNull);
    expect(authRedirect(signedIn, Uri.parse('/profile')), isNull);
  });

  test(
    'password recovery is not interrupted when the code signs the user in',
    () {
      expect(authRedirect(signedIn, Uri.parse('/forgot-password')), isNull);
    },
  );

  test('without a session every private screen goes to the welcome screen', () {
    expect(authRedirect(signedOut, Uri.parse('/flats')), '/welcome');
    expect(authRedirect(signedOut, Uri.parse('/profile')), '/welcome');
  });

  test('an expired session tells the login screen why', () {
    expect(authRedirect(expired, Uri.parse('/flats')), '/login?expired=1');
  });

  test('public screens stay reachable without a session', () {
    for (final path in [
      '/welcome',
      '/login',
      '/register',
      '/forgot-password',
    ]) {
      expect(authRedirect(signedOut, Uri.parse(path)), isNull, reason: path);
    }
  });

  test('the admin route is reachable without a session', () {
    expect(authRedirect(signedOut, Uri.parse(adminPath)), isNull);
  });

  test('the admin account only reaches the dashboard', () {
    for (final path in [
      '/flats',
      '/flats/new',
      '/join',
      '/profile',
      '/login',
    ]) {
      expect(
        authRedirect(signedIn, Uri.parse(path), isAdmin: true),
        adminPath,
        reason: path,
      );
    }
    expect(authRedirect(signedIn, Uri.parse(adminPath), isAdmin: true), isNull);
    expect(
      authRedirect(signedIn, Uri.parse('/forgot-password'), isAdmin: true),
      isNull,
      reason: 'the recovery code signs the admin in before the new password',
    );
  });

  test(
    'an ordinary account keeps its screens and may open the admin route',
    () {
      expect(
        authRedirect(signedIn, Uri.parse('/flats'), isAdmin: false),
        isNull,
      );
      expect(
        authRedirect(signedIn, Uri.parse(adminPath), isAdmin: false),
        isNull,
      );
    },
  );
}
