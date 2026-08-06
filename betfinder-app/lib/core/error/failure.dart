/// Base type for all recoverable, user-facing errors in the app.
///
/// Data layers catch raw exceptions (Supabase, network, parsing) and
/// convert them into one of these. Nothing above the data layer should
/// ever import a Supabase or Dio exception type directly — that keeps
/// third-party SDKs from leaking into domain/application/presentation.
sealed class Failure {
  final String message;
  const Failure(this.message);
}

/// No internet connection, timeout, DNS failure, etc.
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection.']);
}

/// Auth-specific failures: wrong OTP, expired code, invalid phone format.
///
/// Carries a [reason] enum rather than a display-ready message — the
/// domain and data layers don't know what language the user reads in,
/// so they can't be the ones writing user-facing text. Only the
/// presentation layer (which has a BuildContext and AppLocalizations)
/// turns [reason] into a localized string. [debugMessage] is the raw
/// message from Supabase/etc., kept for logging only — never shown to
/// the user directly.
class AuthFailure extends Failure {
  final AuthFailureReason reason;
  const AuthFailure(this.reason, [String debugMessage = ''])
      : super(debugMessage);
}

enum AuthFailureReason {
  invalidPhoneFormat,
  invalidCode,
  expiredCode,
  tooManyAttempts,
  unknown,
}

/// Request was rejected by the server for a reason the user can act on
/// (validation errors, rate limiting).
class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

/// Anything unexpected — logged for debugging, shown as a generic message.
class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong. Please try again.']);
}
