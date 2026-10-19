import '../domain/entities/property_listing.dart';

const _demoImages = [
  'https://d2r4axsrvib8z2.cloudfront.net/1749902913166_m0uyvutxzo_1749902818877_6czhkb3nfkg_photo_20250614_150158.webp',
  'https://a0.muscache.com/im/pictures/hosting/Hosting-1435229331070802750/original/13555514-706b-44d0-87d8-a1754437ea17.jpeg?im_w=720',
  'https://q-xx.bstatic.com/xdata/images/hotel/max1280x900/604923293.jpg?a=2237691&k=527d1ea049edb9e1cac89c680f7864d0c744b1c76655252f9c2acbfce9854600&o=',
  'https://d2r4axsrvib8z2.cloudfront.net/small_1762330698115_5eqpbjt1nzx_1762330617566_6fqxtkjshj_photo_20251105_104529.webp',
  'https://d2r4axsrvib8z2.cloudfront.net/small_1753343606151_852svr1wubp_1753343416261_t6yzrc1zpy_photo_20250722_111648.webp',
  'https://images.luxuryhotel.guru/hotelimage.php?code=8becd9fcf6ee948a693b2f49ba13a1b9&link=https%3A%2F%2Fsubdomain.cloudimg.io%2Fcrop%2F1536x1152%2Fq70.fcontrast10.fbright0.fsharp5%2Fhttps%3A%2F%2Fq-xx.bstatic.com%2Fxdata%2Fimages%2Fhotel%2Fmax1536%2F636513811.jpg%3Fk%3Dfb6710c67fd9fa50bc6a05874c284d97ca6effda2ca1938569c620763e87fcfd%26o%3D%26a%3D2428782&p_id=13421774&webpage=luxuryhotel.guru',
];

const _demoTitles = [
  'Modern 2BR Apartment, Bole',
  'Family Villa with Garden, Ayat',
  'Cozy Studio, Sarbet',
  '3BR Residential Building, Wesen',
  'Classic Villa, CMC',
  'Office Floor, Kazanchis',
  'Sunny Apartment, Summit',
  'New Condominium, Jemo',
  'Family House, Megenagna',
  'Quiet Villa, Lebu',
  'Apartment Near AU, Mexico',
  'Modern House, CMC Michael',
  'Studio Apartment, Piassa',
  'Large Villa, Old Airport',
  'Office Suite, Bole Road',
  'Condo Unit, Goro',
  'Family Home, Gerji',
  'Townhouse, Cazanchis',
  'Apartment, Hayahulet',
  'Villa Compound, Ayat',
];

const _demoLocations = [
  'Bole Medhanialem, Addis Ababa',
  'Ayat Zone 6, Addis Ababa',
  'Sarbet, Addis Ababa',
  'Wesen, Addis Ababa',
  'CMC, Addis Ababa',
  'Kazanchis, Addis Ababa',
  'Summit, Addis Ababa',
  'Jemo, Addis Ababa',
  'Megenagna, Addis Ababa',
  'Lebu, Addis Ababa',
  'Mexico, Addis Ababa',
  'CMC Michael, Addis Ababa',
  'Piassa, Addis Ababa',
  'Old Airport, Addis Ababa',
  'Bole Road, Addis Ababa',
  'Goro, Addis Ababa',
  'Gerji, Addis Ababa',
  'Cazanchis, Addis Ababa',
  'Hayahulet, Addis Ababa',
  'Ayat, Addis Ababa',
];

const _demoOwners = [
  'Kidus Sintayehu',
  'Helen Tadesse',
  'Dawit Alemayehu',
  'Demo Owner 4',
  'Demo Owner 5',
  'Demo Owner 6',
  'Demo Owner 7',
  'Demo Owner 8',
  'Demo Owner 9',
  'Demo Owner 10',
  'Demo Owner 11',
  'Demo Owner 12',
  'Demo Owner 13',
  'Demo Owner 14',
  'Demo Owner 15',
  'Demo Owner 16',
  'Demo Owner 17',
  'Demo Owner 18',
  'Demo Owner 19',
  'Demo Owner 20',
];

const _demoTypes = [
  PropertyType.apartment,
  PropertyType.villa,
  PropertyType.apartment,
  PropertyType.house,
  PropertyType.villa,
  PropertyType.office,
  PropertyType.apartment,
  PropertyType.condominium,
  PropertyType.house,
  PropertyType.villa,
  PropertyType.apartment,
  PropertyType.house,
  PropertyType.apartment,
  PropertyType.villa,
  PropertyType.office,
  PropertyType.condominium,
  PropertyType.house,
  PropertyType.house,
  PropertyType.apartment,
  PropertyType.villa,
];

const _demoPricesEtb = [
  28500,
  52000,
  14500,
  18500000,
  32000000,
  65000,
  22000,
  26000,
  39000,
  55000,
  24000,
  16500000,
  18000,
  39500000,
  48000,
  27000,
  42000,
  65000,
  24000,
  52000,
];

const _demoBedrooms = [
  2,
  4,
  1,
  3,
  3,
  0,
  1,
  2,
  3,
  4,
  2,
  3,
  1,
  5,
  0,
  2,
  3,
  4,
  2,
  3,
];

const _demoAreas = [
  94,
  210,
  34,
  175,
  230,
  150,
  72,
  96,
  102,
  180,
  88,
  160,
  38,
  280,
  82,
  94,
  145,
  220,
  88,
  170,
];

final List<PropertyListing> mockPropertyListings = List.unmodifiable(
  List.generate(20, (index) => _demoListing(index + 1)),
);

PropertyListing _demoListing(int number) {
  final index = number - 1;
  final type = _demoTypes[index];
  final isOffice = type == PropertyType.office;
  final isSale = index == 3 || index == 4 || index == 11 || index == 13;

  return PropertyListing(
    id: _propertyId(number),
    title: _demoTitles[index],
    locationLabel: _demoLocations[index],
    region: 'Addis Ababa',
    city: 'Addis Ababa',
    woreda: _woredaFor(index),
    imageUrl: _demoImages[index % _demoImages.length],
    purpose: isSale ? ListingPurpose.sale : ListingPurpose.rent,
    type: type,
    priceEtb: _demoPricesEtb[index],
    bedrooms: _demoBedrooms[index],
    bathrooms: isOffice ? 2 : 1 + (index % 3),
    areaSquareMeters: _demoAreas[index],
    furnishingStatus: switch (index % 3) {
      0 => FurnishingStatus.semiFurnished,
      1 => FurnishingStatus.furnished,
      _ => FurnishingStatus.unfurnished,
    },
    floorLevel: isOffice ? 4 : index % 6,
    descriptionEn:
        'Verified demo listing with real photos, owner contact details, location, and chat enabled for testing.',
    descriptionAm:
        'Verified demo listing with photos, contact details, location, and chat enabled for testing.',
    sellerName: _demoOwners[index],
    ownerId: _ownerId(number),
    isVerified: true,
    qualityScore: 76 + (index % 20),
  );
}

String _propertyId(int number) {
  return 'aaaaaaa1-1000-4000-9000-${number.toString().padLeft(12, '0')}';
}

String _ownerId(int number) {
  return '20000000-0000-4000-8000-${number.toString().padLeft(12, '0')}';
}

String _woredaFor(int index) {
  return switch (index % 8) {
    0 => 'Bole',
    1 => 'Yeka',
    2 => 'Nifas Silk-Lafto',
    3 => 'Lemi Kura',
    4 => 'Kirkos',
    5 => 'Kolfe Keranio',
    6 => 'Akaky Kaliti',
    _ => 'Arada',
  };
}
