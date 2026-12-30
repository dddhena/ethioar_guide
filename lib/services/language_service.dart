import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the user's chosen app language (English or Amharic) and persists
/// it across restarts, following the same pattern as ThemeService.
///
/// First launch: if the phone's language is Amharic, the app starts in
/// Amharic; otherwise it starts in English. The user can change this at
/// any time from the welcome screen or the profile page.
class LanguageService extends ChangeNotifier {
  static final LanguageService _instance = LanguageService._internal();
  static const String _languageKey = 'app_language';

  static const Locale english = Locale('en');
  static const Locale amharic = Locale('am');
  static const List<Locale> supportedLocales = [english, amharic];

  factory LanguageService() {
    return _instance;
  }

  LanguageService._internal();

  Locale _locale = english;
  bool _initialized = false;

  Locale get locale => _locale;
  bool get isAmharic => _locale.languageCode == 'am';

  Future<void> initialize() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_languageKey);
    if (saved != null) {
      _locale = _supportedOrEnglish(saved);
    } else if (ui.PlatformDispatcher.instance.locale.languageCode == 'am') {
      _locale = amharic;
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    final next = _supportedOrEnglish(locale.languageCode);
    if (next == _locale && _initialized) return;
    _locale = next;
    _initialized = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, next.languageCode);
  }

  Locale _supportedOrEnglish(String languageCode) {
    return languageCode == 'am' ? amharic : english;
  }

  /// Test-only: forget the loaded state so the next [initialize] re-reads
  /// SharedPreferences.
  @visibleForTesting
  void resetForTesting() {
    _locale = english;
    _initialized = false;
  }
}
