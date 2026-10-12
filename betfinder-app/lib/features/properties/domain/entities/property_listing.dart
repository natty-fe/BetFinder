enum ListingPurpose { rent, sale }

enum FurnishingStatus { furnished, semiFurnished, unfurnished }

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
  final FurnishingStatus furnishingStatus;
  final int floorLevel;
  final String descriptionEn;
  final String descriptionAm;
  final String sellerName;
  final String ownerPhoneNumber;
  final String? ownerId;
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
    this.furnishingStatus = FurnishingStatus.unfurnished,
    this.floorLevel = 1,
    this.descriptionEn =
        'This home includes location, price, room, area, furnishing, floor level, and verification details.',
    this.descriptionAm =
        'ይህ ቤት አካባቢ፣ ዋጋ፣ ክፍሎች፣ ስፋት፣ የቤት ዕቃ ሁኔታ፣ የፎቅ ደረጃ እና ማረጋገጫ መረጃ ያካትታል።',
    this.sellerName = '',
    this.ownerPhoneNumber = '',
    this.ownerId,
    required this.isVerified,
    required this.qualityScore,
  });
}
