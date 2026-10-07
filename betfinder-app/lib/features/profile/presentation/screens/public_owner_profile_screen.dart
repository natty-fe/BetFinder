import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/application/auth_providers.dart';
import '../../../../l10n/app_localizations.dart';

final publicOwnerProfileProvider =
    FutureProvider.family<PublicOwnerProfile?, String>((ref, ownerId) async {
  final row = await ref
      .watch(supabaseClientProvider)
      .from('public_owner_profiles')
      .select('owner_id, display_name, avatar_url, active_listing_count')
      .eq('owner_id', ownerId)
      .maybeSingle();

  if (row == null) return null;
  return PublicOwnerProfile.fromRow(Map<String, dynamic>.from(row));
});

class PublicOwnerProfile {
  final String displayName;
  final String? avatarUrl;
  final int activeListingCount;

  const PublicOwnerProfile({
    required this.displayName,
    required this.avatarUrl,
    required this.activeListingCount,
  });

  factory PublicOwnerProfile.fromRow(Map<String, dynamic> row) {
    return PublicOwnerProfile(
      displayName: row['display_name'] as String? ?? 'Property owner',
      avatarUrl: row['avatar_url'] as String?,
      activeListingCount: row['active_listing_count'] as int? ?? 0,
    );
  }
}

class PublicOwnerProfileScreen extends ConsumerWidget {
  final String ownerId;

  const PublicOwnerProfileScreen({required this.ownerId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(publicOwnerProfileProvider(ownerId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ownerProfileTitle)),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.ownerProfileUnavailable),
          ),
        ),
        data: (owner) {
          if (owner == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.ownerProfileUnavailable),
              ),
            );
          }

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundImage:
                        owner.avatarUrl == null || owner.avatarUrl!.isEmpty
                            ? null
                            : NetworkImage(owner.avatarUrl!),
                    child: owner.avatarUrl == null || owner.avatarUrl!.isEmpty
                        ? const Icon(Icons.person_outline, size: 48)
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    owner.displayName,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(l10n.ownerProfileListings(owner.activeListingCount)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
