import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/application/auth_providers.dart';
import '../data/mock_property_listings.dart';
import '../domain/entities/property_listing.dart';

final selectedPropertyProvider =
    NotifierProvider<SelectedPropertyController, PropertyListing?>(
  SelectedPropertyController.new,
);

class SelectedPropertyController extends Notifier<PropertyListing?> {
  @override
  PropertyListing? build() => null;

  void select(PropertyListing listing) {
    state = listing;
  }
}

final propertyListingsProvider =
    FutureProvider<List<PropertyListing>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  final remoteListings = await _fetchRemoteListings(client);
  if (remoteListings.isEmpty) return mockPropertyListings;

  final byId = <String, PropertyListing>{
    for (final listing in mockPropertyListings) listing.id: listing,
    for (final listing in remoteListings) listing.id: listing,
  };
  return byId.values.toList(growable: false);
});

Future<List<PropertyListing>> _fetchRemoteListings(
    SupabaseClient client) async {
  try {
    final rows = await client.from('properties').select('''
          id,
          owner_id,
          purpose,
          type,
          title,
          description,
          description_en,
          description_am,
          price_etb,
          bedrooms,
          bathrooms,
          area_square_meters,
          furnishing_status,
          floor_level,
          region,
          city,
          subcity,
          woreda,
          contact_name,
          contact_email,
          contact_phone,
          property_photos(url, sort_order)
        ''').eq('is_available', true).order('created_at', ascending: false);

    return rows
        .map((row) => _listingFromRow(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
  } on PostgrestException {
    return const [];
  }
}

PropertyListing _listingFromRow(Map<String, dynamic> row) {
  final title = _text(row['title'], fallback: 'Untitled property');
  final region = _text(row['region'], fallback: 'Addis Ababa');
  final city = _text(row['city'], fallback: region);
  final subcity = _text(row['subcity'], fallback: city);
  final woreda = _text(row['woreda'], fallback: subcity);
  final photos = row['property_photos'];

  return PropertyListing(
    id: _text(row['id']),
    title: title,
    locationLabel: '$woreda, $city',
    region: region,
    city: city,
    woreda: subcity,
    imageUrl: _firstPhotoUrl(photos),
    purpose: _purpose(row['purpose']),
    type: _type(row['type']),
    priceEtb: _int(row['price_etb']),
    bedrooms: _int(row['bedrooms']),
    bathrooms: _int(row['bathrooms']),
    areaSquareMeters: _int(row['area_square_meters']),
    furnishingStatus: _furnishing(row['furnishing_status']),
    floorLevel: _int(row['floor_level']),
    descriptionEn: _text(
      row['description_en'],
      fallback:
          _text(row['description'], fallback: 'Verified property listing.'),
    ),
    descriptionAm: _text(
      row['description_am'],
      fallback:
          _text(row['description'], fallback: 'Verified property listing.'),
    ),
    sellerName: _text(row['contact_name'],
        fallback: _text(row['contact_email'], fallback: 'Property owner')),
    ownerPhoneNumber: _text(row['contact_phone']),
    ownerId: _text(row['owner_id']),
    isVerified: true,
    qualityScore: 82,
  );
}

String _firstPhotoUrl(Object? photos) {
  if (photos is List && photos.isNotEmpty) {
    final sorted = [...photos];
    sorted.sort((a, b) {
      final left = a is Map ? _int(a['sort_order']) : 0;
      final right = b is Map ? _int(b['sort_order']) : 0;
      return left.compareTo(right);
    });
    final first = sorted.first;
    if (first is Map) {
      final url = first['url'];
      if (url is String && url.trim().isNotEmpty) return url.trim();
    }
  }
  return mockPropertyListings.first.imageUrl;
}

String _text(Object? value, {String fallback = ''}) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  return fallback;
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

ListingPurpose _purpose(Object? value) {
  return value == 'sale' ? ListingPurpose.sale : ListingPurpose.rent;
}

PropertyType _type(Object? value) {
  return switch (value) {
    'villa' => PropertyType.villa,
    'house' => PropertyType.house,
    'condominium' => PropertyType.condominium,
    'shared_house' => PropertyType.sharedHouse,
    'commercial' => PropertyType.commercial,
    'office' => PropertyType.office,
    'land' => PropertyType.land,
    _ => PropertyType.apartment,
  };
}

FurnishingStatus _furnishing(Object? value) {
  return switch (value) {
    'furnished' => FurnishingStatus.furnished,
    'semi_furnished' => FurnishingStatus.semiFurnished,
    _ => FurnishingStatus.unfurnished,
  };
}
