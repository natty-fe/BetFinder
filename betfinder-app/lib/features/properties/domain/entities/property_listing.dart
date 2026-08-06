enum ListingPurpose { rent, sale }

enum PropertyType {
  apartment,
  villa,
  house,
  condominium,
  sharedHouse,
  commercial,
  office,
  land,
}

class PropertyListing {
  final String id;
  final String title;
  final String locationLabel;
  final String region;
  final String city;
  final String woreda;
  final String imageUrl;
  final ListingPurpose purpose;
  final PropertyType type;
  final int priceEtb;
  final int bedrooms;
  final int bathrooms;
  final int areaSquareMeters;
  final bool isVerified;
  final int qualityScore;

  const PropertyListing({
    required this.id,
    required this.title,
    required this.locationLabel,
    required this.region,
    required this.city,
    required this.woreda,
    required this.imageUrl,
    required this.purpose,
    required this.type,
    required this.priceEtb,
    required this.bedrooms,
    required this.bathrooms,
    required this.areaSquareMeters,
    required this.isVerified,
    required this.qualityScore,
  });
}
