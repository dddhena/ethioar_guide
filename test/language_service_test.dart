import 'package:ethioar_guide/services/language_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    LanguageService().resetForTesting();
  });

  test('defaults to English when nothing is saved', () async {
    SharedPreferences.setMockInitialValues({});
    await LanguageService().initialize();
    expect(LanguageService().locale, const Locale('en'));
    expect(LanguageService().isAmharic, isFalse);
  });

  test('restores saved Amharic choice', () async {
    SharedPreferences.setMockInitialValues({'app_language': 'am'});
    await LanguageService().initialize();
    expect(LanguageService().locale, const Locale('am'));
    expect(LanguageService().isAmharic, isTrue);
  });

  test('setLocale persists the choice', () async {
    SharedPreferences.setMockInitialValues({});
    await LanguageService().initialize();
    await LanguageService().setLocale(const Locale('am'));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_language'), 'am');
    expect(LanguageService().locale, const Locale('am'));
  });

  test('unsupported language falls back to English', () async {
    SharedPreferences.setMockInitialValues({'app_language': 'fr'});
    await LanguageService().initialize();
    expect(LanguageService().locale, const Locale('en'));
  });
}
