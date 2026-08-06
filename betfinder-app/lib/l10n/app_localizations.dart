import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_am.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('am'),
    Locale('en')
  ];

  /// No description provided for @authPhoneEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number'**
  String get authPhoneEntryTitle;

  /// No description provided for @authPhoneEntrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll text you a code to verify it\'s you.'**
  String get authPhoneEntrySubtitle;

  /// No description provided for @authPhoneEntryHint.
  ///
  /// In en, this message translates to:
  /// **'91 234 5678'**
  String get authPhoneEntryHint;

  /// No description provided for @authPhoneEntryCountryCode.
  ///
  /// In en, this message translates to:
  /// **'+251'**
  String get authPhoneEntryCountryCode;

  /// No description provided for @authPhoneEntrySendCodeButton.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get authPhoneEntrySendCodeButton;

  /// No description provided for @authPhoneEntryInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Ethiopian phone number, e.g. 091 234 5678.'**
  String get authPhoneEntryInvalidNumber;

  /// No description provided for @authErrorInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right. Please check and try again.'**
  String get authErrorInvalidCode;

  /// No description provided for @authErrorExpiredCode.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Request a new one.'**
  String get authErrorExpiredCode;

  /// No description provided for @authErrorTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get authErrorTooManyAttempts;

  /// No description provided for @authErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get authErrorUnknown;

  /// No description provided for @authOtpEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get authOtpEntryTitle;

  /// No description provided for @authOtpEntrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {phoneNumber}'**
  String authOtpEntrySubtitle(String phoneNumber);

  /// No description provided for @authOtpEntryHint.
  ///
  /// In en, this message translates to:
  /// **'000000'**
  String get authOtpEntryHint;

  /// No description provided for @authOtpEntryVerifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get authOtpEntryVerifyButton;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get navFavorites;

  /// No description provided for @navChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @homeLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Addis Ababa'**
  String get homeLocationLabel;

  /// No description provided for @homeLocationDetail.
  ///
  /// In en, this message translates to:
  /// **'Bole · detected location'**
  String get homeLocationDetail;

  /// No description provided for @homeLocationDetailDynamic.
  ///
  /// In en, this message translates to:
  /// **'{subcity} · confirmed location'**
  String homeLocationDetailDynamic(String subcity);

  /// No description provided for @homeNotificationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get homeNotificationTooltip;

  /// No description provided for @homeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by city, subcity, price, or property type'**
  String get homeSearchHint;

  /// No description provided for @homeFavoriteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save property'**
  String get homeFavoriteTooltip;

  /// No description provided for @homeCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get homeCategoryAll;

  /// No description provided for @homeCategoryRent.
  ///
  /// In en, this message translates to:
  /// **'For Rent'**
  String get homeCategoryRent;

  /// No description provided for @homeCategorySale.
  ///
  /// In en, this message translates to:
  /// **'For Sale'**
  String get homeCategorySale;

  /// No description provided for @homeCategoryApartments.
  ///
  /// In en, this message translates to:
  /// **'Apartments'**
  String get homeCategoryApartments;

  /// No description provided for @homeCategoryVillas.
  ///
  /// In en, this message translates to:
  /// **'Villas'**
  String get homeCategoryVillas;

  /// No description provided for @homeSectionNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby properties'**
  String get homeSectionNearby;

  /// No description provided for @homeSectionRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get homeSectionRecent;

  /// No description provided for @homeSectionRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get homeSectionRecommended;

  /// No description provided for @homeSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// No description provided for @homeVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get homeVerified;

  /// No description provided for @homePricePeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'/mo'**
  String get homePricePeriodMonth;

  /// No description provided for @homeFeatureComingSoon.
  ///
  /// In en, this message translates to:
  /// **'This feature is next in the MVP sequence.'**
  String get homeFeatureComingSoon;

  /// No description provided for @homeQualityScore.
  ///
  /// In en, this message translates to:
  /// **'{score}%'**
  String homeQualityScore(int score);

  /// No description provided for @homePriceEtb.
  ///
  /// In en, this message translates to:
  /// **'ETB {amount}'**
  String homePriceEtb(String amount);

  /// No description provided for @homeAreaSquareMeters.
  ///
  /// In en, this message translates to:
  /// **'{area}m²'**
  String homeAreaSquareMeters(int area);

  /// No description provided for @profileSignedInMessage.
  ///
  /// In en, this message translates to:
  /// **'You are signed in. Profile setup and role switching come after location onboarding.'**
  String get profileSignedInMessage;

  /// No description provided for @profileSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get profileSignOut;

  /// No description provided for @locationOnboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your location'**
  String get locationOnboardingTitle;

  /// No description provided for @locationOnboardingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'BetFinder uses your country, region, city, subcity, and woreda to show relevant properties in Ethiopia.'**
  String get locationOnboardingSubtitle;

  /// No description provided for @locationDetectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationDetectedLabel;

  /// No description provided for @locationCountryLabel.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get locationCountryLabel;

  /// No description provided for @locationRegionLabel.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get locationRegionLabel;

  /// No description provided for @locationCityLabel.
  ///
  /// In en, this message translates to:
  /// **'City / zone'**
  String get locationCityLabel;

  /// No description provided for @locationSubcityLabel.
  ///
  /// In en, this message translates to:
  /// **'Subcity'**
  String get locationSubcityLabel;

  /// No description provided for @locationWoredaLabel.
  ///
  /// In en, this message translates to:
  /// **'Woreda'**
  String get locationWoredaLabel;

  /// No description provided for @locationDetectButton.
  ///
  /// In en, this message translates to:
  /// **'Detect my location'**
  String get locationDetectButton;

  /// No description provided for @locationDetectingButton.
  ///
  /// In en, this message translates to:
  /// **'Detecting location...'**
  String get locationDetectingButton;

  /// No description provided for @locationManualButton.
  ///
  /// In en, this message translates to:
  /// **'Change manually'**
  String get locationManualButton;

  /// No description provided for @locationManualTitle.
  ///
  /// In en, this message translates to:
  /// **'Manual location'**
  String get locationManualTitle;

  /// No description provided for @locationManualSelectLabel.
  ///
  /// In en, this message translates to:
  /// **'Select location'**
  String get locationManualSelectLabel;

  /// No description provided for @locationConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm location'**
  String get locationConfirmButton;

  /// No description provided for @locationSavingButton.
  ///
  /// In en, this message translates to:
  /// **'Saving location...'**
  String get locationSavingButton;

  /// No description provided for @locationErrorPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission was denied. Choose your location manually.'**
  String get locationErrorPermissionDenied;

  /// No description provided for @locationErrorPermissionPermanentlyDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is blocked in system settings. Choose manually or enable location permission in settings.'**
  String get locationErrorPermissionPermanentlyDenied;

  /// No description provided for @locationErrorServiceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are turned off. Turn them on or choose your location manually.'**
  String get locationErrorServiceDisabled;

  /// No description provided for @locationErrorOutsideEthiopia.
  ///
  /// In en, this message translates to:
  /// **'BetFinder is Ethiopia-only for V1. Choose an Ethiopian location manually.'**
  String get locationErrorOutsideEthiopia;

  /// No description provided for @locationErrorSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not save your location. Please try again.'**
  String get locationErrorSaveFailed;

  /// No description provided for @locationErrorLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not load your saved location. Confirm or change it manually.'**
  String get locationErrorLoadFailed;

  /// No description provided for @locationErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'We could not detect your location. Choose your location manually.'**
  String get locationErrorUnknown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['am', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'am':
      return AppLocalizationsAm();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
