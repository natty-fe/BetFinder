import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../repositories/auth_repository.dart';

/// Validates and normalizes an Ethiopian phone number, then requests an
/// OTP for it.
///
/// This validation belongs here, not in the repository/datasource:
/// it's a business rule ("what counts as a valid Ethiopian number"),
/// not a networking concern. Keeping it in the use case also means it's
/// testable with zero mocking — no Supabase, no repository, just input
/// and output.
class SendOtpUseCase {
  final AuthRepository _repository;
  const SendOtpUseCase(this._repository);

  Future<Result<void>> call(String rawPhoneNumber) async {
    final normalized = _normalizeEthiopianPhone(rawPhoneNumber);
    if (normalized == null) {
      return const Error(AuthFailure(AuthFailureReason.invalidPhoneFormat));
    }
    return _repository.sendOtp(normalized);
  }

  /// Accepts local formats like "0912345678" or "+251912345678" and
  /// returns E.164 ("+251912345678"), or null if invalid.
  String? _normalizeEthiopianPhone(String input) {
    final digits = input.replaceAll(RegExp(r'[^\d+]'), '');

    if (digits.startsWith('+251') && digits.length == 13) {
      return digits;
    }
    if (digits.startsWith('251') && digits.length == 12) {
      return '+$digits';
    }
    if (digits.startsWith('0') && digits.length == 10) {
      return '+251${digits.substring(1)}';
    }
    return null;
  }
}
