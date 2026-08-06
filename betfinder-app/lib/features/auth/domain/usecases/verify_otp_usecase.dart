import '../../../../core/error/result.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

/// Verifies the code the user typed in and returns the signed-in user.
/// Thin wrapper by design — there's no extra business logic beyond what
/// the repository already does, but keeping the use case here (rather
/// than calling the repository directly from the Riverpod notifier)
/// keeps every feature following the same shape, and gives us a single
/// place to add logic later (e.g. "on first verification, also create
/// the profile row") without touching the application layer.
class VerifyOtpUseCase {
  final AuthRepository _repository;
  const VerifyOtpUseCase(this._repository);

  Future<Result<AppUser>> call({
    required String phoneNumber,
    required String otp,
  }) {
    return _repository.verifyOtp(phoneNumber: phoneNumber, otp: otp);
  }
}
