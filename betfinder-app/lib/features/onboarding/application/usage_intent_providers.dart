import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/application/auth_providers.dart';

enum UsageIntent { buyer, seller }

class UsageIntentState {
  final UsageIntent? selectedIntent;
  final bool isLoading;
  final bool isSaving;
  final bool hasLoaded;
  final String? errorMessage;

  const UsageIntentState({
    this.selectedIntent,
    this.isLoading = false,
    this.isSaving = false,
    this.hasLoaded = false,
    this.errorMessage,
  });

  bool get isConfirmed => selectedIntent != null;

  UsageIntentState copyWith({
    UsageIntent? selectedIntent,
    bool? isLoading,
    bool? isSaving,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return UsageIntentState(
      selectedIntent: selectedIntent ?? this.selectedIntent,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final usageIntentControllerProvider =
    NotifierProvider<UsageIntentController, UsageIntentState>(UsageIntentController.new);

class UsageIntentController extends Notifier<UsageIntentState> {
  @override
  UsageIntentState build() {
    ref.listen(authControllerProvider, (previous, next) {
      final previousUserId = previous?.valueOrNull?.id;
      final nextUserId = next.valueOrNull?.id;
      if (previousUserId != null && previousUserId != nextUserId) {
        state = const UsageIntentState();
      }
    });
    return const UsageIntentState();
  }

  Future<void> loadSavedIntent() async {
    if (state.hasLoaded || state.isLoading) return;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await Supabase.instance.client
          .from('profiles')
          .select('usage_intent')
          .eq('id', userId)
          .single();
      state = state.copyWith(
        selectedIntent: _intentFromValue(profile['usage_intent'] as String?),
        isLoading: false,
        hasLoaded: true,
        clearError: true,
      );
    } on PostgrestException catch (e) {
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: 'Could not load your account type.',
      );
    }
  }

  Future<void> chooseIntent(UsageIntent intent) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await Supabase.instance.client
          .from('profiles')
          .update({'usage_intent': intent.name})
          .eq('id', userId);
      state = state.copyWith(
        selectedIntent: intent,
        isSaving: false,
        hasLoaded: true,
        clearError: true,
      );
    } on PostgrestException catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Could not save your choice. Please try again.',
      );
    }
  }

  UsageIntent? _intentFromValue(String? value) {
    return switch (value) {
      'buyer' => UsageIntent.buyer,
      'seller' => UsageIntent.seller,
      _ => null,
    };
  }
}
