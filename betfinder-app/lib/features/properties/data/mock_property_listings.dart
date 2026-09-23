import '../domain/entities/property_listing.dart';

const _ownerKidusId = '20000000-0000-4000-8000-000000000001';
const _ownerHelenId = '20000000-0000-4000-8000-000000000002';
const _ownerDawitId = '20000000-0000-4000-8000-000000000003';

const List<PropertyListing> mockPropertyListings = [
  PropertyListing(
    id: 'aaaaaaa1-1000-4000-9000-000000000001',
    title: 'Modern 2BR Apartment, Bole',
    locationLabel: 'Bole Medhanialem, Addis Ababa',
    region: 'Addis Ababa',
    city: 'Addis Ababa',
    woreda: 'Bole',
    imageUrl:
        'https://d2r4axsrvib8z2.cloudfront.net/1749902913166_m0uyvutxzo_1749902818877_6czhkb3nfkg_photo_20250614_150158.webp',
    purpose: ListingPurpose.rent,
    type: PropertyType.apartment,
    priceEtb: 28500,
    bedrooms: 2,
    bathrooms: 2,
    areaSquareMeters: 120,
    furnishingStatus: FurnishingStatus.semiFurnished,
    floorLevel: 3,
    descriptionEn:
        'Bright apartment close to Bole Medhanialem with secure compound access, balcony, backup water, and easy road access.',
    descriptionAm:
        'በቦሌ መድኃኔዓለም አካባቢ የሚገኝ ብሩህ አፓርታማ፣ የተጠበቀ ግቢ፣ በረንዳ፣ የውሃ ባክአፕ እና ቀላል የመንገድ መዳረሻ ያለው።',
    sellerName: 'Kidus Sintayehu',
    ownerId: _ownerKidusId,
    isVerified: true,
    qualityScore: 88,
  ),
  PropertyListing(
    id: 'aaaaaaa1-1000-4000-9000-000000000002',
    title: 'Family Villa with Garden, Ayat',
    locationLabel: 'Ayat Zone 6, Addis Ababa',
    region: 'Addis Ababa',
    city: 'Addis Ababa',
    woreda: 'Yeka',
    imageUrl:
        'https://a0.muscache.com/im/pictures/hosting/Hosting-1435229331070802750/original/13555514-706b-44d0-87d8-a1754437ea17.jpeg?im_w=720',
    purpose: ListingPurpose.rent,
    type: PropertyType.villa,
    priceEtb: 65000,
    bedrooms: 4,
    bathrooms: 3,
    areaSquareMeters: 260,
    furnishingStatus: FurnishingStatus.furnished,
    floorLevel: 0,
    descriptionEn:
        'Private villa in Ayat with a garden, tiled compound, parking, modern kitchen, and rooms suitable for a family.',
    descriptionAm:
        'በአያት የሚገኝ የግል ቪላ፣ ግቢ አትክልት፣ የተጠረበ ግቢ፣ መኪና ማቆሚያ፣ ዘመናዊ ኩሽና እና ለቤተሰብ የሚስማማ ክፍሎች ያሉት።',
    sellerName: 'Helen Tadesse',
    ownerId: _ownerHelenId,
    isVerified: true,
    qualityScore: 93,
  ),
  PropertyListing(
    id: 'aaaaaaa1-1000-4000-9000-000000000003',
    title: 'Cozy Studio, Sarbet',
    locationLabel: 'Sarbet, Addis Ababa',
    region: 'Addis Ababa',
    city: 'Addis Ababa',
    woreda: 'Nifas Silk-Lafto',
    imageUrl:
        'https://q-xx.bstatic.com/xdata/images/hotel/max1280x900/604923293.jpg?a=2237691&k=527d1ea049edb9e1cac89c680f7864d0c744b1c76655252f9c2acbfce9854600&o=',
    purpose: ListingPurpose.rent,
    type: PropertyType.condominium,
    priceEtb: 12000,
    bedrooms: 1,
    bathrooms: 1,
    areaSquareMeters: 45,
    furnishingStatus: FurnishingStatus.unfurnished,
    floorLevel: 2,
    descriptionEn:
        'Compact studio near Sarbet with good transport access, reliable electricity, and a clean compound.',
    descriptionAm:
        'በሳርቤት አካባቢ የሚገኝ ትንሽ ስቱዲዮ፣ ጥሩ የትራንስፖርት መዳረሻ፣ የተረጋጋ መብራት እና ንጹህ ግቢ ያለው።',
    sellerName: 'Dawit Alemayehu',
    ownerId: _ownerDawitId,
    isVerified: true,
    qualityScore: 76,
  ),
  PropertyListing(
    id: 'aaaaaaa1-1000-4000-9000-000000000004',
    title: '3BR Residential Building, Wesen',
    locationLabel: 'Wesen, Addis Ababa',
    region: 'Addis Ababa',
    city: 'Addis Ababa',
    woreda: 'Yeka',
    imageUrl:
        'https://d2r4axsrvib8z2.cloudfront.net/small_1762330698115_5eqpbjt1nzx_1762330617566_6fqxtkjshj_photo_20251105_104529.webp',
    purpose: ListingPurpose.sale,
    type: PropertyType.house,
    priceEtb: 4200000,
    bedrooms: 3,
    bathrooms: 3,
    areaSquareMeters: 210,
    furnishingStatus: FurnishingStatus.semiFurnished,
    floorLevel: 0,
    descriptionEn:
        'New residential building around Wesen with modern balconies, parking space, and strong rental potential.',
    descriptionAm:
        'በወሰን አካባቢ የሚገኝ አዲስ የመኖሪያ ሕንፃ፣ ዘመናዊ በረንዳዎች፣ መኪና ማቆሚያ እና ጥሩ የኪራይ እድል ያለው።',
    sellerName: 'Kidus Sintayehu',
    ownerId: _ownerKidusId,
    isVerified: true,
    qualityScore: 91,
  ),
  PropertyListing(
    id: 'aaaaaaa1-1000-4000-9000-000000000005',
    title: 'Classic Villa, CMC',
    locationLabel: 'CMC, Addis Ababa',
    region: 'Addis Ababa',
    city: 'Addis Ababa',
    woreda: 'Yeka',
    imageUrl:
        'https://d2r4axsrvib8z2.cloudfront.net/small_1753343606151_852svr1wubp_1753343416261_t6yzrc1zpy_photo_20250722_111648.webp',
    purpose: ListingPurpose.sale,
    type: PropertyType.villa,
    priceEtb: 8900000,
    bedrooms: 5,
    bathrooms: 4,
    areaSquareMeters: 360,
    furnishingStatus: FurnishingStatus.furnished,
    floorLevel: 0,
    descriptionEn:
        'Elegant CMC villa with front lawn, carport, servant quarter, and large family living area.',
    descriptionAm:
        'በሲኤምሲ የሚገኝ ውብ ቪላ፣ የፊት ሣር ግቢ፣ መኪና ማቆሚያ፣ የሰራተኛ ክፍል እና ሰፊ የቤተሰብ መኖሪያ ቦታ ያለው።',
    sellerName: 'Helen Tadesse',
    ownerId: _ownerHelenId,
    isVerified: true,
    qualityScore: 94,
  ),
  PropertyListing(
    id: 'aaaaaaa1-1000-4000-9000-000000000006',
    title: 'Office Floor, Kazanchis',
    locationLabel: 'Kazanchis, Addis Ababa',
    region: 'Addis Ababa',
    city: 'Addis Ababa',
    woreda: 'Kirkos',
    imageUrl:
        'https://images.luxuryhotel.guru/hotelimage.php?code=8becd9fcf6ee948a693b2f49ba13a1b9&link=https%3A%2F%2Fsubdomain.cloudimg.io%2Fcrop%2F1536x1152%2Fq70.fcontrast10.fbright0.fsharp5%2Fhttps%3A%2F%2Fq-xx.bstatic.com%2Fxdata%2Fimages%2Fhotel%2Fmax1536%2F636513811.jpg%3Fk%3Dfb6710c67fd9fa50bc6a05874c284d97ca6effda2ca1938569c620763e87fcfd%26o%3D%26a%3D2428782&p_id=13421774&webpage=luxuryhotel.guru',
    purpose: ListingPurpose.rent,
    type: PropertyType.office,
    priceEtb: 95000,
    bedrooms: 0,
    bathrooms: 2,
    areaSquareMeters: 180,
    furnishingStatus: FurnishingStatus.unfurnished,
    floorLevel: 4,
    descriptionEn:
        'Office-ready floor in Kazanchis with reception area, meeting rooms, elevator access, and nearby business services.',
    descriptionAm:
        'በካዛንቺስ የሚገኝ ለቢሮ ዝግጁ ፎቅ፣ መቀበያ ቦታ፣ የስብሰባ ክፍሎች፣ ሊፍት እና ቅርብ የንግድ አገልግሎቶች ያሉት።',
    sellerName: 'Dawit Alemayehu',
    ownerId: _ownerDawitId,
    isVerified: true,
    qualityScore: 83,
  ),
];
