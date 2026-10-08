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
  /// **'Choose location'**
  String get homeLocationLabel;

  /// No description provided for @homeLocationDetail.
  ///
  /// In en, this message translates to:
  /// **'Detect automatically or choose manually'**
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

  /// No description provided for @homeCategoryStudio.
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get homeCategoryStudio;

  /// No description provided for @homeFilterAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get homeFilterAllTypes;

  /// No description provided for @homeFiltersLabel.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get homeFiltersLabel;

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

  /// No description provided for @homePropertyForRent.
  ///
  /// In en, this message translates to:
  /// **'For rent'**
  String get homePropertyForRent;

  /// No description provided for @homePropertyForSale.
  ///
  /// In en, this message translates to:
  /// **'For sale'**
  String get homePropertyForSale;

  /// No description provided for @homeNoPhotoYet.
  ///
  /// In en, this message translates to:
  /// **'No photo yet'**
  String get homeNoPhotoYet;

  /// No description provided for @homeNoListings.
  ///
  /// In en, this message translates to:
  /// **'No homes found'**
  String get homeNoListings;

  /// No description provided for @homeNoListingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try a different purpose or property type.'**
  String get homeNoListingsSubtitle;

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

  /// No description provided for @propertyViewOwnerProfile.
  ///
  /// In en, this message translates to:
  /// **'View owner profile'**
  String get propertyViewOwnerProfile;

  /// No description provided for @ownerProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Owner profile'**
  String get ownerProfileTitle;

  /// No description provided for @ownerProfileListings.
  ///
  /// In en, this message translates to:
  /// **'{count} approved listings'**
  String ownerProfileListings(int count);

  /// No description provided for @ownerProfileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This owner profile is not available.'**
  String get ownerProfileUnavailable;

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

  /// No description provided for @commonSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get commonSystem;

  /// No description provided for @commonEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get commonEnglish;

  /// No description provided for @commonAmharic.
  ///
  /// In en, this message translates to:
  /// **'Amharic'**
  String get commonAmharic;

  /// No description provided for @commonLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get commonLight;

  /// No description provided for @commonDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get commonDark;

  /// No description provided for @commonAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get commonAuto;

  /// No description provided for @commonManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get commonManual;

  /// No description provided for @commonEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get commonEmail;

  /// No description provided for @commonPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get commonPassword;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'Find trusted homes in Ethiopia'**
  String get splashTagline;

  /// No description provided for @splashFooter.
  ///
  /// In en, this message translates to:
  /// **'Homes. Locations. Confidence.'**
  String get splashFooter;

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get authWelcomeBack;

  /// No description provided for @authCreateAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your የኔ ቤት account'**
  String get authCreateAccountTitle;

  /// No description provided for @authCreateAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign up with email to save homes, chat with owners, and manage your profile.'**
  String get authCreateAccountSubtitle;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your email and password.'**
  String get authSignInSubtitle;

  /// No description provided for @authEmailHint.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get authEmailHint;

  /// No description provided for @authPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get authPasswordHint;

  /// No description provided for @authCreateAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccountButton;

  /// No description provided for @authSignInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignInButton;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authSendingResetEmail.
  ///
  /// In en, this message translates to:
  /// **'Sending reset email...'**
  String get authSendingResetEmail;

  /// No description provided for @authAlreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get authAlreadyHaveAccount;

  /// No description provided for @authNewHere.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get authNewHere;

  /// No description provided for @profileAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get profileAccountTitle;

  /// No description provided for @profileRenter.
  ///
  /// In en, this message translates to:
  /// **'Renter'**
  String get profileRenter;

  /// No description provided for @profileLandlord.
  ///
  /// In en, this message translates to:
  /// **'Landlord'**
  String get profileLandlord;

  /// No description provided for @profileSeller.
  ///
  /// In en, this message translates to:
  /// **'Seller'**
  String get profileSeller;

  /// No description provided for @navNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get navNotifications;

  /// No description provided for @navMyListings.
  ///
  /// In en, this message translates to:
  /// **'My listings'**
  String get navMyListings;

  /// No description provided for @navAddListing.
  ///
  /// In en, this message translates to:
  /// **'Add listing'**
  String get navAddListing;

  /// No description provided for @navInquiries.
  ///
  /// In en, this message translates to:
  /// **'Inquiries'**
  String get navInquiries;

  /// No description provided for @profileSavedHomesLabel.
  ///
  /// In en, this message translates to:
  /// **'Saved homes'**
  String get profileSavedHomesLabel;

  /// No description provided for @profileActiveListingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Active listings'**
  String get profileActiveListingsLabel;

  /// No description provided for @profileInquiriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Inquiries'**
  String get profileInquiriesLabel;

  /// No description provided for @profileEditButton.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEditButton;

  /// No description provided for @roleModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Active mode'**
  String get roleModeLabel;

  /// No description provided for @roleSwitchedToRenter.
  ///
  /// In en, this message translates to:
  /// **'Switched to Renter mode'**
  String get roleSwitchedToRenter;

  /// No description provided for @roleSwitchedToSeller.
  ///
  /// In en, this message translates to:
  /// **'Switched to Seller mode'**
  String get roleSwitchedToSeller;

  /// No description provided for @roleSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t switch role. Try again.'**
  String get roleSwitchFailed;

  /// No description provided for @becomeSellerButton.
  ///
  /// In en, this message translates to:
  /// **'Become a seller'**
  String get becomeSellerButton;

  /// No description provided for @becomeSellerTitle.
  ///
  /// In en, this message translates to:
  /// **'Become a seller'**
  String get becomeSellerTitle;

  /// No description provided for @becomeSellerExplanation.
  ///
  /// In en, this message translates to:
  /// **'Seller mode lets you list properties and receive inquiries. You can keep renter features and switch modes any time.'**
  String get becomeSellerExplanation;

  /// No description provided for @becomeSellerPhoneVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified phone'**
  String get becomeSellerPhoneVerified;

  /// No description provided for @becomeSellerPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Verify a phone number before enabling Seller mode.'**
  String get becomeSellerPhoneRequired;

  /// No description provided for @becomeSellerTerms.
  ///
  /// In en, this message translates to:
  /// **'I accept the seller terms and agree to provide accurate listing information.'**
  String get becomeSellerTerms;

  /// No description provided for @becomeSellerAcceptTerms.
  ///
  /// In en, this message translates to:
  /// **'Accept the seller terms to continue.'**
  String get becomeSellerAcceptTerms;

  /// No description provided for @disableSellerModeButton.
  ///
  /// In en, this message translates to:
  /// **'Disable seller mode'**
  String get disableSellerModeButton;

  /// No description provided for @disableSellerModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Disable seller mode?'**
  String get disableSellerModeTitle;

  /// No description provided for @disableSellerModeExplanation.
  ///
  /// In en, this message translates to:
  /// **'You will lose seller tools. Archive or transfer your active listings before disabling seller mode.'**
  String get disableSellerModeExplanation;

  /// No description provided for @disableSellerModeBlocked.
  ///
  /// In en, this message translates to:
  /// **'Archive or transfer your active listings first.'**
  String get disableSellerModeBlocked;

  /// No description provided for @roleSellerDisabled.
  ///
  /// In en, this message translates to:
  /// **'Seller mode disabled'**
  String get roleSellerDisabled;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @profileSavedHomes.
  ///
  /// In en, this message translates to:
  /// **'Saved homes: {count}'**
  String profileSavedHomes(int count);

  /// No description provided for @profileActiveListings.
  ///
  /// In en, this message translates to:
  /// **'Active listings: {count}'**
  String profileActiveListings(int count);

  /// No description provided for @profileDangerZone.
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get profileDangerZone;

  /// No description provided for @profileDeleteTypeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Type DELETE to confirm'**
  String get profileDeleteTypeConfirm;

  /// No description provided for @profileDefaultName.
  ///
  /// In en, this message translates to:
  /// **'የኔ ቤት user'**
  String get profileDefaultName;

  /// No description provided for @profileCompleteDetails.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile details below.'**
  String get profileCompleteDetails;

  /// No description provided for @profilePreferencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get profilePreferencesTitle;

  /// No description provided for @profileThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get profileThemeLabel;

  /// No description provided for @profileLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profileLanguageLabel;

  /// No description provided for @profileLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get profileLocationTitle;

  /// No description provided for @profileSaveLocation.
  ///
  /// In en, this message translates to:
  /// **'Save location'**
  String get profileSaveLocation;

  /// No description provided for @profileSavingLocation.
  ///
  /// In en, this message translates to:
  /// **'Saving location...'**
  String get profileSavingLocation;

  /// No description provided for @profileDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile details'**
  String get profileDetailsTitle;

  /// No description provided for @profileDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update your name, father name, phone, email, and photo.'**
  String get profileDetailsSubtitle;

  /// No description provided for @profileNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileNameLabel;

  /// No description provided for @profileFatherNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Father\'s name'**
  String get profileFatherNameLabel;

  /// No description provided for @profilePhoneNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get profilePhoneNumberLabel;

  /// No description provided for @profilePhoneHint.
  ///
  /// In en, this message translates to:
  /// **'+2519xxxxxxxx'**
  String get profilePhoneHint;

  /// No description provided for @profileChangePhotoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get profileChangePhotoTooltip;

  /// No description provided for @profileRemovePhotoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove profile photo'**
  String get profileRemovePhotoTooltip;

  /// No description provided for @profileSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get profileSaveButton;

  /// No description provided for @profileSellerToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Seller tools'**
  String get profileSellerToolsTitle;

  /// No description provided for @profileSellerToolsSellerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload house photos and submit your property.'**
  String get profileSellerToolsSellerSubtitle;

  /// No description provided for @profileSellerToolsBuyerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Need to rent or sell a house? Post it here.'**
  String get profileSellerToolsBuyerSubtitle;

  /// No description provided for @profilePostPropertyWithPhotos.
  ///
  /// In en, this message translates to:
  /// **'Post property with photos'**
  String get profilePostPropertyWithPhotos;

  /// No description provided for @favoritesSavedSession.
  ///
  /// In en, this message translates to:
  /// **'Saved homes stay here during this test session.'**
  String get favoritesSavedSession;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a property to save it here.'**
  String get favoritesEmptySubtitle;

  /// No description provided for @favoritesExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore properties'**
  String get favoritesExplore;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatTitle;

  /// No description provided for @chatNewTooltip.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get chatNewTooltip;

  /// No description provided for @chatNewMessage.
  ///
  /// In en, this message translates to:
  /// **'Open a property and tap Contact to start a new chat.'**
  String get chatNewMessage;

  /// No description provided for @chatInputHint.
  ///
  /// In en, this message translates to:
  /// **'Write a message'**
  String get chatInputHint;

  /// No description provided for @chatSendTooltip.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSendTooltip;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsVerifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'Verified listings are prioritized'**
  String get notificationsVerifiedTitle;

  /// No description provided for @notificationsVerifiedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Owner alerts and saved-search notifications will appear here.'**
  String get notificationsVerifiedSubtitle;

  /// No description provided for @locationOnboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your location'**
  String get locationOnboardingTitle;

  /// No description provided for @locationOnboardingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'የኔ ቤት uses your country, region, city, subcity, and woreda to show relevant properties in Ethiopia.'**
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

  /// No description provided for @locationPendingText.
  ///
  /// In en, this message translates to:
  /// **'Detect your current location or choose manually.'**
  String get locationPendingText;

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
  /// **'የኔ ቤት is Ethiopia-only for V1. Choose an Ethiopian location manually.'**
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
