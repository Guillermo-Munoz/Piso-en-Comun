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

  @override
  String get flatsRoleOwner => 'Owner';

  @override
  String get flatsRoleEditor => 'Editor';

  @override
  String get flatsRoleReader => 'Reader';

  @override
  String get flatsMyFlatsTitle => 'My flats';

  @override
  String get flatsJoinWithCode => 'Join with a code';

  @override
  String get flatsNewFlat => 'New flat';

  @override
  String get flatsListRecovered => 'Back online: flats updated.';

  @override
  String get flatsEmpty =>
      'You are not part of any flat yet.\nCreate one, or join with the code a flatmate gives you.';

  @override
  String get flatsNoActive => 'You have no active flats.';

  @override
  String flatsArchivedCount(int count) {
    return 'Archived ($count)';
  }

  @override
  String get flatsAddPhoto => 'Add photo';

  @override
  String flatsCoverSemantics(String title) {
    return 'Cover photo of $title';
  }

  @override
  String get flatsFlatTitle => 'Flat';

  @override
  String get flatsFlatRecovered => 'Back online: flat updated.';

  @override
  String get flatsArchivedMessage => 'Flat archived.';

  @override
  String get flatsReactivatedMessage => 'Flat reactivated.';

  @override
  String get flatsArchiveConfirmTitle => 'Archive the flat?';

  @override
  String get flatsArchiveConfirmBody =>
      'Members can still view the schedule, the receipts and the balance, but nobody can make changes until you reactivate it.';

  @override
  String get flatsArchive => 'Archive';

  @override
  String get flatsEditDetails => 'Edit details';

  @override
  String get flatsReactivate => 'Reactivate flat';

  @override
  String get flatsArchiveFlat => 'Archive flat';

  @override
  String get flatsNewExpense => 'New expense';

  @override
  String get flatsArchivedBannerTitle => 'Flat archived';

  @override
  String get flatsArchivedBannerSubtitle => 'View only.';

  @override
  String get flatsViewClosing => 'View the period closing';

  @override
  String flatsYourRole(String role) {
    return 'Your role: $role';
  }

  @override
  String flatsMembersSemantics(int count) {
    return 'Members: $count';
  }

  @override
  String get flatsMembers => 'Members';

  @override
  String get flatsSeeAll => 'See all';

  @override
  String get flatsYou => 'You';

  @override
  String get flatsNoName => 'No name';

  @override
  String get flatsBalanceMustPay => 'You owe';

  @override
  String get flatsBalanceMustReceive => 'You are owed';

  @override
  String get flatsBalanceSettled => 'You are settled up';

  @override
  String get flatsYourBalance => 'Your balance';

  @override
  String flatsPaidAndShare(String paid, String share) {
    return 'You paid $paid · Your share is $share';
  }

  @override
  String flatsFlatTotal(String total) {
    return 'Flat total: $total';
  }

  @override
  String get flatsNothingScheduled => 'Nothing coming up on the schedule.';

  @override
  String get flatsSectionSchedule => 'Schedule';

  @override
  String get flatsSectionExpenses => 'Expenses';

  @override
  String get flatsSectionDocuments => 'Documents';

  @override
  String get flatsSectionIssues => 'Repairs';

  @override
  String flatsPendingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pending',
      one: '1 pending',
    );
    return '$_temp0';
  }

  @override
  String flatsFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String get flatsEditFlat => 'Edit flat';

  @override
  String get flatsTitleLabel => 'Name of the flat or period';

  @override
  String get flatsAddressLabel => 'Address';

  @override
  String get flatsStartDateLabel => 'Start date';

  @override
  String get flatsEndDateLabel => 'End date';

  @override
  String get flatsDescriptionLabel => 'Description (optional)';

  @override
  String get flatsSaveChanges => 'Save changes';

  @override
  String get flatsCreateFlat => 'Create flat';

  @override
  String get flatsRemoveCoverTitle => 'Remove the cover photo?';

  @override
  String get flatsRemoveCoverBody => 'No member will see it any more.';

  @override
  String get flatsRemove => 'Remove';

  @override
  String get flatsCoverPhoto => 'Cover photo';

  @override
  String get flatsSaving => 'Saving…';

  @override
  String get flatsUploadingPhoto => 'Uploading photo…';

  @override
  String get flatsCoverHint =>
      'It is saved right away and every member of the flat sees it.';

  @override
  String get flatsTitleRequired => 'Enter the name of the flat or period.';

  @override
  String get flatsAddressRequired => 'Enter the address.';

  @override
  String flatsAddressTooLong(int max) {
    return 'The address cannot be longer than $max characters.';
  }

  @override
  String get flatsStartDateRequired => 'Choose the start date.';

  @override
  String get flatsEndDateRequired => 'Choose the end date.';

  @override
  String flatsDescriptionTooLong(int max) {
    return 'The description cannot be longer than $max characters.';
  }

  @override
  String flatsRoleChanged(String name, String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'editor': '$name is now an editor.',
      'reader': '$name is now a reader.',
      'other': '$name is now the owner.',
    });
    return '$_temp0';
  }

  @override
  String flatsMemberIsMe(String name) {
    return '$name (you)';
  }

  @override
  String flatsChangeRoleOf(String name) {
    return 'Change $name\'s role';
  }

  @override
  String get flatsMakeEditor => 'Make editor';

  @override
  String get flatsMakeReader => 'Make reader';

  @override
  String get flatsInvite => 'Invite';

  @override
  String get flatsInvitations => 'Invitations';

  @override
  String get flatsNoInvitations => 'No invitations.';

  @override
  String flatsInvitationExpires(String date) {
    return 'expires on $date';
  }

  @override
  String get flatsRevoke => 'Revoke';

  @override
  String get invitationsStatusPending => 'Pending';

  @override
  String get invitationsStatusUsed => 'Accepted';

  @override
  String get invitationsStatusRevoked => 'Revoked';

  @override
  String get invitationsStatusExpired => 'Expired';

  @override
  String get invitationsCodeRequired => 'Enter the invitation code.';

  @override
  String get invitationsCodeInvalid =>
      'The code has 10 letters and numbers, like ABCDE-23456.';

  @override
  String get invitationsSomeoneJoined =>
      'Someone joined the flat with the QR code.';

  @override
  String get invitationsInviteTitle => 'Invite to the flat';

  @override
  String get invitationsByEmail => 'By email';

  @override
  String get invitationsQrTab => 'QR';

  @override
  String get invitationsEmailIntro =>
      'We send them a code that only works for their email and expires in 7 days.';

  @override
  String get invitationsQrIntro =>
      'To invite someone who is with you: scan the QR code with their phone. It works only once and expires in 1 minute.';

  @override
  String get invitationsEmailLabel => 'Invitee\'s email';

  @override
  String get invitationsRole => 'Role';

  @override
  String get invitationsEditorHint =>
      'They can create activities, expenses and documents, and edit their own.';

  @override
  String get invitationsReaderHint =>
      'They can view everything and be included in expenses, without changing anything.';

  @override
  String get invitationsCreate => 'Create invitation';

  @override
  String get invitationsGenerateQr => 'Generate QR code';

  @override
  String invitationsShareText(String email, String code, String date) {
    return 'I\'m inviting you to our flat on Piso en Común. Sign in with $email and use the code $code in “Join a flat”. It expires on $date.';
  }

  @override
  String get invitationsCreatedTitle => 'Invitation created';

  @override
  String invitationsShareCodeWith(String email) {
    return 'Share this code with $email:';
  }

  @override
  String invitationsCreatedNote(String email, String date) {
    return 'It can be used only once, only works for $email and expires on $date. It cannot be shown again: if it gets lost, create another invitation.';
  }

  @override
  String get invitationsEmailSending => 'Emailing the code…';

  @override
  String invitationsEmailSent(String email) {
    return 'We have sent the code to $email.';
  }

  @override
  String get invitationsEmailFailed =>
      'The email could not be sent: share the code yourself.';

  @override
  String get invitationsCopied => 'Invitation copied.';

  @override
  String get invitationsCopy => 'Copy invitation';

  @override
  String get invitationsInviteAnother => 'Invite someone else';

  @override
  String get invitationsQrTitle => 'QR invitation';

  @override
  String invitationsQrInstructions(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'editor': 'Ask the other person to scan it in “Join a flat”. They will join as an editor. It works only once.',
      'other': 'Ask the other person to scan it in “Join a flat”. They will join as a reader. It works only once.',
    });
    return '$_temp0';
  }

  @override
  String get invitationsQrExpired => 'The QR code has expired.';

  @override
  String get invitationsQrSemantics => 'Invitation QR code';

  @override
  String invitationsExpiresIn(String time) {
    return 'Expires in $time';
  }

  @override
  String get invitationsGenerateAnotherQr => 'Generate another QR code';

  @override
  String get invitationsBack => 'Back';

  @override
  String get invitationsNotInvitationQr =>
      'This QR code is not a Piso en Común invitation.';

  @override
  String get invitationsAlreadyMember => 'You were already part of this flat.';

  @override
  String get invitationsJoined => 'You have joined the flat.';

  @override
  String get invitationsJoinTitle => 'Join a flat';

  @override
  String get invitationsCodeTab => 'Code';

  @override
  String get invitationsCodeIntro =>
      'Enter the code the owner of the flat gave you. You must be signed in with the email it was sent to.';

  @override
  String get invitationsCodeLabel => 'Invitation code';

  @override
  String get invitationsJoin => 'Join';

  @override
  String get invitationsScanIntro =>
      'Point the camera at the QR code the owner of the flat shows you. It expires after a minute: if it has expired, ask them to generate another one.';

  @override
  String get invitationsCameraDenied =>
      'No permission to use the camera. Allow it in your phone\'s settings or type the code.';

  @override
  String get invitationsCameraFailed =>
      'The camera could not be opened. Type the code.';

  @override
  String get expensesCategoryBills => 'Bills';

  @override
  String get expensesCategoryCleaningSupplies => 'Cleaning supplies';

  @override
  String get expensesCategoryGroceries => 'Groceries';

  @override
  String get expensesCategoryRepairs => 'Small repairs';

  @override
  String get expensesCategoryOther => 'Other';

  @override
  String expensesBalanceMustReceive(String amount) {
    return 'Is owed $amount';
  }

  @override
  String expensesBalanceMustPay(String amount) {
    return 'Owes $amount';
  }

  @override
  String get expensesBalanceSettled => 'Settled up';

  @override
  String get expensesSplitMatches => 'The split matches the total.';

  @override
  String expensesSplitRemaining(String amount) {
    return '$amount still to split.';
  }

  @override
  String expensesSplitExceeds(String amount) {
    return '$amount too much: the split exceeds the total.';
  }

  @override
  String get expensesTitle => 'Expenses';

  @override
  String get expensesRecurringTitle => 'Recurring expenses';

  @override
  String get expensesTabSummary => 'Summary';

  @override
  String get expensesTabStats => 'Statistics';

  @override
  String get expensesNewExpense => 'New expense';

  @override
  String get expensesRecovered => 'Back online: expenses updated.';

  @override
  String get expensesPaidByAll => 'Paid by: everyone';

  @override
  String expensesPaidByMember(String name) {
    return 'Paid by: $name';
  }

  @override
  String get expensesEmpty => 'No expenses yet.';

  @override
  String get expensesEmptyFiltered => 'No expenses match these filters.';

  @override
  String expensesListSubtitle(String date, String name) {
    return '$date · Paid by $name';
  }

  @override
  String get expensesTotalSpent => 'Total spent';

  @override
  String expensesPaidAndShare(String paid, String share) {
    return 'Paid $paid · Share $share';
  }

  @override
  String get expensesBalanceExplanation =>
      'Balance = what they paid − their share. All the balances always add up to zero.';

  @override
  String get expensesEditExpense => 'Edit expense';

  @override
  String get expensesNotFound =>
      'This expense no longer exists or you no longer have access.';

  @override
  String get expensesAmountRequired => 'Enter the amount.';

  @override
  String expensesAmountInvalid(String example) {
    return 'Enter an amount like $example.';
  }

  @override
  String expensesAmountTooLarge(String max) {
    return 'The amount can\'t be more than $max.';
  }

  @override
  String get expensesSaved => 'Expense saved.';

  @override
  String get expensesConceptLabel => 'Description';

  @override
  String get expensesConceptRequired => 'Enter a description.';

  @override
  String get expensesAmountLabel => 'Amount (€)';

  @override
  String get expensesDateLabel => 'Date';

  @override
  String get expensesDateRequired => 'Choose the date.';

  @override
  String get expensesCategoryLabel => 'Category';

  @override
  String get expensesPaidByLabel => 'Paid by';

  @override
  String get expensesPaidByHint => 'Choose who paid';

  @override
  String get expensesPaidByRequired => 'Choose who paid.';

  @override
  String get expensesSplitEqual => 'Equally';

  @override
  String get expensesSplitCustom => 'Custom';

  @override
  String get expensesSplitEqualHint =>
      'Tick who takes part. Any leftover cents go to people in the order you tick them.';

  @override
  String get expensesSplitCustomHint =>
      'Enter each person\'s share. Leave anyone who doesn\'t take part empty.';

  @override
  String get expensesSaveExpense => 'Save expense';

  @override
  String get expensesDeleteTitle => 'Delete the expense?';

  @override
  String expensesDeleteBody(String title) {
    return '“$title” and its split will be removed and the balance will be recalculated.';
  }

  @override
  String get expensesDetailTitle => 'Expense';

  @override
  String expensesPaidByName(String name) {
    return 'Paid by $name';
  }

  @override
  String expensesRecordedBy(String name) {
    return 'Recorded by $name';
  }

  @override
  String get expensesSplitEqualTitle => 'Split equally';

  @override
  String get expensesSplitCustomTitle => 'Split by amounts';

  @override
  String get expensesEdit => 'Edit';

  @override
  String get expensesDeleteExpense => 'Delete expense';

  @override
  String get expensesStatsEmpty => 'No expenses to analyse yet.';

  @override
  String expensesStatsExpenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses',
      one: '1 expense',
    );
    return '$_temp0';
  }

  @override
  String expensesStatsMonthCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String expensesStatsCountSummary(String expenses, String months) {
    return '$expenses over $months';
  }

  @override
  String get expensesStatsByMonth => 'Spending per month';

  @override
  String get expensesStatsTapBar => 'Tap a bar to see the amount.';

  @override
  String get expensesStatsByCategory => 'By category';

  @override
  String get expensesStatsWhoPaid => 'Who paid';

  @override
  String get expensesFormerMember => 'Former member';

  @override
  String expensesChartAxisAmount(String amount) {
    return '€$amount';
  }

  @override
  String get expensesDeleteTemplateTitle => 'Delete the template?';

  @override
  String expensesDeleteTemplateBody(String title) {
    return '“$title” will no longer be generated every month. Expenses already generated are kept.';
  }

  @override
  String get expensesTemplateDeleted => 'Template deleted.';

  @override
  String get expensesNewTemplate => 'New template';

  @override
  String get expensesRecurringEmpty => 'No recurring expenses yet.';

  @override
  String get expensesGenerateMonth => 'Generate this month\'s expenses';

  @override
  String expensesTemplateSubtitle(String day, String name) {
    return 'Day $day of every month · Paid by $name';
  }

  @override
  String get expensesDeleteTemplate => 'Delete template';

  @override
  String get expensesEditTemplate => 'Edit template';

  @override
  String get expensesTemplateNotFound =>
      'This template no longer exists or you no longer have access.';

  @override
  String get expensesTemplateSaved => 'Template saved.';

  @override
  String get expensesDayOfMonthLabel => 'Day of the month';

  @override
  String get expensesDayOfMonthHint => 'Choose the day';

  @override
  String get expensesDayOfMonthHelper =>
      'From 1 to 28, so it exists in every month.';

  @override
  String expensesDayOption(String day) {
    return 'Day $day';
  }

  @override
  String get expensesDayOfMonthRequired => 'Choose the day of the month.';

  @override
  String get expensesPayerHint => 'Choose who pays';

  @override
  String get expensesPayerRequired => 'Choose who pays.';

  @override
  String get expensesSaveTemplate => 'Save template';

  @override
  String expensesGeneratedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses generated.',
      one: '1 expense generated.',
      zero: 'They had already been generated.',
    );
    return '$_temp0';
  }

  @override
  String get expensesPreviousMonth => 'Previous month';

  @override
  String get expensesNextMonth => 'Next month';

  @override
  String get expensesGenerateIntro =>
      'Check each expense and adjust this month\'s amount if needed. The template\'s amount doesn\'t change.';

  @override
  String get expensesGenerate => 'Generate expenses';

  @override
  String get expensesAlreadyGenerated => 'Already generated this month';

  @override
  String expensesPlanItemSubtitle(String name, String date) {
    return 'Paid by $name · $date';
  }

  @override
  String get expensesMonthAmountLabel => 'This month\'s amount';

  @override
  String expensesTemplateAmount(String amount) {
    return 'In the template: $amount';
  }

  @override
  String get expensesClosingTitle => 'Period closing';

  @override
  String get expensesClosingUnavailable =>
      'The closing will be available once the flat is archived.';

  @override
  String expensesClosedOn(String date) {
    return 'Closed on $date';
  }

  @override
  String expensesRecordedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses recorded',
      one: '1 expense recorded',
    );
    return '$_temp0';
  }

  @override
  String get expensesNobodyOwes =>
      'Nobody owes anything: the flat is settled up.';

  @override
  String expensesTransfer(String from, String amount, String to) {
    return '$from pays $amount to $to';
  }

  @override
  String expensesBalancesCheck(String sum) {
    return 'The balances add up to $sum: everything adds up to the cent.';
  }

  @override
  String get expensesFinalBalances => 'Final balances';

  @override
  String get expensesToSettleUp => 'To settle up';

  @override
  String get expensesTablePerson => 'Person';

  @override
  String get expensesTablePaid => 'Paid';

  @override
  String get expensesTableShare => 'Share';

  @override
  String get expensesTableBalance => 'Balance';

  @override
  String get expensesClosingFilePrefix => 'closing';

  @override
  String get expensesSharePdf => 'Share as PDF';

  @override
  String get expensesSharePdfFailed =>
      'The PDF couldn\'t be shared. Please try again.';

  @override
  String get agendaTitle => 'Agenda';

  @override
  String get agendaPickDay => 'Pick a day';

  @override
  String get agendaNewActivity => 'New activity';

  @override
  String get agendaEditActivity => 'Edit activity';

  @override
  String get agendaShowAllDays => 'Show all days';

  @override
  String get agendaEmpty => 'There are no activities in the agenda yet.';

  @override
  String agendaEmptyCategory(String category) {
    return 'No activities in $category.';
  }

  @override
  String agendaEmptyDay(String day) {
    return 'No activities on $day.';
  }

  @override
  String agendaEmptyCategoryDay(String category, String day) {
    return 'No activities in $category on $day.';
  }

  @override
  String get agendaRecovered => 'Connection restored: agenda updated.';

  @override
  String get agendaCanEdit => 'You can edit it';

  @override
  String agendaArea(String area) {
    return 'Area: $area';
  }

  @override
  String get agendaEdit => 'Edit';

  @override
  String get agendaActivityNotFound =>
      'This activity no longer exists or you don\'t have access to it.';

  @override
  String get agendaDeleteTitle => 'Delete the activity?';

  @override
  String agendaDeleteMessage(String title) {
    return '“$title” will be removed from the agenda.';
  }

  @override
  String get agendaFieldTitle => 'Title';

  @override
  String get agendaFieldCategory => 'Category';

  @override
  String get agendaChooseCategory => 'Choose a category.';

  @override
  String get agendaFieldDay => 'Day';

  @override
  String get agendaFieldStart => 'Start time';

  @override
  String get agendaFieldEnd => 'End time (optional)';

  @override
  String get agendaFieldArea => 'Area of the flat (optional)';

  @override
  String get agendaFieldAreaHint => 'For example, kitchen or bathroom';

  @override
  String get agendaFieldNotes => 'Notes (optional)';

  @override
  String get agendaSaveChanges => 'Save changes';

  @override
  String get agendaCreateActivity => 'Create activity';

  @override
  String get agendaDeleteActivity => 'Delete activity';

  @override
  String agendaClearField(String label) {
    return 'Clear $label';
  }

  @override
  String get agendaCategoryCleaning => 'Cleaning';

  @override
  String get agendaCategoryShopping => 'Shopping';

  @override
  String get agendaCategoryTechnician => 'Technician';

  @override
  String get agendaCategoryMeetings => 'Meetings';

  @override
  String get agendaCategoryCleaningLong => 'Cleaning shifts';

  @override
  String get agendaCategoryShoppingLong => 'Shared shopping';

  @override
  String get agendaCategoryTechnicianLong => 'Technician visits';

  @override
  String get agendaToday => 'Today';

  @override
  String get agendaTomorrow => 'Tomorrow';

  @override
  String get agendaTitleRequired => 'Enter a title.';

  @override
  String agendaTitleTooLong(int max) {
    return 'The title cannot be longer than $max characters.';
  }

  @override
  String get agendaDayRequired => 'Choose the day.';

  @override
  String agendaDayOutsidePeriod(String start, String end) {
    return 'The day must be between $start and $end.';
  }

  @override
  String get agendaStartRequired => 'Choose the start time.';

  @override
  String get agendaEndBeforeStart =>
      'The end time must be after the start time.';

  @override
  String agendaAreaTooLong(int max) {
    return 'The area cannot be longer than $max characters.';
  }

  @override
  String agendaNotesTooLong(int max) {
    return 'The notes cannot be longer than $max characters.';
  }

  @override
  String get documentsTitle => 'Documents';

  @override
  String get documentsUpload => 'Upload document';

  @override
  String get documentsEmpty => 'There are no documents yet.';

  @override
  String get documentsImage => 'Image';

  @override
  String get documentsPdf => 'PDF';

  @override
  String documentsDeleteTooltip(String title) {
    return 'Delete $title';
  }

  @override
  String get documentsRecovered => 'Connection restored: documents updated.';

  @override
  String get documentsDeleteTitle => 'Delete the document?';

  @override
  String documentsDeleteMessage(String title) {
    return '“$title” will no longer be available.';
  }

  @override
  String get documentsUploaded => 'Document uploaded.';

  @override
  String get documentsFileEmpty => 'The file is empty.';

  @override
  String get documentsUploadIntro =>
      'Contracts, receipts, inventories or photos: PDF, JPEG or PNG up to 10 MB. Only the flat\'s members will be able to open it.';

  @override
  String get documentsPickFile => 'Choose a file';

  @override
  String get documentsPickOtherFile => 'Choose another file';

  @override
  String get documentsVisibleTitle => 'Display title';

  @override
  String get documentsSaving => 'Saving…';

  @override
  String documentsUploading(int percent) {
    return 'Uploading… $percent%';
  }

  @override
  String get documentsUploadButton => 'Upload';

  @override
  String get documentsTitleRequired => 'Enter a title.';

  @override
  String documentsTitleTooLong(int max) {
    return 'The title cannot be longer than $max characters.';
  }

  @override
  String get issuesTitle => 'Breakdowns';

  @override
  String get issuesReport => 'Report a breakdown';

  @override
  String get issuesEmpty => 'No breakdowns have been reported.';

  @override
  String get issuesStatusPending => 'Pending';

  @override
  String get issuesStatusFixed => 'Fixed';

  @override
  String get issuesDetailTitle => 'Breakdown';

  @override
  String get issuesNotFound =>
      'This breakdown no longer exists or you don\'t have access to it.';

  @override
  String get issuesDeleteTitle => 'Delete the breakdown?';

  @override
  String issuesDeleteMessage(String title) {
    return '“$title” and its photo will no longer be available.';
  }

  @override
  String issuesPhotoOf(String title) {
    return 'Photo of $title';
  }

  @override
  String issuesReportedBy(String name, String date) {
    return 'Reported by $name on $date';
  }

  @override
  String issuesFixedOn(String date, String name) {
    return 'Fixed on $date by $name';
  }

  @override
  String get issuesMarkPending => 'Back to pending';

  @override
  String get issuesMarkFixed => 'Mark as fixed';

  @override
  String get issuesScheduleTechnician => 'Schedule a technician visit';

  @override
  String get issuesReported => 'Breakdown reported.';

  @override
  String get issuesFormIntro =>
      'Say what broke so the rest of the flat knows. A photo helps explain it, for example to the technician.';

  @override
  String get issuesFieldTitle => 'What broke';

  @override
  String get issuesFieldTitleHint => 'For example, the kitchen tap';

  @override
  String get issuesFieldDescription => 'Description (optional)';

  @override
  String get issuesAddPhoto => 'Add a photo';

  @override
  String get issuesPhotoSemantics => 'Photo of the breakdown';

  @override
  String get issuesChangePhoto => 'Change photo';

  @override
  String get issuesRemovePhoto => 'Remove photo';

  @override
  String get issuesSaving => 'Saving…';

  @override
  String issuesUploadingPhoto(int percent) {
    return 'Uploading the photo… $percent%';
  }

  @override
  String get issuesSend => 'Send report';

  @override
  String get issuesTitleRequired => 'Say what broke.';

  @override
  String issuesTitleTooLong(int max) {
    return 'The title cannot be longer than $max characters.';
  }

  @override
  String issuesDescriptionTooLong(int max) {
    return 'The description cannot be longer than $max characters.';
  }

  @override
  String get adminSignInTitle => 'Admin sign-in';

  @override
  String get adminNotAdmin => 'This is not an admin account.';

  @override
  String get adminSectionOverview => 'Overview';

  @override
  String get adminSectionUsers => 'Users';

  @override
  String get adminSectionFlats => 'Flats';

  @override
  String get adminSectionInvoices => 'Invoices';

  @override
  String get adminSectionActivity => 'Activity';

  @override
  String get adminRefresh => 'Refresh';

  @override
  String get adminSubtitle => 'Administration';

  @override
  String adminTrendUp(int percent) {
    return '+$percent%';
  }

  @override
  String adminTrendDown(int percent) {
    return '−$percent%';
  }

  @override
  String adminSignupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sign-ups',
      one: '1 sign-up',
    );
    return '$_temp0';
  }

  @override
  String adminChartEuroAxis(int euros) {
    return '€$euros';
  }

  @override
  String get adminChartSignups => 'Sign-ups per month';

  @override
  String get adminChartExpenses => 'Expenses per month';

  @override
  String get adminChartLast12Months => 'Last 12 months';

  @override
  String adminKpiNewUsers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new in 30 days',
    );
    return '$_temp0';
  }

  @override
  String adminKpiFlatsActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active',
    );
    return '$_temp0';
  }

  @override
  String adminKpiFlatsUpcoming(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count upcoming',
    );
    return '$_temp0';
  }

  @override
  String adminKpiFlatsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archived',
    );
    return '$_temp0';
  }

  @override
  String get adminKpiExpensesMonth => 'Expenses this month';

  @override
  String get adminKpiNoExpensesLastMonth => 'No expenses last month';

  @override
  String adminKpiVsLastMonth(String trend) {
    return '$trend vs. last month';
  }

  @override
  String get adminKpiOpenIssues => 'Open breakdowns';

  @override
  String adminKpiExpensesTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses recorded in total',
      one: '1 expense recorded in total',
    );
    return '$_temp0';
  }

  @override
  String get adminKpiBlocked => 'Blocked accounts';

  @override
  String get adminKpiNobodyBlocked => 'Nobody blocked';

  @override
  String get adminKpiBlockedDetail => 'No access until you unblock them';

  @override
  String get adminRecentActivity => 'Recent activity';

  @override
  String get adminViewAll => 'View all';

  @override
  String get adminNoModeration => 'No moderation actions yet.';

  @override
  String get adminActivityLoadFailed => 'The activity could not be loaded.';

  @override
  String adminAuditBlockUser(String name) {
    return 'Blocked $name';
  }

  @override
  String adminAuditUnblockUser(String name) {
    return 'Unblocked $name';
  }

  @override
  String adminAuditDeleteUser(String name) {
    return 'Deleted $name\'s account';
  }

  @override
  String adminAuditArchiveFlat(String name) {
    return 'Archived “$name”';
  }

  @override
  String adminAuditReopenFlat(String name) {
    return 'Reopened “$name”';
  }

  @override
  String adminAuditDeleteFlat(String name) {
    return 'Deleted “$name”';
  }

  @override
  String get adminDeletedAccount => 'Deleted account';

  @override
  String adminFilterAll(int count) {
    return 'All ($count)';
  }

  @override
  String adminFilterActive(int count) {
    return 'Active ($count)';
  }

  @override
  String adminFilterBlocked(int count) {
    return 'Blocked ($count)';
  }

  @override
  String adminFilterUpcoming(int count) {
    return 'Upcoming ($count)';
  }

  @override
  String adminFilterArchived(int count) {
    return 'Archived ($count)';
  }

  @override
  String get adminUsersSearch => 'Search by name or email';

  @override
  String get adminUsersNoMatch => 'No users match.';

  @override
  String adminBlockTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get adminBlockBody =>
      'They won\'t be able to sign in or open their flats until you unblock them. Their data is kept.';

  @override
  String get adminBlock => 'Block';

  @override
  String get adminUnblock => 'Unblock';

  @override
  String adminDeleteUserTitle(String name) {
    return 'Delete $name\'s account?';
  }

  @override
  String get adminDeleteUserBody =>
      'They won\'t be able to sign in again. Flats they share stay with their flatmates and keep their expenses; flats where they are alone are deleted. This cannot be undone.';

  @override
  String get adminDeleteAccount => 'Delete account';

  @override
  String get adminStatusAdmin => 'Admin';

  @override
  String get adminStatusBlocked => 'Blocked';

  @override
  String get adminStatusActive => 'Active';

  @override
  String get adminStatusUpcoming => 'Upcoming';

  @override
  String get adminStatusArchived => 'Archived';

  @override
  String adminFlatCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flats',
      one: '1 flat',
    );
    return '$_temp0';
  }

  @override
  String adminMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get adminColumnName => 'Name';

  @override
  String get adminColumnJoined => 'Joined';

  @override
  String get adminColumnLastSignIn => 'Last sign-in';

  @override
  String get adminColumnStatus => 'Status';

  @override
  String get adminColumnFlat => 'Flat';

  @override
  String get adminColumnOwner => 'Owner';

  @override
  String get adminColumnMembers => 'Members';

  @override
  String get adminColumnExpenses => 'Expenses';

  @override
  String get adminColumnAmount => 'Amount';

  @override
  String get adminColumnPeriod => 'Period';

  @override
  String get adminNever => 'Never';

  @override
  String get adminFlatsSearch => 'Search by flat or owner';

  @override
  String get adminFlatsNoMatch => 'No flats match.';

  @override
  String adminDeleteFlatTitle(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get adminDeleteFlatBody =>
      'The flat, its members, expenses, schedule, breakdowns and documents are deleted. This cannot be undone.';

  @override
  String get adminActions => 'Actions';

  @override
  String get adminReopen => 'Reopen';

  @override
  String get adminArchive => 'Archive';

  @override
  String get adminNoOwner => 'No owner';

  @override
  String adminInvoiceEmailed(String status) {
    return '$status · emailed';
  }

  @override
  String get adminInvoicesSearch => 'Search by number, name or email';

  @override
  String adminInvoicesSummary(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
      one: '1 invoice',
    );
    return '$_temp0 · $amount collected. Issued invoices cannot be deleted.';
  }

  @override
  String get adminNoInvoices => 'There are no invoices.';

  @override
  String get invoicesTitle => 'My invoices';

  @override
  String get invoicesIntro =>
      'We email you each invoice when it is paid. Here are all of them.';

  @override
  String get invoicesEmpty =>
      'You don\'t have any invoices yet. They will appear here when you pay for the Premium subscription.';

  @override
  String invoicesInvoiceNumber(String number) {
    return 'Invoice $number';
  }

  @override
  String get invoicesDownloadPdf => 'Download PDF';

  @override
  String get invoicesStatusOpen => 'Pending';

  @override
  String get invoicesStatusPaid => 'Paid';

  @override
  String get invoicesStatusVoid => 'Void';

  @override
  String get invoicesStatusUncollectible => 'Uncollectible';

  @override
  String get subscriptionTrialTitle => 'Try the extras for free';

  @override
  String get subscriptionTrialBody =>
      'The extras, such as closing the period, are free for 30 days. After that they cost €1 a month and you can cancel whenever you like.';

  @override
  String get subscriptionTrialAction => 'Start the free trial';

  @override
  String get subscriptionPausedTitle => 'The subscription is paused';

  @override
  String get subscriptionPausedBody =>
      'Resume it on Stripe to use the extras again.';

  @override
  String get subscriptionPausedAction => 'Manage the subscription';

  @override
  String get subscriptionPaymentFailedTitle =>
      'The subscription could not be charged';

  @override
  String get subscriptionPaymentFailedBody =>
      'Update your card to use the extras again.';

  @override
  String get subscriptionPaymentFailedAction => 'Update the card';

  @override
  String get subscriptionTrialEndedTitle => 'Your trial has ended';

  @override
  String get subscriptionEndedTitle => 'Your subscription has ended';

  @override
  String get subscriptionSubscribeBody =>
      'Subscribe for €1 a month to keep using the extras. You can cancel whenever you like.';

  @override
  String get subscriptionSubscribeAction => 'Subscribe for €1 a month';

  @override
  String get subscriptionSummaryNone => 'No subscription';

  @override
  String get subscriptionSummaryInactive => 'Inactive';

  @override
  String subscriptionSummaryTrial(String date) {
    return 'Free trial until $date';
  }

  @override
  String subscriptionSummaryRenews(String date) {
    return 'Active · €1 a month, renews on $date';
  }

  @override
  String get subscriptionSummaryActive => 'Active';

  @override
  String get subscriptionAlreadySubscribed =>
      'You already have a subscription.';

  @override
  String get subscriptionStripeNote =>
      'Payment is made on Stripe, in test mode.';

  @override
  String get subscriptionTileTitle => 'Extras';

  @override
  String get subscriptionTryFree => 'Try it free';

  @override
  String get subscriptionSubscribe => 'Subscribe';

  @override
  String get subscriptionManage => 'Manage';

  @override
  String get extrasPlanTitle => 'What the Extras include';

  @override
  String get extrasPlanIncluded => 'Included';

  @override
  String get extrasPlanClosingTitle => 'Period closing';

  @override
  String get extrasPlanClosingBody =>
      'Final balances, who pays whom and a PDF summary when a flat is archived.';

  @override
  String get extrasPlanComingSoon => 'Coming soon';

  @override
  String get extrasPlanReceiptsTitle => 'Scan receipts';

  @override
  String get extrasPlanReceiptsBody =>
      'Take a photo of the receipt and the expense fills itself in: amount, date and category.';

  @override
  String get extrasPlanRemindersTitle => 'Reminders';

  @override
  String get extrasPlanRemindersBody =>
      'Alerts for cleaning shifts, incoming bills and what you owe your flatmates.';

  @override
  String get extrasPlanSettleTitle => 'Settle debts';

  @override
  String get extrasPlanSettleBody =>
      'Record what you have already paid, for example by bank transfer, and the balance updates with its history.';

  @override
  String get extrasPlanPerFlatTitle => 'One payment per flat';

  @override
  String get extrasPlanPerFlatBody =>
      'One person pays and the whole flat enjoys the Extras.';

  @override
  String get expensesCsvExport => 'Export CSV';

  @override
  String get expensesCsvSaved => 'CSV saved.';

  @override
  String get expensesCsvFailed => 'The CSV could not be saved.';

  @override
  String get expensesCsvFilePrefix => 'expenses';

  @override
  String get expensesCsvBalancesTitle => 'Balance summary';

  @override
  String get expensesCsvDate => 'Date';

  @override
  String get expensesCsvConcept => 'Concept';

  @override
  String get expensesCsvCategory => 'Category';

  @override
  String get expensesCsvAmount => 'Amount (€)';

  @override
  String get expensesCsvPaidBy => 'Paid by';

  @override
  String get expensesCsvSplit => 'Split';

  @override
  String get expensesCsvParticipants => 'Participants';

  @override
  String get expensesCsvMember => 'Member';

  @override
  String get expensesCsvPaid => 'Paid (€)';

  @override
  String get expensesCsvShare => 'Share (€)';

  @override
  String get expensesCsvBalance => 'Balance (€)';

  @override
  String get expensesCsvStatus => 'Status';

  @override
  String get expensesCsvMustReceive => 'Is owed';

  @override
  String get expensesCsvMustPay => 'Owes';

  @override
  String get expensesCsvTotal => 'Total';
}
