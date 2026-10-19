import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_providers.dart';

final favoriteIdsProvider =
    AsyncNotifierProvider<FavoriteIdsController, Set<String>>(
  FavoriteIdsController.new,
);

class FavoriteIdsController extends AsyncNotifier<Set<String>> {
  final Set<String> _pendingIds = {};

  @override
  Future<Set<String>> build() async {
    final client = ref.watch(supabaseClientProvider);
    final userId = ref.watch(
      authControllerProvider.select((authState) => authState.valueOrNull?.id),
    );
    if (userId == null) return const {};

    final rows = await client
        .from('property_favorites')
        .select('property_id')
        .eq('user_id', userId);
    return Set.unmodifiable(
      rows.map((row) => row['property_id'] as String),
    );
  }

  Future<void> toggle(String propertyId) async {
    final userId = ref.read(authControllerProvider).valueOrNull?.id;
    if (userId == null) {
      throw StateError('Sign in to save favorite properties.');
    }

    final current = await future;
    if (!_pendingIds.add(propertyId)) return;

    final shouldSave = !current.contains(propertyId);
    final optimistic = {...current};
    if (shouldSave) {
      optimistic.add(propertyId);
    } else {
      optimistic.remove(propertyId);
    }
    state = AsyncData(Set.unmodifiable(optimistic));

    try {
      final client = ref.read(supabaseClientProvider);
      if (shouldSave) {
        await client.from('property_favorites').insert({
          'user_id': userId,
          'property_id': propertyId,
        });
      } else {
        await client
            .from('property_favorites')
            .delete()
            .eq('user_id', userId)
            .eq('property_id', propertyId);
      }
    } catch (error, stackTrace) {
      if (ref.read(authControllerProvider).valueOrNull?.id == userId) {
        final latest = state.valueOrNull ?? current;
        final rolledBack = {...latest};
        if (shouldSave) {
          rolledBack.remove(propertyId);
        } else {
          rolledBack.add(propertyId);
        }
        state = AsyncData(Set.unmodifiable(rolledBack));
      }
      Error.throwWithStackTrace(error, stackTrace);
    } finally {
      _pendingIds.remove(propertyId);
    }
  }
}
