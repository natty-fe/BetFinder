import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/error/failure.dart';
import '../data/datasources/auth_remote_datasource.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../domain/entities/app_user.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/usecases/send_otp_usecase.dart';
import '../domain/usecases/verify_otp_usecase.dart';
import 'auth_state.dart';

// Riverpod is the dependency injection container here:
// Supabase SDK -> data source -> repository -> use cases -> controllers.

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(ref.watch(supabaseClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider));
});

final sendOtpUseCaseProvider = Provider<SendOtpUseCase>((ref) {
  return SendOtpUseCase(ref.watch(authRepositoryProvider));
});

final verifyOtpUseCaseProvider = Provider<VerifyOtpUseCase>((ref) {
  return VerifyOtpUseCase(ref.watch(authRepositoryProvider));
});

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() {
    return ref.watch(authRepositoryProvider).currentUser();
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(null);
  }

  void setSignedIn(AppUser user) {
    state = AsyncData(user);
  }
}

final emailAuthControllerProvider =
    NotifierProvider<EmailAuthController, EmailAuthState>(EmailAuthController.new);

class EmailAuthState {
  final bool isSignUp;
  final bool isSubmitting;
  final String? errorMessage;

  const EmailAuthState({
    this.isSignUp = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  EmailAuthState copyWith({
    bool? isSignUp,
    bool? isSubmitting,
    String? errorMessage,
  }) {
    return EmailAuthState(
      isSignUp: isSignUp ?? this.isSignUp,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: errorMessage,
    );
  }
}

class EmailAuthController extends Notifier<EmailAuthState> {
  @override
  EmailAuthState build() => const EmailAuthState();

  void toggleMode() {
    state = EmailAuthState(isSignUp: !state.isSignUp);
  }

  Future<void> submit({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.length < 6) {
      state = state.copyWith(
        errorMessage: 'Enter an email and a password with at least 6 characters.',
      );
      return;
    }

    state = state.copyWith(isSubmitting: true);
    final repository = ref.read(authRepositoryProvider);
    final result = state.isSignUp
        ? await repository.signUpWithEmail(email: trimmedEmail, password: password)
        : await repository.signInWithEmail(email: trimmedEmail, password: password);

    result.when(
      success: (user) {
        ref.read(authControllerProvider.notifier).setSignedIn(user);
        state = state.copyWith(isSubmitting: false);
      },
      failure: (failure) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: failure.message.isEmpty ? 'Something went wrong. Please try again.' : failure.message,
        );
      },
    );
  }
}

final otpFlowControllerProvider = NotifierProvider<OtpFlowController, OtpFlowState>(
  OtpFlowController.new,
);

class OtpFlowController extends Notifier<OtpFlowState> {
  @override
  OtpFlowState build() => const PhoneEntry();

  Future<void> submitPhoneNumber(String phoneNumber) async {
    state = const PhoneEntry(isSubmitting: true);
    final result = await ref.read(sendOtpUseCaseProvider).call(phoneNumber);
    result.when(
      success: (_) => state = OtpEntry(phoneNumber: phoneNumber),
      failure: (f) => state = PhoneEntry(errorReason: _reasonOf(f)),
    );
  }

  Future<void> submitOtp(String otp) async {
    final current = state;
    if (current is! OtpEntry) return;

    state = OtpEntry(phoneNumber: current.phoneNumber, isSubmitting: true);
    final result = await ref.read(verifyOtpUseCaseProvider).call(
          phoneNumber: current.phoneNumber,
          otp: otp,
        );
    result.when(
      success: (user) => ref.read(authControllerProvider.notifier).setSignedIn(user),
      failure: (f) => state = OtpEntry(
        phoneNumber: current.phoneNumber,
        errorReason: _reasonOf(f),
      ),
    );
  }

  void backToPhoneEntry() => state = const PhoneEntry();

  AuthFailureReason _reasonOf(Failure f) {
    return f is AuthFailure ? f.reason : AuthFailureReason.unknown;
  }
}
