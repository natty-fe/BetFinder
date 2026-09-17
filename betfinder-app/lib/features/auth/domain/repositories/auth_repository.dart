import '../../../../core/error/result.dart';
import '../entities/app_user.dart';

/// Contract the data layer must fulfill. The application layer depends on
/// this interface, never on `AuthRepositoryImpl` directly — that's what
/// lets us swap the backend (or mock this in tests) without touching any
/// code above the data layer.
abstract interface class AuthRepository {
  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  });

  Future<Result<AppUser>> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required String fatherName,
    required String phoneNumber,
  });

  Future<Result<void>> sendPasswordResetEmail(String email);

  /// Requests an OTP be sent to [phoneNumber] via SMS.
  /// [phoneNumber] must already be in E.164 format (e.g. +251912345678) —
  /// formatting/validation happens in the use case, not here.
  Future<Result<void>> sendOtp(String phoneNumber);

  /// Verifies [otp] for [phoneNumber]. On success, Supabase creates a
  /// session and this returns the resulting AppUser.
  Future<Result<AppUser>> verifyOtp({
    required String phoneNumber,
    required String otp,
  });

  /// The currently signed-in user, if any. Null if no active session.
  Future<AppUser?> currentUser();

  Future<Result<void>> deleteAccount({required String password});

  Future<void> signOut();
}
