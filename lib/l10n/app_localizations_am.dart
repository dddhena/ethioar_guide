// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Amharic (`am`).
class AppLocalizationsAm extends AppLocalizations {
  AppLocalizationsAm([String locale = 'am']) : super(locale);

  @override
  String get appTitle => 'EthioAR Guide';

  @override
  String get commonCancel => 'ሰርዝ';

  @override
  String get commonSave => 'አስቀምጥ';

  @override
  String get commonDelete => 'አጥፋ';

  @override
  String get commonRetry => 'እንደገና ሞክር';

  @override
  String get commonClose => 'ዝጋ';

  @override
  String get commonContinue => 'ቀጥል';

  @override
  String get commonBack => 'ተመለስ';

  @override
  String get commonSearch => 'ፈልግ';

  @override
  String get commonLoading => 'በመጫን ላይ...';

  @override
  String get commonYes => 'አዎ';

  @override
  String get commonNo => 'አይ';

  @override
  String get commonOk => 'እሺ';

  @override
  String get commonError => 'የሆነ ስህተት ተከስቷል።';

  @override
  String get navHome => 'መነሻ';

  @override
  String get navAr => 'AR';

  @override
  String get navExplore => 'ያስሱ';

  @override
  String get navAiGuide => 'የ AI መመሪያ';

  @override
  String get navProfile => 'መገለጫ';

  @override
  String get navTrips => 'ጉዞዎች';

  @override
  String get languageTitle => 'ቋንቋ';

  @override
  String get languageChoose => 'ቋንቋ ይምረጡ';

  @override
  String get welcomeHeritageGuide => 'የቅርስ መመሪያ';

  @override
  String get welcomeSwitchToLight => 'ወደ ብርሃን ሁኔታ ቀይር';

  @override
  String get welcomeSwitchToDark => 'ወደ ጨለማ ሁኔታ ቀይር';

  @override
  String get welcomeAbout => 'ስለ EthioAR Guide';

  @override
  String welcomeBack(String name) {
    return 'እንኳን ደህና መጡ፣ $name!';
  }

  @override
  String get welcomeTraveler => 'ተጓዥ';

  @override
  String get welcomeActiveSession => 'ንቁ ክፍለ ጊዜ ተረጋግጧል';

  @override
  String get welcomeLogOut => 'ውጣ';

  @override
  String get profileTitle => 'የተጠቃሚ መገለጫ';

  @override
  String get profileMyProfile => 'የእኔ መገለጫ';

  @override
  String get profileNotLoggedIn => 'በአሁኑ ጊዜ አልገቡም።';

  @override
  String get profileGoToLogin => 'ወደ መግቢያ ሂድ';

  @override
  String get profileEdit => 'መገለጫ አርትዕ';

  @override
  String get profilePersonalInfo => 'የግል መረጃ';

  @override
  String get profileAccountSecurity => 'መለያ እና ደህንነት';

  @override
  String get profileSignOut => 'ውጣ';

  @override
  String get profileSignOutConfirm => 'ከ EthioAR Guide መውጣት እንደሚፈልጉ እርግጠኛ ነዎት?';

  @override
  String get profileLanguageSubtitle => 'የመተግበሪያውን ቋንቋ ይምረጡ';

  @override
  String get landmarksTitle => 'መዳረሻዎች';

  @override
  String get favoritesTitle => 'ተወዳጆች';

  @override
  String get nearbyServices => 'በአቅራቢያ ያሉ አገልግሎቶች';

  @override
  String get bookNow => 'አሁን ቦታ ይያዙ';

  @override
  String get myBookings => 'የእኔ ቦታ ማስያዣዎች';

  @override
  String get guideTitle => 'አስጎብኚ';

  @override
  String get settingsTitle => 'ቅንብሮች';

  @override
  String get emergencyHelp => 'የአደጋ ጊዜ እርዳታ';

  @override
  String get audioNarration => 'የድምፅ ትረካ';

  @override
  String get authSignIn => 'ግባ';

  @override
  String get authCreateAccount => 'መለያ ይፍጠሩ';

  @override
  String get authEmail => 'ኢሜይል';

  @override
  String get authPassword => 'የይለፍ ቃል';

  @override
  String get authEmailAddress => 'የኢሜይል አድራሻ';

  @override
  String get authEnterValidEmail => 'ትክክለኛ ኢሜይል ያስገቡ';

  @override
  String get authShowPassword => 'የይለፍ ቃሉን አሳይ';

  @override
  String get authHidePassword => 'የይለፍ ቃሉን ደብቅ';

  @override
  String get authPasswordTooShort => 'የይለፍ ቃሉ ቢያንስ 6 ቁምፊዎች መሆን አለበት';

  @override
  String get authWelcomeBack => 'እንኳን ደህና መጡ';

  @override
  String get authLoginSubtitle => 'የኢትዮጵያ ቅርስዎንና AR ጉዞዎን ለመቀጠል ይግቡ።';

  @override
  String get authNewToApp => 'ለ EthioAR አዲስ ነዎት?';

  @override
  String get authErrWrongCredentials =>
      'ኢሜይል ወይም የይለፍ ቃል ትክክል አይደለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get authErrNoAccount => 'በዚህ ኢሜይል መለያ አልተገኘም።';

  @override
  String get authErrDisabled => 'ይህ መለያ ታግዷል። እባክዎ ድጋፍን ያግኙ።';

  @override
  String get authErrInvalidEmail => 'እባክዎ ትክክለኛ የኢሜይል አድራሻ ያስገቡ።';

  @override
  String get authErrNoInternet =>
      'የበይነመረብ ግንኙነት የለም። አውታረ መረብዎን ያረጋግጡና እንደገና ይሞክሩ።';

  @override
  String get authErrTooMany =>
      'በጣም ብዙ ሙከራዎች ተደርገዋል። እባክዎ ጥቂት ደቂቃዎች ይጠብቁና እንደገና ይሞክሩ።';

  @override
  String get authErrLoginFailed => 'መግባት አልተሳካም።';

  @override
  String get authFullName => 'ሙሉ ስም';

  @override
  String get authPhoneNumber => 'ስልክ ቁጥር';

  @override
  String get authConfirmPassword => 'የይለፍ ቃል አረጋግጥ';

  @override
  String get authPasswordsMismatch => 'የይለፍ ቃሎች አይዛመዱም';

  @override
  String get authAlreadyHaveAccount => 'አስቀድሞ መለያ አለዎት?';

  @override
  String get authRegisterSubtitle => 'የኢትዮጵያን በ AR ለማስሱ መለያዎን ይፍጠሩ';

  @override
  String get authRegisterTitle => 'መለያ ፍጠር';

  @override
  String get authSignUp => 'ተመዝገብ';

  @override
  String get authPasswordHint => 'ቢያንስ 6 ቁምፊዎች';

  @override
  String get exploreTitle => 'ያስሱ';

  @override
  String get exploreSubtitle => 'የቅርስ ቦታዎችን፣ አቅራቢዎችን እና ተሞክሮዎችን ያግኙ';

  @override
  String get landmarkDetails => 'ዝርዝሮች';

  @override
  String get landmarkDescription => 'መግለጫ';

  @override
  String get landmarkLocation => 'አካባቢ';

  @override
  String get landmarkOpeningHours => 'የስራ ሰዓታት';

  @override
  String get landmarkEntranceFee => 'የመግቢያ ክፍያ';

  @override
  String get landmarkFree => 'ነፃ';

  @override
  String get landmarkGetDirections => 'መንገድ አሳይ';

  @override
  String get landmarkBookGuide => 'አስጎብኚ ያዝ';

  @override
  String get reservationTitle => 'የእኔ ማስያዣዎች';

  @override
  String get reservationNoBookings => 'እስካሁን ምንም ማስያዣ የለም';

  @override
  String get reservationEmptyHint =>
      'ለመቆየት ከፍተኛ የኢትዮጵያ ሆቴሎችን፣ የባህል ምግብ ቤቶችን እና የትራንስፖርት አገልግሎቶችን ያስሱ!';

  @override
  String get reservationExploreServices => 'አገልግሎቶችን ያስሱ';

  @override
  String get reservationMessageProvider => 'ለአቅራቢው መልዕክት ላክ';

  @override
  String get reservationCancel => 'ሰርዝ';

  @override
  String get reservationCancelTitle => 'ማስያዣውን ሰርዝ';

  @override
  String reservationCancelPaid(String amount) {
    return 'ይህን ማስያዣ መሰረዝ እንደሚፈልጉ እርግጠኛ ነዎት? የክፍያዎ  $amount ይመለሳል።';
  }

  @override
  String get reservationCancelUnpaid => 'ይህን የማስያዣ ጥያቄ መሰረዝ እንደሚፈልጉ እርግጠኛ ነዎት?';

  @override
  String get reservationCancelled => 'ማስያዣው ተሰርዟል።';

  @override
  String reservationCancelledRefunded(String amount) {
    return 'ማስያዣው ተሰርዟል። የክፍያዎ $amount ተመልሷል።';
  }

  @override
  String reservationCancelledRefundPending(String amount) {
    return 'ማስያዣው ተሰርዟል። የክፍያዎ $amount መመለስ በሂደት ላይ ነው።';
  }

  @override
  String get reservationCancelFailed => 'መሰረዝ አልተቻለም';

  @override
  String get reservationPayNow => 'አሁን ክፈል';

  @override
  String get reservationViewQr => 'የ QR ቲኬት አሳይ';

  @override
  String get reservationPassUsed => 'ቲኬት ጥቅም ላይ ውሏል / ጊዜው አልፏል';

  @override
  String get reservationRateProvider => 'ደረጃ ስጥ';

  @override
  String reservationAwaitingPayment(String provider) {
    return 'በ$provider ተቀብሏል! አሁን ይክፈሉ የአንድ ጊዜ QR መግቢያ ቲኬት ያግኙ።';
  }

  @override
  String get reservationLoginRequired => 'ማስያዣዎችዎን ለማየት እባክዎ ይግቡ።';

  @override
  String reservationRateTitle(String provider) {
    return 'ደረጃ ስጥ: $provider';
  }

  @override
  String reservationServiceLabel(String service) {
    return 'አገልግሎት: $service';
  }

  @override
  String get reservationYourRating => 'የእርስዎ ደረጃ:';

  @override
  String get reservationShareExperience => 'ተሞክሮዎን ያጋሩ (አማራጭ)';

  @override
  String get reviewThankYou => 'ስለ ግምገማዎ እናመሰግናለን!';

  @override
  String get reviewSubmitFailed => 'ግምገማውን ማስገባት አልተቻለም';

  @override
  String get reviewSubmitting => 'በማስገባት ላይ...';

  @override
  String get reviewSubmit => 'ግምገማ አስገባ';

  @override
  String get reservationConfirmCancel => 'አዎ፣ ሰርዝ';

  @override
  String reservationDateLabel(String dates) {
    return 'ቀን: $dates';
  }

  @override
  String reservationGuestsLabel(int count) {
    return 'እንግዶች: $count';
  }

  @override
  String reservationTotalLabel(String amount) {
    return 'ጠቅላላ: $amount';
  }

  @override
  String reservationNoteLabel(String note) {
    return 'ማስታወሻ: \"$note\"';
  }

  @override
  String reservationYourReview(String rating) {
    return 'የእርስዎ ግምገማ: $rating';
  }

  @override
  String bookingPayNowAmount(String amount) {
    return 'አሁን ክፈል ($amount)';
  }

  @override
  String peopleCount(int count) {
    return '$count ሰዎች';
  }

  @override
  String get reservationEntryPass => 'የማስያዣ መግቢያ ቲኬት';

  @override
  String get providerLabel => 'አቅራቢ';

  @override
  String get reservationRateReview => 'ደረጃ ስጥ እና ግምገማ';

  @override
  String get statusAwaitingPayment => 'ክፍያ በመጠበቅ ላይ';

  @override
  String get statusPaidQrReady => 'ተከፍሏል • QR ዝግጁ';

  @override
  String get statusCompletedQrExpired => 'ተጠናቋል • QR ጊዜው አልፏል';

  @override
  String get statusDeclined => 'ውድቅ ተደርጓል';

  @override
  String get statusDeclinedRefunded => 'ውድቅ • ተመልሷል';

  @override
  String get statusDeclinedRefundPending => 'ውድቅ • መመለስ በሂደት ላይ';

  @override
  String get statusCancelled => 'ተሰርዟል';

  @override
  String get statusCancelledRefunded => 'ተሰርዟል • ተመልሷል';

  @override
  String get statusCancelledRefundPending => 'ተሰርዟል • መመለስ በሂደት ላይ';

  @override
  String get statusPendingApproval => 'ፈቃድ በመጠበቅ ላይ';

  @override
  String get bookingGuideLoginRequired => 'ቦታ ማስያዣዎችዎን ለማየት እባክዎ ይግቡ።';

  @override
  String get bookingGuideFallback => 'የአስጎብኚ ቦታ ማስያዣ';

  @override
  String bookingGuideLine(String guide, String date) {
    return 'አስጎብኚ: $guide • $date';
  }

  @override
  String bookingParticipantsLine(int count, String amount) {
    return '$count ተሳታፊዎች • $amount';
  }

  @override
  String get bookingGuideAwaitingPayment =>
      'አስጎብኚው ጥያቄዎን ተቀብሏል እና ክፍያ ጠይቋል። QR ቲኬትዎን ለማምጣት ይክፈሉ።';

  @override
  String bookingGuideCancelPaid(String amount) {
    return 'ይህን የጉዞ ቦታ ማስያዣ መሰረዝ እንደሚፈልጉ እርግጠኛ ነዎት? የክፍያዎ $amount ይመለሳል።';
  }

  @override
  String get bookingGuideCancelUnpaid =>
      'ይህን የጉዞ ቦታ ማስያዣ ጥያቄ መሰረዝ እንደሚፈልጉ እርግጠኛ ነዎት?';

  @override
  String bookingCancelledRefunded(String amount) {
    return 'ቦታ ማስያዣው ተሰርዟል። የክፍያዎ $amount ተመልሷል።';
  }

  @override
  String bookingCancelledRefundPending(String amount) {
    return 'ቦታ ማስያዣው ተሰርዟል። የክፍያዎ $amount መመለስ በሂደት ላይ ነው።';
  }

  @override
  String bookingRated(String rating) {
    return 'ደረጃ $rating';
  }

  @override
  String get bookingRateGuide => 'አስጎብኚውን ደርግ';

  @override
  String get paymentsLoginRequired => 'የክፍያ መዝገቦችዎን ለማየት እባክዎ ይግቡ።';

  @override
  String get paymentsEmptyTitle => 'ክፍያ አልተገኘም';

  @override
  String get paymentsEmptyHint =>
      'ለሆቴል መቆየት፣ ምግብ መብላት ወይም ጉዞዎችን በ Chapa ሲያዙ እና ሲከፍሉ ደረሰኞች እዚህ ይታያሉ።';

  @override
  String get payStatusUsedScanned => 'ጥቅም ላይ ውሏል / ተቃኝቷል';

  @override
  String get payStatusVerified => 'ተረጋግጧል';

  @override
  String get payStatusRejected => 'ውድቅ ተደርጓል';

  @override
  String get payStatusFailed => 'አልተሳካም';

  @override
  String get payStatusPendingVerification => 'ማረጋገጫ በመጠበቅ ላይ';

  @override
  String adminNoteLabel(String note) {
    return 'የአስተዳዳሪ ማስታወሻ: $note';
  }

  @override
  String get transactionRefLabel => 'የግብይት ማጣቀሻ:';

  @override
  String get amountLabel => 'መጠን:';

  @override
  String get verificationLetter => 'የማረጋገጫ ደብዳቤ';

  @override
  String get viewTicket => 'ቲኬት አሳይ';

  @override
  String get verifiedPass => 'የተረጋገጠ ቲኬት';

  @override
  String get landmarkEntryGate => 'የቅርስ ቦታ መግቢያ በር';

  @override
  String get touristUser => 'ተጓዥ';

  @override
  String get tripsPlanJourney => 'ጉዞዎን ያቅዱ';

  @override
  String get tripsOrganizeSubtitle => 'ቦታዎችን፣ ማስያዣዎችን እና እንቅስቃሴዎችን ያደራጁ';

  @override
  String get tripsNoActive => 'አሁን ንቁ ጉዞ የለም';

  @override
  String get tripsNoActiveHint =>
      'መድረሻዎችን፣ እንቅስቃሴዎችን እና ማስያዣዎችን ለማደራጀት ጉዞ ይፍጠሩ።';

  @override
  String get tripsCreateNew => 'አዲስ ጉዞ ፍጠር';

  @override
  String get tripsUpcomingActivities => 'የሚመጡ እንቅስቃሴዎች';

  @override
  String get tripsGuidesTab => 'አስጎብኚዎች';

  @override
  String get tripsReservationsTab => 'ማስያዣዎች';

  @override
  String get tripsNoUpcomingBookings => 'የሚመጡ ማስያዣዎች የሉም';

  @override
  String get tripsNoUpcomingHint => 'መርሐግብርዎን ለማየት የአስጎብኚ ወይም ሆቴል ያዙ።';

  @override
  String tripsGuideLine(String name) {
    return '👤 አስጎብኚ: $name';
  }

  @override
  String tripsProviderLine(String name) {
    return '🏢 አቅራቢ: $name';
  }

  @override
  String get tripsLocalGuide => 'የአካባቢ አስጎብኚ';

  @override
  String get tripsSavedForLater => 'ለኋላ የተቀመጡ ❤️';

  @override
  String get tripsViewAll => 'ሁሉንም አይ';

  @override
  String get tripsNoSaved => 'እስካሁን የተቀመጠ ቦታ የለም። ለማስቀመጥ በያስሱ ገጽ ላይ ቦታዎችን ውደዱ።';

  @override
  String get tripsCompletedTrips => 'የተጠናቀቁ ጉዞዎች';

  @override
  String get tripsActiveBadge => 'ንቁ';

  @override
  String tripsPlacesCount(int count) {
    return '$count ቦታዎች';
  }

  @override
  String tripsBookingsCount(int count) {
    return '$count ማስያዣዎች';
  }

  @override
  String tripsActivitiesCount(int count) {
    return '$count እንቅስቃሴዎች';
  }

  @override
  String get tripsViewTrip => 'ጉዞውን አይ →';

  @override
  String get tripsViewDetails => 'ዝርዝሮችን አይ';

  @override
  String get exploreHeroTitle => 'ኢትዮጵያን ያግኙ 🇪🇹';

  @override
  String get exploreHeroSubtitle => 'በአካባቢዎ ያሉ ቦታዎችን፣ ተሞክሮዎችን እና አገልግሎቶችን ይፈልጉ';

  @override
  String get exploreQuickAccess => 'ፈጣን መዳረሻ';

  @override
  String get exploreCategories => 'ምድቦች';

  @override
  String exploreResults(int count) {
    return 'ውጤቶች ($count)';
  }

  @override
  String get exploreRecommended => 'ለእርስዎ የተመከሩ ✨';

  @override
  String get exploreSeeAll => 'ሁሉንም አይ';

  @override
  String get exploreNearYou => 'በአቅራቢያዎ 📍';

  @override
  String get explorePopular => 'ተወዳጅ መድረሻዎች';

  @override
  String get exploreGo => 'ያስሱ →';

  @override
  String get landmarkAddToTrip => 'ወደ ጉዞ ጨምር';

  @override
  String get welcomeHeroTitle => 'ኢትዮጵያን በ\nየተጨመረ እውነት ያግኙ';

  @override
  String get welcomeHeroSubtitle =>
      'ከእውነተኛ AR አሰሳር እና ከተረጋገጡ የአካባቢ አስጎብኚዎች ጋር የጥንት ሹራሽና የድንጋይ ቤተከርስትናን ያስሱ።';

  @override
  String get welcomeEnterDashboard => 'ወደ ጉዞ ዳሽቦርዴ ግባ';

  @override
  String get welcomeExploreJourneys => 'የተጓዥ ጉዞዎችን ያስሱ';

  @override
  String get welcomeContinueGuest => 'እንደ እንግዜ ተጓዥ ቀጥል (መግቢያ አያስፈልግም)';

  @override
  String get welcomeKeyExperiences => 'ዋና ተሞክሮዎች';

  @override
  String get featArNavTitle => 'የ AR አቅጣጫ አሰሳር';

  @override
  String get featArNavDesc =>
      'የአቅጣጫ መንገዶች እና የሚንሸራተቱ ምልክቶች ቱንክሎችንና ሐውልቶችን በቀጥታ ያደርሱዎታል።';

  @override
  String get featArScanTitle => '3D የቅርስ ስካነር እና ምልክቶች';

  @override
  String get featArScanDesc =>
      'ካሜራዎን ወደ ቦታዎች አቅጥተው 3D ምስሎችንና የድምፅ ትረካዎችን ይክፈቱ።';

  @override
  String get featGuidesTitle => 'የተረጋገጡ የአካባቢ አስጎብኚዎችና አቅራቢዎች';

  @override
  String get featGuidesDesc =>
      'የኢትዮጵያ አስጎብኚዎችን፣ ትራንስፖርትን እና ማከማቻን በመተግበሪያው ውስጥ ያዙ።';

  @override
  String get featMapsTitle => 'ነፃ OpenStreetMap እና ከመስመር ውጪ ዝግጁ';

  @override
  String get featMapsDesc =>
      'በኢትዮጵያ ላይ በስላሴ የሚሰሩ ፈጣን ነፃ ካርታዎች እና የተቀመጡ መመሪያዎች።';

  @override
  String get welcomeFooterTagline => 'EthioAR Guide · ለኢትዮጵያ ቅርስ የተሰራ';

  @override
  String get welcomeLivingHeritage => 'በየተጨመረ እውነት ውስጥ የሚኖር ቅርስ';

  @override
  String get welcomeAboutText =>
      'EthioAR Guide የኢትዮጵያን ባህላዊ ቅርስ፣ የታሪክ መንገዶችን እና የተረጋገጡ የአካባቢ አስጎብኚዎችን የሚያሳይ የተጨመረ እውነት የቱሪዝም መድረክ ነው።';

  @override
  String get welcomeSessionExpired =>
      'የቀድሞ ክፍለ ጊዜዎ ለደህንነት ጊዜው አልፏል። እባክዎ እንደገና ይግቡ።';

  @override
  String get welcomeSignedOut => 'በተሳካ ሁኔታ ወጥተዋል።';

  @override
  String get welcomeAboutBullets =>
      '• 100% ነፃ OpenStreetMap እና ከመስመር ውጪ ዝግጁ\n• የተረጋገጡ የአካባቢ አስጎብኚዎች\n• የቀጥታ ቦታዊ AR አቅጣጫዎች\n• Chapa ክፍያዎች — ካርዶች፣ Telebirr እና CBE Birr';

  @override
  String get providersListTitle => 'የቱሪዝም አገልግሎቶች እና ማከማቻዎች';

  @override
  String get providersSearchHint =>
      'ሆቴሎችን፣ ምግብ ቤቶችን፣ ትራንስፖርትን በስም ወይም በከተማ ይፈልጉ...';

  @override
  String providersAvailable(int count) {
    return '$count አቅራቢዎች አሉ';
  }

  @override
  String get providersInstantBooking => 'ፈጣን ቦታ ማስያዣ አለ';

  @override
  String get catAllServices => 'ሁሉም አገልግሎቶች';

  @override
  String get catHotels => 'ሆቴሎች';

  @override
  String get catRestaurants => 'ምግብ ቤቶች';

  @override
  String get catTransport => 'ትራንስፖርት እና 4WD';

  @override
  String providersOpening(String hours) {
    return 'መክፈቻ: $hours';
  }

  @override
  String get providersViewReserve => 'አይ እና ያዝ';

  @override
  String get providersEmptyTitle => 'ከፍለጋዎ ጋር የሚዛመዱ አቅራቢዎች የሉም';

  @override
  String get providersEmptyHint => 'ምድትዎን ወይም የፍለጋ ጥያቄዎን መቀየር ይሞክሩ።';

  @override
  String get providersResetFilters => 'ማጣሪያዎችን ዳግም አስጀምር';

  @override
  String get notificationsLoginRequired => 'ማሳወቂያዎችዎን ለማየት እባክዎ ይግቡ።';

  @override
  String get notificationsMarkAllRead => 'ሁሉንም እንደተነበበ ምልክት አድርግ';

  @override
  String get notificationsAllRead => 'ሁሉም ማሳወቂያዎች እንደተነበቡ ተመዝግበዋል';

  @override
  String get notificationsEmptyTitle => 'እስካሁን ማሳወቂያ የለም';

  @override
  String get notificationsEmptyHint =>
      'አገልግሎቶችን ሲያዙ፣ ክፍያዎችን ሲያገኙ ወይም የሁኔታ ዝማኔዎችን ሲያገኙ እዚህ ይታያሉ።';

  @override
  String get confirmDeleteTitle => 'ማጥፋትን አረጋግጥ';

  @override
  String get confirmDeleteLandmark => 'ይህን ቦታ ማጥፋት እንደሚፈልጉ እርግጠኛ ነዎት?';

  @override
  String get landmarkManagement => 'የቦታ አስተዳደር';

  @override
  String get addNewLandmark => 'አዲስ ቦታ ጨምር';

  @override
  String get viewNearbyLandmarks => 'በአቅራቢያ ቦታዎችን አይ';

  @override
  String get viewOnMap => 'በካርታ ላይ አይ';

  @override
  String get commonEdit => 'አርትዕ';

  @override
  String get favoritesTitleEmoji => 'ተወዳጆች ❤️';

  @override
  String get favoritesEmpty => 'እስካሁን የተቀመጠ ቦታ የለም';

  @override
  String get favoritesEmptyHint => 'ለማስቀመጥ በማንኛውም ቦታ ላይ ያለውን ልብ ይንኩ';

  @override
  String get nearbyTitle => 'በአቅራቢያ ቦታዎች';

  @override
  String get nearbyRefresh => 'አድስ';

  @override
  String nearbyMyLocation(String name) {
    return 'የእኔ አካባቢ ($name)';
  }

  @override
  String get nearbyChooseLocation => 'የማጣቀሻ አካባቢ ይምረጡ';

  @override
  String get nearbyUseGps => 'የመሣሪያውን ቀጥተኛ GPS ተጠቀም';

  @override
  String nearbyDetectLocation(String name) {
    return 'የአሁኑን አካባቢዎን ያግኙ ($name)';
  }

  @override
  String get nearbyPickMap => 'በካርታ ላይ ብጁ ነጥብ ይምረጡ';

  @override
  String get nearbyPickMapHint => 'በአቅራቢያ ቦታዎችን ለማግኘት በካርታ ላይ ማንኛውንም አካባቢ ይንኩ';

  @override
  String get nearbyCitiesHeader => 'የኢትዮጵያ ከተሞችን ያስሱ:';

  @override
  String get nearbyNoLandmarks => 'በተመረጠው ክልል ውስጥ ቦታዎች የሉም';

  @override
  String nearbyFoundCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቦታዎች ተገኝተዋል',
      one: '$count ቦታ ተገኝቷል',
    );
    return '$_temp0';
  }

  @override
  String get nearbySortedByDistance => 'በርቀት ተደርድረዋል';

  @override
  String get nearbyExploringNear => 'በአቅራቢያ እያሰሱ ነው: ';

  @override
  String get nearbyChange => 'ቀይር';

  @override
  String get nearbyRadiusAll => 'ሁሉም (ማንኛውም ርቀት)';

  @override
  String nearbyRadiusKm(int km) {
    return '< $km ኪሜ';
  }

  @override
  String nearbyDirection(String dir) {
    return 'አቅጣጫ: $dir';
  }

  @override
  String nearbyPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ፎቶዎች',
      one: '$count ፎቶ',
    );
    return '$_temp0';
  }

  @override
  String get nearbyVideo => 'ቪዲዮ';

  @override
  String get nearbyArView => 'AR እይታ';

  @override
  String get nearbyMap => 'ካርታ';

  @override
  String get nearbyPreviewAr => 'ቅድመ እይታ እና AR';

  @override
  String nearbyEmptyTitle(String range, String location) {
    return 'በ$location $range ውስጥ ቦታዎች አልተገኙም';
  }

  @override
  String get nearbyAnyDistance => 'ማንኛውም ርቀት';

  @override
  String get nearbyEmptyHint =>
      'የርቀት ክልሉን ማስፋት ይሞክሩ ወይም ወደ ላሊበላ፣ ጎንደር ወይም አክሱም ያሉ ዋና የታሪክ ከተሞች ይቀይሩ።';

  @override
  String get nearbyShowAll => 'ሁሉንም ቦታዎች አሳይ';

  @override
  String get nearbyExploreLalibela => 'ላሊበላን ያስሱ';

  @override
  String nearbyNavigating(String lat, String lon) {
    return 'ወደ $lat, $lon በመንገድ ላይ...';
  }

  @override
  String nearbyCustomPin(String name) {
    return 'ብጁ የካርታ ምልክት ($name)';
  }

  @override
  String get providerLoginToMessage => 'ይህን አቅራቢ ለመልዕክት ለመላክ እባክዎ ይግቡ።';

  @override
  String get providerDirectionsBtn => 'አቅጣጫ';

  @override
  String get providerContactInApp => 'የእውቂያ መረጃ በመተግበሪያው ውስጥ ይገኛል';

  @override
  String providerOpeningHours(String hours) {
    return 'የስራ ሰዓታት: $hours';
  }

  @override
  String get providerFacilities => 'መገልገያዎች እና ማቅረቢያዎች';

  @override
  String providerAvailableServices(String kind) {
    return 'ዝግጁ $kind';
  }

  @override
  String get kindRooms => 'ክፍሎች እና ሱቶች';

  @override
  String get kindDining => 'ምግብ እና ጠረጴዛዎች';

  @override
  String get kindVehicles => 'ተሽከርካሪዎች እና ጉዞዎች';

  @override
  String providerOptionsCount(int count) {
    return '$count አማራጮች';
  }

  @override
  String get providerNoServices => 'ይህ አቅራቢ እስካሁን አገልግሎቶችን አልዘረዘረም።';

  @override
  String get providerNoServicesHint =>
      'የተረጋገጡ አቅራቢዎች ተጓዦች እንዲያዙዋቸው አገልግሎቶቻቸውን (ክፍሎች፣ ምናሌዎች፣ ተሽከርካሪዎች) ማስመዝገብ አለባቸው።';

  @override
  String providerSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count አገልግሎቶች ተመርጠዋል',
      one: '$count አገልግሎት ተመርጧል',
    );
    return '$_temp0';
  }

  @override
  String providerBaseTotal(String amount) {
    return 'መሰረታዊ ጠቅላላ: $amount ETB';
  }

  @override
  String get providerBookSelected => 'የተመረጡትን ያዝ';

  @override
  String get providerReserveOnly => 'ይህን ብቻ ያዝ';

  @override
  String get bkLoginToSubmit => 'የማስያዣ ጥያቄ ለማስገባት እባክዎ ይግቡ።';

  @override
  String bkSubmitFailed(String error) {
    return 'የማስያዣ ጥያቄን ማስገባት አልተቻለም፦ $error';
  }

  @override
  String get bkEnterPhoneCbe => 'እባክዎ ለCBE Birr ስልክ ቁጥርዎን ያስገቡ።';

  @override
  String bkConnectingChapa(String mode) {
    return 'ወደ Chapa $mode ጌትዌይ በመገናኘት ላይ...';
  }

  @override
  String get bkModeTest => 'ፈተና';

  @override
  String get bkModeLive => 'ቀጥታ';

  @override
  String get bkConnectingGateway => 'ወደ ክፍያ ጌትዌይ በመገናኘት ላይ...';

  @override
  String get bkCompleteChapa => 'በChapa ደህንነቱ የተጠበቀ መክፈቻ ውስጥ ክፍያዎን ያጠናቅቁ...';

  @override
  String get bkVerifyingChapa => 'ግብይቱን ከChapa ጋር በማረጋገጥ ላይ...';

  @override
  String bkChapaNotCompleted(String status, String message) {
    return 'የChapa ክፍያ አልተጠናቀቀም ($status)። $message';
  }

  @override
  String get bkVerifyingGateway => 'ግብይቱን ከጌትዌይ ጋር በማረጋገጥ ላይ...';

  @override
  String get bkGuest => 'እንግዳ';

  @override
  String bkBookingTitle(String service) {
    return 'ማስያዣ፦ $service';
  }

  @override
  String bkPaymentFor(String service, String provider) {
    return 'ለ$provider ላይ ያለው $service ክፍያ';
  }

  @override
  String bkOptionsBase(int count, String price) {
    return '$count አማራጮች • $price ETB መሰረት';
  }

  @override
  String get bkStep1 => '1. የተጓዥ መረጃ';

  @override
  String get bkStep2 => '2. መርሐግብር እና እንግዶች';

  @override
  String get bkStepTitle1 => '1. የማስያዣ ዝርዝሮች';

  @override
  String get bkStepTitle2 => '2. ማስያዣ ይገምግሙ';

  @override
  String get bkStep3 => '3. ክፍያ ይምረጡ';

  @override
  String get bkStepProcessing => 'ክፍያ በሂደት ላይ';

  @override
  String get bkStepSubmitted => 'ጥያቄ ተልኳል';

  @override
  String get bkStepConfirmed => 'ማስያዣ ተረጋግጧል';

  @override
  String get bkStepFailed => 'ክፍያ አልተሳካም';

  @override
  String get bkStepBook => 'አገልግሎት ያዝ';

  @override
  String get bkFullName => 'ሙሉ ስም *';

  @override
  String bkCheckIn(String date) {
    return 'መግቢያ፦ $date';
  }

  @override
  String bkCheckOut(String date) {
    return 'መውጫ፦ $date';
  }

  @override
  String get bkCheckOutPick => 'መውጫ፦ ይምረጡ';

  @override
  String get bkGuestsLabel => 'የእንግዶች ብዛት:';

  @override
  String get bkQuantityLabel => 'ብዛት / እንግዶች:';

  @override
  String get bkSpecialRequests => 'ልዩ ጥያቄዎች / ማስታወሻዎች (አማራጭ)';

  @override
  String get bkEnterName => 'እባክዎ ስምዎን ያስገቡ።';

  @override
  String get bkReviewSummary => 'የማስያዣ ማጠቃለያን ይገምግሙ →';

  @override
  String get bkSummaryTitle => 'የማስያዣ ማጠቃለያ';

  @override
  String get bkSumService => 'አገልግሎት';

  @override
  String get bkSumTourist => 'የተጓዥ ስም';

  @override
  String get bkSumDates => 'ቀናት';

  @override
  String get bkSumGuests => 'እንግዶች';

  @override
  String get bkSumSpecialNote => 'ልዩ ማስታወሻ';

  @override
  String get bkSumBasePrice => 'መሰረታዊ ዋጋ';

  @override
  String get bkSumServiceFee => 'የአገልግሎት ክፍያ (5%)';

  @override
  String get bkTotalToPay => 'ለመክፈል ጠቅላላ:';

  @override
  String get bkBack => '← ተመለስ';

  @override
  String get bkSubmitting => 'ጥያቄ በመላክ ላይ...';

  @override
  String get bkSendRequest => 'የማስያዣ ጥያቄ ላክ';

  @override
  String get bkSelectGateway => 'የክፍያ ጌትዌይ ይምረጡ';

  @override
  String get bkGatewaySecure =>
      'በChapa ደህንነቱ የተጠበቀ መክፈቻ — ካርዶች፣ Telebirr፣ CBE Birr እና የባንክ ዝውውሮች:';

  @override
  String get bkChapaSubtitle =>
      'ካርዶች፣ Telebirr፣ CBE Birr እና የባንክ ዝውውር — ደህንነቱ የተጠበቀ መክፈቻ';

  @override
  String get bkBadgeTest => '🧪 የፈተና ሁነታ';

  @override
  String get bkBadgeLive => '🟢 ቀጥታ';

  @override
  String get bkCbeSubtitle => 'የኢትዮጵያ ንግድ ባንክ';

  @override
  String get bkCardTitle => 'ዴቢት / ክሬዲት ካርድ';

  @override
  String get bkCardSubtitle => 'Visa፣ Mastercard እና የአገር ካርዶች';

  @override
  String get bkCbeNumber => 'የCBE Birr ሞባይል ቁጥር:';

  @override
  String get bkPhoneHint => '09XXXXXXXX';

  @override
  String get bkCbeHelper => 'በዚህ ቁጥር ላይ የክፍያ ጥያቄ ይደርስዎታል';

  @override
  String get bkReview => '← ይገምግሙ';

  @override
  String bkPayNow(String amount) {
    return 'አሁን $amount ETB ይክፈሉ';
  }

  @override
  String get bkProcessingPayment => 'ክፍያ በሂደት ላይ...';

  @override
  String get bkKeepOpen => 'ግብይቱ በሚረጋገጥበት ጊዜ ይህን መስኮት ክፈት ያድርጉ።';

  @override
  String get bkRequestSent => 'የማስያዣ ጥያቄ ተልኳል!';

  @override
  String bkRequestWaiting(String service, String provider) {
    return 'ለ$provider ያለው $service ጥያቄዎ የአቅራቢ ማጽደቂያ እየጠበቀ ነው። ከተረጋገጠ በኋላ በMy Reservations ውስጥ ክፍያ በመክፈል አንድ-ጊዜ QR Pass ማግኘት ይችላሉ።';
  }

  @override
  String get bkRequestSummary => 'የጥያቄ ማጠቃለያ';

  @override
  String get bkSumRequestId => 'የጥያቄ መለያ';

  @override
  String get bkSumEstimated => 'የሚገመት ጠቅላላ';

  @override
  String get bkSumPending => 'የአቅራቢ ማጽደቂያ በመጠባበቅ ላይ';

  @override
  String get bkViewReservations => 'በMy Reservations ይመልከቱ';

  @override
  String get bkDoneReturn => 'ጨርስ እና ወደ አቅራቢ ተመለስ';

  @override
  String get bkPaymentFailed => 'ክፍያ አልተሳካም';

  @override
  String get bkTxnFailed => 'ግብይትዎ ሊጠናቀቅ አልቻለም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get bkTryAgain => 'እንደገና ሞክር';

  @override
  String get bkCancelReturn => 'ሰርዝ እና ተመለስ';

  @override
  String get bkSuccessTitle => 'ክፍያ እና ማስያዣ ተሳክቷል!';

  @override
  String bkSuccessBody(String provider) {
    return 'የማስያዣ ጥያቄዎ ለ$provider ተልኳል።';
  }

  @override
  String get bkReceiptTitle => 'የክፍያ ደረሰኝ';

  @override
  String get bkSumTxnId => 'የግብይት መለያ';

  @override
  String get bkSumPaymentId => 'የክፍያ መለያ';

  @override
  String get bkSumMethod => 'ዘዴ';

  @override
  String get bkSumAmountPaid => 'የተከፈለ መጠን';

  @override
  String get bkSumStatus => 'ሁኔታ';

  @override
  String get bkStatusPaid => 'ተከፍሏል / ተረጋግጧል';

  @override
  String get bkSumQrPass => 'QR መግቢያ ፓስ';

  @override
  String get bkQrActive => 'ንቁ (አንድ-ጊዜ)';

  @override
  String get bkViewQrPass => 'QR መግቢያ ፓስ ይመልከቱ';

  @override
  String get bkDone => 'ተከናውኗል';

  @override
  String bkGuestsPeople(int count) {
    return '$count ሰዎች';
  }

  @override
  String get bkInitiating => 'ግብይት በመጀመር ላይ...';

  @override
  String bkNights(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ሌሊቶች',
      one: '$count ሌሊት',
    );
    return '$_temp0';
  }

  @override
  String bkGuestsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count እንግዶች',
      one: '$count እንግዳ',
    );
    return '$_temp0';
  }

  @override
  String get bookingGuideTitle => 'የእኔ የአስጎብኚ ቦታ ማስያዣዎች';

  @override
  String get bookingGuideEmpty => 'እስካሁን ምንም የአስጎብኚ ቦታ አልያዙም።';

  @override
  String get bookingGuideMessage => 'ለአስጎብኚው መልዕክት ላክ';

  @override
  String get bookingGuidePayNow => 'አሁን ክፈል';

  @override
  String get bookingGuideCancelTitle => 'የጉዞ ቦታ ማስያዣውን ሰርዝ';

  @override
  String get bookingGuideCancelled => 'ቦታ ማስያዣው ተሰርዟል።';

  @override
  String get bookingPayTitle => 'ለተቀበለው ጉዞ ክፈል';

  @override
  String get bookingTotalDue => 'ጠቅላላ የሚከፈልበት';

  @override
  String get bookingSelectMethod => 'የክፍያ ዘዴ ይምረጡ';

  @override
  String get bookingPayButton => 'ክፈል';

  @override
  String get bookingProcessing => 'ክፍያ እየተካሄደ ነው እና QR ቲኬት እየተፈጠረ ነው...';

  @override
  String get bookingPaymentCancelled => 'ክፍያው ከመጠናቀቁ በፊት ተሰርዟል።';

  @override
  String get bookingPaymentNotCompleted => 'ክፍያው አልተጠናቀቀም';

  @override
  String get tripsTitle => 'የእኔ ጉዞዎች';

  @override
  String get tripsEmpty => 'ጉዞ የለም። የመጀመሪያውን ጉዞዎን ይፍጠሩ!';

  @override
  String get tripsCreate => 'ጉዞ ፍጠር';

  @override
  String get tripsStartDate => 'የመጀመሪያ ቀን';

  @override
  String get tripsEndDate => 'የማብቂያ ቀን';

  @override
  String get paymentsTitle => 'የእኔ ክፍያዎች';

  @override
  String get paymentsEmpty => 'ክፍያ የለም';

  @override
  String get paymentsTotal => 'ጠቅላላ';

  @override
  String get providersTitle => 'የአገልግሎት አቅራቢዎች';

  @override
  String get providersEmpty => 'በአቅራቢያ አቅራቢ አልተገኘም';

  @override
  String get providersBook => 'ያዝ';

  @override
  String get providersViewServices => 'አገልግሎቶችን አይ';

  @override
  String get commonDate => 'ቀን';

  @override
  String get commonGuests => 'እንግዶች';

  @override
  String get commonTotal => 'ጠቅላላ';

  @override
  String get commonStatus => 'ሁኔታ';

  @override
  String get commonName => 'ስም';

  @override
  String get commonPhone => 'ስልክ';

  @override
  String get commonPrice => 'ዋጋ';

  @override
  String get commonConfirm => 'አረጋግጥ';

  @override
  String get commonSubmit => 'አስገባ';

  @override
  String get commonViewAll => 'ሁሉንም አይ';

  @override
  String get commonSeeMore => 'ተጨማሪ አይ';

  @override
  String get commonDone => 'ተጠናቋል';

  @override
  String get commonNext => 'ቀጣይ';

  @override
  String get commonPrevious => 'ቀዳሚ';

  @override
  String get commonSelect => 'ምረጥ';

  @override
  String get commonAll => 'ሁሉም';

  @override
  String get notificationsTitle => 'ማሳወቂያዎች';

  @override
  String get authJoinTitle => 'ወደ EthioAR Guide ይቀላቀሉ';

  @override
  String get authChooseRole => 'ተሞክሮዎን ለማበጃ ሚናዎን ይምረጡ';

  @override
  String get authSelectRole => 'ሚናዎን ይምረጡ';

  @override
  String get authPersonalInfo => 'የግል መረጃ';

  @override
  String get authEnterFullName => 'እባክዎ ሙሉ ስምዎን ያስገቡ';

  @override
  String get authEnterEmail => 'እባክዎ ኢሜይልዎን ያስገቡ';

  @override
  String get authEnterValidEmailAddress => 'ትክክለኛ የኢሜይል አድራሻ ያስገቡ';

  @override
  String get authErrEmailInUse =>
      'ይህ ኢሜይል አስቀድሞ ተመዝግቧል። እባክዎ ይግቡ ወይም ሌላ ኢሜይል ይጠቀሙ።';

  @override
  String get authErrRegisterFailed => 'ምዝገባው አልተሳካም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get authErrUnexpected => 'ያልተጠበቀ ስህተት ተከስቷል';

  @override
  String get authRegisterSuccess => 'ምዝገባው ተሳክቷል! እንኳን ደህና መጡ።';

  @override
  String get authCreatingAccount => 'መለያ እየተፈጠረ ነው...';

  @override
  String get authHaveAccountSignIn => 'አስቀድሞ መለያ አለዎት? ግባ';

  @override
  String get roleTourist => 'ተጓዥ';

  @override
  String get roleTouristDesc => 'የቅርስ ቦታዎችን፣ AR እይታዎችን፣ ሆቴሎችን እና ትራንስፖርትን ያስሱ';

  @override
  String get roleProvider => 'የአገልግሎት አቅራቢ';

  @override
  String get roleProviderDesc => 'የሆቴልዎን፣ ምግብ ቤትዎን ወይም የትራንስፖርት ንግድዎን ያስተዳድሩ';

  @override
  String get roleTourGuide => 'የጉዞ አስጎብኚ';

  @override
  String get roleTourGuideDesc => 'ተጓዦችን በባህል እና ቅርስ ቦታዎች ያዝኑ';

  @override
  String get journeyStep => 'ደረጃ 1/3';

  @override
  String get journeyPersonalize => 'ጉዞዎን ያብጁ';

  @override
  String get journeyHowExplore => 'እንዴት ማስራት ይፈልጋሉ?';

  @override
  String get journeyPickMode =>
      'የኢትዮጵያን ለማወቅ ዋናውን ዘዴዎን ይምረጡ። በማንኛውም ጊዜ መቀየር ይችላሉ።';

  @override
  String get journeyGuidedTitle => 'የመመሪያ ጉዞ';

  @override
  String get journeyGuidedSubtitle => 'ከአካባቢ መመሪያ ጋር ያስሱ';

  @override
  String get journeyGuidedDesc =>
      'የኢትዮጵያን ታሪክ፣ ምልክቶች እና የተደበቁ ታሪኮችን የሚያሳዩዎትን የተረጋገጠ የሰው መመሪያ ያግኙ።';

  @override
  String get journeyGuidedBtn => 'ከመመሪያ ጋር ያስሱ';

  @override
  String get journeyArTitle => 'AR ግኝት';

  @override
  String get journeyArSubtitle => 'በተሳበረ እውነት ያስሱ';

  @override
  String get journeyArDesc =>
      'በተግባራዊ AR ሽፋኖች፣ 3D ምስሎች እና በእውነተኛ ጊዜ ቦታዊ መመሪያ በራስዎ ፍጥነት ቦታዎችን ያግኙ።';

  @override
  String get journeyArBtn => 'AR ግኝት ይጀምሩ';

  @override
  String get journeyExploreLater => 'በኋላ ያስሱ';

  @override
  String get dashGoodMorning => 'እንደምን አደርክ';

  @override
  String get dashGoodAfternoon => 'እንደምን አደርክ';

  @override
  String get dashGoodEvening => 'እንደምን አመሸህ';

  @override
  String get dashTagline => 'የቅርስ ጉዞዎ ዛሬ ወዴት ይወስድዎታለሁ?';

  @override
  String get dashSearchHint => 'መልከቶችን፣ መመሪያዎችን፣ ጉዞዎችን ይፈልጉ...';

  @override
  String get dashGuidedSection => 'የእርስዎ የመመሪያ ልምድ';

  @override
  String get dashTourGuides => 'የጉዞ መመሪያዎች';

  @override
  String get dashFindGuide => 'መመሪያዎን ያግኙ';

  @override
  String get dashGuidedTours => 'የመመሪያ ጉዞዎች';

  @override
  String get dashExploreTours => 'ጉዞዎችን ያስሱ';

  @override
  String get dashGuideBookings => 'የመመሪያ ቅደሞች';

  @override
  String get dashYourTourPlans => 'የጉዞ ዕቅዶችዎ';

  @override
  String get dashHotelsStays => 'ሆቴሎች እና መኖሪያዎች';

  @override
  String get dashDiningTransport => 'ምግብ እና ትራንስፖርት';

  @override
  String get dashServiceBookings => 'የአገልግሎት ማያዣዎች';

  @override
  String get dashHotelsPasses => 'ሆቴሎች እና ፓሶች';

  @override
  String get dashMessages => 'መልዕክቶች';

  @override
  String get dashTalkGuide => 'ከመመሪያ ጋር ይነጋገሩ';

  @override
  String get dashRecommendedPlaces => 'የሚመከሩ ቦታዎች';

  @override
  String get dashSwitchAr => 'ወደ AR ግኝት ቀይር';

  @override
  String get dashSwitchGuided => 'ወደ የመመሪያ ጉዞ ቀይር';

  @override
  String get dashChangePref => 'የጉዞ ምርጫን ይቀይሩ';

  @override
  String get dashLightMode => 'ቀላል ሁነታ';

  @override
  String get dashDarkMode => 'ጨለማ ሁነታ';

  @override
  String get dashEmergencySos => '🚨 የአደጋ ጊዜ SOS እርዳታ';

  @override
  String get dashMyServiceReservations => 'የእኔ የአገልግሎት ማያዣዎች';

  @override
  String get dashHotelsDiningTransport => 'ሆቴሎች፣ ምግብ እና ትራንስፖርት';

  @override
  String get dashSignedOut => 'በተሳካ ሁኔታ ውጣችኋል።';

  @override
  String get dashOpenCamera => 'ካሜራ ክፈት';

  @override
  String get dashStartAr => 'AR ልምድ ይጀምሩ';

  @override
  String get dashArStories => 'በእርስዎ ዙሪያ ያሉ ታሪኮችን ያግኙ';

  @override
  String get dashArHeadline => 'ኢትዮጵያን በተለያዩ መንገዶች ያግኙ';

  @override
  String get dashArSub => 'አቁም። አስሱ። አግኝ።';

  @override
  String get dashDiscoverSection => 'ያግኙ';

  @override
  String get dashNearbyAr => 'አቅራቢያዊ AR';

  @override
  String get dashDiscoverNearby => 'አቅራቢያን ያግኙ';

  @override
  String get dashScanMarker => 'ምልክት ይቃኙ';

  @override
  String get dashScanReveal => 'ይቃኙ እና ያግለጥ';

  @override
  String get dashGuidedBadge => 'የተመራ';

  @override
  String get sosHelp => 'የአደጋ ጊዜ SOS እርዳታ';

  @override
  String get sosSubtitle => 'በአንድ ጠቅታ ለአካባቢ የአደጋ ጊዜ ሰራተኞች እና አስተዳዳሪዎች ማንቂያ';

  @override
  String get dashExploreMore => 'ተጨማሪ ያስሱ';

  @override
  String get dashSeeAll => 'ሁሉንም ይመልከቱ';

  @override
  String get tgSearchHint => 'በስም፣ በቋንቋ ወይም በስፔሻሊቲ ይፈልጉ';

  @override
  String get tgEmpty => 'እስካሁን የጉዞ መመሪያዎች አልተገኙም።';

  @override
  String get tgViewProfile => 'መገለጫ ይመልከቱ';

  @override
  String get tgEthiopia => 'ኢትዮጵያ';

  @override
  String get tgGuide => 'መመሪያ';

  @override
  String get tgLoginToMessage => 'ይህን መመሪያ ለመልዕክት ለመላክ እባክዎ ይግቡ።';

  @override
  String get tgLoginToBook => 'መመሪያ ለማስያዝ እባክዎ ይግቡ።';

  @override
  String tgBookTour(String tour) {
    return '$tour ያዝ';
  }

  @override
  String tgCustomTour(String guide) {
    return 'ከ$guide ጋር ብጁ የመመሪያ ጉዞ';
  }

  @override
  String tgHireGuide(String guide) {
    return '$guide ያግኙ';
  }

  @override
  String get tgServiceType => 'የአገልግሎት / የጉዞ አይነት';

  @override
  String get tgTourDate => 'የጉዞ ቀን';

  @override
  String get tgParticipants => 'ተሳታፊዎች';

  @override
  String get tgMeetingNotes => 'የመገናኛ ቦታ / ማስታወሻዎች (አማራጭ)';

  @override
  String tgEstimatedTotal(String amount) {
    return 'የሚገመት ጠቅላላ፦ $amount ETB';
  }

  @override
  String get tgPriceAgree => 'ዋጋ፦ ከመመሪያው ጋር በቀጥታ ይስማሙ';

  @override
  String get tgSendRequest => 'ጥያቄ ላክ';

  @override
  String get tgRequestSent => 'የጉዞ ጥያቄ ተልኳል!';

  @override
  String tgRequestSentBody(String tour, String guide) {
    return 'ስለ \"$tour\" ያለው ጥያቄዎ ለ$guide ተልኳል።\n\nቀጣይ ደረጃ፦ $guide እንዲቀበል እና ክፍያ እንዲጠይቅ ይጠብቁ። ክፍያ ከተከፈለ በኋላ አንድ-ጊዜ QR የጉዞ ፓስዎ ይፈጠራል።';
  }

  @override
  String get tgStayHere => 'እዚህ ቆይ';

  @override
  String tgCouldNotSend(String error) {
    return 'ማስያዝ አልተቻለም፦ $error';
  }

  @override
  String get tgNewGuide => 'አዲስ መመሪያ';

  @override
  String tgYearsExp(int years) {
    return '$years ዓመታት';
  }

  @override
  String tgYearsExpInline(int years) {
    return '$years ዓመት ልምድ';
  }

  @override
  String get tgPerTour => 'በጉዞ';

  @override
  String get tgPerDay => 'በቀን';

  @override
  String get tgPerPerson => 'በሰው';

  @override
  String tgPriceFormat(String amount, String type) {
    return 'ETB $amount / $type';
  }

  @override
  String get tgContactAvailability => 'ለጊዜ ተገኝነት ያነጋግሩ';

  @override
  String get tgNoDays => 'ምንም ቀናት አልተመረጡም';

  @override
  String get tgEveryDay => 'በየቀኑ ይገኛል';

  @override
  String get tgNoneListed => 'ምንም አልተዘረዘረም';

  @override
  String tgPriceDay(String amount) {
    return '$amount ETB / ቀን';
  }

  @override
  String get tgNotAddedBio => 'ይህ መመሪያ እስካሁን ስለራሱ መረጃ አላከለም።';

  @override
  String tgLanguages(String langs) {
    return 'ቋንቋዎች፦ $langs';
  }

  @override
  String tgSpecialties(String specs) {
    return 'ስፔሻሊቲዎች፦ $specs';
  }

  @override
  String tgServices(String services) {
    return 'አገልግሎቶች፦ $services';
  }

  @override
  String tgAvailability(String avail) {
    return 'ጊዜ ተገኝነት፦ $avail';
  }

  @override
  String tgRatingReviews(String rating, int count) {
    return 'ደረጃ $rating ($count ግምገማዎች)';
  }

  @override
  String get tgRequestTour => 'ጉዞ ይጠይቁ';

  @override
  String get tgTourServices => 'የጉዞ አገልግሎቶች';

  @override
  String get tgNoPackages => 'ይህ መመሪያ እስካሁን የተወሰኑ የጉዞ ጥቅሎችን አላዘጋጀም።';

  @override
  String tgCustomHint(String guide) {
    return 'ጉዞዎን ለማቅደም ብጁ የጉዞ ጥያቄ መላክ ወይም በቀጥታ $guideን መልዕክት መላክ ይችላሉ።';
  }

  @override
  String get tgRequestBooking => 'ማስያዝ ይጠይቁ';

  @override
  String get tgYourBookings => 'ከዚህ መመሪያ ጋር ያሉ ማያዣዎችዎ';

  @override
  String get tgStatusAccepted => 'ተረጋግጧል — ክፍያ ተጠይቋል';

  @override
  String get tgStatusPaid => 'ተከፍሏል — QR ፓስ ዝግጁ';

  @override
  String get tgStatusCompleted => 'ተጠናቋል — QR ጊዜው አልፏል';

  @override
  String get tgStatusPending => 'የመመሪያ ማጽደቂያ በመጠባበቅ ላይ';

  @override
  String get tgGuidedTourFallback => 'የመመሪያ ጉዞ';

  @override
  String get tgTourGuideFallback => 'የጉዞ መመሪያ';

  @override
  String tgParticipantsCount(int count) {
    return '$count ተሳታፊዎች';
  }

  @override
  String get tgQrPassHeader => 'የመመሪያ ጉዞ QR ፓስ';

  @override
  String tgPaymentFailed(String error) {
    return 'ክፍያ አልተሳካም፦ $error';
  }

  @override
  String tgChapaIncomplete(String status) {
    return 'የChapa ክፍያ አልተጠናቀቀም ($status)።';
  }

  @override
  String tgPayAmount(String amount) {
    return '$amount ይክፈሉ';
  }

  @override
  String get tgPaymentSuccess => 'ክፍያው ተሳክቷል! አንድ-ጊዜ QR የጉዞ ፓስዎ ዝግጁ ነው።';

  @override
  String tgTourPaymentTitle(String tour) {
    return 'የጉዞ ክፍያ፦ $tour';
  }

  @override
  String tgAttractions(String places) {
    return 'መልከቶች፦ $places';
  }

  @override
  String tgRatingValue(String value) {
    return 'ደረጃ $value';
  }

  @override
  String tgQualifications(String quals) {
    return 'ብቃቶች፦ $quals';
  }

  @override
  String get tgCbeNumber => 'የCBE ቢር ሞባይል ቁጥር';

  @override
  String get tgEnterCbeNumber => 'የCBE ቢር ሞባይል ቁጥርዎን ያስገቡ።';

  @override
  String get tgCardMethod => '💳 ካርድ';

  @override
  String tgTotalDueAmount(String amount) {
    return 'ጠቅላላ መክፈያ፦ $amount';
  }

  @override
  String get chatTitleSupport => 'መልዕክቶች እና ድጋፍ';

  @override
  String get chatTitle => 'መልዕክቶች እና ጥያቄዎች';

  @override
  String get chatLoginRequired => 'ውይይቶችዎን ለማየት እባክዎ ይግቡ።';

  @override
  String get chatContactAdmin => 'አስተዳዳሪ ድጋፍን ያነጋግሩ';

  @override
  String get chatFilterAll => 'ሁሉም መልዕክቶች';

  @override
  String get chatFilterProviders => '🏢 አገልጋዮች';

  @override
  String get chatFilterGuides => '🗺️ የጉዞ መመሪያዎች';

  @override
  String get chatFilterAdmin => '👑 የአስተዳዳሪ ድጋፍ';

  @override
  String get chatSearchHint => 'በስም ወይም በመልዕክት ይፈልጉ...';

  @override
  String get chatEmptyTitle => 'እስካሁን ውይይት የለም';

  @override
  String get chatEmptyBody =>
      'ከአገልጋዮች ጋር ይግለጹ፣ ከጉዞ መመሪያዎች ጋር ይገናኙ፣ ወይም ከአስተዳዳሪ ድጋፍ ዳስክ ጋር ይወያዩ።';

  @override
  String get chatWithAdmin => 'ከአስተዳዳሪ ድጋፍ ጋር ይወያዩ';

  @override
  String chatFailedSend(String error) {
    return 'መላክ አልተቻለም፦ $error';
  }

  @override
  String chatSharedLocation(String coords) {
    return '📍 የተጋራ አካባቢ ($coords)';
  }

  @override
  String get chatNoGps => 'የGPS አካባቢን ማወቅ አልተቻለም።';

  @override
  String chatLocationError(String error) {
    return 'የአካባቢ ስህተት፦ $error';
  }

  @override
  String chatStartWith(String name) {
    return 'ከ$name ጋር ውይይት ይጀምሩ';
  }

  @override
  String get chatGreetingHint => 'ሰላም ይላኩ ወይም ስለ ቁጥር እና መመሪያ ጥያቄዎችን ይጠይቁ።';

  @override
  String get chatOpenMaps => 'በካርታ ይክፈቱ';

  @override
  String get chatQuickHello => 'ሰላም! 👋';

  @override
  String get chatQuickCheckin => 'መግቢያው መቼ ነው? 🏨';

  @override
  String get chatQuickArrived => 'ደርሻለሁ 📍';

  @override
  String get chatQuickConfirm => 'እባክዎ ዝርዝሮችን ያረጋግጡ ✅';

  @override
  String get chatShareLocation => 'የGPS አካባቢን ያጋሩ';

  @override
  String get chatTypeMessage => 'መልዕክት ይተይቡ...';

  @override
  String get chatUser => 'ተጠቃሚ';

  @override
  String chatUnreadCount(int count) {
    return 'መልዕክቶች ($count ያልተነበቡ)';
  }

  @override
  String get rrLoginRequired => 'ደረጃ እና ግምገማ ለማስገባት እባክዎ ይግቡ።';

  @override
  String get rrUpdateRating => 'ደረጃዎን ያዘምኑ';

  @override
  String rrRateTarget(String target) {
    return '$targetን ይገምግሙ';
  }

  @override
  String rrStarsDesc(int stars, String desc) {
    return '$stars / 5 — $desc';
  }

  @override
  String get rrShareExperience => 'ልምድዎን ያጋሩ';

  @override
  String rrHint(String name) {
    return 'ስለ $name ምን አዝነዋል?';
  }

  @override
  String get rrTraveler => 'ተጓዥ';

  @override
  String rrSubmitFailed(String error) {
    return 'ግምገማ መላክ አልተቻለም፦ $error';
  }

  @override
  String get rrUpdateReview => 'ግምገማ ያዘምኑ';

  @override
  String get rrSubmitReview => 'ግምገማ ያስገቡ';

  @override
  String rrThanks(String name) {
    return 'አመሰግናለን! ስለ $name ያስገቡት ደረጃ ተቀምጧል።';
  }

  @override
  String get rrTitle => 'ደረጃዎች እና ግምገማዎች';

  @override
  String get rrEditRating => 'ደረጃ ያርም';

  @override
  String get rrNoReviews => 'እስካሁን ግምገማ የለም';

  @override
  String rrReviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ግምገማዎች',
      one: '1 ግምገማ',
    );
    return '$_temp0';
  }

  @override
  String rrFirstReview(String name) {
    return 'ለ$name ደረጃ እና ግምገማ ያጋሩ የመጀመሪያው ተጓዥ ይሁኑ።';
  }

  @override
  String get rrVerified => 'ተረጋግጧል';

  @override
  String get rrDeleteTooltip => 'ግምገማ ሰርዝ';

  @override
  String get rrDeleted => 'ግምገማዎ ተሰርዟል።';

  @override
  String get rrDescPoor => 'ደካማ';

  @override
  String get rrDescFair => 'መካከለኛ';

  @override
  String get rrDescGood => 'ጥሩ';

  @override
  String get rrDescVeryGood => 'በጣም ጥሩ';

  @override
  String get rrDescExcellent => 'ልዩ';

  @override
  String get rrTargetService => 'አገልግሎት';

  @override
  String get rrTargetLandmark => 'መልከት';

  @override
  String notifUnreadCount(int count) {
    return 'ማሳወቂያዎች ($count ያልተነበቡ)';
  }

  @override
  String get ldInfoGallery => 'የመልከት መረጃ እና የቦታ ስዕሎች';

  @override
  String get ldAudioGuide => 'የድምጽ መመሪያ እና የቦታ መመሪያ';

  @override
  String get ldRouteMap => 'መንገድ እና ካርታ ይመልከቱ';

  @override
  String get ldRouteAr => 'መንገድ እና የAR ጉዞ ይመልከቱ';

  @override
  String get ldNearbyMap => 'አቅራቢ አገልግሎቶች እና የካርታ መመሪያ';

  @override
  String get ldNearbyAr => 'አቅራቢ አገልግሎቶች እና የAR መመሪያ';

  @override
  String get ldEntranceFee => 'የመግቢያ ክፍያ፦';

  @override
  String get ldFreeEntry => 'ነፃ መግቢያ';

  @override
  String get ldFreeEntryLabel => 'ነፃ መግቢያ';

  @override
  String ldFeeAmount(String amount) {
    return '$amount ብር';
  }

  @override
  String ldPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ፎቶዎች',
      one: '1 ፎቶ',
    );
    return '$_temp0';
  }

  @override
  String get ldVideoChip => 'ቪዲዮ';

  @override
  String get ld3dChip => '3D ሞዴል';

  @override
  String get ldHistoryChip => 'ታሪክ';

  @override
  String get ldAbout => 'ስለዚህ ቦታ';

  @override
  String get ldHistoryStory => 'የመልከቱ ታሪክ';

  @override
  String get ldExperience => 'ይህን ቦታ ይመልከቱ';

  @override
  String get ldExplore3dReal => 'እውነተኛ 3D እይታ ያስሱ (KIRI Engine)';

  @override
  String get ldExplore3d => '3D እይታ ያስሱ (KIRI Engine)';

  @override
  String get attSelectTrip => 'ጉዞ ይምረጡ';

  @override
  String get attNoTrips => 'እስካሁን ጉዞ የለም። ለመጀመሪያ አንዱን ይፍጠሩ።';

  @override
  String attAdded(String name) {
    return '$name ወደ ጉዞ ታክሏል';
  }

  @override
  String get favLoginRequired => 'የተወዳጅ ቦታዎችን ለማስቀመጥ ይግቡ';

  @override
  String get favAdded => 'ወደ ተወዳጆች ታክሏል ❤️';

  @override
  String get favRemoved => 'ከተወዳጆች ተወግዷል';

  @override
  String get favSaved => 'ተቀምጧል';

  @override
  String get favSave => 'አስቀምጥ';

  @override
  String get catHistory => 'ታሪክ';

  @override
  String get catNature => 'ተፈጥሮ';

  @override
  String get catCulture => 'ባህል';

  @override
  String get catMuseum => 'ሙዚየም';

  @override
  String get catReligious => 'ሃይማኖታዊ';

  @override
  String get catAdventure => 'ድስት';

  @override
  String get catFood => 'ምግብ';

  @override
  String get catTourGuides => 'የጉዞ መመሪያዎች';

  @override
  String get catGuidedTours => 'የተመራ ጉዞዎች';

  @override
  String get catAr => 'የAR ልምዶች';

  @override
  String get catNearbyAr => 'አቅራቢ AR';

  @override
  String get exTabInfo => 'የመልከት መረጃ';

  @override
  String get exTabAudio => 'የድምጽ መመሪያ';

  @override
  String get exTabAr => 'የAR ልምድ';

  @override
  String get exTabGallery => 'የቦታ ስዕል ማውጫ';

  @override
  String get exTabNearby => 'አቅራቢ አገልግሎቶች';

  @override
  String exHistoryOf(String name) {
    return 'የ$name ታሪክ';
  }

  @override
  String get exVerifiedAdmin => 'በቦታ አስተዳዳሪ ተረጋግጧል';

  @override
  String get exWelcomeOverview => 'እንኳን ደህና መጡ እና አጠቃላይ እይታ';

  @override
  String get exPlanVisit => 'ጉብኝትዎን ያቅዱ';

  @override
  String get exPracticalInfo => 'ተግባራዊ መረጃ';

  @override
  String get exScanMarker => 'የታሪካዊ ምልክት / ሰሌዳ ይቃኙ';

  @override
  String get exScanMarkerSub =>
      'የምልክት፣ የተቀመጠ ጽሑፍ፣ የበር ወይም የሀውልያ ዝርዝርን ፎቶ ይውሰዱ ለመለየት እና ማብራሪያ ለመስማት።';

  @override
  String get exScanCamera => 'በካሜራ ይቃኙ';

  @override
  String get exChoosePhoto => 'የሰሌዳ / ሀውልያ ፎቶ ይምረጡ';

  @override
  String get exLoginToPost => 'ፎቶዎችን በቦታ ስዕል ማውጫ ለመለጠፍ እባክዎ ይግቡ።';

  @override
  String get exCameraUnavailable =>
      'ካሜራ በዚህ መሣሪያ አይገኝም። በምትኩ የፎቶ ማውጫዎን እየከፈትኩ ነው።';

  @override
  String exPickFailed(String error) {
    return 'ፎቶ መምረጥ አልተቻለም፦ $error';
  }

  @override
  String get exGalleryAccess => 'የፎቶ ማውጫን መድረስ አልተቻለም።';

  @override
  String exPostPhotoTitle(String name) {
    return 'ፎቶን ወደ $name ይለጥፉ';
  }

  @override
  String exPostPhotoTo(Object name) {
    return 'ፎቶዎን በ$name ያስገቡ';
  }

  @override
  String get exCaptionLabel => 'መግለጫ ወይም ያስታውሳል (አማራጭ)';

  @override
  String get exCaptionHint => 'ለምሳሌ፦ ከግቢው የፀሐይ ስወላጅ እይታ';

  @override
  String get exPostPhoto => 'ፎቶ ይለጥፉ';

  @override
  String exDefaultCaption(String name) {
    return '$nameን ጎብኝቷል';
  }

  @override
  String exPhotoPosted(String name) {
    return 'ፎቶው ወደ $name ስዕል ማውጫ ተለጥፏል!';
  }

  @override
  String exPhotoSavedLocal(String name) {
    return 'ፎቶው በዚህ መሣሪያ ላይ ወደ $name ስዕል ማውጫ ተቀምጧል!';
  }

  @override
  String exUploadFailed(String error) {
    return 'ፎቶ መስቀል አልተቻለም፦ $error';
  }

  @override
  String get exListen => 'ያዳምጡ';

  @override
  String get exEraType => 'ዘመን / አይነት';

  @override
  String get exEntryFee => 'የመግቢያ ክፍያ';

  @override
  String get exRating => 'ደረጃ';

  @override
  String exNearbyCount(int count) {
    return 'አቅራቢ ሆቴሎች፣ ምግብ ቤቶች እና ትራንስፖርት ($count)';
  }

  @override
  String get exNearbySubAr => 'እዚህ አቅራቢ አገልግሎቶችን ደረጃ ደረጃ በAR መመሪያ ይመልከቱ።';

  @override
  String get exNearbySubMap =>
      'እዚህ አቅራቢ ሆቴሎችን፣ ምግብ ቤቶችን እና ትራንስፖርትን በካርታ መንገድ ይመልከቱ።';

  @override
  String get exHighlights => 'ቁልፍ ነጥቦች እና የቦታ ዝርዝሮች';

  @override
  String get exInfoHeader => 'የመልከት መረጃ';

  @override
  String get exRealTimeAudio => 'በቀጥታ የድምጽ መመሪያ';

  @override
  String get exPlaying => 'በመጫወት ላይ';

  @override
  String get exPaused => 'ቆሟል';

  @override
  String get exReady => 'ዝግጁ';

  @override
  String get exPause => 'አቁም';

  @override
  String get exResume => 'ቀጥል';

  @override
  String get exPlayNarration => 'መመሪያ ያጫውቱ';

  @override
  String get exUnmute => 'ድምጽ ክፈት';

  @override
  String get exMute => 'ድምጽ ዝጋ';

  @override
  String get exFullTranscript => 'ሙሉ የድምጽ ቅጂ';

  @override
  String get exKeyHighlights => 'ዋና የቦታ ልዩ ነጥቦች';

  @override
  String get exGuidedTour => 'የታሪክ መመሪያ ጉዞ';

  @override
  String get exPlayAll => 'ሁሉንም ያጫውቱ';

  @override
  String get exChaptersHint => 'የሚታዩ ምዕራፎች — ታሪካቸውን ለመስማት ማንኛውንም ምዕራፍ ይንኩ።';

  @override
  String get exRestart => 'እንደገና ጀምር';

  @override
  String get exAiVideo => 'የAI ታሪክ ቪዲዮ';

  @override
  String get exAiVideoSub => 'የኮምፒውተር የሰርቶ የቲኒማ እይታ የዚህ ቦታ';

  @override
  String get exAiVisualizing => 'AI ታሪኩን በሚያስል ላይ ነው… (ጥቂት ደቂቃዎች ሊወስድ ይችላል)';

  @override
  String get exWatchAiVideo => 'የAI ታሪክ ቪዲዮ ይመልከቱ';

  @override
  String get exGenerateAiVideo => 'የAI ታሪክ ቪዲዮ ይፍጠሩ';

  @override
  String get exAiWebUnsupported =>
      'የAI ታሪክ ቪዲዮዎች በAndroid/iOS መተግበሪያ ይገኛሉ (በድር ላይ አይደገፉም)።';

  @override
  String get exMarkerExplanation => 'የተቃኘ ምልክት / ሰሌዳ ማብራሪያ';

  @override
  String get exScan => 'በመቃኘት ላይ...';

  @override
  String get exMarker => 'ምልክት';

  @override
  String get exView3d => '3D እይታ';

  @override
  String get exArLens => 'የAR ሌንስ';

  @override
  String get exGalleryHint =>
      'እዚህ የተነሱ ፎቶዎች በዚህ መልከት ህዝባዊ ስዕል ማውጫ ውስጥ በቀጥታ ይጋራሉ።';

  @override
  String get exUploading => 'በመስቀል ላይ...';

  @override
  String get exTakePostPhoto => 'ፎቶ ውሰድ እና ያስገባ';

  @override
  String get exGallery => 'ስዕል ማውጫ';

  @override
  String get exDeletePhoto => 'ፎቶ ሰርዝ';

  @override
  String exVisitorPhoto(String name) {
    return 'የጎብኚ ፎቶ • $name';
  }

  @override
  String exGalleryLoadError(String error) {
    return 'የማህበረሰብ ስዕል ማውጫ መጫን አልተቻለም ($error)። ለመሞከር ይጎትቱ ወይም እንደገና ይክፈቱ።';
  }

  @override
  String get exFirstPhoto => 'ፎቶ ለማጋራት የመጀመሪያው ይሁኑ!';

  @override
  String exFirstPhotoHint(String name) {
    return 'ሲጎበኙ $name ከላይ \"ፎቶ ውሰድ እና ያስገባ\" የሚለውን ይንኩ።';
  }

  @override
  String get exJustNow => 'አሁን ብቻ';

  @override
  String get exFilterAllNearby => 'ሁሉም አቅራቢ';

  @override
  String get exFilterDining => 'ምግብ ቤት';

  @override
  String get exFilterTransport => 'ትራንስፖርት';

  @override
  String exServicesWithin(int count, int km, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name አቅራቢ $km ኪሜ ውስጥ $count አገልግሎቶች',
      one: '$name አቅራቢ $km ኪሜ ውስጥ 1 አገልግሎት',
    );
    return '$_temp0';
  }

  @override
  String exNoServices(int km, String name) {
    return '$name አቅራቢ $km ኪሜ ውስጥ ምንም የተረጋገጡ አገልግሎቶች አልተመዘገቡም።';
  }

  @override
  String exNoFilterServices(String filter, int km, String name) {
    return '$name አቅራቢ $km ኪሜ ውስጥ ምንም አቅራቢ $filter አገልግሎቶች አልተገኙም።';
  }

  @override
  String get exExpand50 => 'ፍለጋውን ወደ 50 ኪሜ ያስፋፉ';

  @override
  String exMetersFrom(int m) {
    return 'ከቦታው $m ሜትር';
  }

  @override
  String exKmFrom(String km) {
    return 'ከቦታው $km ኪሜ';
  }

  @override
  String get exGuideMeThere => 'እዚያ ይመሩኝ';

  @override
  String get exViewBook => 'ይመልከቱ እና ያስይዙ';

  @override
  String get exMetaCategory => 'ምድብ';

  @override
  String get exMetaStyle => 'ዘይቤ';

  @override
  String get exMetaSignificance => 'አስፈላጊነት';

  @override
  String get exMetaEnvironment => 'አካባቢ';

  @override
  String get exMetaGps => 'የGPS ኮርዲኔቶች';

  @override
  String get exMetaPreservation => 'ጥበቃ';

  @override
  String get rpStartingPoint => 'የመነሻ ነጥብ';

  @override
  String rpDepartureGps(String city) {
    return 'መነሻ ($city)';
  }

  @override
  String rpDepartureNamed(String name) {
    return 'መነሻ፦ $name';
  }

  @override
  String rpDepartureUpdated(String name) {
    return 'መነሻው ወደ $name ተዘምኗል!';
  }

  @override
  String get rpGpsFail => 'የGPS አካባቢን መለየት አልተቻለም። እባክዎ ፈቃዶችን ያረጋግጡ።';

  @override
  String get rpChooseDeparture => 'የመነሻ ነጥብ ይምረጡ';

  @override
  String get rpChooseDepartureSub =>
      'የቀጥታ GPS ይምረጡ፣ ማንኛውንም ከተማ ይምረጡ፣ ወይም በካርታ ይምረጡ';

  @override
  String rpDeviceLocation(String name) {
    return 'የመሣሪያ አካባቢ በ$name';
  }

  @override
  String get rpTapMapPoint => 'በካርታው ላይ ማንኛውንም መንገድ፣ ከተማ ወይም አካባቢ ይንኩ';

  @override
  String get rpExploreCities => 'ከኢትዮጵያ ከተሞች ያስሱ፦';

  @override
  String get rpSwapped => 'የመነሻ ነጥብ እና መድረሻ ተቀይረዋል!';

  @override
  String get rpHistoricalStop => 'የታሪካዊ አቆም እና ፓቪሊዮን';

  @override
  String get rpScenicEntrance => 'አስደናቂ የሥነ መንግሥት ግቢያ';

  @override
  String rpRouteCompleted(String name) {
    return 'የመንገድ እይታው ለ$name ተጠናቋል!';
  }

  @override
  String rpPreviewCompleted(String name) {
    return 'እይታው ለ$name ተጠናቋል።';
  }

  @override
  String rpMeetingPoint(String name) {
    return '📍 የመገናኛ ነጥብ፦ የ$name በር';
  }

  @override
  String get rpStandardNav => '🧭 መደበኛ የካርታ መምሪያ';

  @override
  String get rpPreviewTitle => 'ጉዞዎን ይመልከቱ';

  @override
  String get rpMoodful => 'ስሜታዊ';

  @override
  String get rpDay => 'ቀን';

  @override
  String get rpRefreshRoute => 'መንገዱን አድስ';

  @override
  String get rpCalculating => 'ትክክለኛውን መንገድ በማሰላት ላይ...';

  @override
  String get rpReady => 'የመንገድ እይታ ዝግጁ ነው';

  @override
  String get rpInfo => 'መረጃ';

  @override
  String get rpArDiscovery => 'የAR ግምገማ';

  @override
  String get rpCalculatingGeo => 'የመንገድ ጂኦሜትሪ እና ርቀት በማሰላት ላይ...';

  @override
  String get rpStartingPointLabel => 'የመነሻ ነጥብ';

  @override
  String get rpLiveGps => 'የቀጥታ GPS';

  @override
  String get rpResetGps => 'ወደ የቀጥታ GPS መልስ';

  @override
  String get rpSwapDirection => 'አቅጣጫ ለውጥ';

  @override
  String get rpDestination => 'መድረሻ';

  @override
  String get rpCalculatingRoute => 'መንገዱን በማሰላት ላይ...';

  @override
  String get rpTransportMode => 'የትራንስፖርት ሁነታ';

  @override
  String get rpDrive => '🚗 መኪና';

  @override
  String get rpWalk => '🚶 እግር';

  @override
  String get rpRouteAnimation => 'የመንገድ እይታ ማንቂያ';

  @override
  String get rpRouteAnimationSub => 'ከመጀመርዎ በፊት ጉዞው እንዴት እንደሚመስል ይመልከቱ።';

  @override
  String get rpPreview => 'እይታ';

  @override
  String get rpItinerary => 'የታገዘ ጉዞ መርሐግብሮች';

  @override
  String rpSteps(int count) {
    return 'የተራ በተራ ደረጃዎች ($count)';
  }

  @override
  String get rpStartAr => 'የAR ጉዞ ጀምር';

  @override
  String get rpFollowMap => 'መደበኛውን የካርታ መንገድ ይከተሉ';

  @override
  String get rpPauseMap => 'የካርታ መንገዱን አቁም';

  @override
  String rpCustomPin(String name) {
    return 'ብጁ የካርታ ፒን ($name)';
  }

  @override
  String rpGuideMeetingPoint(String name) {
    return 'የመመሪያ መገናኛ ቦታ ($name)';
  }

  @override
  String get rpItineraryTitle => 'የመመሪያ ጉዞ እቅድ';

  @override
  String get rpCertifiedGuide => '👥 የተረጋገጠ የአካባቢ መመሪያ ተመድቧል';

  @override
  String get rpMeetingConfirmed => 'የመገናኛ ዝርዝሮች ከመመሪያዎ ጋር ተረጋግጠዋል!';

  @override
  String get rpConfirmMeeting => 'የመመሪያ መገናኛ አረጋግጥ';

  @override
  String get rpChange => 'ቀይር';

  @override
  String get rpGuidedTour => 'የመመሪያ ጉዞ';

  @override
  String get rpStandardRoute => 'መደበኛ የካርታ መንገድ';

  @override
  String get rpOsm => 'OpenStreetMap አውታረ መረብ';

  @override
  String get rpPause => 'አቁም';

  @override
  String get rpResume => 'ቀጥል';

  @override
  String get rpRestart => 'እንደገና ጀምር';

  @override
  String get rpTtSub => 'የመንገድ መመሪያዎች እና የኔቪጌሽን መመሪያ';

  @override
  String rpTouristStart(String name) {
    return 'የቱሪስት መነሻ ቦታ ($name)';
  }

  @override
  String rpDestLabel(String name) {
    return 'መድረሻ: $name';
  }

  @override
  String get rpBookGuided => 'የመመሪያ ጉዞ ያስያዙ / ይጀምሩ';

  @override
  String get rpFindGuide => 'የአካባቢ መመሪያ ይፈልጉ';

  @override
  String get rpTapMapTitle => 'በካርታ ላይ ብጁ ነጥብ ይምረጡ';

  @override
  String h3Welcome(String name) {
    return 'እንኳን ደህና መጡ፣ $name።';
  }

  @override
  String get h3PasteHint =>
      'በKIRI Engine የተፈጠረውን የ3D ማጋራት URL፣ <iframe> ኮድ ወይም የተወጣ .glb/.gltf URL ይለጥፉ።';

  @override
  String get h3InvalidUrl =>
      'ትክክለኛ የKIRI Engine ወይም .glb URL ያስገቡ (የማሳያ ሊንኮች አይፈቀዱም)።';

  @override
  String get h3View3d => '3D ይመልከቱ';

  @override
  String get h3StopVoice => 'የድምጽ መመሪያ አቁም';

  @override
  String get h3ListenStory => 'የቦታውን ታሪክ ያዳምጡ';

  @override
  String get h3EthiopianHeritage => 'የኢትዮጵያ ቅርስ';

  @override
  String get h3DescFallback => 'ይህን የቅርስ መልከት በእውነተኛ 3D ያስሱ።';

  @override
  String get h3ViewerName => 'EthioAR 3D የቅርስ እይታ';

  @override
  String get h3PeriodKiri => 'የKIRI Engine 3D መዝገብ';

  @override
  String get h3DescKiri =>
      'የKIRI Engine 3D መዝገብ ያለውን መልከት ይምረጡ ወይም ማንኛውንም KIRI Engine ማጋራት ሊንክ ይለጥፉ ቦታውን በተግባራዊ 3D ለመመልከት።';

  @override
  String get h3StyleKiri => 'የፎቶግራምሜትሪ 3D';

  @override
  String get h3SignificanceKiri => 'በKIRI Engine እውነተኛ 3D መዝገብ';

  @override
  String get h3SelectHint =>
      'መልከት ይምረጡ ወይም የKIRI Engine 3D አገናኝ ይለጥፉ እውነተኛውን 3D መዝገብ ለማየት።';

  @override
  String get h3LoadLink => 'የKIRI Engine 3D አገናኝ ጫን';

  @override
  String get h3DirectModel => 'ቀጥተኛ .GLB/.GLTF 3D ሞዴል URL ዝግጁ ነው';

  @override
  String get h3KiriLinkReady => 'የKIRI Engine 3D ማጋራት አገናኝ ዝግጁ ነው';

  @override
  String get h3ViewerLinkReady => 'ተግባራዊ 3D እይታ አገናኝ ዝግጁ ነው';

  @override
  String get h3PasteFirst => 'መጀመሪያ የKIRI Engine አገናኝ ይለጥፉ።';

  @override
  String get h3LinkSaved => 'የKIRI Engine 3D አገናኝ ወደ መልከቱ ተቀምጧል።';

  @override
  String h3SaveFailed(String error) {
    return 'ማስቀመጥ አልተቻለም፦ $error';
  }

  @override
  String get h3SaveToSite => 'ወደ ቦታው አስቀምጥ';

  @override
  String get h3Real3dView => 'የKIRI Engine እውነተኛ 3D እይታ';

  @override
  String get h3PasteChange => 'የKIRI Engine 3D አገናኝ ይለጥፉ / ይቀይሩ';

  @override
  String get h3OpenBrowser => '3D አገናኙን በአሳሽ ይክፈቱ';

  @override
  String get h3OpenAr => 'የAR ካሜራ ይክፈቱ';

  @override
  String get h3NoKiri => 'የKIRI አገናኝ የለም';

  @override
  String get h3ModelGlb => '3D ሞዴል (.GLB)';

  @override
  String get h3KiriEngine => 'የKIRI ENGINE 3D';

  @override
  String get h3Web3d => 'የድር 3D እይታ';

  @override
  String get h3SetLink => 'አገናኝ አዘጋጅ';

  @override
  String get k3dLoadFail => 'ከKIRI Engine ሊንክ የ3D ክንውን መጫን አልተቻለም።';

  @override
  String get k3dLoadingKiri => 'እውነተኛ የ3D ቅጥ ከKIRI Engine በመጫን ላይ...';

  @override
  String get k3dLoadingModel => 'የ3D ሞዴል በመጫን ላይ...';

  @override
  String get k3dInvalidLink => 'ልክ ያልሆነ የKIRI Engine 3D ሊንክ';

  @override
  String get k3dNoLink => 'እስካሁን የKIRI Engine 3D ቅጥ አልተያያዘም';

  @override
  String k3dInvalidBody(String url) {
    return 'የተያያዘው ሊንክ (\"$url\") ትክክለኛ የድር ወይም .glb URL አይደለም። KIRI Engine የማጋራት ሊንክዎን ወይም .glb URL ይለጥፉ።';
  }

  @override
  String get k3dEmptyBody =>
      'ይህን ቦታ በKIRI Engine ይውሰዱ፣ የ3D ማጋራት ሊንኩን (ወይም .glb URL) ይቅዱ እና እውነተኛውን የ3D ሞዴል ለማየት እዚህ ያያይዙ።';

  @override
  String get k3dAttach => 'የKIRI Engine 3D ሊንክ ያያይዙ';

  @override
  String get k3dLoadFailTitle => 'የKIRI Engine 3D እይታ መጫን አልተቻለም';

  @override
  String get k3dOpenBrowser => 'በአሳሽ ውስጥ ክፈት';

  @override
  String get k3dGlbLinked => 'ቀጥተኛ .GLB/.GLTF 3D ሞዴል ተያይዟል';

  @override
  String get k3dKiriLinked => 'የKIRI Engine 3D እይታ ተያይዟል';
}
