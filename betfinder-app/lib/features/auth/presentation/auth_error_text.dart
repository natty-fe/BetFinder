import '../../../core/error/failure.dart';
import '../../../l10n/app_localizations.dart';

/// The single place an [AuthFailureReason] becomes user-facing text.
/// Both PhoneEntryScreen and OtpEntryScreen call this rather than each
/// keeping their own copy of the mapping — add a new reason once here,
/// not once per screen.
String? authFailureReasonText(AppLocalizations l10n, AuthFailureReason? reason) {
  return switch (reason) {
    null => null,
    AuthFailureReason.invalidPhoneFormat => l10n.authPhoneEntryInvalidNumber,
    AuthFailureReason.invalidCode => l10n.authErrorInvalidCode,
    AuthFailureReason.expiredCode => l10n.authErrorExpiredCode,
    AuthFailureReason.tooManyAttempts => l10n.authErrorTooManyAttempts,
    AuthFailureReason.unknown => l10n.authErrorUnknown,
  };
}
