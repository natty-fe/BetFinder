import '../../../core/error/failure.dart';

/// The step the phone-login flow is on. Local to the auth screens —
/// deliberately not merged with global session state (see
/// auth_providers.dart for why).
///
/// [errorReason] is `AuthFailureReason?`, not `String?` — this state
/// class has no BuildContext and can't produce localized text itself.
/// The screen widget maps the reason to a string at render time.
sealed class OtpFlowState {
  const OtpFlowState();
}

class PhoneEntry extends OtpFlowState {
  final bool isSubmitting;
  final AuthFailureReason? errorReason;
  const PhoneEntry({this.isSubmitting = false, this.errorReason});
}

class OtpEntry extends OtpFlowState {
  final String phoneNumber;
  final bool isSubmitting;
  final AuthFailureReason? errorReason;
  const OtpEntry({
    required this.phoneNumber,
    this.isSubmitting = false,
    this.errorReason,
  });
}
