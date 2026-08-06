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
  String get homeLocationLabel => 'አዲስ አበባ';

  @override
  String get homeLocationDetail => 'ቦሌ · የተገኘ አካባቢ';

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
  String get profileSignedInMessage =>
      'ገብተዋል። የመገለጫ ማዘጋጀት እና ሚና መቀየር ከአካባቢ መጀመሪያ ሂደት በኋላ ይመጣሉ።';

  @override
  String get profileSignOut => 'ውጣ';

  @override
  String get locationOnboardingTitle => 'አካባቢዎን ይምረጡ';

  @override
  String get locationOnboardingSubtitle =>
      'BetFinder ተዛማጅ ንብረቶችን በኢትዮጵያ ለማሳየት ሀገር፣ ክልል፣ ከተማ፣ ክፍለ ከተማ እና ወረዳ ይጠቀማል።';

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
      'BetFinder በV1 ለኢትዮጵያ ብቻ ነው። የኢትዮጵያ አካባቢ በእጅ ይምረጡ።';

  @override
  String get locationErrorSaveFailed => 'አካባቢዎን ማስቀመጥ አልቻልንም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get locationErrorLoadFailed =>
      'የተቀመጠውን አካባቢዎን መጫን አልቻልንም። በእጅ ያረጋግጡ ወይም ይቀይሩ።';

  @override
  String get locationErrorUnknown => 'አካባቢዎን ማግኘት አልቻልንም። አካባቢዎን በእጅ ይምረጡ።';
}
