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
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'EthioAR Guide'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get commonLoading;

  /// No description provided for @commonYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get commonNo;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get commonError;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navAr.
  ///
  /// In en, this message translates to:
  /// **'AR'**
  String get navAr;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navAiGuide.
  ///
  /// In en, this message translates to:
  /// **'AI Guide'**
  String get navAiGuide;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get navTrips;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get languageChoose;

  /// No description provided for @welcomeHeritageGuide.
  ///
  /// In en, this message translates to:
  /// **'Heritage Guide'**
  String get welcomeHeritageGuide;

  /// No description provided for @welcomeSwitchToLight.
  ///
  /// In en, this message translates to:
  /// **'Switch to Light Mode'**
  String get welcomeSwitchToLight;

  /// No description provided for @welcomeSwitchToDark.
  ///
  /// In en, this message translates to:
  /// **'Switch to Dark Mode'**
  String get welcomeSwitchToDark;

  /// No description provided for @welcomeAbout.
  ///
  /// In en, this message translates to:
  /// **'About EthioAR Guide'**
  String get welcomeAbout;

  /// Greeting on the welcome screen for a returning user
  ///
  /// In en, this message translates to:
  /// **'Welcome back, {name}!'**
  String welcomeBack(String name);

  /// No description provided for @welcomeTraveler.
  ///
  /// In en, this message translates to:
  /// **'Traveler'**
  String get welcomeTraveler;

  /// No description provided for @welcomeActiveSession.
  ///
  /// In en, this message translates to:
  /// **'Active session verified'**
  String get welcomeActiveSession;

  /// No description provided for @welcomeLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get welcomeLogOut;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'User Profile'**
  String get profileTitle;

  /// No description provided for @profileMyProfile.
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get profileMyProfile;

  /// No description provided for @profileNotLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'You are not currently logged in.'**
  String get profileNotLoggedIn;

  /// No description provided for @profileGoToLogin.
  ///
  /// In en, this message translates to:
  /// **'Go to Login'**
  String get profileGoToLogin;

  /// No description provided for @profileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get profileEdit;

  /// No description provided for @profilePersonalInfo.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get profilePersonalInfo;

  /// No description provided for @profileAccountSecurity.
  ///
  /// In en, this message translates to:
  /// **'Account & Security'**
  String get profileAccountSecurity;

  /// No description provided for @profileSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get profileSignOut;

  /// No description provided for @profileSignOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out of EthioAR Guide?'**
  String get profileSignOutConfirm;

  /// No description provided for @profileLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the app language'**
  String get profileLanguageSubtitle;

  /// No description provided for @landmarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Landmarks'**
  String get landmarksTitle;

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesTitle;

  /// No description provided for @nearbyServices.
  ///
  /// In en, this message translates to:
  /// **'Nearby services'**
  String get nearbyServices;

  /// No description provided for @bookNow.
  ///
  /// In en, this message translates to:
  /// **'Book now'**
  String get bookNow;

  /// No description provided for @myBookings.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get myBookings;

  /// No description provided for @guideTitle.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get guideTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @emergencyHelp.
  ///
  /// In en, this message translates to:
  /// **'Emergency help'**
  String get emergencyHelp;

  /// No description provided for @audioNarration.
  ///
  /// In en, this message translates to:
  /// **'Audio narration'**
  String get audioNarration;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccount;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get authEmailAddress;

  /// No description provided for @authEnterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get authEnterValidEmail;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get authPasswordTooShort;

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get authWelcomeBack;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue your Ethiopian heritage & AR journey.'**
  String get authLoginSubtitle;

  /// No description provided for @authNewToApp.
  ///
  /// In en, this message translates to:
  /// **'New to EthioAR?'**
  String get authNewToApp;

  /// No description provided for @authErrWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password. Please try again.'**
  String get authErrWrongCredentials;

  /// No description provided for @authErrNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account found with this email.'**
  String get authErrNoAccount;

  /// No description provided for @authErrDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled. Contact support.'**
  String get authErrDisabled;

  /// No description provided for @authErrInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get authErrInvalidEmail;

  /// No description provided for @authErrNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get authErrNoInternet;

  /// No description provided for @authErrTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a few minutes and try again.'**
  String get authErrTooMany;

  /// No description provided for @authErrLoginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed.'**
  String get authErrLoginFailed;

  /// No description provided for @authFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get authFullName;

  /// No description provided for @authPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get authPhoneNumber;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get authConfirmPassword;

  /// No description provided for @authPasswordsMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get authPasswordsMismatch;

  /// No description provided for @authAlreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authAlreadyHaveAccount;

  /// No description provided for @authRegisterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account to explore Ethiopia in AR'**
  String get authRegisterSubtitle;

  /// No description provided for @authRegisterTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authRegisterTitle;

  /// No description provided for @authSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get authSignUp;

  /// No description provided for @authPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get authPasswordHint;

  /// No description provided for @exploreTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get exploreTitle;

  /// No description provided for @exploreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Discover heritage sites, providers and experiences'**
  String get exploreSubtitle;

  /// No description provided for @landmarkDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get landmarkDetails;

  /// No description provided for @landmarkDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get landmarkDescription;

  /// No description provided for @landmarkLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get landmarkLocation;

  /// No description provided for @landmarkOpeningHours.
  ///
  /// In en, this message translates to:
  /// **'Opening Hours'**
  String get landmarkOpeningHours;

  /// No description provided for @landmarkEntranceFee.
  ///
  /// In en, this message translates to:
  /// **'Entrance Fee'**
  String get landmarkEntranceFee;

  /// No description provided for @landmarkFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get landmarkFree;

  /// No description provided for @landmarkGetDirections.
  ///
  /// In en, this message translates to:
  /// **'Get Directions'**
  String get landmarkGetDirections;

  /// No description provided for @landmarkBookGuide.
  ///
  /// In en, this message translates to:
  /// **'Book a Guide'**
  String get landmarkBookGuide;

  /// No description provided for @reservationTitle.
  ///
  /// In en, this message translates to:
  /// **'My Reservations'**
  String get reservationTitle;

  /// No description provided for @reservationNoBookings.
  ///
  /// In en, this message translates to:
  /// **'No reservations yet'**
  String get reservationNoBookings;

  /// No description provided for @reservationEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Explore top Ethiopian hotels, cultural restaurants, and transport services to book your stay!'**
  String get reservationEmptyHint;

  /// No description provided for @reservationExploreServices.
  ///
  /// In en, this message translates to:
  /// **'Explore Services'**
  String get reservationExploreServices;

  /// No description provided for @reservationMessageProvider.
  ///
  /// In en, this message translates to:
  /// **'Message Provider'**
  String get reservationMessageProvider;

  /// No description provided for @reservationCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get reservationCancel;

  /// No description provided for @reservationCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel Reservation'**
  String get reservationCancelTitle;

  /// No description provided for @reservationCancelPaid.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel this reservation? Your payment of {amount} will be refunded.'**
  String reservationCancelPaid(String amount);

  /// No description provided for @reservationCancelUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel this reservation request?'**
  String get reservationCancelUnpaid;

  /// No description provided for @reservationCancelled.
  ///
  /// In en, this message translates to:
  /// **'Reservation cancelled.'**
  String get reservationCancelled;

  /// No description provided for @reservationCancelledRefunded.
  ///
  /// In en, this message translates to:
  /// **'Reservation cancelled. Your payment of {amount} was refunded.'**
  String reservationCancelledRefunded(String amount);

  /// No description provided for @reservationCancelledRefundPending.
  ///
  /// In en, this message translates to:
  /// **'Reservation cancelled. Your refund of {amount} is being processed.'**
  String reservationCancelledRefundPending(String amount);

  /// No description provided for @reservationCancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel'**
  String get reservationCancelFailed;

  /// No description provided for @reservationPayNow.
  ///
  /// In en, this message translates to:
  /// **'Pay Now'**
  String get reservationPayNow;

  /// No description provided for @reservationViewQr.
  ///
  /// In en, this message translates to:
  /// **'View QR Pass'**
  String get reservationViewQr;

  /// No description provided for @reservationPassUsed.
  ///
  /// In en, this message translates to:
  /// **'Pass Used / Expired'**
  String get reservationPassUsed;

  /// No description provided for @reservationRateProvider.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get reservationRateProvider;

  /// No description provided for @reservationAwaitingPayment.
  ///
  /// In en, this message translates to:
  /// **'Accepted by {provider}! Pay now to receive your single-use QR Entry Pass.'**
  String reservationAwaitingPayment(String provider);

  /// No description provided for @reservationLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Please log in to view your reservations.'**
  String get reservationLoginRequired;

  /// No description provided for @reservationRateTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate {provider}'**
  String reservationRateTitle(String provider);

  /// No description provided for @reservationServiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Service: {service}'**
  String reservationServiceLabel(String service);

  /// No description provided for @reservationYourRating.
  ///
  /// In en, this message translates to:
  /// **'Your Rating:'**
  String get reservationYourRating;

  /// No description provided for @reservationShareExperience.
  ///
  /// In en, this message translates to:
  /// **'Share your experience (optional)'**
  String get reservationShareExperience;

  /// No description provided for @reviewThankYou.
  ///
  /// In en, this message translates to:
  /// **'Thank you for your review!'**
  String get reviewThankYou;

  /// No description provided for @reviewSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not submit review'**
  String get reviewSubmitFailed;

  /// No description provided for @reviewSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting...'**
  String get reviewSubmitting;

  /// No description provided for @reviewSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit Review'**
  String get reviewSubmit;

  /// No description provided for @reservationConfirmCancel.
  ///
  /// In en, this message translates to:
  /// **'Yes, Cancel'**
  String get reservationConfirmCancel;

  /// No description provided for @reservationDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date: {dates}'**
  String reservationDateLabel(String dates);

  /// No description provided for @reservationGuestsLabel.
  ///
  /// In en, this message translates to:
  /// **'Guests: {count}'**
  String reservationGuestsLabel(int count);

  /// No description provided for @reservationTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total: {amount}'**
  String reservationTotalLabel(String amount);

  /// No description provided for @reservationNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note: \"{note}\"'**
  String reservationNoteLabel(String note);

  /// No description provided for @reservationYourReview.
  ///
  /// In en, this message translates to:
  /// **'Your Review: {rating}'**
  String reservationYourReview(String rating);

  /// No description provided for @bookingPayNowAmount.
  ///
  /// In en, this message translates to:
  /// **'Pay Now ({amount})'**
  String bookingPayNowAmount(String amount);

  /// No description provided for @peopleCount.
  ///
  /// In en, this message translates to:
  /// **'{count} People'**
  String peopleCount(int count);

  /// No description provided for @reservationEntryPass.
  ///
  /// In en, this message translates to:
  /// **'RESERVATION ENTRY PASS'**
  String get reservationEntryPass;

  /// No description provided for @providerLabel.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get providerLabel;

  /// No description provided for @reservationRateReview.
  ///
  /// In en, this message translates to:
  /// **'Rate & Review'**
  String get reservationRateReview;

  /// No description provided for @statusAwaitingPayment.
  ///
  /// In en, this message translates to:
  /// **'AWAITING PAYMENT'**
  String get statusAwaitingPayment;

  /// No description provided for @statusPaidQrReady.
  ///
  /// In en, this message translates to:
  /// **'PAID • QR READY'**
  String get statusPaidQrReady;

  /// No description provided for @statusCompletedQrExpired.
  ///
  /// In en, this message translates to:
  /// **'COMPLETED • QR EXPIRED'**
  String get statusCompletedQrExpired;

  /// No description provided for @statusDeclined.
  ///
  /// In en, this message translates to:
  /// **'DECLINED'**
  String get statusDeclined;

  /// No description provided for @statusDeclinedRefunded.
  ///
  /// In en, this message translates to:
  /// **'DECLINED • REFUNDED'**
  String get statusDeclinedRefunded;

  /// No description provided for @statusDeclinedRefundPending.
  ///
  /// In en, this message translates to:
  /// **'DECLINED • REFUND PENDING'**
  String get statusDeclinedRefundPending;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'CANCELLED'**
  String get statusCancelled;

  /// No description provided for @statusCancelledRefunded.
  ///
  /// In en, this message translates to:
  /// **'CANCELLED • REFUNDED'**
  String get statusCancelledRefunded;

  /// No description provided for @statusCancelledRefundPending.
  ///
  /// In en, this message translates to:
  /// **'CANCELLED • REFUND PENDING'**
  String get statusCancelledRefundPending;

  /// No description provided for @statusPendingApproval.
  ///
  /// In en, this message translates to:
  /// **'PENDING APPROVAL'**
  String get statusPendingApproval;

  /// No description provided for @bookingGuideLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to view your bookings.'**
  String get bookingGuideLoginRequired;

  /// No description provided for @bookingGuideFallback.
  ///
  /// In en, this message translates to:
  /// **'Guide booking'**
  String get bookingGuideFallback;

  /// No description provided for @bookingGuideLine.
  ///
  /// In en, this message translates to:
  /// **'Guide: {guide} • {date}'**
  String bookingGuideLine(String guide, String date);

  /// No description provided for @bookingParticipantsLine.
  ///
  /// In en, this message translates to:
  /// **'{count} participants • {amount}'**
  String bookingParticipantsLine(int count, String amount);

  /// No description provided for @bookingGuideAwaitingPayment.
  ///
  /// In en, this message translates to:
  /// **'Guide accepted your request and asked for payment. Pay to generate your QR Pass.'**
  String get bookingGuideAwaitingPayment;

  /// No description provided for @bookingGuideCancelPaid.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel this tour booking? Your payment of {amount} will be refunded.'**
  String bookingGuideCancelPaid(String amount);

  /// No description provided for @bookingGuideCancelUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel this tour booking request?'**
  String get bookingGuideCancelUnpaid;

  /// No description provided for @bookingCancelledRefunded.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled. Your payment of {amount} was refunded.'**
  String bookingCancelledRefunded(String amount);

  /// No description provided for @bookingCancelledRefundPending.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled. Your refund of {amount} is being processed.'**
  String bookingCancelledRefundPending(String amount);

  /// No description provided for @bookingRated.
  ///
  /// In en, this message translates to:
  /// **'Rated {rating}'**
  String bookingRated(String rating);

  /// No description provided for @bookingRateGuide.
  ///
  /// In en, this message translates to:
  /// **'Rate Guide'**
  String get bookingRateGuide;

  /// No description provided for @paymentsLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to view payment records.'**
  String get paymentsLoginRequired;

  /// No description provided for @paymentsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Payments Found'**
  String get paymentsEmptyTitle;

  /// No description provided for @paymentsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'When you book and pay for hotel stays, dining, or tours via Chapa, receipts will show up here.'**
  String get paymentsEmptyHint;

  /// No description provided for @payStatusUsedScanned.
  ///
  /// In en, this message translates to:
  /// **'USED / SCANNED'**
  String get payStatusUsedScanned;

  /// No description provided for @payStatusVerified.
  ///
  /// In en, this message translates to:
  /// **'VERIFIED'**
  String get payStatusVerified;

  /// No description provided for @payStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'REJECTED'**
  String get payStatusRejected;

  /// No description provided for @payStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'FAILED'**
  String get payStatusFailed;

  /// No description provided for @payStatusPendingVerification.
  ///
  /// In en, this message translates to:
  /// **'PENDING VERIFICATION'**
  String get payStatusPendingVerification;

  /// No description provided for @adminNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Admin note: {note}'**
  String adminNoteLabel(String note);

  /// No description provided for @transactionRefLabel.
  ///
  /// In en, this message translates to:
  /// **'Transaction Reference:'**
  String get transactionRefLabel;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount:'**
  String get amountLabel;

  /// No description provided for @verificationLetter.
  ///
  /// In en, this message translates to:
  /// **'Verification Letter'**
  String get verificationLetter;

  /// No description provided for @viewTicket.
  ///
  /// In en, this message translates to:
  /// **'View Ticket'**
  String get viewTicket;

  /// No description provided for @verifiedPass.
  ///
  /// In en, this message translates to:
  /// **'Verified Pass'**
  String get verifiedPass;

  /// No description provided for @landmarkEntryGate.
  ///
  /// In en, this message translates to:
  /// **'Landmark Entry Gate'**
  String get landmarkEntryGate;

  /// No description provided for @touristUser.
  ///
  /// In en, this message translates to:
  /// **'Tourist User'**
  String get touristUser;

  /// No description provided for @tripsPlanJourney.
  ///
  /// In en, this message translates to:
  /// **'Plan your journey'**
  String get tripsPlanJourney;

  /// No description provided for @tripsOrganizeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Organize your places, bookings and activities'**
  String get tripsOrganizeSubtitle;

  /// No description provided for @tripsNoActive.
  ///
  /// In en, this message translates to:
  /// **'No active trips right now'**
  String get tripsNoActive;

  /// No description provided for @tripsNoActiveHint.
  ///
  /// In en, this message translates to:
  /// **'Create a trip to organize destinations, activities and bookings.'**
  String get tripsNoActiveHint;

  /// No description provided for @tripsCreateNew.
  ///
  /// In en, this message translates to:
  /// **'Create New Trip'**
  String get tripsCreateNew;

  /// No description provided for @tripsUpcomingActivities.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Activities'**
  String get tripsUpcomingActivities;

  /// No description provided for @tripsGuidesTab.
  ///
  /// In en, this message translates to:
  /// **'Guides'**
  String get tripsGuidesTab;

  /// No description provided for @tripsReservationsTab.
  ///
  /// In en, this message translates to:
  /// **'Reservations'**
  String get tripsReservationsTab;

  /// No description provided for @tripsNoUpcomingBookings.
  ///
  /// In en, this message translates to:
  /// **'No upcoming bookings'**
  String get tripsNoUpcomingBookings;

  /// No description provided for @tripsNoUpcomingHint.
  ///
  /// In en, this message translates to:
  /// **'Book a tour guide or hotel to see your schedule here.'**
  String get tripsNoUpcomingHint;

  /// No description provided for @tripsGuideLine.
  ///
  /// In en, this message translates to:
  /// **'👤 Guide: {name}'**
  String tripsGuideLine(String name);

  /// No description provided for @tripsProviderLine.
  ///
  /// In en, this message translates to:
  /// **'🏢 Provider: {name}'**
  String tripsProviderLine(String name);

  /// No description provided for @tripsLocalGuide.
  ///
  /// In en, this message translates to:
  /// **'Local Guide'**
  String get tripsLocalGuide;

  /// No description provided for @tripsSavedForLater.
  ///
  /// In en, this message translates to:
  /// **'Saved for Later ❤️'**
  String get tripsSavedForLater;

  /// No description provided for @tripsViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get tripsViewAll;

  /// No description provided for @tripsNoSaved.
  ///
  /// In en, this message translates to:
  /// **'No saved places yet. Heart places on Explore to save them here!'**
  String get tripsNoSaved;

  /// No description provided for @tripsCompletedTrips.
  ///
  /// In en, this message translates to:
  /// **'Completed Trips'**
  String get tripsCompletedTrips;

  /// No description provided for @tripsActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get tripsActiveBadge;

  /// No description provided for @tripsPlacesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} places'**
  String tripsPlacesCount(int count);

  /// No description provided for @tripsBookingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} bookings'**
  String tripsBookingsCount(int count);

  /// No description provided for @tripsActivitiesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} activities'**
  String tripsActivitiesCount(int count);

  /// No description provided for @tripsViewTrip.
  ///
  /// In en, this message translates to:
  /// **'View Trip →'**
  String get tripsViewTrip;

  /// No description provided for @tripsViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get tripsViewDetails;

  /// No description provided for @exploreHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover Ethiopia 🇪🇹'**
  String get exploreHeroTitle;

  /// No description provided for @exploreHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find places, experiences and services around you'**
  String get exploreHeroSubtitle;

  /// No description provided for @exploreQuickAccess.
  ///
  /// In en, this message translates to:
  /// **'Quick Access'**
  String get exploreQuickAccess;

  /// No description provided for @exploreCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get exploreCategories;

  /// No description provided for @exploreResults.
  ///
  /// In en, this message translates to:
  /// **'Results ({count})'**
  String exploreResults(int count);

  /// No description provided for @exploreRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended for You ✨'**
  String get exploreRecommended;

  /// No description provided for @exploreSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get exploreSeeAll;

  /// No description provided for @exploreNearYou.
  ///
  /// In en, this message translates to:
  /// **'Near You 📍'**
  String get exploreNearYou;

  /// No description provided for @explorePopular.
  ///
  /// In en, this message translates to:
  /// **'Popular Destinations'**
  String get explorePopular;

  /// No description provided for @exploreGo.
  ///
  /// In en, this message translates to:
  /// **'Explore →'**
  String get exploreGo;

  /// No description provided for @landmarkAddToTrip.
  ///
  /// In en, this message translates to:
  /// **'Add to Trip'**
  String get landmarkAddToTrip;

  /// No description provided for @welcomeHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover Ethiopia in\nAugmented Reality'**
  String get welcomeHeroTitle;

  /// No description provided for @welcomeHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore ancient castles, rock-hewn wonders, and mountain landscapes with real-time AR navigation and certified local guides.'**
  String get welcomeHeroSubtitle;

  /// No description provided for @welcomeEnterDashboard.
  ///
  /// In en, this message translates to:
  /// **'Enter My Journey Dashboard'**
  String get welcomeEnterDashboard;

  /// No description provided for @welcomeExploreJourneys.
  ///
  /// In en, this message translates to:
  /// **'Explore Tourist Journeys'**
  String get welcomeExploreJourneys;

  /// No description provided for @welcomeContinueGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as Guest (no login needed)'**
  String get welcomeContinueGuest;

  /// No description provided for @welcomeKeyExperiences.
  ///
  /// In en, this message translates to:
  /// **'KEY EXPERIENCES'**
  String get welcomeKeyExperiences;

  /// No description provided for @featArNavTitle.
  ///
  /// In en, this message translates to:
  /// **'AR Spatial Navigation & Wayfinding'**
  String get featArNavTitle;

  /// No description provided for @featArNavDesc.
  ///
  /// In en, this message translates to:
  /// **'Directional ground paths and floating indicators guide you straight to historic gates and monuments.'**
  String get featArNavDesc;

  /// No description provided for @featArScanTitle.
  ///
  /// In en, this message translates to:
  /// **'3D Heritage Scanner & Markers'**
  String get featArScanTitle;

  /// No description provided for @featArScanDesc.
  ///
  /// In en, this message translates to:
  /// **'Point your camera at landmarks to unlock 3D reconstructions and authenticated audio narrations.'**
  String get featArScanDesc;

  /// No description provided for @featGuidesTitle.
  ///
  /// In en, this message translates to:
  /// **'Certified Local Guides & Providers'**
  String get featGuidesTitle;

  /// No description provided for @featGuidesDesc.
  ///
  /// In en, this message translates to:
  /// **'Book verified Ethiopian tour guides, transport, and stays directly inside the app.'**
  String get featGuidesDesc;

  /// No description provided for @featMapsTitle.
  ///
  /// In en, this message translates to:
  /// **'Free OpenStreetMap & Offline Ready'**
  String get featMapsTitle;

  /// No description provided for @featMapsDesc.
  ///
  /// In en, this message translates to:
  /// **'Fast, license-free maps and cached guides built to work smoothly across Ethiopia.'**
  String get featMapsDesc;

  /// No description provided for @welcomeFooterTagline.
  ///
  /// In en, this message translates to:
  /// **'EthioAR Guide · Crafted for Ethiopian Heritage'**
  String get welcomeFooterTagline;

  /// No description provided for @welcomeLivingHeritage.
  ///
  /// In en, this message translates to:
  /// **'LIVING HERITAGE IN AUGMENTED REALITY'**
  String get welcomeLivingHeritage;

  /// No description provided for @welcomeAboutText.
  ///
  /// In en, this message translates to:
  /// **'EthioAR Guide is an augmented-reality tourism platform showcasing Ethiopian cultural heritage, historic routes, and certified local guides.'**
  String get welcomeAboutText;

  /// No description provided for @welcomeSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your previous session expired for security. Please sign in again.'**
  String get welcomeSessionExpired;

  /// No description provided for @welcomeSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out successfully.'**
  String get welcomeSignedOut;

  /// No description provided for @welcomeAboutBullets.
  ///
  /// In en, this message translates to:
  /// **'• 100% Free OpenStreetMap & Offline Ready\n• Certified Local Guide Integration\n• Real-Time Spatial AR Directions\n• Chapa Payments — Cards, Telebirr & CBE Birr'**
  String get welcomeAboutBullets;

  /// No description provided for @providersListTitle.
  ///
  /// In en, this message translates to:
  /// **'Tourism Services & Stays'**
  String get providersListTitle;

  /// No description provided for @providersSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search hotels, restaurants, transport by name or city...'**
  String get providersSearchHint;

  /// No description provided for @providersAvailable.
  ///
  /// In en, this message translates to:
  /// **'{count} Providers Available'**
  String providersAvailable(int count);

  /// No description provided for @providersInstantBooking.
  ///
  /// In en, this message translates to:
  /// **'Instant Booking Available'**
  String get providersInstantBooking;

  /// No description provided for @catAllServices.
  ///
  /// In en, this message translates to:
  /// **'All Services'**
  String get catAllServices;

  /// No description provided for @catHotels.
  ///
  /// In en, this message translates to:
  /// **'Hotels'**
  String get catHotels;

  /// No description provided for @catRestaurants.
  ///
  /// In en, this message translates to:
  /// **'Restaurants'**
  String get catRestaurants;

  /// No description provided for @catTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport & 4WD'**
  String get catTransport;

  /// No description provided for @providersOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening: {hours}'**
  String providersOpening(String hours);

  /// No description provided for @providersViewReserve.
  ///
  /// In en, this message translates to:
  /// **'View & Reserve'**
  String get providersViewReserve;

  /// No description provided for @providersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No service providers match your search'**
  String get providersEmptyTitle;

  /// No description provided for @providersEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Try changing your category or search query.'**
  String get providersEmptyHint;

  /// No description provided for @providersResetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset Filters'**
  String get providersResetFilters;

  /// No description provided for @notificationsLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to view your notifications.'**
  String get notificationsLoginRequired;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsAllRead.
  ///
  /// In en, this message translates to:
  /// **'All notifications marked as read'**
  String get notificationsAllRead;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Notifications Yet'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'When you book services, receive payments, or get status updates, they will appear here.'**
  String get notificationsEmptyHint;

  /// No description provided for @confirmDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm delete'**
  String get confirmDeleteTitle;

  /// No description provided for @confirmDeleteLandmark.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this landmark?'**
  String get confirmDeleteLandmark;

  /// No description provided for @landmarkManagement.
  ///
  /// In en, this message translates to:
  /// **'Landmark Management'**
  String get landmarkManagement;

  /// No description provided for @addNewLandmark.
  ///
  /// In en, this message translates to:
  /// **'Add New Landmark'**
  String get addNewLandmark;

  /// No description provided for @viewNearbyLandmarks.
  ///
  /// In en, this message translates to:
  /// **'View Nearby Landmarks'**
  String get viewNearbyLandmarks;

  /// No description provided for @viewOnMap.
  ///
  /// In en, this message translates to:
  /// **'View on map'**
  String get viewOnMap;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @favoritesTitleEmoji.
  ///
  /// In en, this message translates to:
  /// **'Favorites ❤️'**
  String get favoritesTitleEmoji;

  /// No description provided for @favoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved places yet'**
  String get favoritesEmpty;

  /// No description provided for @favoritesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on any place to save it here'**
  String get favoritesEmptyHint;

  /// No description provided for @nearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby Landmarks'**
  String get nearbyTitle;

  /// No description provided for @nearbyRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get nearbyRefresh;

  /// No description provided for @nearbyMyLocation.
  ///
  /// In en, this message translates to:
  /// **'My Location ({name})'**
  String nearbyMyLocation(String name);

  /// No description provided for @nearbyChooseLocation.
  ///
  /// In en, this message translates to:
  /// **'Choose Reference Location'**
  String get nearbyChooseLocation;

  /// No description provided for @nearbyUseGps.
  ///
  /// In en, this message translates to:
  /// **'Use Live Device GPS'**
  String get nearbyUseGps;

  /// No description provided for @nearbyDetectLocation.
  ///
  /// In en, this message translates to:
  /// **'Detect your current location ({name})'**
  String nearbyDetectLocation(String name);

  /// No description provided for @nearbyPickMap.
  ///
  /// In en, this message translates to:
  /// **'Pick Custom Point on Map'**
  String get nearbyPickMap;

  /// No description provided for @nearbyPickMapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any location on the map to find nearby landmarks'**
  String get nearbyPickMapHint;

  /// No description provided for @nearbyCitiesHeader.
  ///
  /// In en, this message translates to:
  /// **'Explore Ethiopian Cities:'**
  String get nearbyCitiesHeader;

  /// No description provided for @nearbyNoLandmarks.
  ///
  /// In en, this message translates to:
  /// **'No landmarks in selected range'**
  String get nearbyNoLandmarks;

  /// No description provided for @nearbyFoundCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Found {count} landmark} other{Found {count} landmarks}}'**
  String nearbyFoundCount(int count);

  /// No description provided for @nearbySortedByDistance.
  ///
  /// In en, this message translates to:
  /// **'Sorted by distance'**
  String get nearbySortedByDistance;

  /// No description provided for @nearbyExploringNear.
  ///
  /// In en, this message translates to:
  /// **'Exploring near: '**
  String get nearbyExploringNear;

  /// No description provided for @nearbyChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get nearbyChange;

  /// No description provided for @nearbyRadiusAll.
  ///
  /// In en, this message translates to:
  /// **'All (Any Distance)'**
  String get nearbyRadiusAll;

  /// No description provided for @nearbyRadiusKm.
  ///
  /// In en, this message translates to:
  /// **'< {km} km'**
  String nearbyRadiusKm(int km);

  /// No description provided for @nearbyDirection.
  ///
  /// In en, this message translates to:
  /// **'Direction: {dir}'**
  String nearbyDirection(String dir);

  /// No description provided for @nearbyPhotoCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} Photo} other{{count} Photos}}'**
  String nearbyPhotoCount(int count);

  /// No description provided for @nearbyVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get nearbyVideo;

  /// No description provided for @nearbyArView.
  ///
  /// In en, this message translates to:
  /// **'AR View'**
  String get nearbyArView;

  /// No description provided for @nearbyMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get nearbyMap;

  /// No description provided for @nearbyPreviewAr.
  ///
  /// In en, this message translates to:
  /// **'Preview & AR'**
  String get nearbyPreviewAr;

  /// No description provided for @nearbyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No landmarks found within {range} of {location}'**
  String nearbyEmptyTitle(String range, String location);

  /// No description provided for @nearbyAnyDistance.
  ///
  /// In en, this message translates to:
  /// **'any distance'**
  String get nearbyAnyDistance;

  /// No description provided for @nearbyEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Try expanding the distance radius or switch to a major historic city like Lalibela, Gondar, or Aksum.'**
  String get nearbyEmptyHint;

  /// No description provided for @nearbyShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show All Landmarks'**
  String get nearbyShowAll;

  /// No description provided for @nearbyExploreLalibela.
  ///
  /// In en, this message translates to:
  /// **'Explore Lalibela'**
  String get nearbyExploreLalibela;

  /// No description provided for @nearbyNavigating.
  ///
  /// In en, this message translates to:
  /// **'Navigating to: {lat}, {lon}'**
  String nearbyNavigating(String lat, String lon);

  /// No description provided for @nearbyCustomPin.
  ///
  /// In en, this message translates to:
  /// **'Custom Map Pin ({name})'**
  String nearbyCustomPin(String name);

  /// No description provided for @providerLoginToMessage.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to message this provider.'**
  String get providerLoginToMessage;

  /// No description provided for @providerDirectionsBtn.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get providerDirectionsBtn;

  /// No description provided for @providerContactInApp.
  ///
  /// In en, this message translates to:
  /// **'Contact Available in app'**
  String get providerContactInApp;

  /// No description provided for @providerOpeningHours.
  ///
  /// In en, this message translates to:
  /// **'Opening hours: {hours}'**
  String providerOpeningHours(String hours);

  /// No description provided for @providerFacilities.
  ///
  /// In en, this message translates to:
  /// **'Facilities & Amenities'**
  String get providerFacilities;

  /// No description provided for @providerAvailableServices.
  ///
  /// In en, this message translates to:
  /// **'Available {kind}'**
  String providerAvailableServices(String kind);

  /// No description provided for @kindRooms.
  ///
  /// In en, this message translates to:
  /// **'Rooms & Suites'**
  String get kindRooms;

  /// No description provided for @kindDining.
  ///
  /// In en, this message translates to:
  /// **'Dining & Tables'**
  String get kindDining;

  /// No description provided for @kindVehicles.
  ///
  /// In en, this message translates to:
  /// **'Vehicles & Tours'**
  String get kindVehicles;

  /// No description provided for @providerOptionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Options'**
  String providerOptionsCount(int count);

  /// No description provided for @providerNoServices.
  ///
  /// In en, this message translates to:
  /// **'This provider has not listed any services yet.'**
  String get providerNoServices;

  /// No description provided for @providerNoServicesHint.
  ///
  /// In en, this message translates to:
  /// **'Verified providers must register their services (rooms, menus, vehicles) before tourists can book them.'**
  String get providerNoServicesHint;

  /// No description provided for @providerSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} service selected} other{{count} services selected}}'**
  String providerSelectedCount(int count);

  /// No description provided for @providerBaseTotal.
  ///
  /// In en, this message translates to:
  /// **'Base total: {amount} ETB'**
  String providerBaseTotal(String amount);

  /// No description provided for @providerBookSelected.
  ///
  /// In en, this message translates to:
  /// **'Book Selected'**
  String get providerBookSelected;

  /// No description provided for @providerReserveOnly.
  ///
  /// In en, this message translates to:
  /// **'Reserve Only This'**
  String get providerReserveOnly;

  /// No description provided for @bkLoginToSubmit.
  ///
  /// In en, this message translates to:
  /// **'Please log in to submit a reservation request.'**
  String get bkLoginToSubmit;

  /// No description provided for @bkSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not submit reservation request: {error}'**
  String bkSubmitFailed(String error);

  /// No description provided for @bkEnterPhoneCbe.
  ///
  /// In en, this message translates to:
  /// **'Please enter your phone number for CBE Birr.'**
  String get bkEnterPhoneCbe;

  /// No description provided for @bkConnectingChapa.
  ///
  /// In en, this message translates to:
  /// **'Connecting to Chapa {mode} Gateway...'**
  String bkConnectingChapa(String mode);

  /// No description provided for @bkModeTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get bkModeTest;

  /// No description provided for @bkModeLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get bkModeLive;

  /// No description provided for @bkConnectingGateway.
  ///
  /// In en, this message translates to:
  /// **'Connecting to Payment Gateway...'**
  String get bkConnectingGateway;

  /// No description provided for @bkCompleteChapa.
  ///
  /// In en, this message translates to:
  /// **'Complete payment in Chapa secure checkout...'**
  String get bkCompleteChapa;

  /// No description provided for @bkVerifyingChapa.
  ///
  /// In en, this message translates to:
  /// **'Verifying transaction with Chapa...'**
  String get bkVerifyingChapa;

  /// No description provided for @bkChapaNotCompleted.
  ///
  /// In en, this message translates to:
  /// **'Chapa payment was not completed ({status}). {message}'**
  String bkChapaNotCompleted(String status, String message);

  /// No description provided for @bkVerifyingGateway.
  ///
  /// In en, this message translates to:
  /// **'Verifying transaction with gateway...'**
  String get bkVerifyingGateway;

  /// No description provided for @bkGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get bkGuest;

  /// No description provided for @bkBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking: {service}'**
  String bkBookingTitle(String service);

  /// No description provided for @bkPaymentFor.
  ///
  /// In en, this message translates to:
  /// **'Payment for {service} at {provider}'**
  String bkPaymentFor(String service, String provider);

  /// No description provided for @bkOptionsBase.
  ///
  /// In en, this message translates to:
  /// **'{count} options • {price} ETB base'**
  String bkOptionsBase(int count, String price);

  /// No description provided for @bkStep1.
  ///
  /// In en, this message translates to:
  /// **'1. Tourist Information'**
  String get bkStep1;

  /// No description provided for @bkStep2.
  ///
  /// In en, this message translates to:
  /// **'2. Schedule & Guests'**
  String get bkStep2;

  /// No description provided for @bkStepTitle1.
  ///
  /// In en, this message translates to:
  /// **'1. Booking Details'**
  String get bkStepTitle1;

  /// No description provided for @bkStepTitle2.
  ///
  /// In en, this message translates to:
  /// **'2. Review Booking'**
  String get bkStepTitle2;

  /// No description provided for @bkStep3.
  ///
  /// In en, this message translates to:
  /// **'3. Choose Payment'**
  String get bkStep3;

  /// No description provided for @bkStepProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing Payment'**
  String get bkStepProcessing;

  /// No description provided for @bkStepSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Request Submitted'**
  String get bkStepSubmitted;

  /// No description provided for @bkStepConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Booking Confirmed'**
  String get bkStepConfirmed;

  /// No description provided for @bkStepFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment Failed'**
  String get bkStepFailed;

  /// No description provided for @bkStepBook.
  ///
  /// In en, this message translates to:
  /// **'Book Service'**
  String get bkStepBook;

  /// No description provided for @bkFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name *'**
  String get bkFullName;

  /// No description provided for @bkCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check-In: {date}'**
  String bkCheckIn(String date);

  /// No description provided for @bkCheckOut.
  ///
  /// In en, this message translates to:
  /// **'Check-Out: {date}'**
  String bkCheckOut(String date);

  /// No description provided for @bkCheckOutPick.
  ///
  /// In en, this message translates to:
  /// **'Check-Out: Pick'**
  String get bkCheckOutPick;

  /// No description provided for @bkGuestsLabel.
  ///
  /// In en, this message translates to:
  /// **'Number of Guests:'**
  String get bkGuestsLabel;

  /// No description provided for @bkQuantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity / Guests:'**
  String get bkQuantityLabel;

  /// No description provided for @bkSpecialRequests.
  ///
  /// In en, this message translates to:
  /// **'Special Requests / Notes (Optional)'**
  String get bkSpecialRequests;

  /// No description provided for @bkEnterName.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name.'**
  String get bkEnterName;

  /// No description provided for @bkReviewSummary.
  ///
  /// In en, this message translates to:
  /// **'Review Booking Summary →'**
  String get bkReviewSummary;

  /// No description provided for @bkSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking Summary'**
  String get bkSummaryTitle;

  /// No description provided for @bkSumService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get bkSumService;

  /// No description provided for @bkSumTourist.
  ///
  /// In en, this message translates to:
  /// **'Tourist Name'**
  String get bkSumTourist;

  /// No description provided for @bkSumDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get bkSumDates;

  /// No description provided for @bkSumGuests.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get bkSumGuests;

  /// No description provided for @bkSumSpecialNote.
  ///
  /// In en, this message translates to:
  /// **'Special Note'**
  String get bkSumSpecialNote;

  /// No description provided for @bkSumBasePrice.
  ///
  /// In en, this message translates to:
  /// **'Base Price'**
  String get bkSumBasePrice;

  /// No description provided for @bkSumServiceFee.
  ///
  /// In en, this message translates to:
  /// **'Service Fee (5%)'**
  String get bkSumServiceFee;

  /// No description provided for @bkTotalToPay.
  ///
  /// In en, this message translates to:
  /// **'Total to Pay:'**
  String get bkTotalToPay;

  /// No description provided for @bkBack.
  ///
  /// In en, this message translates to:
  /// **'← Back'**
  String get bkBack;

  /// No description provided for @bkSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting Request...'**
  String get bkSubmitting;

  /// No description provided for @bkSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send Reservation Request'**
  String get bkSendRequest;

  /// No description provided for @bkSelectGateway.
  ///
  /// In en, this message translates to:
  /// **'Select Payment Gateway'**
  String get bkSelectGateway;

  /// No description provided for @bkGatewaySecure.
  ///
  /// In en, this message translates to:
  /// **'Secure checkout powered by Chapa — cards, Telebirr, CBE Birr & bank transfers:'**
  String get bkGatewaySecure;

  /// No description provided for @bkChapaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cards, Telebirr, CBE Birr & Bank Transfer — secure checkout'**
  String get bkChapaSubtitle;

  /// No description provided for @bkBadgeTest.
  ///
  /// In en, this message translates to:
  /// **'🧪 Test Mode'**
  String get bkBadgeTest;

  /// No description provided for @bkBadgeLive.
  ///
  /// In en, this message translates to:
  /// **'🟢 Live'**
  String get bkBadgeLive;

  /// No description provided for @bkCbeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Commercial Bank of Ethiopia'**
  String get bkCbeSubtitle;

  /// No description provided for @bkCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Debit / Credit Card'**
  String get bkCardTitle;

  /// No description provided for @bkCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Visa, Mastercard & Local Bank Cards'**
  String get bkCardSubtitle;

  /// No description provided for @bkCbeNumber.
  ///
  /// In en, this message translates to:
  /// **'CBE Birr Mobile Number:'**
  String get bkCbeNumber;

  /// No description provided for @bkPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'09XXXXXXXX'**
  String get bkPhoneHint;

  /// No description provided for @bkCbeHelper.
  ///
  /// In en, this message translates to:
  /// **'You will receive a payment prompt on this number'**
  String get bkCbeHelper;

  /// No description provided for @bkReview.
  ///
  /// In en, this message translates to:
  /// **'← Review'**
  String get bkReview;

  /// No description provided for @bkPayNow.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} ETB Now'**
  String bkPayNow(String amount);

  /// No description provided for @bkProcessingPayment.
  ///
  /// In en, this message translates to:
  /// **'Processing Payment...'**
  String get bkProcessingPayment;

  /// No description provided for @bkKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Please keep this window open while the transaction is being verified.'**
  String get bkKeepOpen;

  /// No description provided for @bkRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Reservation Request Sent!'**
  String get bkRequestSent;

  /// No description provided for @bkRequestWaiting.
  ///
  /// In en, this message translates to:
  /// **'Your request for {service} at {provider} is waiting for provider acceptance. Once accepted, you can pay in My Reservations to unlock your single-use QR Pass.'**
  String bkRequestWaiting(String service, String provider);

  /// No description provided for @bkRequestSummary.
  ///
  /// In en, this message translates to:
  /// **'Request Summary'**
  String get bkRequestSummary;

  /// No description provided for @bkSumRequestId.
  ///
  /// In en, this message translates to:
  /// **'Request ID'**
  String get bkSumRequestId;

  /// No description provided for @bkSumEstimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated Total'**
  String get bkSumEstimated;

  /// No description provided for @bkSumPending.
  ///
  /// In en, this message translates to:
  /// **'Pending Provider Acceptance'**
  String get bkSumPending;

  /// No description provided for @bkViewReservations.
  ///
  /// In en, this message translates to:
  /// **'View in My Reservations'**
  String get bkViewReservations;

  /// No description provided for @bkDoneReturn.
  ///
  /// In en, this message translates to:
  /// **'Done & Return to Provider'**
  String get bkDoneReturn;

  /// No description provided for @bkPaymentFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment Failed'**
  String get bkPaymentFailed;

  /// No description provided for @bkTxnFailed.
  ///
  /// In en, this message translates to:
  /// **'Your transaction could not be completed. Please try again.'**
  String get bkTxnFailed;

  /// No description provided for @bkTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get bkTryAgain;

  /// No description provided for @bkCancelReturn.
  ///
  /// In en, this message translates to:
  /// **'Cancel and Return'**
  String get bkCancelReturn;

  /// No description provided for @bkSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment & Booking Successful!'**
  String get bkSuccessTitle;

  /// No description provided for @bkSuccessBody.
  ///
  /// In en, this message translates to:
  /// **'Your reservation request has been submitted to {provider}.'**
  String bkSuccessBody(String provider);

  /// No description provided for @bkReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment Receipt'**
  String get bkReceiptTitle;

  /// No description provided for @bkSumTxnId.
  ///
  /// In en, this message translates to:
  /// **'Transaction ID'**
  String get bkSumTxnId;

  /// No description provided for @bkSumPaymentId.
  ///
  /// In en, this message translates to:
  /// **'Payment ID'**
  String get bkSumPaymentId;

  /// No description provided for @bkSumMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get bkSumMethod;

  /// No description provided for @bkSumAmountPaid.
  ///
  /// In en, this message translates to:
  /// **'Amount Paid'**
  String get bkSumAmountPaid;

  /// No description provided for @bkSumStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get bkSumStatus;

  /// No description provided for @bkStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'PAID / CONFIRMED'**
  String get bkStatusPaid;

  /// No description provided for @bkSumQrPass.
  ///
  /// In en, this message translates to:
  /// **'QR Entry Pass'**
  String get bkSumQrPass;

  /// No description provided for @bkQrActive.
  ///
  /// In en, this message translates to:
  /// **'Active (Single-Use)'**
  String get bkQrActive;

  /// No description provided for @bkViewQrPass.
  ///
  /// In en, this message translates to:
  /// **'View QR Entry Pass'**
  String get bkViewQrPass;

  /// No description provided for @bkDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get bkDone;

  /// No description provided for @bkGuestsPeople.
  ///
  /// In en, this message translates to:
  /// **'{count} People'**
  String bkGuestsPeople(int count);

  /// No description provided for @bkInitiating.
  ///
  /// In en, this message translates to:
  /// **'Initiating transaction...'**
  String get bkInitiating;

  /// No description provided for @bkNights.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} night} other{{count} nights}}'**
  String bkNights(int count);

  /// No description provided for @bkGuestsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} guest} other{{count} guests}}'**
  String bkGuestsCount(int count);

  /// No description provided for @bookingGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'My Guide Bookings'**
  String get bookingGuideTitle;

  /// No description provided for @bookingGuideEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have not booked a tour guide yet.'**
  String get bookingGuideEmpty;

  /// No description provided for @bookingGuideMessage.
  ///
  /// In en, this message translates to:
  /// **'Message Guide'**
  String get bookingGuideMessage;

  /// No description provided for @bookingGuidePayNow.
  ///
  /// In en, this message translates to:
  /// **'Pay Now'**
  String get bookingGuidePayNow;

  /// No description provided for @bookingGuideCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel Tour Booking'**
  String get bookingGuideCancelTitle;

  /// No description provided for @bookingGuideCancelled.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled.'**
  String get bookingGuideCancelled;

  /// No description provided for @bookingPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay for Accepted Tour'**
  String get bookingPayTitle;

  /// No description provided for @bookingTotalDue.
  ///
  /// In en, this message translates to:
  /// **'Total Due'**
  String get bookingTotalDue;

  /// No description provided for @bookingSelectMethod.
  ///
  /// In en, this message translates to:
  /// **'Select Payment Method'**
  String get bookingSelectMethod;

  /// No description provided for @bookingPayButton.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get bookingPayButton;

  /// No description provided for @bookingProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing payment & generating QR Pass...'**
  String get bookingProcessing;

  /// No description provided for @bookingPaymentCancelled.
  ///
  /// In en, this message translates to:
  /// **'Payment was cancelled before completion.'**
  String get bookingPaymentCancelled;

  /// No description provided for @bookingPaymentNotCompleted.
  ///
  /// In en, this message translates to:
  /// **'Payment was not completed'**
  String get bookingPaymentNotCompleted;

  /// No description provided for @tripsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Trips'**
  String get tripsTitle;

  /// No description provided for @tripsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No trips yet. Create your first trip!'**
  String get tripsEmpty;

  /// No description provided for @tripsCreate.
  ///
  /// In en, this message translates to:
  /// **'Create Trip'**
  String get tripsCreate;

  /// No description provided for @tripsStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get tripsStartDate;

  /// No description provided for @tripsEndDate.
  ///
  /// In en, this message translates to:
  /// **'End Date'**
  String get tripsEndDate;

  /// No description provided for @paymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Payments'**
  String get paymentsTitle;

  /// No description provided for @paymentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No payments yet'**
  String get paymentsEmpty;

  /// No description provided for @paymentsTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get paymentsTotal;

  /// No description provided for @providersTitle.
  ///
  /// In en, this message translates to:
  /// **'Service Providers'**
  String get providersTitle;

  /// No description provided for @providersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No providers found nearby'**
  String get providersEmpty;

  /// No description provided for @providersBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get providersBook;

  /// No description provided for @providersViewServices.
  ///
  /// In en, this message translates to:
  /// **'View Services'**
  String get providersViewServices;

  /// No description provided for @commonDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get commonDate;

  /// No description provided for @commonGuests.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get commonGuests;

  /// No description provided for @commonTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get commonTotal;

  /// No description provided for @commonStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get commonStatus;

  /// No description provided for @commonName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get commonName;

  /// No description provided for @commonPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get commonPhone;

  /// No description provided for @commonPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get commonPrice;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @commonSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get commonSubmit;

  /// No description provided for @commonViewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get commonViewAll;

  /// No description provided for @commonSeeMore.
  ///
  /// In en, this message translates to:
  /// **'See More'**
  String get commonSeeMore;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonNext;

  /// No description provided for @commonPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get commonPrevious;

  /// No description provided for @commonSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get commonSelect;

  /// No description provided for @commonAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get commonAll;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @authJoinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join EthioAR Guide'**
  String get authJoinTitle;

  /// No description provided for @authChooseRole.
  ///
  /// In en, this message translates to:
  /// **'Choose your role to personalize your experience'**
  String get authChooseRole;

  /// No description provided for @authSelectRole.
  ///
  /// In en, this message translates to:
  /// **'SELECT YOUR ROLE'**
  String get authSelectRole;

  /// No description provided for @authPersonalInfo.
  ///
  /// In en, this message translates to:
  /// **'PERSONAL INFORMATION'**
  String get authPersonalInfo;

  /// No description provided for @authEnterFullName.
  ///
  /// In en, this message translates to:
  /// **'Please enter your full name'**
  String get authEnterFullName;

  /// No description provided for @authEnterEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get authEnterEmail;

  /// No description provided for @authEnterValidEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get authEnterValidEmailAddress;

  /// No description provided for @authErrEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered. Please log in or use another email.'**
  String get authErrEmailInUse;

  /// No description provided for @authErrRegisterFailed.
  ///
  /// In en, this message translates to:
  /// **'Registration failed. Please try again.'**
  String get authErrRegisterFailed;

  /// No description provided for @authErrUnexpected.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred'**
  String get authErrUnexpected;

  /// No description provided for @authRegisterSuccess.
  ///
  /// In en, this message translates to:
  /// **'Registration successful! Welcome aboard.'**
  String get authRegisterSuccess;

  /// No description provided for @authCreatingAccount.
  ///
  /// In en, this message translates to:
  /// **'Creating Account...'**
  String get authCreatingAccount;

  /// No description provided for @authHaveAccountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign In'**
  String get authHaveAccountSignIn;

  /// No description provided for @roleTourist.
  ///
  /// In en, this message translates to:
  /// **'Tourist'**
  String get roleTourist;

  /// No description provided for @roleTouristDesc.
  ///
  /// In en, this message translates to:
  /// **'Explore landmarks, AR views, hotels & transport'**
  String get roleTouristDesc;

  /// No description provided for @roleProvider.
  ///
  /// In en, this message translates to:
  /// **'Service Provider'**
  String get roleProvider;

  /// No description provided for @roleProviderDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage your hotel, restaurant or transport business'**
  String get roleProviderDesc;

  /// No description provided for @roleTourGuide.
  ///
  /// In en, this message translates to:
  /// **'Tour Guide'**
  String get roleTourGuide;

  /// No description provided for @roleTourGuideDesc.
  ///
  /// In en, this message translates to:
  /// **'Guide tourists through cultural & heritage sites'**
  String get roleTourGuideDesc;

  /// No description provided for @journeyStep.
  ///
  /// In en, this message translates to:
  /// **'Step 1/3'**
  String get journeyStep;

  /// No description provided for @journeyPersonalize.
  ///
  /// In en, this message translates to:
  /// **'PERSONALIZE YOUR TRIP'**
  String get journeyPersonalize;

  /// No description provided for @journeyHowExplore.
  ///
  /// In en, this message translates to:
  /// **'How would you like to explore?'**
  String get journeyHowExplore;

  /// No description provided for @journeyPickMode.
  ///
  /// In en, this message translates to:
  /// **'Pick your primary mode to discover Ethiopia. You can switch anytime.'**
  String get journeyPickMode;

  /// No description provided for @journeyGuidedTitle.
  ///
  /// In en, this message translates to:
  /// **'Guided Journey'**
  String get journeyGuidedTitle;

  /// No description provided for @journeyGuidedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore with a local guide'**
  String get journeyGuidedSubtitle;

  /// No description provided for @journeyGuidedDesc.
  ///
  /// In en, this message translates to:
  /// **'Meet a certified human tour guide who takes you through Ethiopia\'s history, landmarks, and hidden stories.'**
  String get journeyGuidedDesc;

  /// No description provided for @journeyGuidedBtn.
  ///
  /// In en, this message translates to:
  /// **'Explore with a Guide'**
  String get journeyGuidedBtn;

  /// No description provided for @journeyArTitle.
  ///
  /// In en, this message translates to:
  /// **'AR Discovery'**
  String get journeyArTitle;

  /// No description provided for @journeyArSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore with augmented reality'**
  String get journeyArSubtitle;

  /// No description provided for @journeyArDesc.
  ///
  /// In en, this message translates to:
  /// **'Discover places at your own pace with interactive AR overlays, 3D visuals, and real-time spatial guidance.'**
  String get journeyArDesc;

  /// No description provided for @journeyArBtn.
  ///
  /// In en, this message translates to:
  /// **'Start AR Discovery'**
  String get journeyArBtn;

  /// No description provided for @journeyExploreLater.
  ///
  /// In en, this message translates to:
  /// **'Explore later'**
  String get journeyExploreLater;

  /// No description provided for @dashGoodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get dashGoodMorning;

  /// No description provided for @dashGoodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get dashGoodAfternoon;

  /// No description provided for @dashGoodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get dashGoodEvening;

  /// No description provided for @dashTagline.
  ///
  /// In en, this message translates to:
  /// **'Where will your heritage journey take you today?'**
  String get dashTagline;

  /// No description provided for @dashSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search attractions, guides, tours...'**
  String get dashSearchHint;

  /// No description provided for @dashGuidedSection.
  ///
  /// In en, this message translates to:
  /// **'YOUR GUIDED EXPERIENCE'**
  String get dashGuidedSection;

  /// No description provided for @dashTourGuides.
  ///
  /// In en, this message translates to:
  /// **'Tour Guides'**
  String get dashTourGuides;

  /// No description provided for @dashFindGuide.
  ///
  /// In en, this message translates to:
  /// **'Find your guide'**
  String get dashFindGuide;

  /// No description provided for @dashGuidedTours.
  ///
  /// In en, this message translates to:
  /// **'Guided Tours'**
  String get dashGuidedTours;

  /// No description provided for @dashExploreTours.
  ///
  /// In en, this message translates to:
  /// **'Explore tours'**
  String get dashExploreTours;

  /// No description provided for @dashGuideBookings.
  ///
  /// In en, this message translates to:
  /// **'Guide Bookings'**
  String get dashGuideBookings;

  /// No description provided for @dashYourTourPlans.
  ///
  /// In en, this message translates to:
  /// **'Your tour plans'**
  String get dashYourTourPlans;

  /// No description provided for @dashHotelsStays.
  ///
  /// In en, this message translates to:
  /// **'Hotels & Stays'**
  String get dashHotelsStays;

  /// No description provided for @dashDiningTransport.
  ///
  /// In en, this message translates to:
  /// **'Dining & transport'**
  String get dashDiningTransport;

  /// No description provided for @dashServiceBookings.
  ///
  /// In en, this message translates to:
  /// **'Service Bookings'**
  String get dashServiceBookings;

  /// No description provided for @dashHotelsPasses.
  ///
  /// In en, this message translates to:
  /// **'Hotels & passes'**
  String get dashHotelsPasses;

  /// No description provided for @dashMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get dashMessages;

  /// No description provided for @dashTalkGuide.
  ///
  /// In en, this message translates to:
  /// **'Talk to guide'**
  String get dashTalkGuide;

  /// No description provided for @dashRecommendedPlaces.
  ///
  /// In en, this message translates to:
  /// **'RECOMMENDED PLACES'**
  String get dashRecommendedPlaces;

  /// No description provided for @dashSwitchAr.
  ///
  /// In en, this message translates to:
  /// **'Switch to AR Discovery'**
  String get dashSwitchAr;

  /// No description provided for @dashSwitchGuided.
  ///
  /// In en, this message translates to:
  /// **'Switch to Guided Journey'**
  String get dashSwitchGuided;

  /// No description provided for @dashChangePref.
  ///
  /// In en, this message translates to:
  /// **'Change journey preference'**
  String get dashChangePref;

  /// No description provided for @dashLightMode.
  ///
  /// In en, this message translates to:
  /// **'Light Mode'**
  String get dashLightMode;

  /// No description provided for @dashDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get dashDarkMode;

  /// No description provided for @dashEmergencySos.
  ///
  /// In en, this message translates to:
  /// **'🚨 Emergency SOS Help'**
  String get dashEmergencySos;

  /// No description provided for @dashMyServiceReservations.
  ///
  /// In en, this message translates to:
  /// **'My Service Reservations'**
  String get dashMyServiceReservations;

  /// No description provided for @dashHotelsDiningTransport.
  ///
  /// In en, this message translates to:
  /// **'Hotels, Dining & Transport'**
  String get dashHotelsDiningTransport;

  /// No description provided for @dashSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out successfully.'**
  String get dashSignedOut;

  /// No description provided for @dashOpenCamera.
  ///
  /// In en, this message translates to:
  /// **'Open Camera'**
  String get dashOpenCamera;

  /// No description provided for @dashStartAr.
  ///
  /// In en, this message translates to:
  /// **'START AR EXPERIENCE'**
  String get dashStartAr;

  /// No description provided for @dashArStories.
  ///
  /// In en, this message translates to:
  /// **'Discover stories around you'**
  String get dashArStories;

  /// No description provided for @dashArHeadline.
  ///
  /// In en, this message translates to:
  /// **'Discover Ethiopia differently'**
  String get dashArHeadline;

  /// No description provided for @dashArSub.
  ///
  /// In en, this message translates to:
  /// **'Point. Explore. Discover.'**
  String get dashArSub;

  /// No description provided for @dashDiscoverSection.
  ///
  /// In en, this message translates to:
  /// **'DISCOVER'**
  String get dashDiscoverSection;

  /// No description provided for @dashNearbyAr.
  ///
  /// In en, this message translates to:
  /// **'Nearby AR'**
  String get dashNearbyAr;

  /// No description provided for @dashDiscoverNearby.
  ///
  /// In en, this message translates to:
  /// **'Discover nearby'**
  String get dashDiscoverNearby;

  /// No description provided for @dashScanMarker.
  ///
  /// In en, this message translates to:
  /// **'Scan Marker'**
  String get dashScanMarker;

  /// No description provided for @dashScanReveal.
  ///
  /// In en, this message translates to:
  /// **'Scan & reveal'**
  String get dashScanReveal;

  /// No description provided for @dashGuidedBadge.
  ///
  /// In en, this message translates to:
  /// **'Guided'**
  String get dashGuidedBadge;

  /// No description provided for @sosHelp.
  ///
  /// In en, this message translates to:
  /// **'Emergency SOS Help'**
  String get sosHelp;

  /// No description provided for @sosSubtitle.
  ///
  /// In en, this message translates to:
  /// **'1-tap alert to local emergency responders & admins'**
  String get sosSubtitle;

  /// No description provided for @dashExploreMore.
  ///
  /// In en, this message translates to:
  /// **'EXPLORE MORE'**
  String get dashExploreMore;

  /// No description provided for @dashSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See All'**
  String get dashSeeAll;

  /// No description provided for @tgSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, language, or specialty'**
  String get tgSearchHint;

  /// No description provided for @tgEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tour guides found yet.'**
  String get tgEmpty;

  /// No description provided for @tgViewProfile.
  ///
  /// In en, this message translates to:
  /// **'View Profile'**
  String get tgViewProfile;

  /// No description provided for @tgEthiopia.
  ///
  /// In en, this message translates to:
  /// **'Ethiopia'**
  String get tgEthiopia;

  /// No description provided for @tgGuide.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get tgGuide;

  /// No description provided for @tgLoginToMessage.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to message this guide.'**
  String get tgLoginToMessage;

  /// No description provided for @tgLoginToBook.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to book a guide.'**
  String get tgLoginToBook;

  /// No description provided for @tgBookTour.
  ///
  /// In en, this message translates to:
  /// **'Book {tour}'**
  String tgBookTour(String tour);

  /// No description provided for @tgCustomTour.
  ///
  /// In en, this message translates to:
  /// **'Custom Guided Tour with {guide}'**
  String tgCustomTour(String guide);

  /// No description provided for @tgHireGuide.
  ///
  /// In en, this message translates to:
  /// **'Hire {guide}'**
  String tgHireGuide(String guide);

  /// No description provided for @tgServiceType.
  ///
  /// In en, this message translates to:
  /// **'Service / Tour Type'**
  String get tgServiceType;

  /// No description provided for @tgTourDate.
  ///
  /// In en, this message translates to:
  /// **'Tour date'**
  String get tgTourDate;

  /// No description provided for @tgParticipants.
  ///
  /// In en, this message translates to:
  /// **'Participants'**
  String get tgParticipants;

  /// No description provided for @tgMeetingNotes.
  ///
  /// In en, this message translates to:
  /// **'Meeting point / notes (optional)'**
  String get tgMeetingNotes;

  /// No description provided for @tgEstimatedTotal.
  ///
  /// In en, this message translates to:
  /// **'Estimated Total: {amount} ETB'**
  String tgEstimatedTotal(String amount);

  /// No description provided for @tgPriceAgree.
  ///
  /// In en, this message translates to:
  /// **'Price: Agree directly with guide'**
  String get tgPriceAgree;

  /// No description provided for @tgSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send Request'**
  String get tgSendRequest;

  /// No description provided for @tgRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Tour Request Sent!'**
  String get tgRequestSent;

  /// No description provided for @tgRequestSentBody.
  ///
  /// In en, this message translates to:
  /// **'Your request for \"{tour}\" was sent to {guide}.\n\nNext step: Wait for {guide} to accept and ask for payment. Once paid, your single-use QR Tour Pass will be generated.'**
  String tgRequestSentBody(String tour, String guide);

  /// No description provided for @tgStayHere.
  ///
  /// In en, this message translates to:
  /// **'Stay Here'**
  String get tgStayHere;

  /// No description provided for @tgCouldNotSend.
  ///
  /// In en, this message translates to:
  /// **'Could not send booking: {error}'**
  String tgCouldNotSend(String error);

  /// No description provided for @tgNewGuide.
  ///
  /// In en, this message translates to:
  /// **'New Guide'**
  String get tgNewGuide;

  /// No description provided for @tgYearsExp.
  ///
  /// In en, this message translates to:
  /// **'{years} Years'**
  String tgYearsExp(int years);

  /// No description provided for @tgYearsExpInline.
  ///
  /// In en, this message translates to:
  /// **'{years} years experience'**
  String tgYearsExpInline(int years);

  /// No description provided for @tgPerTour.
  ///
  /// In en, this message translates to:
  /// **'Per Tour'**
  String get tgPerTour;

  /// No description provided for @tgPerDay.
  ///
  /// In en, this message translates to:
  /// **'Per Day'**
  String get tgPerDay;

  /// No description provided for @tgPerPerson.
  ///
  /// In en, this message translates to:
  /// **'Per Person'**
  String get tgPerPerson;

  /// No description provided for @tgPriceFormat.
  ///
  /// In en, this message translates to:
  /// **'ETB {amount} / {type}'**
  String tgPriceFormat(String amount, String type);

  /// No description provided for @tgContactAvailability.
  ///
  /// In en, this message translates to:
  /// **'Contact for availability'**
  String get tgContactAvailability;

  /// No description provided for @tgNoDays.
  ///
  /// In en, this message translates to:
  /// **'No days marked available'**
  String get tgNoDays;

  /// No description provided for @tgEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Available every day'**
  String get tgEveryDay;

  /// No description provided for @tgNoneListed.
  ///
  /// In en, this message translates to:
  /// **'None listed'**
  String get tgNoneListed;

  /// No description provided for @tgPriceDay.
  ///
  /// In en, this message translates to:
  /// **'{amount} ETB / day'**
  String tgPriceDay(String amount);

  /// No description provided for @tgNotAddedBio.
  ///
  /// In en, this message translates to:
  /// **'This guide has not added a bio yet.'**
  String get tgNotAddedBio;

  /// No description provided for @tgLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages: {langs}'**
  String tgLanguages(String langs);

  /// No description provided for @tgSpecialties.
  ///
  /// In en, this message translates to:
  /// **'Specialties: {specs}'**
  String tgSpecialties(String specs);

  /// No description provided for @tgServices.
  ///
  /// In en, this message translates to:
  /// **'Services: {services}'**
  String tgServices(String services);

  /// No description provided for @tgAvailability.
  ///
  /// In en, this message translates to:
  /// **'Availability: {avail}'**
  String tgAvailability(String avail);

  /// No description provided for @tgRatingReviews.
  ///
  /// In en, this message translates to:
  /// **'Rating {rating} ({count} reviews)'**
  String tgRatingReviews(String rating, int count);

  /// No description provided for @tgRequestTour.
  ///
  /// In en, this message translates to:
  /// **'Request Tour'**
  String get tgRequestTour;

  /// No description provided for @tgTourServices.
  ///
  /// In en, this message translates to:
  /// **'Tour services'**
  String get tgTourServices;

  /// No description provided for @tgNoPackages.
  ///
  /// In en, this message translates to:
  /// **'This guide has not published fixed tour packages yet.'**
  String get tgNoPackages;

  /// No description provided for @tgCustomHint.
  ///
  /// In en, this message translates to:
  /// **'You can still send a custom tour request or message {guide} directly to plan your trip.'**
  String tgCustomHint(String guide);

  /// No description provided for @tgRequestBooking.
  ///
  /// In en, this message translates to:
  /// **'Request booking'**
  String get tgRequestBooking;

  /// No description provided for @tgYourBookings.
  ///
  /// In en, this message translates to:
  /// **'Your Bookings with This Guide'**
  String get tgYourBookings;

  /// No description provided for @tgStatusAccepted.
  ///
  /// In en, this message translates to:
  /// **'ACCEPTED — PAYMENT REQUESTED'**
  String get tgStatusAccepted;

  /// No description provided for @tgStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'PAID — QR PASS READY'**
  String get tgStatusPaid;

  /// No description provided for @tgStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'COMPLETED — QR EXPIRED'**
  String get tgStatusCompleted;

  /// No description provided for @tgStatusPending.
  ///
  /// In en, this message translates to:
  /// **'PENDING GUIDE APPROVAL'**
  String get tgStatusPending;

  /// No description provided for @tgGuidedTourFallback.
  ///
  /// In en, this message translates to:
  /// **'Guided Tour'**
  String get tgGuidedTourFallback;

  /// No description provided for @tgTourGuideFallback.
  ///
  /// In en, this message translates to:
  /// **'Tour Guide'**
  String get tgTourGuideFallback;

  /// No description provided for @tgParticipantsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Participants'**
  String tgParticipantsCount(int count);

  /// No description provided for @tgQrPassHeader.
  ///
  /// In en, this message translates to:
  /// **'GUIDED TOUR QR PASS'**
  String get tgQrPassHeader;

  /// No description provided for @tgPaymentFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment failed: {error}'**
  String tgPaymentFailed(String error);

  /// No description provided for @tgChapaIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Chapa payment was not completed ({status}).'**
  String tgChapaIncomplete(String status);

  /// No description provided for @tgPayAmount.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String tgPayAmount(String amount);

  /// No description provided for @tgPaymentSuccess.
  ///
  /// In en, this message translates to:
  /// **'Payment successful! Your single-use QR Tour Pass is ready.'**
  String get tgPaymentSuccess;

  /// No description provided for @tgTourPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Tour Payment: {tour}'**
  String tgTourPaymentTitle(String tour);

  /// No description provided for @tgAttractions.
  ///
  /// In en, this message translates to:
  /// **'Attractions: {places}'**
  String tgAttractions(String places);

  /// No description provided for @tgRatingValue.
  ///
  /// In en, this message translates to:
  /// **'Rating {value}'**
  String tgRatingValue(String value);

  /// No description provided for @tgQualifications.
  ///
  /// In en, this message translates to:
  /// **'Qualifications: {quals}'**
  String tgQualifications(String quals);

  /// No description provided for @tgCbeNumber.
  ///
  /// In en, this message translates to:
  /// **'CBE Birr Mobile Number'**
  String get tgCbeNumber;

  /// No description provided for @tgEnterCbeNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter your CBE Birr mobile number.'**
  String get tgEnterCbeNumber;

  /// No description provided for @tgCardMethod.
  ///
  /// In en, this message translates to:
  /// **'💳 Card'**
  String get tgCardMethod;

  /// No description provided for @tgTotalDueAmount.
  ///
  /// In en, this message translates to:
  /// **'Total Due: {amount}'**
  String tgTotalDueAmount(String amount);

  /// No description provided for @chatTitleSupport.
  ///
  /// In en, this message translates to:
  /// **'Messages & Support'**
  String get chatTitleSupport;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages & Inquiries'**
  String get chatTitle;

  /// No description provided for @chatLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to view your conversations.'**
  String get chatLoginRequired;

  /// No description provided for @chatContactAdmin.
  ///
  /// In en, this message translates to:
  /// **'Contact Admin Support'**
  String get chatContactAdmin;

  /// No description provided for @chatFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All Messages'**
  String get chatFilterAll;

  /// No description provided for @chatFilterProviders.
  ///
  /// In en, this message translates to:
  /// **'🏢 Providers'**
  String get chatFilterProviders;

  /// No description provided for @chatFilterGuides.
  ///
  /// In en, this message translates to:
  /// **'🗺️ Tour Guides'**
  String get chatFilterGuides;

  /// No description provided for @chatFilterAdmin.
  ///
  /// In en, this message translates to:
  /// **'👑 Admin Support'**
  String get chatFilterAdmin;

  /// No description provided for @chatSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or message...'**
  String get chatSearchHint;

  /// No description provided for @chatEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Conversations Yet'**
  String get chatEmptyTitle;

  /// No description provided for @chatEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Message service providers, connect with tour guides, or chat with Admin Support Desk.'**
  String get chatEmptyBody;

  /// No description provided for @chatWithAdmin.
  ///
  /// In en, this message translates to:
  /// **'Chat with Admin Support'**
  String get chatWithAdmin;

  /// No description provided for @chatFailedSend.
  ///
  /// In en, this message translates to:
  /// **'Failed to send: {error}'**
  String chatFailedSend(String error);

  /// No description provided for @chatSharedLocation.
  ///
  /// In en, this message translates to:
  /// **'📍 Shared Location ({coords})'**
  String chatSharedLocation(String coords);

  /// No description provided for @chatNoGps.
  ///
  /// In en, this message translates to:
  /// **'Could not determine GPS location.'**
  String get chatNoGps;

  /// No description provided for @chatLocationError.
  ///
  /// In en, this message translates to:
  /// **'Location error: {error}'**
  String chatLocationError(String error);

  /// No description provided for @chatStartWith.
  ///
  /// In en, this message translates to:
  /// **'Start a conversation with {name}'**
  String chatStartWith(String name);

  /// No description provided for @chatGreetingHint.
  ///
  /// In en, this message translates to:
  /// **'Send a greeting or ask questions about bookings and guidance.'**
  String get chatGreetingHint;

  /// No description provided for @chatOpenMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get chatOpenMaps;

  /// No description provided for @chatQuickHello.
  ///
  /// In en, this message translates to:
  /// **'Hello! 👋'**
  String get chatQuickHello;

  /// No description provided for @chatQuickCheckin.
  ///
  /// In en, this message translates to:
  /// **'When is check-in? 🏨'**
  String get chatQuickCheckin;

  /// No description provided for @chatQuickArrived.
  ///
  /// In en, this message translates to:
  /// **'I have arrived 📍'**
  String get chatQuickArrived;

  /// No description provided for @chatQuickConfirm.
  ///
  /// In en, this message translates to:
  /// **'Please confirm details ✅'**
  String get chatQuickConfirm;

  /// No description provided for @chatShareLocation.
  ///
  /// In en, this message translates to:
  /// **'Share GPS Location'**
  String get chatShareLocation;

  /// No description provided for @chatTypeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get chatTypeMessage;

  /// No description provided for @chatUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get chatUser;

  /// No description provided for @chatUnreadCount.
  ///
  /// In en, this message translates to:
  /// **'Messages ({count} unread)'**
  String chatUnreadCount(int count);

  /// No description provided for @rrLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to submit a rating and review.'**
  String get rrLoginRequired;

  /// No description provided for @rrUpdateRating.
  ///
  /// In en, this message translates to:
  /// **'Update Your Rating'**
  String get rrUpdateRating;

  /// No description provided for @rrRateTarget.
  ///
  /// In en, this message translates to:
  /// **'Rate {target}'**
  String rrRateTarget(String target);

  /// No description provided for @rrStarsDesc.
  ///
  /// In en, this message translates to:
  /// **'{stars} / 5 — {desc}'**
  String rrStarsDesc(int stars, String desc);

  /// No description provided for @rrShareExperience.
  ///
  /// In en, this message translates to:
  /// **'Share your experience'**
  String get rrShareExperience;

  /// No description provided for @rrHint.
  ///
  /// In en, this message translates to:
  /// **'What did you enjoy about {name}?'**
  String rrHint(String name);

  /// No description provided for @rrTraveler.
  ///
  /// In en, this message translates to:
  /// **'Traveler'**
  String get rrTraveler;

  /// No description provided for @rrSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not submit review: {error}'**
  String rrSubmitFailed(String error);

  /// No description provided for @rrUpdateReview.
  ///
  /// In en, this message translates to:
  /// **'Update Review'**
  String get rrUpdateReview;

  /// No description provided for @rrSubmitReview.
  ///
  /// In en, this message translates to:
  /// **'Submit Review'**
  String get rrSubmitReview;

  /// No description provided for @rrThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you! Your rating for {name} has been saved.'**
  String rrThanks(String name);

  /// No description provided for @rrTitle.
  ///
  /// In en, this message translates to:
  /// **'Ratings & Reviews'**
  String get rrTitle;

  /// No description provided for @rrEditRating.
  ///
  /// In en, this message translates to:
  /// **'Edit Rating'**
  String get rrEditRating;

  /// No description provided for @rrNoReviews.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get rrNoReviews;

  /// No description provided for @rrReviewCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 review} other{{count} reviews}}'**
  String rrReviewCount(int count);

  /// No description provided for @rrFirstReview.
  ///
  /// In en, this message translates to:
  /// **'Be the first traveler to share a rating & review for {name}.'**
  String rrFirstReview(String name);

  /// No description provided for @rrVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get rrVerified;

  /// No description provided for @rrDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete review'**
  String get rrDeleteTooltip;

  /// No description provided for @rrDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your review was deleted.'**
  String get rrDeleted;

  /// No description provided for @rrDescPoor.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get rrDescPoor;

  /// No description provided for @rrDescFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get rrDescFair;

  /// No description provided for @rrDescGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get rrDescGood;

  /// No description provided for @rrDescVeryGood.
  ///
  /// In en, this message translates to:
  /// **'Very Good'**
  String get rrDescVeryGood;

  /// No description provided for @rrDescExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get rrDescExcellent;

  /// No description provided for @rrTargetService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get rrTargetService;

  /// No description provided for @rrTargetLandmark.
  ///
  /// In en, this message translates to:
  /// **'Landmark'**
  String get rrTargetLandmark;

  /// No description provided for @notifUnreadCount.
  ///
  /// In en, this message translates to:
  /// **'Notifications ({count} unread)'**
  String notifUnreadCount(int count);

  /// No description provided for @ldInfoGallery.
  ///
  /// In en, this message translates to:
  /// **'Landmark Info & Site Gallery'**
  String get ldInfoGallery;

  /// No description provided for @ldAudioGuide.
  ///
  /// In en, this message translates to:
  /// **'Audio Narration & Site Guide'**
  String get ldAudioGuide;

  /// No description provided for @ldRouteMap.
  ///
  /// In en, this message translates to:
  /// **'Preview Route & Map'**
  String get ldRouteMap;

  /// No description provided for @ldRouteAr.
  ///
  /// In en, this message translates to:
  /// **'Preview Route & AR Journey'**
  String get ldRouteAr;

  /// No description provided for @ldNearbyMap.
  ///
  /// In en, this message translates to:
  /// **'Nearby Services & Map Guide'**
  String get ldNearbyMap;

  /// No description provided for @ldNearbyAr.
  ///
  /// In en, this message translates to:
  /// **'Nearby Services & AR Guide'**
  String get ldNearbyAr;

  /// No description provided for @ldEntranceFee.
  ///
  /// In en, this message translates to:
  /// **'Entrance fee:'**
  String get ldEntranceFee;

  /// No description provided for @ldFreeEntry.
  ///
  /// In en, this message translates to:
  /// **'Free entry'**
  String get ldFreeEntry;

  /// No description provided for @ldFreeEntryLabel.
  ///
  /// In en, this message translates to:
  /// **'Free Entry'**
  String get ldFreeEntryLabel;

  /// No description provided for @ldFeeAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} ETB'**
  String ldFeeAmount(String amount);

  /// No description provided for @ldPhotos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String ldPhotos(int count);

  /// No description provided for @ldVideoChip.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get ldVideoChip;

  /// No description provided for @ld3dChip.
  ///
  /// In en, this message translates to:
  /// **'3D Model'**
  String get ld3dChip;

  /// No description provided for @ldHistoryChip.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get ldHistoryChip;

  /// No description provided for @ldAbout.
  ///
  /// In en, this message translates to:
  /// **'About this place'**
  String get ldAbout;

  /// No description provided for @ldHistoryStory.
  ///
  /// In en, this message translates to:
  /// **'History & Story'**
  String get ldHistoryStory;

  /// No description provided for @ldExperience.
  ///
  /// In en, this message translates to:
  /// **'Experience this place'**
  String get ldExperience;

  /// No description provided for @ldExplore3dReal.
  ///
  /// In en, this message translates to:
  /// **'Explore Real 3D View (KIRI Engine)'**
  String get ldExplore3dReal;

  /// No description provided for @ldExplore3d.
  ///
  /// In en, this message translates to:
  /// **'Explore 3D View (KIRI Engine)'**
  String get ldExplore3d;

  /// No description provided for @attSelectTrip.
  ///
  /// In en, this message translates to:
  /// **'Select a trip'**
  String get attSelectTrip;

  /// No description provided for @attNoTrips.
  ///
  /// In en, this message translates to:
  /// **'No trips yet. Create one to start planning.'**
  String get attNoTrips;

  /// No description provided for @attAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added to trip'**
  String attAdded(String name);

  /// No description provided for @favLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save favorites'**
  String get favLoginRequired;

  /// No description provided for @favAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to favorites ❤️'**
  String get favAdded;

  /// No description provided for @favRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get favRemoved;

  /// No description provided for @favSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get favSaved;

  /// No description provided for @favSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get favSave;

  /// No description provided for @catHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get catHistory;

  /// No description provided for @catNature.
  ///
  /// In en, this message translates to:
  /// **'Nature'**
  String get catNature;

  /// No description provided for @catCulture.
  ///
  /// In en, this message translates to:
  /// **'Culture'**
  String get catCulture;

  /// No description provided for @catMuseum.
  ///
  /// In en, this message translates to:
  /// **'Museum'**
  String get catMuseum;

  /// No description provided for @catReligious.
  ///
  /// In en, this message translates to:
  /// **'Religious'**
  String get catReligious;

  /// No description provided for @catAdventure.
  ///
  /// In en, this message translates to:
  /// **'Adventure'**
  String get catAdventure;

  /// No description provided for @catFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get catFood;

  /// No description provided for @catTourGuides.
  ///
  /// In en, this message translates to:
  /// **'Tour Guides'**
  String get catTourGuides;

  /// No description provided for @catGuidedTours.
  ///
  /// In en, this message translates to:
  /// **'Guided Tours'**
  String get catGuidedTours;

  /// No description provided for @catAr.
  ///
  /// In en, this message translates to:
  /// **'AR Experiences'**
  String get catAr;

  /// No description provided for @catNearbyAr.
  ///
  /// In en, this message translates to:
  /// **'Nearby AR'**
  String get catNearbyAr;

  /// No description provided for @exTabInfo.
  ///
  /// In en, this message translates to:
  /// **'Landmark Info'**
  String get exTabInfo;

  /// No description provided for @exTabAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio Narration'**
  String get exTabAudio;

  /// No description provided for @exTabAr.
  ///
  /// In en, this message translates to:
  /// **'AR Experience'**
  String get exTabAr;

  /// No description provided for @exTabGallery.
  ///
  /// In en, this message translates to:
  /// **'Site Gallery'**
  String get exTabGallery;

  /// No description provided for @exTabNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby Services'**
  String get exTabNearby;

  /// No description provided for @exHistoryOf.
  ///
  /// In en, this message translates to:
  /// **'The History of {name}'**
  String exHistoryOf(String name);

  /// No description provided for @exVerifiedAdmin.
  ///
  /// In en, this message translates to:
  /// **'Verified by site admin'**
  String get exVerifiedAdmin;

  /// No description provided for @exWelcomeOverview.
  ///
  /// In en, this message translates to:
  /// **'Welcome & Overview'**
  String get exWelcomeOverview;

  /// No description provided for @exPlanVisit.
  ///
  /// In en, this message translates to:
  /// **'Plan Your Visit'**
  String get exPlanVisit;

  /// No description provided for @exPracticalInfo.
  ///
  /// In en, this message translates to:
  /// **'Practical Info'**
  String get exPracticalInfo;

  /// No description provided for @exScanMarker.
  ///
  /// In en, this message translates to:
  /// **'Scan Historical Marker / Plaque'**
  String get exScanMarker;

  /// No description provided for @exScanMarkerSub.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of a sign, inscription, doorway, or monument detail to identify and hear its explanation.'**
  String get exScanMarkerSub;

  /// No description provided for @exScanCamera.
  ///
  /// In en, this message translates to:
  /// **'Scan with Camera'**
  String get exScanCamera;

  /// No description provided for @exChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose Plaque / Monument Photo'**
  String get exChoosePhoto;

  /// No description provided for @exLoginToPost.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to post photos to the Site Gallery.'**
  String get exLoginToPost;

  /// No description provided for @exCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera is unavailable on this device. Opening your photo gallery instead.'**
  String get exCameraUnavailable;

  /// No description provided for @exPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not pick photo: {error}'**
  String exPickFailed(String error);

  /// No description provided for @exGalleryAccess.
  ///
  /// In en, this message translates to:
  /// **'Could not access photo gallery.'**
  String get exGalleryAccess;

  /// No description provided for @exPostPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Post Photo to {name}'**
  String exPostPhotoTitle(String name);

  /// No description provided for @exPostPhotoTo.
  ///
  /// In en, this message translates to:
  /// **'Post Your Photo at {name}'**
  String exPostPhotoTo(Object name);

  /// No description provided for @exCaptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Add a caption or memory (optional)'**
  String get exCaptionLabel;

  /// No description provided for @exCaptionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Sunset view from the courtyard'**
  String get exCaptionHint;

  /// No description provided for @exPostPhoto.
  ///
  /// In en, this message translates to:
  /// **'Post Photo'**
  String get exPostPhoto;

  /// No description provided for @exDefaultCaption.
  ///
  /// In en, this message translates to:
  /// **'Visited {name}'**
  String exDefaultCaption(String name);

  /// No description provided for @exPhotoPosted.
  ///
  /// In en, this message translates to:
  /// **'Photo posted to {name} Site Gallery!'**
  String exPhotoPosted(String name);

  /// No description provided for @exPhotoSavedLocal.
  ///
  /// In en, this message translates to:
  /// **'Photo saved to {name} Site Gallery on this device!'**
  String exPhotoSavedLocal(String name);

  /// No description provided for @exUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not upload photo: {error}'**
  String exUploadFailed(String error);

  /// No description provided for @exListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get exListen;

  /// No description provided for @exEraType.
  ///
  /// In en, this message translates to:
  /// **'Era / Type'**
  String get exEraType;

  /// No description provided for @exEntryFee.
  ///
  /// In en, this message translates to:
  /// **'Entry Fee'**
  String get exEntryFee;

  /// No description provided for @exRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get exRating;

  /// No description provided for @exNearbyCount.
  ///
  /// In en, this message translates to:
  /// **'Nearby Hotels, Dining & Transport ({count})'**
  String exNearbyCount(int count);

  /// No description provided for @exNearbySubAr.
  ///
  /// In en, this message translates to:
  /// **'See closest services around this site with step-by-step AR navigation.'**
  String get exNearbySubAr;

  /// No description provided for @exNearbySubMap.
  ///
  /// In en, this message translates to:
  /// **'See closest hotels, dining & transport around this site with map directions.'**
  String get exNearbySubMap;

  /// No description provided for @exHighlights.
  ///
  /// In en, this message translates to:
  /// **'Highlights & Site Details'**
  String get exHighlights;

  /// No description provided for @exInfoHeader.
  ///
  /// In en, this message translates to:
  /// **'LANDMARK INFORMATION'**
  String get exInfoHeader;

  /// No description provided for @exRealTimeAudio.
  ///
  /// In en, this message translates to:
  /// **'REAL-TIME AUDIO GUIDE'**
  String get exRealTimeAudio;

  /// No description provided for @exPlaying.
  ///
  /// In en, this message translates to:
  /// **'PLAYING'**
  String get exPlaying;

  /// No description provided for @exPaused.
  ///
  /// In en, this message translates to:
  /// **'PAUSED'**
  String get exPaused;

  /// No description provided for @exReady.
  ///
  /// In en, this message translates to:
  /// **'READY'**
  String get exReady;

  /// No description provided for @exPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get exPause;

  /// No description provided for @exResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get exResume;

  /// No description provided for @exPlayNarration.
  ///
  /// In en, this message translates to:
  /// **'Play Narration'**
  String get exPlayNarration;

  /// No description provided for @exUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get exUnmute;

  /// No description provided for @exMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get exMute;

  /// No description provided for @exFullTranscript.
  ///
  /// In en, this message translates to:
  /// **'FULL AUDIO TRANSCRIPT'**
  String get exFullTranscript;

  /// No description provided for @exKeyHighlights.
  ///
  /// In en, this message translates to:
  /// **'Key Site Highlights'**
  String get exKeyHighlights;

  /// No description provided for @exGuidedTour.
  ///
  /// In en, this message translates to:
  /// **'GUIDED HISTORY TOUR'**
  String get exGuidedTour;

  /// No description provided for @exPlayAll.
  ///
  /// In en, this message translates to:
  /// **'Play All'**
  String get exPlayAll;

  /// No description provided for @exChaptersHint.
  ///
  /// In en, this message translates to:
  /// **'Visualized chapters — tap any chapter to hear its story.'**
  String get exChaptersHint;

  /// No description provided for @exRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get exRestart;

  /// No description provided for @exAiVideo.
  ///
  /// In en, this message translates to:
  /// **'AI HISTORY VIDEO'**
  String get exAiVideo;

  /// No description provided for @exAiVideoSub.
  ///
  /// In en, this message translates to:
  /// **'Computer-generated cinematic reconstruction of this site'**
  String get exAiVideoSub;

  /// No description provided for @exAiVisualizing.
  ///
  /// In en, this message translates to:
  /// **'AI is visualizing history… (can take a few minutes)'**
  String get exAiVisualizing;

  /// No description provided for @exWatchAiVideo.
  ///
  /// In en, this message translates to:
  /// **'Watch AI History Video'**
  String get exWatchAiVideo;

  /// No description provided for @exGenerateAiVideo.
  ///
  /// In en, this message translates to:
  /// **'Generate AI History Video'**
  String get exGenerateAiVideo;

  /// No description provided for @exAiWebUnsupported.
  ///
  /// In en, this message translates to:
  /// **'AI history videos require the Android/iOS app (not supported on web).'**
  String get exAiWebUnsupported;

  /// No description provided for @exMarkerExplanation.
  ///
  /// In en, this message translates to:
  /// **'Scanned Marker / Plaque Explanation'**
  String get exMarkerExplanation;

  /// No description provided for @exScan.
  ///
  /// In en, this message translates to:
  /// **'Scan...'**
  String get exScan;

  /// No description provided for @exMarker.
  ///
  /// In en, this message translates to:
  /// **'Marker'**
  String get exMarker;

  /// No description provided for @exView3d.
  ///
  /// In en, this message translates to:
  /// **'3D View'**
  String get exView3d;

  /// No description provided for @exArLens.
  ///
  /// In en, this message translates to:
  /// **'AR Lens'**
  String get exArLens;

  /// No description provided for @exGalleryHint.
  ///
  /// In en, this message translates to:
  /// **'Photos taken here are shared live in this landmark\'s public Site Gallery.'**
  String get exGalleryHint;

  /// No description provided for @exUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get exUploading;

  /// No description provided for @exTakePostPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take & Post Photo'**
  String get exTakePostPhoto;

  /// No description provided for @exGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get exGallery;

  /// No description provided for @exDeletePhoto.
  ///
  /// In en, this message translates to:
  /// **'Delete Photo'**
  String get exDeletePhoto;

  /// No description provided for @exVisitorPhoto.
  ///
  /// In en, this message translates to:
  /// **'Visitor Photo • {name}'**
  String exVisitorPhoto(String name);

  /// No description provided for @exGalleryLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load community gallery ({error}). Pull or reopen to retry.'**
  String exGalleryLoadError(String error);

  /// No description provided for @exFirstPhoto.
  ///
  /// In en, this message translates to:
  /// **'Be the first to share a photo!'**
  String get exFirstPhoto;

  /// No description provided for @exFirstPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Take & Post Photo\" above when visiting {name}.'**
  String exFirstPhotoHint(String name);

  /// No description provided for @exJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get exJustNow;

  /// No description provided for @exFilterAllNearby.
  ///
  /// In en, this message translates to:
  /// **'All Nearby'**
  String get exFilterAllNearby;

  /// No description provided for @exFilterDining.
  ///
  /// In en, this message translates to:
  /// **'Dining'**
  String get exFilterDining;

  /// No description provided for @exFilterTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get exFilterTransport;

  /// No description provided for @exServicesWithin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 service} other{{count} services}} within {km} km of {name}'**
  String exServicesWithin(int count, int km, String name);

  /// No description provided for @exNoServices.
  ///
  /// In en, this message translates to:
  /// **'No verified services are registered within {km} km of {name}.'**
  String exNoServices(int km, String name);

  /// No description provided for @exNoFilterServices.
  ///
  /// In en, this message translates to:
  /// **'No nearby {filter} services found within {km} km of {name}.'**
  String exNoFilterServices(String filter, int km, String name);

  /// No description provided for @exExpand50.
  ///
  /// In en, this message translates to:
  /// **'Expand search to 50 km'**
  String get exExpand50;

  /// No description provided for @exMetersFrom.
  ///
  /// In en, this message translates to:
  /// **'{m} m from site'**
  String exMetersFrom(int m);

  /// No description provided for @exKmFrom.
  ///
  /// In en, this message translates to:
  /// **'{km} km from site'**
  String exKmFrom(String km);

  /// No description provided for @exGuideMeThere.
  ///
  /// In en, this message translates to:
  /// **'Guide Me There'**
  String get exGuideMeThere;

  /// No description provided for @exViewBook.
  ///
  /// In en, this message translates to:
  /// **'View & Book'**
  String get exViewBook;

  /// No description provided for @exMetaCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get exMetaCategory;

  /// No description provided for @exMetaStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get exMetaStyle;

  /// No description provided for @exMetaSignificance.
  ///
  /// In en, this message translates to:
  /// **'Significance'**
  String get exMetaSignificance;

  /// No description provided for @exMetaEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get exMetaEnvironment;

  /// No description provided for @exMetaGps.
  ///
  /// In en, this message translates to:
  /// **'GPS Coordinates'**
  String get exMetaGps;

  /// No description provided for @exMetaPreservation.
  ///
  /// In en, this message translates to:
  /// **'Preservation'**
  String get exMetaPreservation;

  /// No description provided for @rpStartingPoint.
  ///
  /// In en, this message translates to:
  /// **'Starting Point'**
  String get rpStartingPoint;

  /// No description provided for @rpDepartureGps.
  ///
  /// In en, this message translates to:
  /// **'Departure ({city})'**
  String rpDepartureGps(String city);

  /// No description provided for @rpDepartureNamed.
  ///
  /// In en, this message translates to:
  /// **'Departure: {name}'**
  String rpDepartureNamed(String name);

  /// No description provided for @rpDepartureUpdated.
  ///
  /// In en, this message translates to:
  /// **'Departure updated to {name}!'**
  String rpDepartureUpdated(String name);

  /// No description provided for @rpGpsFail.
  ///
  /// In en, this message translates to:
  /// **'Could not detect GPS location. Please check permissions.'**
  String get rpGpsFail;

  /// No description provided for @rpChooseDeparture.
  ///
  /// In en, this message translates to:
  /// **'Choose Departure Point'**
  String get rpChooseDeparture;

  /// No description provided for @rpChooseDepartureSub.
  ///
  /// In en, this message translates to:
  /// **'Select live GPS, pick any city, or choose on map'**
  String get rpChooseDepartureSub;

  /// No description provided for @rpDeviceLocation.
  ///
  /// In en, this message translates to:
  /// **'Device location in {name}'**
  String rpDeviceLocation(String name);

  /// No description provided for @rpTapMapPoint.
  ///
  /// In en, this message translates to:
  /// **'Tap any road, town, or location on the map'**
  String get rpTapMapPoint;

  /// No description provided for @rpExploreCities.
  ///
  /// In en, this message translates to:
  /// **'Explore From Ethiopian Cities:'**
  String get rpExploreCities;

  /// No description provided for @rpSwapped.
  ///
  /// In en, this message translates to:
  /// **'Swapped starting point and destination!'**
  String get rpSwapped;

  /// No description provided for @rpHistoricalStop.
  ///
  /// In en, this message translates to:
  /// **'Historical Stop & Pavilion'**
  String get rpHistoricalStop;

  /// No description provided for @rpScenicEntrance.
  ///
  /// In en, this message translates to:
  /// **'Scenic Royal Enclosure Entrance'**
  String get rpScenicEntrance;

  /// No description provided for @rpRouteCompleted.
  ///
  /// In en, this message translates to:
  /// **'Route preview completed for {name}!'**
  String rpRouteCompleted(String name);

  /// No description provided for @rpPreviewCompleted.
  ///
  /// In en, this message translates to:
  /// **'Preview completed for {name}.'**
  String rpPreviewCompleted(String name);

  /// No description provided for @rpMeetingPoint.
  ///
  /// In en, this message translates to:
  /// **'📍 Meeting Point: {name} Gate'**
  String rpMeetingPoint(String name);

  /// No description provided for @rpStandardNav.
  ///
  /// In en, this message translates to:
  /// **'🧭 Standard Map Navigation'**
  String get rpStandardNav;

  /// No description provided for @rpPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview Your Journey'**
  String get rpPreviewTitle;

  /// No description provided for @rpMoodful.
  ///
  /// In en, this message translates to:
  /// **'Moodful'**
  String get rpMoodful;

  /// No description provided for @rpDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get rpDay;

  /// No description provided for @rpRefreshRoute.
  ///
  /// In en, this message translates to:
  /// **'Refresh Route'**
  String get rpRefreshRoute;

  /// No description provided for @rpCalculating.
  ///
  /// In en, this message translates to:
  /// **'Calculating precise route...'**
  String get rpCalculating;

  /// No description provided for @rpReady.
  ///
  /// In en, this message translates to:
  /// **'Route preview ready'**
  String get rpReady;

  /// No description provided for @rpInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get rpInfo;

  /// No description provided for @rpArDiscovery.
  ///
  /// In en, this message translates to:
  /// **'AR DISCOVERY'**
  String get rpArDiscovery;

  /// No description provided for @rpCalculatingGeo.
  ///
  /// In en, this message translates to:
  /// **'Calculating Road Geometry & Distance...'**
  String get rpCalculatingGeo;

  /// No description provided for @rpStartingPointLabel.
  ///
  /// In en, this message translates to:
  /// **'STARTING POINT'**
  String get rpStartingPointLabel;

  /// No description provided for @rpLiveGps.
  ///
  /// In en, this message translates to:
  /// **'Live GPS'**
  String get rpLiveGps;

  /// No description provided for @rpResetGps.
  ///
  /// In en, this message translates to:
  /// **'Reset to Live GPS'**
  String get rpResetGps;

  /// No description provided for @rpSwapDirection.
  ///
  /// In en, this message translates to:
  /// **'Swap Direction'**
  String get rpSwapDirection;

  /// No description provided for @rpDestination.
  ///
  /// In en, this message translates to:
  /// **'DESTINATION'**
  String get rpDestination;

  /// No description provided for @rpCalculatingRoute.
  ///
  /// In en, this message translates to:
  /// **'Calculating route...'**
  String get rpCalculatingRoute;

  /// No description provided for @rpTransportMode.
  ///
  /// In en, this message translates to:
  /// **'TRANSPORTATION MODE'**
  String get rpTransportMode;

  /// No description provided for @rpDrive.
  ///
  /// In en, this message translates to:
  /// **'🚗 Drive'**
  String get rpDrive;

  /// No description provided for @rpWalk.
  ///
  /// In en, this message translates to:
  /// **'🚶 Walk'**
  String get rpWalk;

  /// No description provided for @rpRouteAnimation.
  ///
  /// In en, this message translates to:
  /// **'ROUTE PREVIEW ANIMATION'**
  String get rpRouteAnimation;

  /// No description provided for @rpRouteAnimationSub.
  ///
  /// In en, this message translates to:
  /// **'Watch how the journey will look before you start.'**
  String get rpRouteAnimationSub;

  /// No description provided for @rpPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get rpPreview;

  /// No description provided for @rpItinerary.
  ///
  /// In en, this message translates to:
  /// **'GUIDED TOUR ITINERARY STOPS'**
  String get rpItinerary;

  /// No description provided for @rpSteps.
  ///
  /// In en, this message translates to:
  /// **'Turn-by-Turn Steps ({count})'**
  String rpSteps(int count);

  /// No description provided for @rpStartAr.
  ///
  /// In en, this message translates to:
  /// **'Start AR Journey'**
  String get rpStartAr;

  /// No description provided for @rpFollowMap.
  ///
  /// In en, this message translates to:
  /// **'Follow Standard Map Route'**
  String get rpFollowMap;

  /// No description provided for @rpPauseMap.
  ///
  /// In en, this message translates to:
  /// **'Pause Map Route'**
  String get rpPauseMap;

  /// No description provided for @rpCustomPin.
  ///
  /// In en, this message translates to:
  /// **'Custom Map Pin ({name})'**
  String rpCustomPin(String name);

  /// No description provided for @rpGuideMeetingPoint.
  ///
  /// In en, this message translates to:
  /// **'Guide Meeting Point ({name})'**
  String rpGuideMeetingPoint(String name);

  /// No description provided for @rpItineraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Guided Tour Itinerary'**
  String get rpItineraryTitle;

  /// No description provided for @rpCertifiedGuide.
  ///
  /// In en, this message translates to:
  /// **'👥 Certified Local Guide assigned'**
  String get rpCertifiedGuide;

  /// No description provided for @rpMeetingConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Meeting details confirmed with your guide!'**
  String get rpMeetingConfirmed;

  /// No description provided for @rpConfirmMeeting.
  ///
  /// In en, this message translates to:
  /// **'Confirm Guide Meeting'**
  String get rpConfirmMeeting;

  /// No description provided for @rpChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get rpChange;

  /// No description provided for @rpGuidedTour.
  ///
  /// In en, this message translates to:
  /// **'GUIDED TOUR'**
  String get rpGuidedTour;

  /// No description provided for @rpStandardRoute.
  ///
  /// In en, this message translates to:
  /// **'STANDARD MAP ROUTE'**
  String get rpStandardRoute;

  /// No description provided for @rpOsm.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap Network'**
  String get rpOsm;

  /// No description provided for @rpPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get rpPause;

  /// No description provided for @rpResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get rpResume;

  /// No description provided for @rpRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get rpRestart;

  /// No description provided for @rpTtSub.
  ///
  /// In en, this message translates to:
  /// **'Road maneuvers & navigation guidance'**
  String get rpTtSub;

  /// No description provided for @rpTouristStart.
  ///
  /// In en, this message translates to:
  /// **'Tourist Starting Point ({name})'**
  String rpTouristStart(String name);

  /// No description provided for @rpDestLabel.
  ///
  /// In en, this message translates to:
  /// **'Destination: {name}'**
  String rpDestLabel(String name);

  /// No description provided for @rpBookGuided.
  ///
  /// In en, this message translates to:
  /// **'Book / Begin Guided Tour'**
  String get rpBookGuided;

  /// No description provided for @rpFindGuide.
  ///
  /// In en, this message translates to:
  /// **'Find a Local Tour Guide'**
  String get rpFindGuide;

  /// No description provided for @rpTapMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick Custom Point on Map'**
  String get rpTapMapTitle;

  /// No description provided for @h3Welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {name}.'**
  String h3Welcome(String name);

  /// No description provided for @h3PasteHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the 3D Share URL, <iframe> embed snippet, or exported .glb/.gltf URL generated by KIRI Engine.'**
  String get h3PasteHint;

  /// No description provided for @h3InvalidUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid KIRI Engine or .glb URL (no demo links).'**
  String get h3InvalidUrl;

  /// No description provided for @h3View3d.
  ///
  /// In en, this message translates to:
  /// **'View 3D'**
  String get h3View3d;

  /// No description provided for @h3StopVoice.
  ///
  /// In en, this message translates to:
  /// **'Stop Voice Guide'**
  String get h3StopVoice;

  /// No description provided for @h3ListenStory.
  ///
  /// In en, this message translates to:
  /// **'Listen to Site Story'**
  String get h3ListenStory;

  /// No description provided for @h3EthiopianHeritage.
  ///
  /// In en, this message translates to:
  /// **'Ethiopian Heritage'**
  String get h3EthiopianHeritage;

  /// No description provided for @h3DescFallback.
  ///
  /// In en, this message translates to:
  /// **'Explore this heritage landmark in real 3D.'**
  String get h3DescFallback;

  /// No description provided for @h3ViewerName.
  ///
  /// In en, this message translates to:
  /// **'EthioAR 3D Heritage Explorer'**
  String get h3ViewerName;

  /// No description provided for @h3PeriodKiri.
  ///
  /// In en, this message translates to:
  /// **'KIRI Engine 3D Capture'**
  String get h3PeriodKiri;

  /// No description provided for @h3DescKiri.
  ///
  /// In en, this message translates to:
  /// **'Select a landmark with a KIRI Engine 3D capture or paste any KIRI Engine share link to inspect the site in interactive 3D.'**
  String get h3DescKiri;

  /// No description provided for @h3StyleKiri.
  ///
  /// In en, this message translates to:
  /// **'Photogrammetry 3D'**
  String get h3StyleKiri;

  /// No description provided for @h3SignificanceKiri.
  ///
  /// In en, this message translates to:
  /// **'Real 3D capture via KIRI Engine'**
  String get h3SignificanceKiri;

  /// No description provided for @h3SelectHint.
  ///
  /// In en, this message translates to:
  /// **'Select a landmark or paste a KIRI Engine 3D link to view the real 3D scan.'**
  String get h3SelectHint;

  /// No description provided for @h3LoadLink.
  ///
  /// In en, this message translates to:
  /// **'Load KIRI Engine 3D Link'**
  String get h3LoadLink;

  /// No description provided for @h3DirectModel.
  ///
  /// In en, this message translates to:
  /// **'Direct .GLB/.GLTF 3D model URL ready'**
  String get h3DirectModel;

  /// No description provided for @h3KiriLinkReady.
  ///
  /// In en, this message translates to:
  /// **'KIRI Engine 3D share link ready'**
  String get h3KiriLinkReady;

  /// No description provided for @h3ViewerLinkReady.
  ///
  /// In en, this message translates to:
  /// **'Interactive 3D viewer link ready'**
  String get h3ViewerLinkReady;

  /// No description provided for @h3PasteFirst.
  ///
  /// In en, this message translates to:
  /// **'Paste a KIRI Engine link first.'**
  String get h3PasteFirst;

  /// No description provided for @h3LinkSaved.
  ///
  /// In en, this message translates to:
  /// **'KIRI Engine 3D link saved to landmark.'**
  String get h3LinkSaved;

  /// No description provided for @h3SaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save: {error}'**
  String h3SaveFailed(String error);

  /// No description provided for @h3SaveToSite.
  ///
  /// In en, this message translates to:
  /// **'Save to Site'**
  String get h3SaveToSite;

  /// No description provided for @h3Real3dView.
  ///
  /// In en, this message translates to:
  /// **'KIRI Engine Real 3D View'**
  String get h3Real3dView;

  /// No description provided for @h3PasteChange.
  ///
  /// In en, this message translates to:
  /// **'Paste / Change KIRI Engine 3D Link'**
  String get h3PasteChange;

  /// No description provided for @h3OpenBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open 3D Link in Browser'**
  String get h3OpenBrowser;

  /// No description provided for @h3OpenAr.
  ///
  /// In en, this message translates to:
  /// **'Open AR Camera'**
  String get h3OpenAr;

  /// No description provided for @h3NoKiri.
  ///
  /// In en, this message translates to:
  /// **'NO KIRI LINK'**
  String get h3NoKiri;

  /// No description provided for @h3ModelGlb.
  ///
  /// In en, this message translates to:
  /// **'3D MODEL (.GLB)'**
  String get h3ModelGlb;

  /// No description provided for @h3KiriEngine.
  ///
  /// In en, this message translates to:
  /// **'KIRI ENGINE 3D'**
  String get h3KiriEngine;

  /// No description provided for @h3Web3d.
  ///
  /// In en, this message translates to:
  /// **'WEB 3D VIEW'**
  String get h3Web3d;

  /// No description provided for @h3SetLink.
  ///
  /// In en, this message translates to:
  /// **'Set Link'**
  String get h3SetLink;

  /// No description provided for @k3dLoadFail.
  ///
  /// In en, this message translates to:
  /// **'Unable to load 3D scene from KIRI Engine link.'**
  String get k3dLoadFail;

  /// No description provided for @k3dLoadingKiri.
  ///
  /// In en, this message translates to:
  /// **'Loading real 3D scan from KIRI Engine...'**
  String get k3dLoadingKiri;

  /// No description provided for @k3dLoadingModel.
  ///
  /// In en, this message translates to:
  /// **'Loading 3D model...'**
  String get k3dLoadingModel;

  /// No description provided for @k3dInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'Invalid KIRI Engine 3D Link'**
  String get k3dInvalidLink;

  /// No description provided for @k3dNoLink.
  ///
  /// In en, this message translates to:
  /// **'No KIRI Engine 3D Scan Linked Yet'**
  String get k3dNoLink;

  /// No description provided for @k3dInvalidBody.
  ///
  /// In en, this message translates to:
  /// **'The attached link (\"{url}\") is not a valid web or .glb URL. Paste your KIRI Engine share link or .glb export URL.'**
  String k3dInvalidBody(String url);

  /// No description provided for @k3dEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Capture this landmark with KIRI Engine, copy its 3D share link (or export .glb URL), and attach it to view the real 3D model here.'**
  String get k3dEmptyBody;

  /// No description provided for @k3dAttach.
  ///
  /// In en, this message translates to:
  /// **'Attach KIRI Engine 3D Link'**
  String get k3dAttach;

  /// No description provided for @k3dLoadFailTitle.
  ///
  /// In en, this message translates to:
  /// **'Could Not Load KIRI Engine 3D View'**
  String get k3dLoadFailTitle;

  /// No description provided for @k3dOpenBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in Browser'**
  String get k3dOpenBrowser;

  /// No description provided for @k3dGlbLinked.
  ///
  /// In en, this message translates to:
  /// **'Direct .GLB/.GLTF 3D model linked'**
  String get k3dGlbLinked;

  /// No description provided for @k3dKiriLinked.
  ///
  /// In en, this message translates to:
  /// **'KIRI Engine 3D view linked'**
  String get k3dKiriLinked;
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
    'that was used.',
  );
}
