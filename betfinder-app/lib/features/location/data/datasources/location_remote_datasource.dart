import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../domain/entities/ethiopian_location.dart';

class LocationRemoteDataSource {
  final supabase.SupabaseClient _client;

  const LocationRemoteDataSource(this._client);

  Future<EthiopianLocation?> currentProfileLocation() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;

    final profile = await _client
        .from('profiles')
        .select(
          'country, region, city, subcity, woreda, latitude, longitude, location_confirmed_at',
        )
        .eq('id', userId)
        .single();

    if (profile['location_confirmed_at'] == null) return null;

    return EthiopianLocation(
      country: (profile['country'] as String?) ?? 'Ethiopia',
      region: (profile['region'] as String?) ?? '',
      city: (profile['city'] as String?) ?? '',
      subcity: (profile['subcity'] as String?) ?? '',
      woreda: (profile['woreda'] as String?) ?? '',
      latitude: (profile['latitude'] as num?)?.toDouble(),
      longitude: (profile['longitude'] as num?)?.toDouble(),
    );
  }

  Future<void> saveProfileLocation(EthiopianLocation location) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const supabase.AuthException('No signed-in user.');
    }

    await _client.from('profiles').update({
      'country': location.country,
      'region': location.region,
      'city': location.city,
      'subcity': location.subcity,
      'woreda': location.woreda,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'location_confirmed_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', userId);
  }
}
