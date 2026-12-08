import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ethioar_guide/config/api_config.dart';

void main() {
  group('Cross-device ApiConfig cloud sync', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      ApiConfig.resetForTest();
    });

    test('config set on Phone A exports to Cloud and works immediately + offline after restart on Phone B', () async {
      // Simulate Phone A configuring AI & gateway settings
      ApiConfig.customApiKey = 'AIzaSyPhoneASecretKey123';
      ApiConfig.selectedGeminiModel = 'gemini-2.5-flash';
      ApiConfig.setDarajaConfig(
        consumerKey: 'daraja-key-a',
        consumerSecret: 'daraja-secret-a',
        shortCode: '174379',
        isSandbox: false,
      );
      final cloudDocument = ApiConfig.toCloudMap();
      expect(cloudDocument['geminiApiKey'], 'AIzaSyPhoneASecretKey123');
      expect(cloudDocument['selectedGeminiModel'], 'gemini-2.5-flash');

      // Simulate Phone B fresh install (empty SharedPreferences, reset memory)
      SharedPreferences.setMockInitialValues({});
      ApiConfig.resetForTest();
      expect(ApiConfig.hasGeminiKey, isFalse);

      // Phone B receives Cloud Firestore `app_config/runtime_settings` payload
      ApiConfig.applyRemoteMap(cloudDocument);
      await Future<void>.delayed(Duration.zero);

      expect(ApiConfig.hasGeminiKey, isTrue);
      expect(ApiConfig.geminiApiKey, 'AIzaSyPhoneASecretKey123');
      expect(ApiConfig.selectedGeminiModel, 'gemini-2.5-flash');
      expect(ApiConfig.darajaConsumerKey, 'daraja-key-a');
      expect(ApiConfig.isDarajaSandbox, isFalse);

      // Simulate Phone B closing and reopening offline (re-reads SharedPreferences)
      ApiConfig.resetForTest();
      expect(ApiConfig.hasGeminiKey, isFalse);
      await ApiConfig.initialize();

      expect(ApiConfig.hasGeminiKey, isTrue);
      expect(ApiConfig.geminiApiKey, 'AIzaSyPhoneASecretKey123');
      expect(ApiConfig.selectedGeminiModel, 'gemini-2.5-flash');
    });

    test('partial remote update preserves existing configured Gemini key', () {
      ApiConfig.customApiKey = 'AIzaSyExistingKey999';
      ApiConfig.applyRemoteMap({
        'geminiApiKey': '',
        'osmUserAgent': 'com.ethioar.guide',
      }, persistLocally: false);

      expect(ApiConfig.geminiApiKey, 'AIzaSyExistingKey999');
      expect(ApiConfig.osmUserAgent, 'com.ethioar.guide');
    });
  });
}
