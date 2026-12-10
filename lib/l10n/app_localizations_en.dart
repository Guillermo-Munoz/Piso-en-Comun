// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get languageTitle => 'Language';

  @override
  String get appAppearanceTitle => 'Appearance';

  @override
  String get appAppearanceMode => 'Mode';

  @override
  String get appAppearanceLight => 'Light';

  @override
  String get appAppearanceDark => 'Dark';

  @override
  String get appAppearanceSystem => 'System';

  @override
  String get appAppearancePalette => 'Palette';

  @override
  String appPaletteSemantics(String name) {
    return '$name palette';
  }

  @override
  String get appPaletteAurora => 'Aurora';

  @override
  String get appPaletteOcean => 'Ocean';

  @override
  String get appPaletteEmber => 'Ember';

  @override
  String get appPaletteJade => 'Jade';

  @override
  String get coreRetry => 'Retry';

  @override
  String get coreCancel => 'Cancel';

  @override
  String get coreDelete => 'Delete';

  @override
  String get coreSignInAgain => 'Sign in again';

  @override
  String coreRefreshFailed(String message) {
    return 'The latest changes couldn\'t be loaded. $message';
  }

  @override
  String get corePhotoTake => 'Take a photo';

  @override
  String get corePhotoFromGallery => 'Choose from gallery';

  @override
  String get corePhotoLoadFailed => 'The photo couldn\'t be loaded';

  @override
  String get corePasswordShow => 'Show password';

  @override
  String get corePasswordHide => 'Hide password';

  @override
  String get coreErrorSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get coreErrorNotFound =>
      'It doesn\'t exist or you no longer have access.';

  @override
  String get coreErrorNoConnection =>
      'No connection. Check your network and try again.';

  @override
  String get coreErrorFileTooLarge => 'The file is larger than 10 MB.';

  @override
  String get coreErrorFileType => 'Only PDF, JPEG or PNG files are allowed.';

  @override
  String get coreErrorFileFailed =>
      'The file operation couldn\'t be completed. Please try again.';

  @override
  String get coreErrorInvalidData =>
      'Some data breaks the rules, for example a text that is too long. Check it and try again.';

  @override
  String get coreErrorNoPermission =>
      'You don\'t have permission to make this change.';

  @override
  String get coreErrorNotSaved =>
      'It couldn\'t be saved: you may no longer have permission, or the flat may have been archived. Reload the screen.';

  @override
  String get coreErrorUnknown => 'Something went wrong. Please try again.';

  @override
  String get coreErrorNotAppAdmin =>
      'This action is only for the app\'s administrators.';

  @override
  String get coreErrorCannotBlockSelf => 'You can\'t block your own account.';

  @override
  String get coreErrorCannotBlockAdmin =>
      'Another administrator account can\'t be blocked.';

  @override
  String get coreErrorCannotDeleteSelf =>
      'You can\'t delete your own account from here.';

  @override
  String get coreErrorCannotDeleteAdmin =>
      'Another administrator account can\'t be deleted.';

  @override
  String get coreErrorUserNotFound => 'That account no longer exists.';

  @override
  String get coreErrorFlatNotFound => 'That flat no longer exists.';

  @override
  String get coreErrorFlatArchived =>
      'The flat is archived: it can only be viewed.';

  @override
  String get coreErrorInvalidDates =>
      'The end date can\'t be earlier than the start date.';

  @override
  String get coreErrorInvitationNotFound =>
      'The code isn\'t valid. Check it or ask for a new one.';

  @override
  String get coreErrorInvitationWrongAccount =>
      'This invitation is for another account. Sign in with the email it was sent to.';

  @override
  String get coreErrorInvitationUsed =>
      'This invitation has already been used.';

  @override
  String get coreErrorInvitationRevoked =>
      'The owner has revoked this invitation.';

  @override
  String get coreErrorInvitationExpired =>
      'This invitation has expired. Ask the flat\'s owner for a new one.';

  @override
  String get coreErrorAlreadyMember =>
      'That person is already a member of the flat.';

  @override
  String get coreErrorEmailNotConfirmed =>
      'Confirm your email with the link we sent you before joining a flat.';

  @override
  String get coreErrorInvalidEmail => 'That email isn\'t valid.';

  @override
  String get coreErrorInvalidRole =>
      'You can only invite someone as an editor or a viewer.';

  @override
  String get coreErrorMemberNotFound => 'That member is no longer in the flat.';

  @override
  String get coreErrorActivityOutsidePeriod =>
      'That day is outside the flat\'s period.';

  @override
  String get coreErrorInvalidAmount => 'The amount must be greater than zero.';

  @override
  String get coreErrorSplitEmpty => 'Choose at least one person for the split.';

  @override
  String get coreErrorSplitDuplicate => 'A person appears twice in the split.';

  @override
  String get coreErrorSplitNegative =>
      'No amount in the split can be negative.';

  @override
  String get coreErrorSplitSumMismatch =>
      'The split doesn\'t add up to the expense total.';

  @override
  String get coreErrorPayerNotMember =>
      'The person who paid is no longer a member of the flat.';

  @override
  String get coreErrorParticipantNotMember =>
      'Someone in the split is no longer a member of the flat.';

  @override
  String get coreErrorNotExpenseAuthor =>
      'You can only change the expenses you recorded.';

  @override
  String get coreErrorExpenseNotFound => 'This expense no longer exists.';

  @override
  String get coreErrorExpenseIdTaken =>
      'That expense already exists. Reload the screen and check the list.';

  @override
  String get coreErrorInvalidDayOfMonth =>
      'Choose a day of the month between 1 and 28.';

  @override
  String get coreErrorInvalidMonth => 'The chosen month isn\'t valid.';

  @override
  String get coreErrorItemsEmpty => 'Tick at least one expense to generate.';

  @override
  String get coreErrorTemplateNotFound => 'This template no longer exists.';

  @override
  String get coreErrorDocumentFileMissing =>
      'The file wasn\'t fully uploaded. Please try again.';

  @override
  String get coreErrorDocumentNotFound => 'This document no longer exists.';

  @override
  String get coreErrorPhotoUploadFailed =>
      'The photo wasn\'t uploaded properly. Please try again.';

  @override
  String get coreErrorNotDocumentAuthor =>
      'You can only delete the documents you uploaded.';

  @override
  String get coreErrorIssuePhotoMissing =>
      'The photo wasn\'t fully uploaded. Please try again.';

  @override
  String get coreErrorIssueNotFound => 'This issue no longer exists.';

  @override
  String get coreErrorNotIssueAuthor =>
      'You can only delete the issues you reported.';

  @override
  String get coreErrorFlatDatesExcludeActivities =>
      'Some activities fall outside the new dates. Move or delete them before changing the period.';

  @override
  String get authTagline =>
      'The flat\'s schedule, expenses and documents, all in one place.';

  @override
  String get authWelcomeStart => 'Get started';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authLoginTitle => 'Sign in';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authRememberMe => 'Remember me';

  @override
  String get authRememberMeHint =>
      'Keeps your email on this phone and lets Android save the password in its password manager.';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authForgotPassword => 'Forgot your password?';

  @override
  String get authCreateAccountLink => 'Create an account';

  @override
  String get authRegisterTitle => 'Create account';

  @override
  String get authCheckEmailTitle => 'Check your email';

  @override
  String authConfirmationSent(String email) {
    return 'We\'ve sent a link to $email to confirm your account. Then sign in.';
  }

  @override
  String get authGoToLogin => 'Go to sign in';

  @override
  String get authDisplayNameLabel => 'Display name';

  @override
  String get authDisplayNameHelper =>
      'This is the name your flatmates will see.';

  @override
  String authPasswordHelper(int min) {
    return 'At least $min characters.';
  }

  @override
  String get authRepeatPassword => 'Repeat the password';

  @override
  String get authRecoverTitle => 'Reset password';

  @override
  String get authRecoverIntro =>
      'We\'ll email you a code so you can choose a new password.';

  @override
  String get authSendCode => 'Send code';

  @override
  String get authNewPasswordTitle => 'New password';

  @override
  String authCodeSentTo(String email) {
    return 'We\'ve sent a code to $email.';
  }

  @override
  String get authCodeLabel => 'Code from the email';

  @override
  String get authNewPasswordLabel => 'New password';

  @override
  String get authChangePassword => 'Change password';

  @override
  String get authResendCode => 'Didn\'t get it? Send it again';

  @override
  String get authPasswordUpdated => 'Password updated.';

  @override
  String get authEmailRequired => 'Enter your email.';

  @override
  String get authEmailInvalid => 'Enter a valid email.';

  @override
  String get authPasswordRequired => 'Enter your password.';

  @override
  String get authNewPasswordRequired => 'Enter a password.';

  @override
  String authPasswordTooShort(int min) {
    return 'The password must be at least $min characters long.';
  }

  @override
  String get authPasswordsMismatch => 'The passwords don\'t match.';

  @override
  String get authNameRequired => 'Enter your name.';

  @override
  String authNameTooLong(int max) {
    return 'The name can\'t be longer than $max characters.';
  }

  @override
  String get authCodeRequired => 'Enter the code from the email.';

  @override
  String get authCodeInvalid =>
      'Check the code: it has between 6 and 10 digits.';

  @override
  String get authFailureInvalidCredentials =>
      'The email or password is incorrect.';

  @override
  String get authFailureEmailNotConfirmed =>
      'Confirm your email with the link we sent you before signing in.';

  @override
  String get authFailureEmailAlreadyRegistered =>
      'An account with that email already exists. Sign in or reset your password.';

  @override
  String get authFailureWeakPassword =>
      'The password is too weak. Try a longer one.';

  @override
  String get authFailureSamePassword =>
      'The new password must be different from the old one.';

  @override
  String get authFailureInvalidOrExpiredCode =>
      'The code isn\'t valid or has expired. Ask for a new one.';

  @override
  String get authFailureAccountBlocked =>
      'Your account is blocked. Contact the app\'s administrators if you think this is a mistake.';

  @override
  String get authFailureRateLimited =>
      'Too many attempts in a row. Wait a few minutes and try again.';

  @override
  String get authFailureGoogleFailed =>
      'Signing in with Google failed. Try again or sign in with your email.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileNameSaved => 'Name saved.';

  @override
  String get profileSaveName => 'Save name';

  @override
  String get profileInvoices => 'My invoices';

  @override
  String get profileSignOut => 'Sign out';

  @override
  String get profileDeleteAccount => 'Delete account';

  @override
  String get profilePhotoChanged => 'Photo changed.';

  @override
  String get profilePhotoRemoved => 'Photo removed.';

  @override
  String get profileChangePhoto => 'Change photo';

  @override
  String get profileRemovePhoto => 'Remove photo';

  @override
  String get profilePhotoVisibility => 'Only your flatmates can see it.';

  @override
  String get profileDeleteTitle => 'Delete your account?';

  @override
  String get profileDeleteBody =>
      'Your email, password, name and photo will be erased.\n\nFlats where you are the only member will be deleted with all their content.\n\nIn shared flats, your expenses, activities and documents stay so your flatmates\' balances don\'t change, and you\'ll appear as “Deleted account”. If you are the owner, the role passes to another member.\n\nThis action can\'t be undone.';
}
