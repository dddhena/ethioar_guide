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
  String get catHotels => 'Hotels & Resorts';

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
}
