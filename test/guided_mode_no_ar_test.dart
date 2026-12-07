import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ethioar_guide/pages/landmark_detail_page.dart';
import 'package:ethioar_guide/pages/navigation/route_preview_page.dart';
import 'package:ethioar_guide/services/journey_preference_service.dart';
import 'package:ethioar_guide/widgets/explore_categories.dart';

void main() {
  group('Human Guide mode omits AR features', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await JourneyPreferenceService.instance.clear();
    });

    test('JourneyPreferenceService distinguishes guided and AR modes cleanly', () async {
      await JourneyPreferenceService.instance.setMode(JourneyMode.guided);
      expect(JourneyPreferenceService.instance.isGuidedMode, isTrue);
      expect(JourneyPreferenceService.instance.isArMode, isFalse);

      await JourneyPreferenceService.instance.setMode(JourneyMode.ar);
      expect(JourneyPreferenceService.instance.isGuidedMode, isFalse);
      expect(JourneyPreferenceService.instance.isArMode, isTrue);
    });

    test('LandmarkDetailPage disables AR routes, labels, and 3D AR in Human Guide mode', () {
      final guidedConfig = LandmarkDetailPage.configFor(isGuidedMode: true);
      expect(guidedConfig.showArFeatures, isFalse);
      expect(guidedConfig.routeContextMode, JourneyContext.guidedJourney);
      expect(guidedConfig.showExplore3dArButton, isFalse);
      expect(guidedConfig.showBookLocalGuideButton, isTrue);
      final arWord = RegExp(r'\bAR\b', caseSensitive: false);
      expect(arWord.hasMatch(guidedConfig.routeButtonLabel), isFalse);
      expect(arWord.hasMatch(guidedConfig.nearbyServicesButtonLabel), isFalse);

      final arConfig = LandmarkDetailPage.configFor(isGuidedMode: false);
      expect(arConfig.showArFeatures, isTrue);
      expect(arConfig.routeContextMode, JourneyContext.arDiscovery);
      expect(arConfig.showExplore3dArButton, isTrue);
      expect(arConfig.showBookLocalGuideButton, isFalse);
      expect(arConfig.routeButtonLabel, contains('AR Journey'));
    });

    test('ExploreCategories.guidedExtras contains zero AR categories', () {
      final arWord = RegExp(r'\bAR\b', caseSensitive: false);
      for (final cat in ExploreCategories.guidedExtras) {
        expect(cat.id.toLowerCase(), isNot(equals('ar')));
        expect(arWord.hasMatch(cat.label), isFalse);
      }
    });
  });
}
