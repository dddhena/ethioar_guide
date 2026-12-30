// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'EthioAR Guide';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonClose => 'Close';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonBack => 'Back';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get commonOk => 'OK';

  @override
  String get commonError => 'Something went wrong.';

  @override
  String get navHome => 'Home';

  @override
  String get navAr => 'AR';

  @override
  String get navExplore => 'Explore';

  @override
  String get navAiGuide => 'AI Guide';

  @override
  String get navProfile => 'Profile';

  @override
  String get navTrips => 'Trips';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageChoose => 'Choose language';

  @override
  String get welcomeHeritageGuide => 'Heritage Guide';

  @override
  String get welcomeSwitchToLight => 'Switch to Light Mode';

  @override
  String get welcomeSwitchToDark => 'Switch to Dark Mode';

  @override
  String get welcomeAbout => 'About EthioAR Guide';

  @override
  String welcomeBack(String name) {
    return 'Welcome back, $name!';
  }

  @override
  String get welcomeTraveler => 'Traveler';

  @override
  String get welcomeActiveSession => 'Active session verified';

  @override
  String get welcomeLogOut => 'Log Out';

  @override
  String get profileTitle => 'User Profile';

  @override
  String get profileMyProfile => 'My Profile';

  @override
  String get profileNotLoggedIn => 'You are not currently logged in.';

  @override
  String get profileGoToLogin => 'Go to Login';

  @override
  String get profileEdit => 'Edit Profile';

  @override
  String get profilePersonalInfo => 'Personal Information';

  @override
  String get profileAccountSecurity => 'Account & Security';

  @override
  String get profileSignOut => 'Sign Out';

  @override
  String get profileSignOutConfirm =>
      'Are you sure you want to log out of EthioAR Guide?';

  @override
  String get profileLanguageSubtitle => 'Choose the app language';

  @override
  String get landmarksTitle => 'Landmarks';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get nearbyServices => 'Nearby services';

  @override
  String get bookNow => 'Book now';

  @override
  String get myBookings => 'My bookings';

  @override
  String get guideTitle => 'Guide';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get emergencyHelp => 'Emergency help';

  @override
  String get audioNarration => 'Audio narration';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authEmailAddress => 'Email Address';

  @override
  String get authEnterValidEmail => 'Enter a valid email';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authPasswordTooShort => 'Password must be at least 6 characters';

  @override
  String get authWelcomeBack => 'Welcome back';

  @override
  String get authLoginSubtitle =>
      'Sign in to continue your Ethiopian heritage & AR journey.';

  @override
  String get authNewToApp => 'New to EthioAR?';

  @override
  String get authErrWrongCredentials =>
      'Incorrect email or password. Please try again.';

  @override
  String get authErrNoAccount => 'No account found with this email.';

  @override
  String get authErrDisabled =>
      'This account has been disabled. Contact support.';

  @override
  String get authErrInvalidEmail => 'Please enter a valid email address.';

  @override
  String get authErrNoInternet =>
      'No internet connection. Check your network and try again.';

  @override
  String get authErrTooMany =>
      'Too many attempts. Please wait a few minutes and try again.';

  @override
  String get authErrLoginFailed => 'Login failed.';

  @override
  String get authFullName => 'Full Name';

  @override
  String get authPhoneNumber => 'Phone Number';

  @override
  String get authConfirmPassword => 'Confirm Password';

  @override
  String get authPasswordsMismatch => 'Passwords do not match';

  @override
  String get authAlreadyHaveAccount => 'Already have an account?';

  @override
  String get authRegisterSubtitle =>
      'Create your account to explore Ethiopia in AR';

  @override
  String get authRegisterTitle => 'Create Account';

  @override
  String get authSignUp => 'Sign Up';

  @override
  String get authPasswordHint => 'At least 6 characters';

  @override
  String get exploreTitle => 'Explore';

  @override
  String get exploreSubtitle =>
      'Discover heritage sites, providers and experiences';

  @override
  String get landmarkDetails => 'Details';

  @override
  String get landmarkDescription => 'Description';

  @override
  String get landmarkLocation => 'Location';

  @override
  String get landmarkOpeningHours => 'Opening Hours';

  @override
  String get landmarkEntranceFee => 'Entrance Fee';

  @override
  String get landmarkFree => 'Free';

  @override
  String get landmarkGetDirections => 'Get Directions';

  @override
  String get landmarkBookGuide => 'Book a Guide';

  @override
  String get reservationTitle => 'My Reservations';

  @override
  String get reservationNoBookings => 'No reservations yet';

  @override
  String get reservationEmptyHint =>
      'Explore top Ethiopian hotels, cultural restaurants, and transport services to book your stay!';

  @override
  String get reservationExploreServices => 'Explore Services';

  @override
  String get reservationMessageProvider => 'Message Provider';

  @override
  String get reservationCancel => 'Cancel';

  @override
  String get reservationCancelTitle => 'Cancel Reservation';

  @override
  String reservationCancelPaid(String amount) {
    return 'Are you sure you want to cancel this reservation? Your payment of $amount will be refunded.';
  }

  @override
  String get reservationCancelUnpaid =>
      'Are you sure you want to cancel this reservation request?';

  @override
  String get reservationCancelled => 'Reservation cancelled.';

  @override
  String reservationCancelledRefunded(String amount) {
    return 'Reservation cancelled. Your payment of $amount was refunded.';
  }

  @override
  String reservationCancelledRefundPending(String amount) {
    return 'Reservation cancelled. Your refund of $amount is being processed.';
  }

  @override
  String get reservationCancelFailed => 'Could not cancel';

  @override
  String get reservationPayNow => 'Pay Now';

  @override
  String get reservationViewQr => 'View QR Pass';

  @override
  String get reservationPassUsed => 'Pass Used / Expired';

  @override
  String get reservationRateProvider => 'Rate';

  @override
  String reservationAwaitingPayment(String provider) {
    return 'Accepted by $provider! Pay now to receive your single-use QR Entry Pass.';
  }

  @override
  String get reservationLoginRequired =>
      'Please log in to view your reservations.';

  @override
  String reservationRateTitle(String provider) {
    return 'Rate $provider';
  }

  @override
  String reservationServiceLabel(String service) {
    return 'Service: $service';
  }

  @override
  String get reservationYourRating => 'Your Rating:';

  @override
  String get reservationShareExperience => 'Share your experience (optional)';

  @override
  String get reviewThankYou => 'Thank you for your review!';

  @override
  String get reviewSubmitFailed => 'Could not submit review';

  @override
  String get reviewSubmitting => 'Submitting...';

  @override
  String get reviewSubmit => 'Submit Review';

  @override
  String get reservationConfirmCancel => 'Yes, Cancel';

  @override
  String reservationDateLabel(String dates) {
    return 'Date: $dates';
  }

  @override
  String reservationGuestsLabel(int count) {
    return 'Guests: $count';
  }

  @override
  String reservationTotalLabel(String amount) {
    return 'Total: $amount';
  }

  @override
  String reservationNoteLabel(String note) {
    return 'Note: \"$note\"';
  }

  @override
  String reservationYourReview(String rating) {
    return 'Your Review: $rating';
  }

  @override
  String bookingPayNowAmount(String amount) {
    return 'Pay Now ($amount)';
  }

  @override
  String peopleCount(int count) {
    return '$count People';
  }

  @override
  String get reservationEntryPass => 'RESERVATION ENTRY PASS';

  @override
  String get providerLabel => 'Provider';

  @override
  String get reservationRateReview => 'Rate & Review';

  @override
  String get statusAwaitingPayment => 'AWAITING PAYMENT';

  @override
  String get statusPaidQrReady => 'PAID • QR READY';

  @override
  String get statusCompletedQrExpired => 'COMPLETED • QR EXPIRED';

  @override
  String get statusDeclined => 'DECLINED';

  @override
  String get statusDeclinedRefunded => 'DECLINED • REFUNDED';

  @override
  String get statusDeclinedRefundPending => 'DECLINED • REFUND PENDING';

  @override
  String get statusCancelled => 'CANCELLED';

  @override
  String get statusCancelledRefunded => 'CANCELLED • REFUNDED';

  @override
  String get statusCancelledRefundPending => 'CANCELLED • REFUND PENDING';

  @override
  String get statusPendingApproval => 'PENDING APPROVAL';

  @override
  String get bookingGuideLoginRequired =>
      'Please sign in to view your bookings.';

  @override
  String get bookingGuideFallback => 'Guide booking';

  @override
  String bookingGuideLine(String guide, String date) {
    return 'Guide: $guide • $date';
  }

  @override
  String bookingParticipantsLine(int count, String amount) {
    return '$count participants • $amount';
  }

  @override
  String get bookingGuideAwaitingPayment =>
      'Guide accepted your request and asked for payment. Pay to generate your QR Pass.';

  @override
  String bookingGuideCancelPaid(String amount) {
    return 'Are you sure you want to cancel this tour booking? Your payment of $amount will be refunded.';
  }

  @override
  String get bookingGuideCancelUnpaid =>
      'Are you sure you want to cancel this tour booking request?';

  @override
  String bookingCancelledRefunded(String amount) {
    return 'Booking cancelled. Your payment of $amount was refunded.';
  }

  @override
  String bookingCancelledRefundPending(String amount) {
    return 'Booking cancelled. Your refund of $amount is being processed.';
  }

  @override
  String bookingRated(String rating) {
    return 'Rated $rating';
  }

  @override
  String get bookingRateGuide => 'Rate Guide';

  @override
  String get paymentsLoginRequired => 'Please sign in to view payment records.';

  @override
  String get paymentsEmptyTitle => 'No Payments Found';

  @override
  String get paymentsEmptyHint =>
      'When you book and pay for hotel stays, dining, or tours via Chapa, receipts will show up here.';

  @override
  String get payStatusUsedScanned => 'USED / SCANNED';

  @override
  String get payStatusVerified => 'VERIFIED';

  @override
  String get payStatusRejected => 'REJECTED';

  @override
  String get payStatusFailed => 'FAILED';

  @override
  String get payStatusPendingVerification => 'PENDING VERIFICATION';

  @override
  String adminNoteLabel(String note) {
    return 'Admin note: $note';
  }

  @override
  String get transactionRefLabel => 'Transaction Reference:';

  @override
  String get amountLabel => 'Amount:';

  @override
  String get verificationLetter => 'Verification Letter';

  @override
  String get viewTicket => 'View Ticket';

  @override
  String get verifiedPass => 'Verified Pass';

  @override
  String get landmarkEntryGate => 'Landmark Entry Gate';

  @override
  String get touristUser => 'Tourist User';

  @override
  String get tripsPlanJourney => 'Plan your journey';

  @override
  String get tripsOrganizeSubtitle =>
      'Organize your places, bookings and activities';

  @override
  String get tripsNoActive => 'No active trips right now';

  @override
  String get tripsNoActiveHint =>
      'Create a trip to organize destinations, activities and bookings.';

  @override
  String get tripsCreateNew => 'Create New Trip';

  @override
  String get tripsUpcomingActivities => 'Upcoming Activities';

  @override
  String get tripsGuidesTab => 'Guides';

  @override
  String get tripsReservationsTab => 'Reservations';

  @override
  String get tripsNoUpcomingBookings => 'No upcoming bookings';

  @override
  String get tripsNoUpcomingHint =>
      'Book a tour guide or hotel to see your schedule here.';

  @override
  String tripsGuideLine(String name) {
    return '👤 Guide: $name';
  }

  @override
  String tripsProviderLine(String name) {
    return '🏢 Provider: $name';
  }

  @override
  String get tripsLocalGuide => 'Local Guide';

  @override
  String get tripsSavedForLater => 'Saved for Later ❤️';

  @override
  String get tripsViewAll => 'View all';

  @override
  String get tripsNoSaved =>
      'No saved places yet. Heart places on Explore to save them here!';

  @override
  String get tripsCompletedTrips => 'Completed Trips';

  @override
  String get tripsActiveBadge => 'Active';

  @override
  String tripsPlacesCount(int count) {
    return '$count places';
  }

  @override
  String tripsBookingsCount(int count) {
    return '$count bookings';
  }

  @override
  String tripsActivitiesCount(int count) {
    return '$count activities';
  }

  @override
  String get tripsViewTrip => 'View Trip →';

  @override
  String get tripsViewDetails => 'View Details';

  @override
  String get exploreHeroTitle => 'Discover Ethiopia 🇪🇹';

  @override
  String get exploreHeroSubtitle =>
      'Find places, experiences and services around you';

  @override
  String get exploreQuickAccess => 'Quick Access';

  @override
  String get exploreCategories => 'Categories';

  @override
  String exploreResults(int count) {
    return 'Results ($count)';
  }

  @override
  String get exploreRecommended => 'Recommended for You ✨';

  @override
  String get exploreSeeAll => 'See all';

  @override
  String get exploreNearYou => 'Near You 📍';

  @override
  String get explorePopular => 'Popular Destinations';

  @override
  String get exploreGo => 'Explore →';

  @override
  String get landmarkAddToTrip => 'Add to Trip';

  @override
  String get welcomeHeroTitle => 'Discover Ethiopia in\nAugmented Reality';

  @override
  String get welcomeHeroSubtitle =>
      'Explore ancient castles, rock-hewn wonders, and mountain landscapes with real-time AR navigation and certified local guides.';

  @override
  String get welcomeEnterDashboard => 'Enter My Journey Dashboard';

  @override
  String get welcomeExploreJourneys => 'Explore Tourist Journeys';

  @override
  String get welcomeContinueGuest => 'Continue as Guest (no login needed)';

  @override
  String get welcomeKeyExperiences => 'KEY EXPERIENCES';

  @override
  String get featArNavTitle => 'AR Spatial Navigation & Wayfinding';

  @override
  String get featArNavDesc =>
      'Directional ground paths and floating indicators guide you straight to historic gates and monuments.';

  @override
  String get featArScanTitle => '3D Heritage Scanner & Markers';

  @override
  String get featArScanDesc =>
      'Point your camera at landmarks to unlock 3D reconstructions and authenticated audio narrations.';

  @override
  String get featGuidesTitle => 'Certified Local Guides & Providers';

  @override
  String get featGuidesDesc =>
      'Book verified Ethiopian tour guides, transport, and stays directly inside the app.';

  @override
  String get featMapsTitle => 'Free OpenStreetMap & Offline Ready';

  @override
  String get featMapsDesc =>
      'Fast, license-free maps and cached guides built to work smoothly across Ethiopia.';

  @override
  String get welcomeFooterTagline =>
      'EthioAR Guide · Crafted for Ethiopian Heritage';

  @override
  String get welcomeLivingHeritage => 'LIVING HERITAGE IN AUGMENTED REALITY';

  @override
  String get welcomeAboutText =>
      'EthioAR Guide is an augmented-reality tourism platform showcasing Ethiopian cultural heritage, historic routes, and certified local guides.';

  @override
  String get welcomeSessionExpired =>
      'Your previous session expired for security. Please sign in again.';

  @override
  String get welcomeSignedOut => 'Signed out successfully.';

  @override
  String get welcomeAboutBullets =>
      '• 100% Free OpenStreetMap & Offline Ready\n• Certified Local Guide Integration\n• Real-Time Spatial AR Directions\n• Chapa Payments — Cards, Telebirr & CBE Birr';

  @override
  String get providersListTitle => 'Tourism Services & Stays';

  @override
  String get providersSearchHint =>
      'Search hotels, restaurants, transport by name or city...';

  @override
  String providersAvailable(int count) {
    return '$count Providers Available';
  }

  @override
  String get providersInstantBooking => 'Instant Booking Available';

  @override
  String get catAllServices => 'All Services';

  @override
  String get catHotels => 'Hotels';

  @override
  String get catRestaurants => 'Restaurants';

  @override
  String get catTransport => 'Transport & 4WD';

  @override
  String providersOpening(String hours) {
    return 'Opening: $hours';
  }

  @override
  String get providersViewReserve => 'View & Reserve';

  @override
  String get providersEmptyTitle => 'No service providers match your search';

  @override
  String get providersEmptyHint =>
      'Try changing your category or search query.';

  @override
  String get providersResetFilters => 'Reset Filters';

  @override
  String get notificationsLoginRequired =>
      'Please sign in to view your notifications.';

  @override
  String get notificationsMarkAllRead => 'Mark all as read';

  @override
  String get notificationsAllRead => 'All notifications marked as read';

  @override
  String get notificationsEmptyTitle => 'No Notifications Yet';

  @override
  String get notificationsEmptyHint =>
      'When you book services, receive payments, or get status updates, they will appear here.';

  @override
  String get confirmDeleteTitle => 'Confirm delete';

  @override
  String get confirmDeleteLandmark =>
      'Are you sure you want to delete this landmark?';

  @override
  String get landmarkManagement => 'Landmark Management';

  @override
  String get addNewLandmark => 'Add New Landmark';

  @override
  String get viewNearbyLandmarks => 'View Nearby Landmarks';

  @override
  String get viewOnMap => 'View on map';

  @override
  String get commonEdit => 'Edit';

  @override
  String get favoritesTitleEmoji => 'Favorites ❤️';

  @override
  String get favoritesEmpty => 'No saved places yet';

  @override
  String get favoritesEmptyHint => 'Tap the heart on any place to save it here';

  @override
  String get nearbyTitle => 'Nearby Landmarks';

  @override
  String get nearbyRefresh => 'Refresh';

  @override
  String nearbyMyLocation(String name) {
    return 'My Location ($name)';
  }

  @override
  String get nearbyChooseLocation => 'Choose Reference Location';

  @override
  String get nearbyUseGps => 'Use Live Device GPS';

  @override
  String nearbyDetectLocation(String name) {
    return 'Detect your current location ($name)';
  }

  @override
  String get nearbyPickMap => 'Pick Custom Point on Map';

  @override
  String get nearbyPickMapHint =>
      'Tap any location on the map to find nearby landmarks';

  @override
  String get nearbyCitiesHeader => 'Explore Ethiopian Cities:';

  @override
  String get nearbyNoLandmarks => 'No landmarks in selected range';

  @override
  String nearbyFoundCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Found $count landmarks',
      one: 'Found $count landmark',
    );
    return '$_temp0';
  }

  @override
  String get nearbySortedByDistance => 'Sorted by distance';

  @override
  String get nearbyExploringNear => 'Exploring near: ';

  @override
  String get nearbyChange => 'Change';

  @override
  String get nearbyRadiusAll => 'All (Any Distance)';

  @override
  String nearbyRadiusKm(int km) {
    return '< $km km';
  }

  @override
  String nearbyDirection(String dir) {
    return 'Direction: $dir';
  }

  @override
  String nearbyPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Photos',
      one: '$count Photo',
    );
    return '$_temp0';
  }

  @override
  String get nearbyVideo => 'Video';

  @override
  String get nearbyArView => 'AR View';

  @override
  String get nearbyMap => 'Map';

  @override
  String get nearbyPreviewAr => 'Preview & AR';

  @override
  String nearbyEmptyTitle(String range, String location) {
    return 'No landmarks found within $range of $location';
  }

  @override
  String get nearbyAnyDistance => 'any distance';

  @override
  String get nearbyEmptyHint =>
      'Try expanding the distance radius or switch to a major historic city like Lalibela, Gondar, or Aksum.';

  @override
  String get nearbyShowAll => 'Show All Landmarks';

  @override
  String get nearbyExploreLalibela => 'Explore Lalibela';

  @override
  String nearbyNavigating(String lat, String lon) {
    return 'Navigating to: $lat, $lon';
  }

  @override
  String nearbyCustomPin(String name) {
    return 'Custom Map Pin ($name)';
  }

  @override
  String get providerLoginToMessage =>
      'Please sign in to message this provider.';

  @override
  String get providerDirectionsBtn => 'Directions';

  @override
  String get providerContactInApp => 'Contact Available in app';

  @override
  String providerOpeningHours(String hours) {
    return 'Opening hours: $hours';
  }

  @override
  String get providerFacilities => 'Facilities & Amenities';

  @override
  String providerAvailableServices(String kind) {
    return 'Available $kind';
  }

  @override
  String get kindRooms => 'Rooms & Suites';

  @override
  String get kindDining => 'Dining & Tables';

  @override
  String get kindVehicles => 'Vehicles & Tours';

  @override
  String providerOptionsCount(int count) {
    return '$count Options';
  }

  @override
  String get providerNoServices =>
      'This provider has not listed any services yet.';

  @override
  String get providerNoServicesHint =>
      'Verified providers must register their services (rooms, menus, vehicles) before tourists can book them.';

  @override
  String providerSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count services selected',
      one: '$count service selected',
    );
    return '$_temp0';
  }

  @override
  String providerBaseTotal(String amount) {
    return 'Base total: $amount ETB';
  }

  @override
  String get providerBookSelected => 'Book Selected';

  @override
  String get providerReserveOnly => 'Reserve Only This';

  @override
  String get bkLoginToSubmit =>
      'Please log in to submit a reservation request.';

  @override
  String bkSubmitFailed(String error) {
    return 'Could not submit reservation request: $error';
  }

  @override
  String get bkEnterPhoneCbe => 'Please enter your phone number for CBE Birr.';

  @override
  String bkConnectingChapa(String mode) {
    return 'Connecting to Chapa $mode Gateway...';
  }

  @override
  String get bkModeTest => 'Test';

  @override
  String get bkModeLive => 'Live';

  @override
  String get bkConnectingGateway => 'Connecting to Payment Gateway...';

  @override
  String get bkCompleteChapa => 'Complete payment in Chapa secure checkout...';

  @override
  String get bkVerifyingChapa => 'Verifying transaction with Chapa...';

  @override
  String bkChapaNotCompleted(String status, String message) {
    return 'Chapa payment was not completed ($status). $message';
  }

  @override
  String get bkVerifyingGateway => 'Verifying transaction with gateway...';

  @override
  String get bkGuest => 'Guest';

  @override
  String bkBookingTitle(String service) {
    return 'Booking: $service';
  }

  @override
  String bkPaymentFor(String service, String provider) {
    return 'Payment for $service at $provider';
  }

  @override
  String bkOptionsBase(int count, String price) {
    return '$count options • $price ETB base';
  }

  @override
  String get bkStep1 => '1. Tourist Information';

  @override
  String get bkStep2 => '2. Schedule & Guests';

  @override
  String get bkStepTitle1 => '1. Booking Details';

  @override
  String get bkStepTitle2 => '2. Review Booking';

  @override
  String get bkStep3 => '3. Choose Payment';

  @override
  String get bkStepProcessing => 'Processing Payment';

  @override
  String get bkStepSubmitted => 'Request Submitted';

  @override
  String get bkStepConfirmed => 'Booking Confirmed';

  @override
  String get bkStepFailed => 'Payment Failed';

  @override
  String get bkStepBook => 'Book Service';

  @override
  String get bkFullName => 'Full Name *';

  @override
  String bkCheckIn(String date) {
    return 'Check-In: $date';
  }

  @override
  String bkCheckOut(String date) {
    return 'Check-Out: $date';
  }

  @override
  String get bkCheckOutPick => 'Check-Out: Pick';

  @override
  String get bkGuestsLabel => 'Number of Guests:';

  @override
  String get bkQuantityLabel => 'Quantity / Guests:';

  @override
  String get bkSpecialRequests => 'Special Requests / Notes (Optional)';

  @override
  String get bkEnterName => 'Please enter your name.';

  @override
  String get bkReviewSummary => 'Review Booking Summary →';

  @override
  String get bkSummaryTitle => 'Booking Summary';

  @override
  String get bkSumService => 'Service';

  @override
  String get bkSumTourist => 'Tourist Name';

  @override
  String get bkSumDates => 'Dates';

  @override
  String get bkSumGuests => 'Guests';

  @override
  String get bkSumSpecialNote => 'Special Note';

  @override
  String get bkSumBasePrice => 'Base Price';

  @override
  String get bkSumServiceFee => 'Service Fee (5%)';

  @override
  String get bkTotalToPay => 'Total to Pay:';

  @override
  String get bkBack => '← Back';

  @override
  String get bkSubmitting => 'Submitting Request...';

  @override
  String get bkSendRequest => 'Send Reservation Request';

  @override
  String get bkSelectGateway => 'Select Payment Gateway';

  @override
  String get bkGatewaySecure =>
      'Secure checkout powered by Chapa — cards, Telebirr, CBE Birr & bank transfers:';

  @override
  String get bkChapaSubtitle =>
      'Cards, Telebirr, CBE Birr & Bank Transfer — secure checkout';

  @override
  String get bkBadgeTest => '🧪 Test Mode';

  @override
  String get bkBadgeLive => '🟢 Live';

  @override
  String get bkCbeSubtitle => 'Commercial Bank of Ethiopia';

  @override
  String get bkCardTitle => 'Debit / Credit Card';

  @override
  String get bkCardSubtitle => 'Visa, Mastercard & Local Bank Cards';

  @override
  String get bkCbeNumber => 'CBE Birr Mobile Number:';

  @override
  String get bkPhoneHint => '09XXXXXXXX';

  @override
  String get bkCbeHelper => 'You will receive a payment prompt on this number';

  @override
  String get bkReview => '← Review';

  @override
  String bkPayNow(String amount) {
    return 'Pay $amount ETB Now';
  }

  @override
  String get bkProcessingPayment => 'Processing Payment...';

  @override
  String get bkKeepOpen =>
      'Please keep this window open while the transaction is being verified.';

  @override
  String get bkRequestSent => 'Reservation Request Sent!';

  @override
  String bkRequestWaiting(String service, String provider) {
    return 'Your request for $service at $provider is waiting for provider acceptance. Once accepted, you can pay in My Reservations to unlock your single-use QR Pass.';
  }

  @override
  String get bkRequestSummary => 'Request Summary';

  @override
  String get bkSumRequestId => 'Request ID';

  @override
  String get bkSumEstimated => 'Estimated Total';

  @override
  String get bkSumPending => 'Pending Provider Acceptance';

  @override
  String get bkViewReservations => 'View in My Reservations';

  @override
  String get bkDoneReturn => 'Done & Return to Provider';

  @override
  String get bkPaymentFailed => 'Payment Failed';

  @override
  String get bkTxnFailed =>
      'Your transaction could not be completed. Please try again.';

  @override
  String get bkTryAgain => 'Try Again';

  @override
  String get bkCancelReturn => 'Cancel and Return';

  @override
  String get bkSuccessTitle => 'Payment & Booking Successful!';

  @override
  String bkSuccessBody(String provider) {
    return 'Your reservation request has been submitted to $provider.';
  }

  @override
  String get bkReceiptTitle => 'Payment Receipt';

  @override
  String get bkSumTxnId => 'Transaction ID';

  @override
  String get bkSumPaymentId => 'Payment ID';

  @override
  String get bkSumMethod => 'Method';

  @override
  String get bkSumAmountPaid => 'Amount Paid';

  @override
  String get bkSumStatus => 'Status';

  @override
  String get bkStatusPaid => 'PAID / CONFIRMED';

  @override
  String get bkSumQrPass => 'QR Entry Pass';

  @override
  String get bkQrActive => 'Active (Single-Use)';

  @override
  String get bkViewQrPass => 'View QR Entry Pass';

  @override
  String get bkDone => 'Done';

  @override
  String bkGuestsPeople(int count) {
    return '$count People';
  }

  @override
  String get bkInitiating => 'Initiating transaction...';

  @override
  String bkNights(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nights',
      one: '$count night',
    );
    return '$_temp0';
  }

  @override
  String bkGuestsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guests',
      one: '$count guest',
    );
    return '$_temp0';
  }

  @override
  String get bookingGuideTitle => 'My Guide Bookings';

  @override
  String get bookingGuideEmpty => 'You have not booked a tour guide yet.';

  @override
  String get bookingGuideMessage => 'Message Guide';

  @override
  String get bookingGuidePayNow => 'Pay Now';

  @override
  String get bookingGuideCancelTitle => 'Cancel Tour Booking';

  @override
  String get bookingGuideCancelled => 'Booking cancelled.';

  @override
  String get bookingPayTitle => 'Pay for Accepted Tour';

  @override
  String get bookingTotalDue => 'Total Due';

  @override
  String get bookingSelectMethod => 'Select Payment Method';

  @override
  String get bookingPayButton => 'Pay';

  @override
  String get bookingProcessing => 'Processing payment & generating QR Pass...';

  @override
  String get bookingPaymentCancelled =>
      'Payment was cancelled before completion.';

  @override
  String get bookingPaymentNotCompleted => 'Payment was not completed';

  @override
  String get tripsTitle => 'My Trips';

  @override
  String get tripsEmpty => 'No trips yet. Create your first trip!';

  @override
  String get tripsCreate => 'Create Trip';

  @override
  String get tripsStartDate => 'Start Date';

  @override
  String get tripsEndDate => 'End Date';

  @override
  String get paymentsTitle => 'My Payments';

  @override
  String get paymentsEmpty => 'No payments yet';

  @override
  String get paymentsTotal => 'Total';

  @override
  String get providersTitle => 'Service Providers';

  @override
  String get providersEmpty => 'No providers found nearby';

  @override
  String get providersBook => 'Book';

  @override
  String get providersViewServices => 'View Services';

  @override
  String get commonDate => 'Date';

  @override
  String get commonGuests => 'Guests';

  @override
  String get commonTotal => 'Total';

  @override
  String get commonStatus => 'Status';

  @override
  String get commonName => 'Name';

  @override
  String get commonPhone => 'Phone';

  @override
  String get commonPrice => 'Price';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonSubmit => 'Submit';

  @override
  String get commonViewAll => 'View All';

  @override
  String get commonSeeMore => 'See More';

  @override
  String get commonDone => 'Done';

  @override
  String get commonNext => 'Next';

  @override
  String get commonPrevious => 'Previous';

  @override
  String get commonSelect => 'Select';

  @override
  String get commonAll => 'All';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get authJoinTitle => 'Join EthioAR Guide';

  @override
  String get authChooseRole =>
      'Choose your role to personalize your experience';

  @override
  String get authSelectRole => 'SELECT YOUR ROLE';

  @override
  String get authPersonalInfo => 'PERSONAL INFORMATION';

  @override
  String get authEnterFullName => 'Please enter your full name';

  @override
  String get authEnterEmail => 'Please enter your email';

  @override
  String get authEnterValidEmailAddress => 'Enter a valid email address';

  @override
  String get authErrEmailInUse =>
      'This email is already registered. Please log in or use another email.';

  @override
  String get authErrRegisterFailed => 'Registration failed. Please try again.';

  @override
  String get authErrUnexpected => 'An unexpected error occurred';

  @override
  String get authRegisterSuccess => 'Registration successful! Welcome aboard.';

  @override
  String get authCreatingAccount => 'Creating Account...';

  @override
  String get authHaveAccountSignIn => 'Already have an account? Sign In';

  @override
  String get roleTourist => 'Tourist';

  @override
  String get roleTouristDesc =>
      'Explore landmarks, AR views, hotels & transport';

  @override
  String get roleProvider => 'Service Provider';

  @override
  String get roleProviderDesc =>
      'Manage your hotel, restaurant or transport business';

  @override
  String get roleTourGuide => 'Tour Guide';

  @override
  String get roleTourGuideDesc =>
      'Guide tourists through cultural & heritage sites';

  @override
  String get journeyStep => 'Step 1/3';

  @override
  String get journeyPersonalize => 'PERSONALIZE YOUR TRIP';

  @override
  String get journeyHowExplore => 'How would you like to explore?';

  @override
  String get journeyPickMode =>
      'Pick your primary mode to discover Ethiopia. You can switch anytime.';

  @override
  String get journeyGuidedTitle => 'Guided Journey';

  @override
  String get journeyGuidedSubtitle => 'Explore with a local guide';

  @override
  String get journeyGuidedDesc =>
      'Meet a certified human tour guide who takes you through Ethiopia\'s history, landmarks, and hidden stories.';

  @override
  String get journeyGuidedBtn => 'Explore with a Guide';

  @override
  String get journeyArTitle => 'AR Discovery';

  @override
  String get journeyArSubtitle => 'Explore with augmented reality';

  @override
  String get journeyArDesc =>
      'Discover places at your own pace with interactive AR overlays, 3D visuals, and real-time spatial guidance.';

  @override
  String get journeyArBtn => 'Start AR Discovery';

  @override
  String get journeyExploreLater => 'Explore later';

  @override
  String get dashGoodMorning => 'Good morning';

  @override
  String get dashGoodAfternoon => 'Good afternoon';

  @override
  String get dashGoodEvening => 'Good evening';

  @override
  String get dashTagline => 'Where will your heritage journey take you today?';

  @override
  String get dashSearchHint => 'Search attractions, guides, tours...';

  @override
  String get dashGuidedSection => 'YOUR GUIDED EXPERIENCE';

  @override
  String get dashTourGuides => 'Tour Guides';

  @override
  String get dashFindGuide => 'Find your guide';

  @override
  String get dashGuidedTours => 'Guided Tours';

  @override
  String get dashExploreTours => 'Explore tours';

  @override
  String get dashGuideBookings => 'Guide Bookings';

  @override
  String get dashYourTourPlans => 'Your tour plans';

  @override
  String get dashHotelsStays => 'Hotels & Stays';

  @override
  String get dashDiningTransport => 'Dining & transport';

  @override
  String get dashServiceBookings => 'Service Bookings';

  @override
  String get dashHotelsPasses => 'Hotels & passes';

  @override
  String get dashMessages => 'Messages';

  @override
  String get dashTalkGuide => 'Talk to guide';

  @override
  String get dashRecommendedPlaces => 'RECOMMENDED PLACES';

  @override
  String get dashSwitchAr => 'Switch to AR Discovery';

  @override
  String get dashSwitchGuided => 'Switch to Guided Journey';

  @override
  String get dashChangePref => 'Change journey preference';

  @override
  String get dashLightMode => 'Light Mode';

  @override
  String get dashDarkMode => 'Dark Mode';

  @override
  String get dashEmergencySos => '🚨 Emergency SOS Help';

  @override
  String get dashMyServiceReservations => 'My Service Reservations';

  @override
  String get dashHotelsDiningTransport => 'Hotels, Dining & Transport';

  @override
  String get dashSignedOut => 'Signed out successfully.';

  @override
  String get dashOpenCamera => 'Open Camera';

  @override
  String get dashStartAr => 'START AR EXPERIENCE';

  @override
  String get dashArStories => 'Discover stories around you';

  @override
  String get dashArHeadline => 'Discover Ethiopia differently';

  @override
  String get dashArSub => 'Point. Explore. Discover.';

  @override
  String get dashDiscoverSection => 'DISCOVER';

  @override
  String get dashNearbyAr => 'Nearby AR';

  @override
  String get dashDiscoverNearby => 'Discover nearby';

  @override
  String get dashScanMarker => 'Scan Marker';

  @override
  String get dashScanReveal => 'Scan & reveal';

  @override
  String get dashGuidedBadge => 'Guided';

  @override
  String get sosHelp => 'Emergency SOS Help';

  @override
  String get sosSubtitle =>
      '1-tap alert to local emergency responders & admins';

  @override
  String get dashExploreMore => 'EXPLORE MORE';

  @override
  String get dashSeeAll => 'See All';

  @override
  String get tgSearchHint => 'Search by name, language, or specialty';

  @override
  String get tgEmpty => 'No tour guides found yet.';

  @override
  String get tgViewProfile => 'View Profile';

  @override
  String get tgEthiopia => 'Ethiopia';

  @override
  String get tgGuide => 'Guide';

  @override
  String get tgLoginToMessage => 'Please sign in to message this guide.';

  @override
  String get tgLoginToBook => 'Please sign in to book a guide.';

  @override
  String tgBookTour(String tour) {
    return 'Book $tour';
  }

  @override
  String tgCustomTour(String guide) {
    return 'Custom Guided Tour with $guide';
  }

  @override
  String tgHireGuide(String guide) {
    return 'Hire $guide';
  }

  @override
  String get tgServiceType => 'Service / Tour Type';

  @override
  String get tgTourDate => 'Tour date';

  @override
  String get tgParticipants => 'Participants';

  @override
  String get tgMeetingNotes => 'Meeting point / notes (optional)';

  @override
  String tgEstimatedTotal(String amount) {
    return 'Estimated Total: $amount ETB';
  }

  @override
  String get tgPriceAgree => 'Price: Agree directly with guide';

  @override
  String get tgSendRequest => 'Send Request';

  @override
  String get tgRequestSent => 'Tour Request Sent!';

  @override
  String tgRequestSentBody(String tour, String guide) {
    return 'Your request for \"$tour\" was sent to $guide.\n\nNext step: Wait for $guide to accept and ask for payment. Once paid, your single-use QR Tour Pass will be generated.';
  }

  @override
  String get tgStayHere => 'Stay Here';

  @override
  String tgCouldNotSend(String error) {
    return 'Could not send booking: $error';
  }

  @override
  String get tgNewGuide => 'New Guide';

  @override
  String tgYearsExp(int years) {
    return '$years Years';
  }

  @override
  String tgYearsExpInline(int years) {
    return '$years years experience';
  }

  @override
  String get tgPerTour => 'Per Tour';

  @override
  String get tgPerDay => 'Per Day';

  @override
  String get tgPerPerson => 'Per Person';

  @override
  String tgPriceFormat(String amount, String type) {
    return 'ETB $amount / $type';
  }

  @override
  String get tgContactAvailability => 'Contact for availability';

  @override
  String get tgNoDays => 'No days marked available';

  @override
  String get tgEveryDay => 'Available every day';

  @override
  String get tgNoneListed => 'None listed';

  @override
  String tgPriceDay(String amount) {
    return '$amount ETB / day';
  }

  @override
  String get tgNotAddedBio => 'This guide has not added a bio yet.';

  @override
  String tgLanguages(String langs) {
    return 'Languages: $langs';
  }

  @override
  String tgSpecialties(String specs) {
    return 'Specialties: $specs';
  }

  @override
  String tgServices(String services) {
    return 'Services: $services';
  }

  @override
  String tgAvailability(String avail) {
    return 'Availability: $avail';
  }

  @override
  String tgRatingReviews(String rating, int count) {
    return 'Rating $rating ($count reviews)';
  }

  @override
  String get tgRequestTour => 'Request Tour';

  @override
  String get tgTourServices => 'Tour services';

  @override
  String get tgNoPackages =>
      'This guide has not published fixed tour packages yet.';

  @override
  String tgCustomHint(String guide) {
    return 'You can still send a custom tour request or message $guide directly to plan your trip.';
  }

  @override
  String get tgRequestBooking => 'Request booking';

  @override
  String get tgYourBookings => 'Your Bookings with This Guide';

  @override
  String get tgStatusAccepted => 'ACCEPTED — PAYMENT REQUESTED';

  @override
  String get tgStatusPaid => 'PAID — QR PASS READY';

  @override
  String get tgStatusCompleted => 'COMPLETED — QR EXPIRED';

  @override
  String get tgStatusPending => 'PENDING GUIDE APPROVAL';

  @override
  String get tgGuidedTourFallback => 'Guided Tour';

  @override
  String get tgTourGuideFallback => 'Tour Guide';

  @override
  String tgParticipantsCount(int count) {
    return '$count Participants';
  }

  @override
  String get tgQrPassHeader => 'GUIDED TOUR QR PASS';

  @override
  String tgPaymentFailed(String error) {
    return 'Payment failed: $error';
  }

  @override
  String tgChapaIncomplete(String status) {
    return 'Chapa payment was not completed ($status).';
  }

  @override
  String tgPayAmount(String amount) {
    return 'Pay $amount';
  }

  @override
  String get tgPaymentSuccess =>
      'Payment successful! Your single-use QR Tour Pass is ready.';

  @override
  String tgTourPaymentTitle(String tour) {
    return 'Tour Payment: $tour';
  }

  @override
  String tgAttractions(String places) {
    return 'Attractions: $places';
  }

  @override
  String tgRatingValue(String value) {
    return 'Rating $value';
  }

  @override
  String tgQualifications(String quals) {
    return 'Qualifications: $quals';
  }

  @override
  String get tgCbeNumber => 'CBE Birr Mobile Number';

  @override
  String get tgEnterCbeNumber => 'Enter your CBE Birr mobile number.';

  @override
  String get tgCardMethod => '💳 Card';

  @override
  String tgTotalDueAmount(String amount) {
    return 'Total Due: $amount';
  }

  @override
  String get chatTitleSupport => 'Messages & Support';

  @override
  String get chatTitle => 'Messages & Inquiries';

  @override
  String get chatLoginRequired => 'Please sign in to view your conversations.';

  @override
  String get chatContactAdmin => 'Contact Admin Support';

  @override
  String get chatFilterAll => 'All Messages';

  @override
  String get chatFilterProviders => '🏢 Providers';

  @override
  String get chatFilterGuides => '🗺️ Tour Guides';

  @override
  String get chatFilterAdmin => '👑 Admin Support';

  @override
  String get chatSearchHint => 'Search by name or message...';

  @override
  String get chatEmptyTitle => 'No Conversations Yet';

  @override
  String get chatEmptyBody =>
      'Message service providers, connect with tour guides, or chat with Admin Support Desk.';

  @override
  String get chatWithAdmin => 'Chat with Admin Support';

  @override
  String chatFailedSend(String error) {
    return 'Failed to send: $error';
  }

  @override
  String chatSharedLocation(String coords) {
    return '📍 Shared Location ($coords)';
  }

  @override
  String get chatNoGps => 'Could not determine GPS location.';

  @override
  String chatLocationError(String error) {
    return 'Location error: $error';
  }

  @override
  String chatStartWith(String name) {
    return 'Start a conversation with $name';
  }

  @override
  String get chatGreetingHint =>
      'Send a greeting or ask questions about bookings and guidance.';

  @override
  String get chatOpenMaps => 'Open in Maps';

  @override
  String get chatQuickHello => 'Hello! 👋';

  @override
  String get chatQuickCheckin => 'When is check-in? 🏨';

  @override
  String get chatQuickArrived => 'I have arrived 📍';

  @override
  String get chatQuickConfirm => 'Please confirm details ✅';

  @override
  String get chatShareLocation => 'Share GPS Location';

  @override
  String get chatTypeMessage => 'Type a message...';

  @override
  String get chatUser => 'User';

  @override
  String chatUnreadCount(int count) {
    return 'Messages ($count unread)';
  }

  @override
  String get rrLoginRequired => 'Please sign in to submit a rating and review.';

  @override
  String get rrUpdateRating => 'Update Your Rating';

  @override
  String rrRateTarget(String target) {
    return 'Rate $target';
  }

  @override
  String rrStarsDesc(int stars, String desc) {
    return '$stars / 5 — $desc';
  }

  @override
  String get rrShareExperience => 'Share your experience';

  @override
  String rrHint(String name) {
    return 'What did you enjoy about $name?';
  }

  @override
  String get rrTraveler => 'Traveler';

  @override
  String rrSubmitFailed(String error) {
    return 'Could not submit review: $error';
  }

  @override
  String get rrUpdateReview => 'Update Review';

  @override
  String get rrSubmitReview => 'Submit Review';

  @override
  String rrThanks(String name) {
    return 'Thank you! Your rating for $name has been saved.';
  }

  @override
  String get rrTitle => 'Ratings & Reviews';

  @override
  String get rrEditRating => 'Edit Rating';

  @override
  String get rrNoReviews => 'No reviews yet';

  @override
  String rrReviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '1 review',
    );
    return '$_temp0';
  }

  @override
  String rrFirstReview(String name) {
    return 'Be the first traveler to share a rating & review for $name.';
  }

  @override
  String get rrVerified => 'Verified';

  @override
  String get rrDeleteTooltip => 'Delete review';

  @override
  String get rrDeleted => 'Your review was deleted.';

  @override
  String get rrDescPoor => 'Poor';

  @override
  String get rrDescFair => 'Fair';

  @override
  String get rrDescGood => 'Good';

  @override
  String get rrDescVeryGood => 'Very Good';

  @override
  String get rrDescExcellent => 'Excellent';

  @override
  String get rrTargetService => 'Service';

  @override
  String get rrTargetLandmark => 'Landmark';

  @override
  String notifUnreadCount(int count) {
    return 'Notifications ($count unread)';
  }

  @override
  String get ldInfoGallery => 'Landmark Info & Site Gallery';

  @override
  String get ldAudioGuide => 'Audio Narration & Site Guide';

  @override
  String get ldRouteMap => 'Preview Route & Map';

  @override
  String get ldRouteAr => 'Preview Route & AR Journey';

  @override
  String get ldNearbyMap => 'Nearby Services & Map Guide';

  @override
  String get ldNearbyAr => 'Nearby Services & AR Guide';

  @override
  String get ldEntranceFee => 'Entrance fee:';

  @override
  String get ldFreeEntry => 'Free entry';

  @override
  String get ldFreeEntryLabel => 'Free Entry';

  @override
  String ldFeeAmount(String amount) {
    return '$amount ETB';
  }

  @override
  String ldPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get ldVideoChip => 'Video';

  @override
  String get ld3dChip => '3D Model';

  @override
  String get ldHistoryChip => 'History';

  @override
  String get ldAbout => 'About this place';

  @override
  String get ldHistoryStory => 'History & Story';

  @override
  String get ldExperience => 'Experience this place';

  @override
  String get ldExplore3dReal => 'Explore Real 3D View (KIRI Engine)';

  @override
  String get ldExplore3d => 'Explore 3D View (KIRI Engine)';

  @override
  String get attSelectTrip => 'Select a trip';

  @override
  String get attNoTrips => 'No trips yet. Create one to start planning.';

  @override
  String attAdded(String name) {
    return '$name added to trip';
  }

  @override
  String get favLoginRequired => 'Sign in to save favorites';

  @override
  String get favAdded => 'Added to favorites ❤️';

  @override
  String get favRemoved => 'Removed from favorites';

  @override
  String get favSaved => 'Saved';

  @override
  String get favSave => 'Save';

  @override
  String get catHistory => 'History';

  @override
  String get catNature => 'Nature';

  @override
  String get catCulture => 'Culture';

  @override
  String get catMuseum => 'Museum';

  @override
  String get catReligious => 'Religious';

  @override
  String get catAdventure => 'Adventure';

  @override
  String get catFood => 'Food';

  @override
  String get catTourGuides => 'Tour Guides';

  @override
  String get catGuidedTours => 'Guided Tours';

  @override
  String get catAr => 'AR Experiences';

  @override
  String get catNearbyAr => 'Nearby AR';

  @override
  String get exTabInfo => 'Landmark Info';

  @override
  String get exTabAudio => 'Audio Narration';

  @override
  String get exTabAr => 'AR Experience';

  @override
  String get exTabGallery => 'Site Gallery';

  @override
  String get exTabNearby => 'Nearby Services';

  @override
  String exHistoryOf(String name) {
    return 'The History of $name';
  }

  @override
  String get exVerifiedAdmin => 'Verified by site admin';

  @override
  String get exWelcomeOverview => 'Welcome & Overview';

  @override
  String get exPlanVisit => 'Plan Your Visit';

  @override
  String get exPracticalInfo => 'Practical Info';

  @override
  String get exScanMarker => 'Scan Historical Marker / Plaque';

  @override
  String get exScanMarkerSub =>
      'Take a photo of a sign, inscription, doorway, or monument detail to identify and hear its explanation.';

  @override
  String get exScanCamera => 'Scan with Camera';

  @override
  String get exChoosePhoto => 'Choose Plaque / Monument Photo';

  @override
  String get exLoginToPost =>
      'Please sign in to post photos to the Site Gallery.';

  @override
  String get exCameraUnavailable =>
      'Camera is unavailable on this device. Opening your photo gallery instead.';

  @override
  String exPickFailed(String error) {
    return 'Could not pick photo: $error';
  }

  @override
  String get exGalleryAccess => 'Could not access photo gallery.';

  @override
  String exPostPhotoTitle(String name) {
    return 'Post Photo to $name';
  }

  @override
  String exPostPhotoTo(Object name) {
    return 'Post Your Photo at $name';
  }

  @override
  String get exCaptionLabel => 'Add a caption or memory (optional)';

  @override
  String get exCaptionHint => 'e.g., Sunset view from the courtyard';

  @override
  String get exPostPhoto => 'Post Photo';

  @override
  String exDefaultCaption(String name) {
    return 'Visited $name';
  }

  @override
  String exPhotoPosted(String name) {
    return 'Photo posted to $name Site Gallery!';
  }

  @override
  String exPhotoSavedLocal(String name) {
    return 'Photo saved to $name Site Gallery on this device!';
  }

  @override
  String exUploadFailed(String error) {
    return 'Could not upload photo: $error';
  }

  @override
  String get exListen => 'Listen';

  @override
  String get exEraType => 'Era / Type';

  @override
  String get exEntryFee => 'Entry Fee';

  @override
  String get exRating => 'Rating';

  @override
  String exNearbyCount(int count) {
    return 'Nearby Hotels, Dining & Transport ($count)';
  }

  @override
  String get exNearbySubAr =>
      'See closest services around this site with step-by-step AR navigation.';

  @override
  String get exNearbySubMap =>
      'See closest hotels, dining & transport around this site with map directions.';

  @override
  String get exHighlights => 'Highlights & Site Details';

  @override
  String get exInfoHeader => 'LANDMARK INFORMATION';

  @override
  String get exRealTimeAudio => 'REAL-TIME AUDIO GUIDE';

  @override
  String get exPlaying => 'PLAYING';

  @override
  String get exPaused => 'PAUSED';

  @override
  String get exReady => 'READY';

  @override
  String get exPause => 'Pause';

  @override
  String get exResume => 'Resume';

  @override
  String get exPlayNarration => 'Play Narration';

  @override
  String get exUnmute => 'Unmute';

  @override
  String get exMute => 'Mute';

  @override
  String get exFullTranscript => 'FULL AUDIO TRANSCRIPT';

  @override
  String get exKeyHighlights => 'Key Site Highlights';

  @override
  String get exGuidedTour => 'GUIDED HISTORY TOUR';

  @override
  String get exPlayAll => 'Play All';

  @override
  String get exChaptersHint =>
      'Visualized chapters — tap any chapter to hear its story.';

  @override
  String get exRestart => 'Restart';

  @override
  String get exAiVideo => 'AI HISTORY VIDEO';

  @override
  String get exAiVideoSub =>
      'Computer-generated cinematic reconstruction of this site';

  @override
  String get exAiVisualizing =>
      'AI is visualizing history… (can take a few minutes)';

  @override
  String get exWatchAiVideo => 'Watch AI History Video';

  @override
  String get exGenerateAiVideo => 'Generate AI History Video';

  @override
  String get exAiWebUnsupported =>
      'AI history videos require the Android/iOS app (not supported on web).';

  @override
  String get exMarkerExplanation => 'Scanned Marker / Plaque Explanation';

  @override
  String get exScan => 'Scan...';

  @override
  String get exMarker => 'Marker';

  @override
  String get exView3d => '3D View';

  @override
  String get exArLens => 'AR Lens';

  @override
  String get exGalleryHint =>
      'Photos taken here are shared live in this landmark\'s public Site Gallery.';

  @override
  String get exUploading => 'Uploading...';

  @override
  String get exTakePostPhoto => 'Take & Post Photo';

  @override
  String get exGallery => 'Gallery';

  @override
  String get exDeletePhoto => 'Delete Photo';

  @override
  String exVisitorPhoto(String name) {
    return 'Visitor Photo • $name';
  }

  @override
  String exGalleryLoadError(String error) {
    return 'Could not load community gallery ($error). Pull or reopen to retry.';
  }

  @override
  String get exFirstPhoto => 'Be the first to share a photo!';

  @override
  String exFirstPhotoHint(String name) {
    return 'Tap \"Take & Post Photo\" above when visiting $name.';
  }

  @override
  String get exJustNow => 'Just now';

  @override
  String get exFilterAllNearby => 'All Nearby';

  @override
  String get exFilterDining => 'Dining';

  @override
  String get exFilterTransport => 'Transport';

  @override
  String exServicesWithin(int count, int km, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count services',
      one: '1 service',
    );
    return '$_temp0 within $km km of $name';
  }

  @override
  String exNoServices(int km, String name) {
    return 'No verified services are registered within $km km of $name.';
  }

  @override
  String exNoFilterServices(String filter, int km, String name) {
    return 'No nearby $filter services found within $km km of $name.';
  }

  @override
  String get exExpand50 => 'Expand search to 50 km';

  @override
  String exMetersFrom(int m) {
    return '$m m from site';
  }

  @override
  String exKmFrom(String km) {
    return '$km km from site';
  }

  @override
  String get exGuideMeThere => 'Guide Me There';

  @override
  String get exViewBook => 'View & Book';

  @override
  String get exMetaCategory => 'Category';

  @override
  String get exMetaStyle => 'Style';

  @override
  String get exMetaSignificance => 'Significance';

  @override
  String get exMetaEnvironment => 'Environment';

  @override
  String get exMetaGps => 'GPS Coordinates';

  @override
  String get exMetaPreservation => 'Preservation';

  @override
  String get rpStartingPoint => 'Starting Point';

  @override
  String rpDepartureGps(String city) {
    return 'Departure ($city)';
  }

  @override
  String rpDepartureNamed(String name) {
    return 'Departure: $name';
  }

  @override
  String rpDepartureUpdated(String name) {
    return 'Departure updated to $name!';
  }

  @override
  String get rpGpsFail =>
      'Could not detect GPS location. Please check permissions.';

  @override
  String get rpChooseDeparture => 'Choose Departure Point';

  @override
  String get rpChooseDepartureSub =>
      'Select live GPS, pick any city, or choose on map';

  @override
  String rpDeviceLocation(String name) {
    return 'Device location in $name';
  }

  @override
  String get rpTapMapPoint => 'Tap any road, town, or location on the map';

  @override
  String get rpExploreCities => 'Explore From Ethiopian Cities:';

  @override
  String get rpSwapped => 'Swapped starting point and destination!';

  @override
  String get rpHistoricalStop => 'Historical Stop & Pavilion';

  @override
  String get rpScenicEntrance => 'Scenic Royal Enclosure Entrance';

  @override
  String rpRouteCompleted(String name) {
    return 'Route preview completed for $name!';
  }

  @override
  String rpPreviewCompleted(String name) {
    return 'Preview completed for $name.';
  }

  @override
  String rpMeetingPoint(String name) {
    return '📍 Meeting Point: $name Gate';
  }

  @override
  String get rpStandardNav => '🧭 Standard Map Navigation';

  @override
  String get rpPreviewTitle => 'Preview Your Journey';

  @override
  String get rpMoodful => 'Moodful';

  @override
  String get rpDay => 'Day';

  @override
  String get rpRefreshRoute => 'Refresh Route';

  @override
  String get rpCalculating => 'Calculating precise route...';

  @override
  String get rpReady => 'Route preview ready';

  @override
  String get rpInfo => 'Info';

  @override
  String get rpArDiscovery => 'AR DISCOVERY';

  @override
  String get rpCalculatingGeo => 'Calculating Road Geometry & Distance...';

  @override
  String get rpStartingPointLabel => 'STARTING POINT';

  @override
  String get rpLiveGps => 'Live GPS';

  @override
  String get rpResetGps => 'Reset to Live GPS';

  @override
  String get rpSwapDirection => 'Swap Direction';

  @override
  String get rpDestination => 'DESTINATION';

  @override
  String get rpCalculatingRoute => 'Calculating route...';

  @override
  String get rpTransportMode => 'TRANSPORTATION MODE';

  @override
  String get rpDrive => '🚗 Drive';

  @override
  String get rpWalk => '🚶 Walk';

  @override
  String get rpRouteAnimation => 'ROUTE PREVIEW ANIMATION';

  @override
  String get rpRouteAnimationSub =>
      'Watch how the journey will look before you start.';

  @override
  String get rpPreview => 'Preview';

  @override
  String get rpItinerary => 'GUIDED TOUR ITINERARY STOPS';

  @override
  String rpSteps(int count) {
    return 'Turn-by-Turn Steps ($count)';
  }

  @override
  String get rpStartAr => 'Start AR Journey';

  @override
  String get rpFollowMap => 'Follow Standard Map Route';

  @override
  String get rpPauseMap => 'Pause Map Route';

  @override
  String rpCustomPin(String name) {
    return 'Custom Map Pin ($name)';
  }

  @override
  String rpGuideMeetingPoint(String name) {
    return 'Guide Meeting Point ($name)';
  }

  @override
  String get rpItineraryTitle => 'Guided Tour Itinerary';

  @override
  String get rpCertifiedGuide => '👥 Certified Local Guide assigned';

  @override
  String get rpMeetingConfirmed => 'Meeting details confirmed with your guide!';

  @override
  String get rpConfirmMeeting => 'Confirm Guide Meeting';

  @override
  String get rpChange => 'Change';

  @override
  String get rpGuidedTour => 'GUIDED TOUR';

  @override
  String get rpStandardRoute => 'STANDARD MAP ROUTE';

  @override
  String get rpOsm => 'OpenStreetMap Network';

  @override
  String get rpPause => 'Pause';

  @override
  String get rpResume => 'Resume';

  @override
  String get rpRestart => 'Restart';

  @override
  String get rpTtSub => 'Road maneuvers & navigation guidance';

  @override
  String rpTouristStart(String name) {
    return 'Tourist Starting Point ($name)';
  }

  @override
  String rpDestLabel(String name) {
    return 'Destination: $name';
  }

  @override
  String get rpBookGuided => 'Book / Begin Guided Tour';

  @override
  String get rpFindGuide => 'Find a Local Tour Guide';

  @override
  String get rpTapMapTitle => 'Pick Custom Point on Map';

  @override
  String h3Welcome(String name) {
    return 'Welcome to $name.';
  }

  @override
  String get h3PasteHint =>
      'Paste the 3D Share URL, <iframe> embed snippet, or exported .glb/.gltf URL generated by KIRI Engine.';

  @override
  String get h3InvalidUrl =>
      'Enter a valid KIRI Engine or .glb URL (no demo links).';

  @override
  String get h3View3d => 'View 3D';

  @override
  String get h3StopVoice => 'Stop Voice Guide';

  @override
  String get h3ListenStory => 'Listen to Site Story';

  @override
  String get h3EthiopianHeritage => 'Ethiopian Heritage';

  @override
  String get h3DescFallback => 'Explore this heritage landmark in real 3D.';

  @override
  String get h3ViewerName => 'EthioAR 3D Heritage Explorer';

  @override
  String get h3PeriodKiri => 'KIRI Engine 3D Capture';

  @override
  String get h3DescKiri =>
      'Select a landmark with a KIRI Engine 3D capture or paste any KIRI Engine share link to inspect the site in interactive 3D.';

  @override
  String get h3StyleKiri => 'Photogrammetry 3D';

  @override
  String get h3SignificanceKiri => 'Real 3D capture via KIRI Engine';

  @override
  String get h3SelectHint =>
      'Select a landmark or paste a KIRI Engine 3D link to view the real 3D scan.';

  @override
  String get h3LoadLink => 'Load KIRI Engine 3D Link';

  @override
  String get h3DirectModel => 'Direct .GLB/.GLTF 3D model URL ready';

  @override
  String get h3KiriLinkReady => 'KIRI Engine 3D share link ready';

  @override
  String get h3ViewerLinkReady => 'Interactive 3D viewer link ready';

  @override
  String get h3PasteFirst => 'Paste a KIRI Engine link first.';

  @override
  String get h3LinkSaved => 'KIRI Engine 3D link saved to landmark.';

  @override
  String h3SaveFailed(String error) {
    return 'Failed to save: $error';
  }

  @override
  String get h3SaveToSite => 'Save to Site';

  @override
  String get h3Real3dView => 'KIRI Engine Real 3D View';

  @override
  String get h3PasteChange => 'Paste / Change KIRI Engine 3D Link';

  @override
  String get h3OpenBrowser => 'Open 3D Link in Browser';

  @override
  String get h3OpenAr => 'Open AR Camera';

  @override
  String get h3NoKiri => 'NO KIRI LINK';

  @override
  String get h3ModelGlb => '3D MODEL (.GLB)';

  @override
  String get h3KiriEngine => 'KIRI ENGINE 3D';

  @override
  String get h3Web3d => 'WEB 3D VIEW';

  @override
  String get h3SetLink => 'Set Link';

  @override
  String get k3dLoadFail => 'Unable to load 3D scene from KIRI Engine link.';

  @override
  String get k3dLoadingKiri => 'Loading real 3D scan from KIRI Engine...';

  @override
  String get k3dLoadingModel => 'Loading 3D model...';

  @override
  String get k3dInvalidLink => 'Invalid KIRI Engine 3D Link';

  @override
  String get k3dNoLink => 'No KIRI Engine 3D Scan Linked Yet';

  @override
  String k3dInvalidBody(String url) {
    return 'The attached link (\"$url\") is not a valid web or .glb URL. Paste your KIRI Engine share link or .glb export URL.';
  }

  @override
  String get k3dEmptyBody =>
      'Capture this landmark with KIRI Engine, copy its 3D share link (or export .glb URL), and attach it to view the real 3D model here.';

  @override
  String get k3dAttach => 'Attach KIRI Engine 3D Link';

  @override
  String get k3dLoadFailTitle => 'Could Not Load KIRI Engine 3D View';

  @override
  String get k3dOpenBrowser => 'Open in Browser';

  @override
  String get k3dGlbLinked => 'Direct .GLB/.GLTF 3D model linked';

  @override
  String get k3dKiriLinked => 'KIRI Engine 3D view linked';
}
