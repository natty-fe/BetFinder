import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  const AuthRepositoryImpl(this._remote);

  @override
  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final user = await _remote.signInWithEmail(email: email, password: password);
      return Success(user);
    } on supabase.AuthException catch (e) {
      return Error(AuthFailure(AuthFailureReason.unknown, e.message));
    } catch (_) {
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<AppUser>> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required String fatherName,
    required String phoneNumber,
  }) async {
    try {
      final user = await _remote.signUpWithEmail(
        email: email,
        password: password,
        fullName: fullName,
        fatherName: fatherName,
        phoneNumber: phoneNumber,
      );
      return Success(user);
    } on supabase.AuthException catch (e) {
      return Error(AuthFailure(AuthFailureReason.unknown, e.message));
    } catch (_) {
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) async {
    try {
      await _remote.sendPasswordResetEmail(email);
      return const Success(null);
    } on supabase.AuthException catch (e) {
      return Error(AuthFailure(AuthFailureReason.unknown, e.message));
    } catch (_) {
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> sendOtp(String phoneNumber) async {
    try {
      await _remote.sendOtp(phoneNumber);
      return const Success(null);
    } on supabase.AuthException catch (e) {
      return Error(AuthFailure(AuthFailureReason.unknown, e.message));
    } catch (_) {
      return const Error(NetworkFailure());
    }
  }

  @override
  Future<Result<AppUser>> verifyOtp({
    required String phoneNumber,
    required String otp,
  }) async {
    try {
      final user = await _remote.verifyOtp(phoneNumber: phoneNumber, otp: otp);
      return Success(user);
    } on supabase.AuthException catch (e) {
      return Error(AuthFailure(_mapVerifyOtpReason(e), e.message));
    } catch (_) {
      return const Error(UnknownFailure());
    }
  }

  /// Supabase's phone-OTP verify endpoint doesn't expose a fully stable
  /// machine-readable error code across SDK versions, so this maps on
  /// `e.code` where present and falls back to a message-content check.
  /// TODO: pin this against the exact supabase_flutter version once
  /// dependencies are locked, and confirm both cases against a live
  /// expired-code and wrong-code test rather than relying on message text.
  AuthFailureReason _mapVerifyOtpReason(supabase.AuthException e) {
    final code = e.code?.toLowerCase() ?? '';
    final message = e.message.toLowerCase();
    if (code.contains('expired') || message.contains('expired')) {
      return AuthFailureReason.expiredCode;
    }
    if (code.contains('invalid') || message.contains('invalid') || message.contains('token')) {
      return AuthFailureReason.invalidCode;
    }
    if (code.contains('rate') || message.contains('rate limit')) {
      return AuthFailureReason.tooManyAttempts;
    }
    return AuthFailureReason.unknown;
  }

  @override
  Future<AppUser?> currentUser() => _remote.currentUser();

  @override
  Future<Result<void>> deleteAccount({required String password}) async {
    try {
      await _remote.deleteAccount(password: password);
      return const Success(null);
    } on supabase.AuthException catch (e) {
      return Error(AuthFailure(AuthFailureReason.unknown, e.message));
    } catch (_) {
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<void> signOut() => _remote.signOut();
}
