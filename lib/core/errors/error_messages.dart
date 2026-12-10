import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../l10n/l10n.dart';
import 'app_exceptions.dart';
import 'session_errors.dart';

/// Shown when the session can no longer be used, in the app's language.
String get sessionExpiredMessage => currentL10n.coreErrorSessionExpired;

/// Turns any error from a repository into a message the user understands,
/// in the app's language.
///
/// Database functions raise short keys (`flat_archived`, `not_flat_owner`,
/// ...) as the exception message, so the rule and its wording stay apart.
String userMessageFor(Object error) {
  final l10n = currentL10n;
  if (isSessionExpiredError(error)) return l10n.coreErrorSessionExpired;
  if (error is NotFoundException) return l10n.coreErrorNotFound;
  if (error is http.ClientException) return l10n.coreErrorNoConnection;
  if (error is StorageException) {
    return switch (error.statusCode) {
      '413' => l10n.coreErrorFileTooLarge,
      '415' => l10n.coreErrorFileType,
      // Storage answers 400/403/404 for a file outside your flats too, so
      // an outsider learns nothing about it.
      '400' || '403' || '404' => l10n.coreErrorNotFound,
      _ => l10n.coreErrorFileFailed,
    };
  }
  if (error is PostgrestException) {
    final byKey = _messageForKey(error.message, l10n);
    if (byKey != null) return byKey;
    if (error.code == '23514') return l10n.coreErrorInvalidData;
    if (error.code == '42501') return l10n.coreErrorNoPermission;
    // `.single()` after an update that RLS filtered out: nothing was saved.
    if (error.code == 'PGRST116') return l10n.coreErrorNotSaved;
  }
  return l10n.coreErrorUnknown;
}

String? _messageForKey(String key, AppLocalizations l10n) => switch (key) {
  'not_app_admin' => l10n.coreErrorNotAppAdmin,
  'cannot_block_self' => l10n.coreErrorCannotBlockSelf,
  'cannot_block_admin' => l10n.coreErrorCannotBlockAdmin,
  'cannot_delete_self' => l10n.coreErrorCannotDeleteSelf,
  'cannot_delete_admin' => l10n.coreErrorCannotDeleteAdmin,
  'user_not_found' => l10n.coreErrorUserNotFound,
  'flat_not_found' => l10n.coreErrorFlatNotFound,
  'flat_archived' => l10n.coreErrorFlatArchived,
  'not_flat_owner' || 'not_allowed' => l10n.coreErrorNoPermission,
  'invalid_dates' => l10n.coreErrorInvalidDates,
  'invitation_not_found' => l10n.coreErrorInvitationNotFound,
  'invitation_wrong_account' => l10n.coreErrorInvitationWrongAccount,
  'invitation_used' => l10n.coreErrorInvitationUsed,
  'invitation_revoked' => l10n.coreErrorInvitationRevoked,
  'invitation_expired' => l10n.coreErrorInvitationExpired,
  'already_member' => l10n.coreErrorAlreadyMember,
  'email_not_confirmed' => l10n.coreErrorEmailNotConfirmed,
  'invalid_email' => l10n.coreErrorInvalidEmail,
  'invalid_role' => l10n.coreErrorInvalidRole,
  'member_not_found' => l10n.coreErrorMemberNotFound,
  'activity_outside_period' => l10n.coreErrorActivityOutsidePeriod,
  'invalid_amount' => l10n.coreErrorInvalidAmount,
  'split_empty' => l10n.coreErrorSplitEmpty,
  'split_duplicate' => l10n.coreErrorSplitDuplicate,
  'split_negative' => l10n.coreErrorSplitNegative,
  'split_sum_mismatch' => l10n.coreErrorSplitSumMismatch,
  'payer_not_member' => l10n.coreErrorPayerNotMember,
  'participant_not_member' => l10n.coreErrorParticipantNotMember,
  'not_expense_author' => l10n.coreErrorNotExpenseAuthor,
  'expense_not_found' => l10n.coreErrorExpenseNotFound,
  'expense_id_taken' => l10n.coreErrorExpenseIdTaken,
  'invalid_day_of_month' => l10n.coreErrorInvalidDayOfMonth,
  'invalid_month' => l10n.coreErrorInvalidMonth,
  'items_empty' => l10n.coreErrorItemsEmpty,
  'template_not_found' => l10n.coreErrorTemplateNotFound,
  'document_file_missing' => l10n.coreErrorDocumentFileMissing,
  'document_not_found' => l10n.coreErrorDocumentNotFound,
  'cover_not_found' || 'invalid_photo_path' => l10n.coreErrorPhotoUploadFailed,
  'not_document_author' => l10n.coreErrorNotDocumentAuthor,
  'issue_photo_not_found' => l10n.coreErrorIssuePhotoMissing,
  'issue_not_found' => l10n.coreErrorIssueNotFound,
  'not_issue_author' => l10n.coreErrorNotIssueAuthor,
  'flat_dates_exclude_activities' => l10n.coreErrorFlatDatesExcludeActivities,
  _ => null,
};
