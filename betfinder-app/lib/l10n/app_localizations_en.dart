// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get authPhoneEntryTitle => 'Enter your phone number';

  @override
  String get authPhoneEntrySubtitle =>
      'We\'ll text you a code to verify it\'s you.';

  @override
  String get authPhoneEntryHint => '91 234 5678';

  @override
  String get authPhoneEntryCountryCode => '+251';

  @override
  String get authPhoneEntrySendCodeButton => 'Send code';

  @override
  String get authPhoneEntryInvalidNumber =>
      'Enter a valid Ethiopian phone number, e.g. 091 234 5678.';

  @override
  String get authErrorInvalidCode =>
      'That code isn\'t right. Please check and try again.';

  @override
  String get authErrorExpiredCode =>
      'That code has expired. Request a new one.';

  @override
  String get authErrorTooManyAttempts =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get authErrorUnknown => 'Something went wrong. Please try again.';

  @override
  String get authOtpEntryTitle => 'Enter the code';

  @override
  String authOtpEntrySubtitle(String phoneNumber) {
    return 'We sent a 6-digit code to $phoneNumber';
  }

  @override
  String get authOtpEntryHint => '000000';

  @override
  String get authOtpEntryVerifyButton => 'Verify';

  @override
  String get navHome => 'Home';

  @override
  String get navSearch => 'Search';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get navChat => 'Chat';

  @override
  String get navProfile => 'Profile';

  @override
  String get homeLocationLabel => 'Addis Ababa';

  @override
  String get homeLocationDetail => 'Bole · detected location';

  @override
  String homeLocationDetailDynamic(String subcity) {
    return '$subcity · confirmed location';
  }

  @override
  String get homeNotificationTooltip => 'Notifications';

  @override
  String get homeSearchHint =>
      'Search by city, subcity, price, or property type';

  @override
  String get homeFavoriteTooltip => 'Save property';

  @override
  String get homeCategoryAll => 'All';

  @override
  String get homeCategoryRent => 'For Rent';

  @override
  String get homeCategorySale => 'For Sale';

  @override
  String get homeCategoryApartments => 'Apartments';

  @override
  String get homeCategoryVillas => 'Villas';

  @override
  String get homeSectionNearby => 'Nearby properties';

  @override
  String get homeSectionRecent => 'Recently added';

  @override
  String get homeSectionRecommended => 'Recommended';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get homeVerified => 'Verified';

  @override
  String get homePricePeriodMonth => '/mo';

  @override
  String get homeFeatureComingSoon =>
      'This feature is next in the MVP sequence.';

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
      'You are signed in. Profile setup and role switching come after location onboarding.';

  @override
  String get profileSignOut => 'Sign out';

  @override
  String get locationOnboardingTitle => 'Choose your location';

  @override
  String get locationOnboardingSubtitle =>
      'BetFinder uses your country, region, city, subcity, and woreda to show relevant properties in Ethiopia.';

  @override
  String get locationDetectedLabel => 'Location';

  @override
  String get locationCountryLabel => 'Country';

  @override
  String get locationRegionLabel => 'Region';

  @override
  String get locationCityLabel => 'City / zone';

  @override
  String get locationSubcityLabel => 'Subcity';

  @override
  String get locationWoredaLabel => 'Woreda';

  @override
  String get locationDetectButton => 'Detect my location';

  @override
  String get locationDetectingButton => 'Detecting location...';

  @override
  String get locationManualButton => 'Change manually';

  @override
  String get locationManualTitle => 'Manual location';

  @override
  String get locationManualSelectLabel => 'Select location';

  @override
  String get locationConfirmButton => 'Confirm location';

  @override
  String get locationSavingButton => 'Saving location...';

  @override
  String get locationErrorPermissionDenied =>
      'Location permission was denied. Choose your location manually.';

  @override
  String get locationErrorPermissionPermanentlyDenied =>
      'Location permission is blocked in system settings. Choose manually or enable location permission in settings.';

  @override
  String get locationErrorServiceDisabled =>
      'Location services are turned off. Turn them on or choose your location manually.';

  @override
  String get locationErrorOutsideEthiopia =>
      'BetFinder is Ethiopia-only for V1. Choose an Ethiopian location manually.';

  @override
  String get locationErrorSaveFailed =>
      'We could not save your location. Please try again.';

  @override
  String get locationErrorLoadFailed =>
      'We could not load your saved location. Confirm or change it manually.';

  @override
  String get locationErrorUnknown =>
      'We could not detect your location. Choose your location manually.';
}
