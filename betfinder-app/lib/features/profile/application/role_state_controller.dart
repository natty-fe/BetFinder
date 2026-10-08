import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/platform/role_state_channel.dart';
import '../../auth/application/auth_providers.dart';

enum AppRole {
  renter,
  seller;

  String get value => name;
}

class RoleState {
  final Set<AppRole> roles;
  final AppRole activeRole;
  final int version;
  final DateTime? updatedAt;
  final bool isLoading;
  final bool isSaving;
  final bool hasLoaded;
  final String? errorMessage;

  const RoleState({
    this.roles = const {AppRole.renter},
    this.activeRole = AppRole.renter,
    this.version = 0,
    this.updatedAt,
    this.isLoading = false,
    this.isSaving = false,
    this.hasLoaded = false,
    this.errorMessage,
  });

  bool get sellerEnabled => roles.contains(AppRole.seller);

  RoleState copyWith({
    Set<AppRole>? roles,
    AppRole? activeRole,
    int? version,
    DateTime? updatedAt,
    bool? isLoading,
    bool? isSaving,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RoleState(
      roles: roles ?? this.roles,
      activeRole: activeRole ?? this.activeRole,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final roleStateControllerProvider =
    NotifierProvider<RoleStateController, RoleState>(RoleStateController.new);

class RoleStateController extends Notifier<RoleState> {
  late final RoleStateChannel _channel;

  @override
  RoleState build() {
    _channel = RoleStateChannel();
    _channel.listen(() => unawaited(load(force: true)));
    ref.onDispose(_channel.dispose);
    ref.listen(authControllerProvider, (previous, next) {
      final previousUserId = previous?.valueOrNull?.id;
      final nextUserId = next.valueOrNull?.id;
      if (previousUserId != nextUserId) {
        state = const RoleState();
        if (nextUserId != null) unawaited(load(force: true));
      }
    });
    return const RoleState();
  }

  Future<void> load({
    bool force = false,
    bool allowWhileSaving = false,
  }) async {
    if (state.isLoading ||
        (state.isSaving && !allowWhileSaving) ||
        (!force && state.hasLoaded)) {
      return;
    }
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      state = const RoleState(hasLoaded: true);
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await Supabase.instance.client
          .from('profiles')
          .select('roles, active_role, role_version, updated_at')
          .eq('id', userId)
          .single();
      if (Supabase.instance.client.auth.currentUser?.id != userId) return;
      state = _stateFromMap(Map<String, dynamic>.from(profile as Map));
    } on PostgrestException catch (error) {
      if (Supabase.instance.client.auth.currentUser?.id != userId) return;
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: error.message,
      );
    } catch (error) {
      if (Supabase.instance.client.auth.currentUser?.id != userId) return;
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: 'Could not load your role settings: $error',
      );
    }
  }

  Future<bool> enableSellerMode({required bool termsAccepted}) {
    return _runRoleChange(
      'enable_seller_mode',
      {
        'p_expected_version': state.version,
        'p_terms_accepted': termsAccepted,
      },
      failureMessage: "Couldn't enable Seller mode. Try again.",
    );
  }

  Future<bool> switchActiveRole(AppRole role) {
    return _runRoleChange(
      'switch_active_role',
      {
        'p_active_role': role.value,
        'p_expected_version': state.version,
      },
      failureMessage: "Couldn't switch role. Try again.",
    );
  }

  Future<bool> disableSellerMode() {
    return _runRoleChange(
      'disable_seller_mode',
      {'p_expected_version': state.version},
      failureMessage: "Couldn't disable Seller mode. Try again.",
    );
  }

  Future<bool> _runRoleChange(
    String functionName,
    Map<String, dynamic> params, {
    required String failureMessage,
  }) async {
    if (state.isSaving) return false;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return false;
    final previousState = state;
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final result = await Supabase.instance.client.rpc(
        functionName,
        params: params,
      );
      if (Supabase.instance.client.auth.currentUser?.id != userId) return false;
      state = _stateFromMap(Map<String, dynamic>.from(result as Map));
      _channel.notifyChanged();
      return true;
    } on PostgrestException catch (error) {
      if (Supabase.instance.client.auth.currentUser?.id != userId) return false;
      if (error.message.contains('ROLE_VERSION_CONFLICT')) {
        await load(force: true, allowWhileSaving: true);
      }
      state = state.copyWith(
        isSaving: false,
        hasLoaded: true,
        errorMessage: _serverErrorCode(error.message) ?? failureMessage,
      );
      return false;
    } catch (_) {
      if (Supabase.instance.client.auth.currentUser?.id != userId) return false;
      state = previousState.copyWith(
        isSaving: false,
        errorMessage: failureMessage,
      );
      return false;
    }
  }

  String? _serverErrorCode(String message) {
    for (final code in [
      'ROLE_VERSION_CONFLICT',
      'VERIFIED_PHONE_REQUIRED',
      'SELLER_TERMS_REQUIRED',
      'SELLER_MODE_NOT_ENABLED',
      'ARCHIVE_OR_TRANSFER_LISTINGS_FIRST',
    ]) {
      if (message.contains(code)) return code;
    }
    return null;
  }

  RoleState _stateFromMap(Map<String, dynamic> map) {
    final roleValues = (map['roles'] as List? ?? const ['renter'])
        .whereType<String>()
        .map(_roleFromValue)
        .whereType<AppRole>()
        .toSet();
    final roles = roleValues.isEmpty ? {AppRole.renter} : roleValues;
    final activeRole = _roleFromValue(
          (map['activeRole'] ?? map['active_role']) as String?,
        ) ??
        (roles.contains(AppRole.seller) ? AppRole.seller : AppRole.renter);
    return RoleState(
      roles: roles,
      activeRole: activeRole,
      version: ((map['version'] ?? map['role_version']) as num?)?.toInt() ?? 0,
      updatedAt: DateTime.tryParse(
        (map['updatedAt'] ?? map['updated_at']) as String? ?? '',
      ),
      isLoading: false,
      isSaving: false,
      hasLoaded: true,
    );
  }

  AppRole? _roleFromValue(String? value) {
    return switch (value) {
      'renter' => AppRole.renter,
      'seller' => AppRole.seller,
      _ => null,
    };
  }
}
