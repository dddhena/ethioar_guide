// Generated from the ARB files in lib/l10n. Regenerate with:
//   flutter gen-l10n
// Do not edit the app_localizations*.dart files by hand; edit the
// .arb files instead and regenerate.

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_localizations_am.dart';
import 'app_localizations_en.dart';

abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = locale;

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('am'),
  ];

  String get appTitle;
  String get commonCancel;
  String get commonSave;
  String get commonDelete;
  String get commonRetry;
  String get commonClose;
  String get commonContinue;
  String get commonBack;
  String get commonSearch;
  String get commonLoading;
  String get commonYes;
  String get commonNo;
  String get commonOk;
  String get commonError;
  String get navHome;
  String get navAr;
  String get navExplore;
  String get navAiGuide;
  String get navProfile;
  String get navTrips;
  String get languageTitle;
  String get languageChoose;
  String get welcomeHeritageGuide;
  String get welcomeSwitchToLight;
  String get welcomeSwitchToDark;
  String get welcomeAbout;
  String welcomeBack(String name);
  String get welcomeTraveler;
  String get welcomeActiveSession;
  String get welcomeLogOut;
  String get profileTitle;
  String get profileMyProfile;
  String get profileNotLoggedIn;
  String get profileGoToLogin;
  String get profileEdit;
  String get profilePersonalInfo;
  String get profileAccountSecurity;
  String get profileSignOut;
  String get profileSignOutConfirm;
  String get profileLanguageSubtitle;
  String get landmarksTitle;
  String get favoritesTitle;
  String get nearbyServices;
  String get bookNow;
  String get myBookings;
  String get guideTitle;
  String get settingsTitle;
  String get emergencyHelp;
  String get audioNarration;
  String get authSignIn;
  String get authCreateAccount;
  String get authEmail;
  String get authPassword;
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
      <String>['en', 'am'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  switch (locale.languageCode) {
    case 'am':
      return AppLocalizationsAm();
    case 'en':
      return AppLocalizationsEn();
  }
  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale".',
  );
}
