// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Amharic (`am`).
class AppLocalizationsAm extends AppLocalizations {
  AppLocalizationsAm([String locale = 'am']) : super(locale);

  @override
  String get authPhoneEntryTitle => 'የስልክ ቁጥርዎን ያስገቡ';

  @override
  String get authPhoneEntrySubtitle =>
      'እርስዎ መሆንዎን ለማረጋገጥ ኮድ በኤስ.ኤም.ኤስ እንልክልዎታለን።';

  @override
  String get authPhoneEntryHint => '91 234 5678';

  @override
  String get authPhoneEntryCountryCode => '+251';

  @override
  String get authPhoneEntrySendCodeButton => 'ኮድ ላክ';

  @override
  String get authPhoneEntryInvalidNumber =>
      'ትክክለኛ የኢትዮጵያ ስልክ ቁጥር ያስገቡ፣ ለምሳሌ 091 234 5678።';

  @override
  String get authErrorInvalidCode =>
      'ያ ኮድ ትክክል አይደለም። እባክዎ ያረጋግጡ እና እንደገና ይሞክሩ።';

  @override
  String get authErrorExpiredCode => 'ያ ኮድ ጊዜው አልፎበታል። አዲስ ኮድ ይጠይቁ።';

  @override
  String get authErrorTooManyAttempts =>
      'በጣም ብዙ ሙከራዎች። እባክዎ ትንሽ ይጠብቁ እና እንደገና ይሞክሩ።';

  @override
  String get authErrorUnknown => 'የሆነ ችግር ተከስቷል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get authOtpEntryTitle => 'ኮዱን ያስገቡ';

  @override
  String authOtpEntrySubtitle(String phoneNumber) {
    return '6 አሃዝ ኮድ ወደ $phoneNumber ልከናል';
  }

  @override
  String get authOtpEntryHint => '000000';

  @override
  String get authOtpEntryVerifyButton => 'አረጋግጥ';

  @override
  String get navHome => 'መነሻ';

  @override
  String get navSearch => 'ፍለጋ';

  @override
  String get navFavorites => 'የተቀመጡ';

  @override
  String get navChat => 'ውይይት';

  @override
  String get navProfile => 'መገለጫ';

  @override
  String get homeLocationLabel => 'አካባቢ ይምረጡ';

  @override
  String get homeLocationDetail => 'በራስ-ሰር ያግኙ ወይም በእጅ ይምረጡ';

  @override
  String homeLocationDetailDynamic(String subcity) {
    return '$subcity · የተረጋገጠ አካባቢ';
  }

  @override
  String get homeNotificationTooltip => 'ማሳወቂያዎች';

  @override
  String get homeSearchHint => 'በከተማ፣ ክፍለ ከተማ፣ ዋጋ ወይም የንብረት አይነት ይፈልጉ';

  @override
  String get homeFavoriteTooltip => 'ንብረት አስቀምጥ';

  @override
  String get homeCategoryAll => 'ሁሉም';

  @override
  String get homeCategoryRent => 'ለኪራይ';

  @override
  String get homeCategorySale => 'ለሽያጭ';

  @override
  String get homeCategoryApartments => 'አፓርታማ';

  @override
  String get homeCategoryVillas => 'ቪላ';

  @override
  String get homeCategoryStudio => 'ስቱዲዮ';

  @override
  String get homeFilterAllTypes => 'ሁሉም አይነቶች';

  @override
  String get homeFiltersLabel => 'ማጣሪያዎች';

  @override
  String get homeSectionNearby => 'በአቅራቢያ ያሉ ንብረቶች';

  @override
  String get homeSectionRecent => 'አዲስ የተጨመሩ';

  @override
  String get homeSectionRecommended => 'የሚመከሩ';

  @override
  String get homeSeeAll => 'ሁሉን ይመልከቱ';

  @override
  String get homeVerified => 'የተረጋገጠ';

  @override
  String get homePricePeriodMonth => '/ወር';

  @override
  String get homePropertyForRent => 'ለኪራይ';

  @override
  String get homePropertyForSale => 'ለሽያጭ';

  @override
  String get homeNoPhotoYet => 'እስካሁን ፎቶ የለም';

  @override
  String get homeNoListings => 'ምንም ቤት አልተገኘም';

  @override
  String get homeNoListingsSubtitle => 'ሌላ ዓላማ ወይም የንብረት አይነት ይሞክሩ።';

  @override
  String get homeFeatureComingSoon => 'ይህ ባህሪ በMVP ቅደም ተከተል ቀጣይ ነው።';

  @override
  String homeQualityScore(int score) {
    return '$score%';
  }

  @override
  String homePriceEtb(String amount) {
    return 'ETB $amount';
  }

  @override
  String homeAreaSquareMeters(int area) {
    return '${area}m²';
  }

  @override
  String get propertyViewOwnerProfile => 'የባለቤቱን መገለጫ ይመልከቱ';

  @override
  String get ownerProfileTitle => 'የባለቤት መገለጫ';

  @override
  String ownerProfileListings(int count) {
    return '$count የጸደቁ ዝርዝሮች';
  }

  @override
  String get ownerProfileUnavailable => 'ይህ የባለቤት መገለጫ አይገኝም።';

  @override
  String get profileSignedInMessage =>
      'ገብተዋል። የመገለጫ ማዘጋጀት እና ሚና መቀየር ከአካባቢ መጀመሪያ ሂደት በኋላ ይመጣሉ።';

  @override
  String get profileSignOut => 'ውጣ';

  @override
  String get commonSystem => 'ስርዓት';

  @override
  String get commonEnglish => 'እንግሊዝኛ';

  @override
  String get commonAmharic => 'አማርኛ';

  @override
  String get commonLight => 'ብሩህ';

  @override
  String get commonDark => 'ጨለማ';

  @override
  String get commonAuto => 'ራስ-ሰር';

  @override
  String get commonManual => 'በእጅ';

  @override
  String get commonEmail => 'ኢሜይል';

  @override
  String get commonPassword => 'የይለፍ ቃል';

  @override
  String get commonDone => 'ተጠናቋል';

  @override
  String get splashTagline => 'በኢትዮጵያ የታመኑ ቤቶችን ያግኙ';

  @override
  String get splashFooter => 'ቤቶች። አካባቢዎች። እምነት።';

  @override
  String get authWelcomeBack => 'እንኳን ተመለሱ';

  @override
  String get authCreateAccountTitle => 'የኔ ቤት መለያዎን ይፍጠሩ';

  @override
  String get authCreateAccountSubtitle =>
      'ቤቶችን ለማስቀመጥ፣ ከባለቤቶች ጋር ለመወያየት እና መገለጫዎን ለማስተዳደር በኢሜይል ይመዝገቡ።';

  @override
  String get authSignInSubtitle => 'በኢሜይልዎ እና በይለፍ ቃልዎ ይግቡ።';

  @override
  String get authEmailHint => 'you@example.com';

  @override
  String get authPasswordHint => 'ቢያንስ 6 ፊደላት';

  @override
  String get authCreateAccountButton => 'መለያ ፍጠር';

  @override
  String get authSignInButton => 'ግባ';

  @override
  String get authForgotPassword => 'የይለፍ ቃል ረሱ?';

  @override
  String get authSendingResetEmail => 'የመቀየሪያ ኢሜይል በመላክ ላይ...';

  @override
  String get authAlreadyHaveAccount => 'መለያ አለዎት? ይግቡ';

  @override
  String get authNewHere => 'አዲስ ነዎት? መለያ ይፍጠሩ';

  @override
  String get profileAccountTitle => 'መለያ';

  @override
  String get profileRenter => 'ተከራይ';

  @override
  String get profileLandlord => 'አከራይ';

  @override
  String get profileSeller => 'ሻጭ';

  @override
  String get navNotifications => 'ማሳወቂያዎች';

  @override
  String get navMyListings => 'የእኔ ዝርዝሮች';

  @override
  String get navAddListing => 'ዝርዝር ጨምር';

  @override
  String get navInquiries => 'ጥያቄዎች';

  @override
  String get profileSavedHomesLabel => 'የተቀመጡ ቤቶች';

  @override
  String get profileActiveListingsLabel => 'ንቁ ዝርዝሮች';

  @override
  String get profileInquiriesLabel => 'ጥያቄዎች';

  @override
  String get profileEditButton => 'መገለጫ አስተካክል';

  @override
  String get roleModeLabel => 'ንቁ ሁነታ';

  @override
  String get roleSwitchedToRenter => 'ወደ ተከራይ ሁነታ ተቀይሯል';

  @override
  String get roleSwitchedToSeller => 'ወደ ሻጭ ሁነታ ተቀይሯል';

  @override
  String get roleSwitchFailed => 'ሁነታውን መቀየር አልተቻለም። እንደገና ይሞክሩ።';

  @override
  String get becomeSellerButton => 'ሻጭ ይሁኑ';

  @override
  String get becomeSellerTitle => 'ሻጭ ይሁኑ';

  @override
  String get becomeSellerExplanation =>
      'የሻጭ ሁነታ ንብረት እንዲያስገቡ እና ጥያቄዎችን እንዲቀበሉ ያስችላል። የተከራይ ባህሪያትዎን ይዘው በማንኛውም ጊዜ ሁነታ መቀየር ይችላሉ።';

  @override
  String get becomeSellerPhoneVerified => 'የተረጋገጠ ስልክ';

  @override
  String get becomeSellerPhoneRequired => 'የሻጭ ሁነታን ከማንቃትዎ በፊት ስልክዎን ያረጋግጡ።';

  @override
  String get becomeSellerTerms =>
      'የሻጭ ውሎችን ተቀብያለሁ እና ትክክለኛ የንብረት መረጃ ለማቅረብ እስማማለሁ።';

  @override
  String get becomeSellerAcceptTerms => 'ለመቀጠል የሻጭ ውሎችን ይቀበሉ።';

  @override
  String get disableSellerModeButton => 'የሻጭ ሁነታን አጥፋ';

  @override
  String get disableSellerModeTitle => 'የሻጭ ሁነታን ማጥፋት?';

  @override
  String get disableSellerModeExplanation =>
      'የሻጭ መሳሪያዎችን ማግኘት ያቆማሉ። ከማጥፋትዎ በፊት ንቁ ዝርዝሮችን ያስቀምጡ ወይም ያስተላልፉ።';

  @override
  String get disableSellerModeBlocked => 'መጀመሪያ ንቁ ዝርዝሮችን ያስቀምጡ ወይም ያስተላልፉ።';

  @override
  String get roleSellerDisabled => 'የሻጭ ሁነታ ጠፍቷል';

  @override
  String get commonCancel => 'ይቅር';

  @override
  String get commonRetry => 'እንደገና ይሞክሩ';

  @override
  String profileSavedHomes(int count) {
    return 'የተቀመጡ ቤቶች: $count';
  }

  @override
  String profileActiveListings(int count) {
    return 'ንቁ ዝርዝሮች: $count';
  }

  @override
  String get profileDangerZone => 'አደገኛ ክፍል';

  @override
  String get profileDeleteTypeConfirm => 'ለማረጋገጥ DELETE ብለው ይጻፉ';

  @override
  String get profileDefaultName => 'የኔ ቤት ተጠቃሚ';

  @override
  String get profileCompleteDetails => 'የመገለጫ መረጃዎን ከታች ያሟሉ።';

  @override
  String get profilePreferencesTitle => 'ምርጫዎች';

  @override
  String get profileThemeLabel => 'ገጽታ';

  @override
  String get profileLanguageLabel => 'ቋንቋ';

  @override
  String get profileLocationTitle => 'አካባቢ';

  @override
  String get profileSaveLocation => 'አካባቢ አስቀምጥ';

  @override
  String get profileSavingLocation => 'አካባቢ በማስቀመጥ ላይ...';

  @override
  String get profileDetailsTitle => 'የመገለጫ መረጃ';

  @override
  String get profileDetailsSubtitle => 'ስም፣ የአባት ስም፣ ስልክ፣ ኢሜይል እና ፎቶ ያዘምኑ።';

  @override
  String get profileNameLabel => 'ስም';

  @override
  String get profileFatherNameLabel => 'የአባት ስም';

  @override
  String get profilePhoneNumberLabel => 'ስልክ ቁጥር';

  @override
  String get profilePhoneHint => '+2519xxxxxxxx';

  @override
  String get profileChangePhotoTooltip => 'የመገለጫ ፎቶ ቀይር';

  @override
  String get profileRemovePhotoTooltip => 'የመገለጫ ፎቶ አስወግድ';

  @override
  String get profileSaveButton => 'መገለጫ አስቀምጥ';

  @override
  String get profileSellerToolsTitle => 'የሻጭ መሳሪያዎች';

  @override
  String get profileSellerToolsSellerSubtitle =>
      'የቤት ፎቶዎችን ይጫኑ እና ንብረትዎን ያስገቡ።';

  @override
  String get profileSellerToolsBuyerSubtitle =>
      'ቤት ማከራየት ወይም መሸጥ ይፈልጋሉ? እዚህ ይለጥፉ።';

  @override
  String get profilePostPropertyWithPhotos => 'ንብረት ከፎቶዎች ጋር ለጥፍ';

  @override
  String get favoritesSavedSession => 'ያስቀመጧቸው ቤቶች በዚህ የሙከራ ጊዜ እዚህ ይቆያሉ።';

  @override
  String get favoritesEmptyTitle => 'እስካሁን የተቀመጠ የለም';

  @override
  String get favoritesEmptySubtitle => 'ንብረት ለማስቀመጥ የልብ ምልክቱን ይንኩ።';

  @override
  String get favoritesExplore => 'ንብረቶችን ፈልግ';

  @override
  String get chatTitle => 'ውይይቶች';

  @override
  String get chatNewTooltip => 'አዲስ ውይይት';

  @override
  String get chatNewMessage => 'አዲስ ውይይት ለመጀመር ንብረት ይክፈቱ እና Contact ይንኩ።';

  @override
  String get chatInputHint => 'መልእክት ይጻፉ';

  @override
  String get chatSendTooltip => 'ላክ';

  @override
  String get notificationsTitle => 'ማሳወቂያዎች';

  @override
  String get notificationsVerifiedTitle => 'የተረጋገጡ ዝርዝሮች ቅድሚያ ያገኛሉ';

  @override
  String get notificationsVerifiedSubtitle =>
      'የባለቤት ማሳወቂያዎች እና የተቀመጡ ፍለጋ ማሳወቂያዎች እዚህ ይታያሉ።';

  @override
  String get locationOnboardingTitle => 'አካባቢዎን ይምረጡ';

  @override
  String get locationOnboardingSubtitle =>
      'የኔ ቤት ተዛማጅ ንብረቶችን በኢትዮጵያ ለማሳየት ሀገር፣ ክልል፣ ከተማ፣ ክፍለ ከተማ እና ወረዳ ይጠቀማል።';

  @override
  String get locationDetectedLabel => 'አካባቢ';

  @override
  String get locationCountryLabel => 'ሀገር';

  @override
  String get locationRegionLabel => 'ክልል';

  @override
  String get locationCityLabel => 'ከተማ / ዞን';

  @override
  String get locationSubcityLabel => 'ክፍለ ከተማ';

  @override
  String get locationWoredaLabel => 'ወረዳ';

  @override
  String get locationDetectButton => 'አካባቢዬን ፈልግ';

  @override
  String get locationDetectingButton => 'አካባቢ በመፈለግ ላይ...';

  @override
  String get locationManualButton => 'በእጅ ቀይር';

  @override
  String get locationManualTitle => 'በእጅ የሚመረጥ አካባቢ';

  @override
  String get locationManualSelectLabel => 'አካባቢ ይምረጡ';

  @override
  String get locationPendingText => 'ያሉበትን አካባቢ ያግኙ ወይም በእጅ ይምረጡ።';

  @override
  String get locationConfirmButton => 'አካባቢ አረጋግጥ';

  @override
  String get locationSavingButton => 'አካባቢ በማስቀመጥ ላይ...';

  @override
  String get locationErrorPermissionDenied =>
      'የአካባቢ ፈቃድ ተከልክሏል። አካባቢዎን በእጅ ይምረጡ።';

  @override
  String get locationErrorPermissionPermanentlyDenied =>
      'የአካባቢ ፈቃድ በስርዓት ቅንብሮች ታግዷል። በእጅ ይምረጡ ወይም ፈቃዱን በቅንብሮች ያብሩ።';

  @override
  String get locationErrorServiceDisabled =>
      'የአካባቢ አገልግሎት ጠፍቷል። ያብሩት ወይም አካባቢዎን በእጅ ይምረጡ።';

  @override
  String get locationErrorOutsideEthiopia =>
      'የኔ ቤት በV1 ለኢትዮጵያ ብቻ ነው። የኢትዮጵያ አካባቢ በእጅ ይምረጡ።';

  @override
  String get locationErrorSaveFailed => 'አካባቢዎን ማስቀመጥ አልቻልንም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get locationErrorLoadFailed =>
      'የተቀመጠውን አካባቢዎን መጫን አልቻልንም። በእጅ ያረጋግጡ ወይም ይቀይሩ።';

  @override
  String get locationErrorUnknown => 'አካባቢዎን ማግኘት አልቻልንም። አካባቢዎን በእጅ ይምረጡ።';
}
