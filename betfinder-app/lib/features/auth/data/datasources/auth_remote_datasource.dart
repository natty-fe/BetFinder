import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../models/app_user_model.dart';

/// Thin wrapper around the Supabase SDK calls this feature needs.
/// No error handling here — exceptions are let through and caught one
/// layer up, in the repository implementation, which is where they get
/// translated into [Failure]s. Keeping this class free of try/catch
/// keeps it a simple, faithful mirror of the SDK, which makes it easy to
/// verify against Supabase's docs.
class AuthRemoteDataSource {
  final supabase.SupabaseClient _client;
  const AuthRemoteDataSource(this._client);

  Future<AppUserModel> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    return _appUserFromAuthResponse(response);
  }

  Future<AppUserModel> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required String fatherName,
    required String phoneNumber,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'father_name': fatherName,
        'phone_number': phoneNumber,
        'contact_email': email,
      },
    );
    if (response.user != null && response.session != null) {
      await _client.from('profiles').update({
        'full_name': fullName,
        'father_name': fatherName,
        'phone_number': phoneNumber,
        'contact_email': email,
      }).eq('id', response.user!.id);
    }
    return _appUserFromAuthResponse(response);
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final response = await _client.functions.invoke(
      'send-password-reset',
      body: {'email': email},
    );
    if (response.status >= 400) {
      final data = response.data;
      final message = data is Map && data['error'] is String
          ? data['error'] as String
          : 'Password reset email failed.';
      throw supabase.AuthException(message);
    }
  }

  Future<void> deleteAccount({required String password}) async {
    final user = _client.auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw const supabase.AuthException('Please sign in again before deleting your account.');
    }

    await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    final response = await _client.functions.invoke('delete-account');
    if (response.status >= 400) {
      final data = response.data;
      final message = data is Map && data['error'] is String
          ? data['error'] as String
          : 'Account deletion failed.';
      throw supabase.AuthException(message);
    }

    await _client.auth.signOut();
  }

  Future<void> sendOtp(String phoneNumber) {
    return _client.auth.signInWithOtp(phone: phoneNumber);
  }

  Future<AppUserModel> verifyOtp({
    required String phoneNumber,
    required String otp,
  }) async {
    final response = await _client.auth.verifyOTP(
      phone: phoneNumber,
      token: otp,
      type: supabase.OtpType.sms,
    );

    return _appUserFromAuthResponse(response);
  }

  Future<AppUserModel?> currentUser() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final profile = await _client
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .single();

    return AppUserModel.fromSupabase(
      user,
      roleFromProfile: profile['role'] as String,
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<AppUserModel> _appUserFromAuthResponse(supabase.AuthResponse response) async {
    final user = response.user;
    if (user == null) {
      throw const supabase.AuthException(
        'Authentication did not return a user. Check whether email confirmation is enabled.',
      );
    }
    return _appUserFromSupabaseUser(user);
  }

  Future<AppUserModel> _appUserFromSupabaseUser(supabase.User user) async {
    final profile = await _client
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .single();

    return AppUserModel.fromSupabase(
      user,
      roleFromProfile: profile['role'] as String,
    );
  }
}
