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
  String get homeLocationLabel => 'Choose location';

  @override
  String get homeLocationDetail => 'Detect automatically or choose manually';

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
  String get homeCategoryStudio => 'Studio';

  @override
  String get homeFilterAllTypes => 'All types';

  @override
  String get homeFiltersLabel => 'Filters';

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
  String get homePropertyForRent => 'For rent';

  @override
  String get homePropertyForSale => 'For sale';

  @override
  String get homeNoPhotoYet => 'No photo yet';

  @override
  String get homeNoListings => 'No homes found';

  @override
  String get homeNoListingsSubtitle =>
      'Try a different purpose or property type.';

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
  String get propertyViewOwnerProfile => 'View owner profile';

  @override
  String get ownerProfileTitle => 'Owner profile';

  @override
  String ownerProfileListings(int count) {
    return '$count approved listings';
  }

  @override
  String get ownerProfileUnavailable => 'This owner profile is not available.';

  @override
  String get profileSignedInMessage =>
      'You are signed in. Profile setup and role switching come after location onboarding.';

  @override
  String get profileSignOut => 'Sign out';

  @override
  String get commonSystem => 'System';

  @override
  String get commonEnglish => 'English';

  @override
  String get commonAmharic => 'Amharic';

  @override
  String get commonLight => 'Light';

  @override
  String get commonDark => 'Dark';

  @override
  String get commonAuto => 'Auto';

  @override
  String get commonManual => 'Manual';

  @override
  String get commonEmail => 'Email';

  @override
  String get commonPassword => 'Password';

  @override
  String get commonDone => 'Done';

  @override
  String get splashTagline => 'Find trusted homes in Ethiopia';

  @override
  String get splashFooter => 'Homes. Locations. Confidence.';

  @override
  String get authWelcomeBack => 'Welcome back';

  @override
  String get authCreateAccountTitle => 'Create your የኔ ቤት account';

  @override
  String get authCreateAccountSubtitle =>
      'Sign up with email to save homes, chat with owners, and manage your profile.';

  @override
  String get authSignInSubtitle => 'Sign in with your email and password.';

  @override
  String get authEmailHint => 'you@example.com';

  @override
  String get authPasswordHint => 'At least 6 characters';

  @override
  String get authCreateAccountButton => 'Create account';

  @override
  String get authSignInButton => 'Sign in';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authSendingResetEmail => 'Sending reset email...';

  @override
  String get authAlreadyHaveAccount => 'Already have an account? Sign in';

  @override
  String get authNewHere => 'New here? Create an account';

  @override
  String get profileAccountTitle => 'Account';

  @override
  String get profileRenter => 'Renter';

  @override
  String get profileLandlord => 'Landlord';

  @override
  String get profileSeller => 'Seller';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get navMyListings => 'My listings';

  @override
  String get navAddListing => 'Add listing';

  @override
  String get navInquiries => 'Inquiries';

  @override
  String get profileSavedHomesLabel => 'Saved homes';

  @override
  String get profileActiveListingsLabel => 'Active listings';

  @override
  String get profileInquiriesLabel => 'Inquiries';

  @override
  String get profileEditButton => 'Edit profile';

  @override
  String get roleModeLabel => 'Active mode';

  @override
  String get roleSwitchedToRenter => 'Switched to Renter mode';

  @override
  String get roleSwitchedToSeller => 'Switched to Seller mode';

  @override
  String get roleSwitchFailed => 'Couldn\'t switch role. Try again.';

  @override
  String get becomeSellerButton => 'Become a seller';

  @override
  String get becomeSellerTitle => 'Become a seller';

  @override
  String get becomeSellerExplanation =>
      'Seller mode lets you list properties and receive inquiries. You can keep renter features and switch modes any time.';

  @override
  String get becomeSellerPhoneVerified => 'Verified phone';

  @override
  String get becomeSellerPhoneRequired =>
      'Verify a phone number before enabling Seller mode.';

  @override
  String get becomeSellerTerms =>
      'I accept the seller terms and agree to provide accurate listing information.';

  @override
  String get becomeSellerAcceptTerms => 'Accept the seller terms to continue.';

  @override
  String get disableSellerModeButton => 'Disable seller mode';

  @override
  String get disableSellerModeTitle => 'Disable seller mode?';

  @override
  String get disableSellerModeExplanation =>
      'You will lose seller tools. Archive or transfer your active listings before disabling seller mode.';

  @override
  String get disableSellerModeBlocked =>
      'Archive or transfer your active listings first.';

  @override
  String get roleSellerDisabled => 'Seller mode disabled';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonRetry => 'Retry';

  @override
  String profileSavedHomes(int count) {
    return 'Saved homes: $count';
  }

  @override
  String profileActiveListings(int count) {
    return 'Active listings: $count';
  }

  @override
  String get profileDangerZone => 'Danger zone';

  @override
  String get profileDeleteTypeConfirm => 'Type DELETE to confirm';

  @override
  String get profileDefaultName => 'የኔ ቤት user';

  @override
  String get profileCompleteDetails => 'Complete your profile details below.';

  @override
  String get profilePreferencesTitle => 'Preferences';

  @override
  String get profileThemeLabel => 'Theme';

  @override
  String get profileLanguageLabel => 'Language';

  @override
  String get profileLocationTitle => 'Location';

  @override
  String get profileSaveLocation => 'Save location';

  @override
  String get profileSavingLocation => 'Saving location...';

  @override
  String get profileDetailsTitle => 'Profile details';

  @override
  String get profileDetailsSubtitle =>
      'Update your name, father name, phone, email, and photo.';

  @override
  String get profileNameLabel => 'Name';

  @override
  String get profileFatherNameLabel => 'Father\'s name';

  @override
  String get profilePhoneNumberLabel => 'Phone number';

  @override
  String get profilePhoneHint => '+2519xxxxxxxx';

  @override
  String get profileChangePhotoTooltip => 'Change profile photo';

  @override
  String get profileRemovePhotoTooltip => 'Remove profile photo';

  @override
  String get profileSaveButton => 'Save profile';

  @override
  String get profileSellerToolsTitle => 'Seller tools';

  @override
  String get profileSellerToolsSellerSubtitle =>
      'Upload house photos and submit your property.';

  @override
  String get profileSellerToolsBuyerSubtitle =>
      'Need to rent or sell a house? Post it here.';

  @override
  String get profilePostPropertyWithPhotos => 'Post property with photos';

  @override
  String get favoritesSavedSession =>
      'Saved homes stay here during this test session.';

  @override
  String get favoritesEmptyTitle => 'No favorites yet';

  @override
  String get favoritesEmptySubtitle =>
      'Tap the heart on a property to save it here.';

  @override
  String get favoritesExplore => 'Explore properties';

  @override
  String get chatTitle => 'Chats';

  @override
  String get chatNewTooltip => 'New chat';

  @override
  String get chatNewMessage =>
      'Open a property and tap Contact to start a new chat.';

  @override
  String get chatInputHint => 'Write a message';

  @override
  String get chatSendTooltip => 'Send';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsVerifiedTitle => 'Verified listings are prioritized';

  @override
  String get notificationsVerifiedSubtitle =>
      'Owner alerts and saved-search notifications will appear here.';

  @override
  String get locationOnboardingTitle => 'Choose your location';

  @override
  String get locationOnboardingSubtitle =>
      'የኔ ቤት uses your country, region, city, subcity, and woreda to show relevant properties in Ethiopia.';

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
  String get locationPendingText =>
      'Detect your current location or choose manually.';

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
      'የኔ ቤት is Ethiopia-only for V1. Choose an Ethiopian location manually.';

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
