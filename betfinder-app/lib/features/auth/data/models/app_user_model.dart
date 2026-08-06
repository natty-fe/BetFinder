import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../domain/entities/app_user.dart';

/// Data-layer model responsible for the messy part: turning whatever
/// shape Supabase/Postgres gives us into the clean [AppUser] entity.
///
/// We keep this separate from AppUser (rather than adding fromJson
/// straight onto the entity) so the domain entity never has to import
/// anything Supabase-related, even a json shape.
class AppUserModel extends AppUser {
  const AppUserModel({
    required super.id,
    required super.phoneNumber,
    required super.role,
    required super.isPhoneVerified,
  });

  /// Builds from a Supabase auth user plus the `role` we store in our
  /// own `profiles` table (Supabase auth itself has no concept of role).
  factory AppUserModel.fromSupabase(
    supabase.User user, {
    required String roleFromProfile,
  }) {
    return AppUserModel(
      id: user.id,
      phoneNumber: user.phone ?? user.email ?? '',
      role: UserRole.values.firstWhere(
        (r) => r.name == roleFromProfile,
        orElse: () => UserRole.customer,
      ),
      isPhoneVerified: user.phoneConfirmedAt != null || user.emailConfirmedAt != null,
    );
  }
}
