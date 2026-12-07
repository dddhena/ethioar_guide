import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ethioar_guide/models/landmark.dart';
import 'package:ethioar_guide/services/audio_narration_service.dart';
import 'package:ethioar_guide/services/journey_preference_service.dart';
import 'package:ethioar_guide/services/landmark_narration_builder.dart';
import 'package:ethioar_guide/services/session_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Standalone session & preference persistence', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await JourneyPreferenceService.instance.clear();
    });

    test('persists JourneyMode across cold initialization until cleared', () async {
      await JourneyPreferenceService.instance.setMode(JourneyMode.ar);
      expect(JourneyPreferenceService.instance.mode, JourneyMode.ar);

      // Verify SharedPreferences actually saved the value for cold restart after cable unplugging
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('ethio_journey_mode'), 'ar');

      await JourneyPreferenceService.instance.clear();
      expect(JourneyPreferenceService.instance.mode, JourneyMode.unset);
      expect(prefs.getString('ethio_journey_mode'), isNull);
    });

    test('persists user login role and uid in SharedPreferences', () async {
      await SessionService().recordLogin('uid-provider-1', role: 'provider');
      expect(await SessionService().getCachedUserRole(), 'provider');

      await SessionService().cacheUserRole('tour_guide');
      expect(await SessionService().getCachedUserRole(), 'tour_guide');
    });
  });

  group('Real-clock audio narration timing & real landmark info', () {
    test('formats clock as real M:SS / H:MM:SS and estimates duration by word count', () {
      expect(AudioNarrationService.formatClock(Duration.zero), '0:00');
      expect(AudioNarrationService.formatClock(const Duration(seconds: 9)), '0:09');
      expect(AudioNarrationService.formatClock(const Duration(seconds: 75)), '1:15');
      expect(AudioNarrationService.formatClock(const Duration(hours: 1, minutes: 3, seconds: 5)), '1:03:05');

      final shortText = List.filled(22, 'word').join(' ');
      final longText = List.filled(180, 'word').join(' ');
      final shortDur = AudioNarrationService.estimateDuration(shortText);
      final longDur = AudioNarrationService.estimateDuration(longText);

      expect(shortDur.inSeconds, greaterThanOrEqualTo(5));
      expect(longDur.inSeconds, greaterThan(shortDur.inSeconds * 4));
      expect(AudioNarrationService.estimateDuration('   '), Duration.zero);
    });

    test('builds complete real info for Lalibela without leaking Fasil Ghebbi placeholders', () {
      final lalibela = Landmark(
        id: 'lm-lalibela',
        name: 'Bete Giyorgis',
        description: 'Iconic monolithic cruciform rock church carved downwards into volcanic tuff.',
        latitude: 12.0319,
        longitude: 39.0411,
        city: 'Lalibela',
        category: 'religious',
        rating: 4.9,
        reviewCount: 456,
        entranceFee: 500,
        outdoorFriendly: true,
        bestWeatherConditions: const ['clear', 'partly_cloudy'],
      );

      final info = LandmarkNarrationBuilder.build(lalibela.name, lalibela);
      expect(info.name, 'Bete Giyorgis');
      expect(info.amharicName, 'ቤተ ጊዮርጊስ');
      expect(info.locationLabel, 'Lalibela');
      expect(info.entranceFeeLabel, '500 ETB');
      expect(info.ratingLabel, contains('4.9'));
      expect(info.ratingLabel, contains('456'));
      expect(info.fullAudioScript, contains('Lalibela'));
      expect(info.fullAudioScript, contains('500 ETB'));
      expect(info.fullAudioScript, isNot(contains('Fasilides')));
    });

    test('builds truthful info for custom landmarks without matching a hardcoded preset', () {
      final simien = Landmark(
        id: 'lm-simien',
        name: 'Simien Mountains National Park',
        description: 'Dramatic highland escarpments, Walia ibex habitats, and Ras Dashen peaks.',
        latitude: 13.2667,
        longitude: 38.0667,
        city: 'Debark',
        category: 'nature',
        rating: 4.8,
        reviewCount: 312,
        entranceFee: 300,
        outdoorFriendly: true,
        bestWeatherConditions: const ['clear'],
        nativeAnimals: const [
          NativeAnimal(
            id: 'walia',
            name: 'Walia Ibex',
            species: 'Capra walie',
            behaviorDescription: 'Endemic wild goat grazing steep cliff ledges.',
          ),
        ],
      );

      final info = LandmarkNarrationBuilder.build(simien.name, simien);
      expect(info.locationLabel, 'Debark');
      expect(info.categoryLabel, 'Nature');
      expect(info.entranceFeeLabel, '300 ETB');
      expect(info.fullAudioScript, contains('Walia Ibex'));
      expect(info.fullAudioScript, contains('Debark'));
      expect(info.fullAudioScript, isNot(contains('Fasilides')));
      expect(info.fullAudioScript, isNot(contains('Bete Giyorgis')));
    });
  });
}
