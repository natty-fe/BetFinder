/// The authenticated user, as understood by the rest of the app.
///
/// Deliberately NOT the Supabase `User` object — that type carries
/// Supabase-specific metadata and would tie every feature that needs
/// "who is logged in" to the auth SDK. This entity carries only what
/// BetFinder's domain actually cares about.
class AppUser {
  final String id;
  final String phoneNumber;
  final UserRole role;
  final bool isPhoneVerified;

  const AppUser({
    required this.id,
    required this.phoneNumber,
    required this.role,
    required this.isPhoneVerified,
  });
}

/// Matches your spec's three roles. `admin` is assigned server-side only —
/// there is deliberately no client-side path that sets a user to admin.
enum UserRole { customer, owner, admin }
