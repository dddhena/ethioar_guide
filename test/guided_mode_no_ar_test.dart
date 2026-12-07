import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ethioar_guide/pages/landmark_detail_page.dart';
import 'package:ethioar_guide/pages/navigation/route_preview_page.dart';
import 'package:ethioar_guide/services/firestore_service.dart';
import 'package:ethioar_guide/services/journey_preference_service.dart';
import 'package:ethioar_guide/services/storage_service.dart';
import 'package:ethioar_guide/widgets/explore_categories.dart';

void main() {
  group('Human Guide mode omits AR features & Audio Narration', () {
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

    test('LandmarkDetailPage disables AR routes, Audio Narration, and 3D AR in Human Guide mode', () {
      final guidedConfig = LandmarkDetailPage.configFor(isGuidedMode: true);
      expect(guidedConfig.showArFeatures, isFalse);
      expect(guidedConfig.showAudioNarration, isFalse);
      expect(guidedConfig.primaryGuideInitialTabIndex, 0);
      expect(guidedConfig.routeContextMode, JourneyContext.guidedJourney);
      expect(guidedConfig.showExplore3dArButton, isFalse);
      expect(guidedConfig.showBookLocalGuideButton, isTrue);

      final arWord = RegExp(r'\bAR\b', caseSensitive: false);
      final audioWord = RegExp(r'\bAudio\b', caseSensitive: false);
      expect(arWord.hasMatch(guidedConfig.primaryGuideButtonLabel), isFalse);
      expect(audioWord.hasMatch(guidedConfig.primaryGuideButtonLabel), isFalse);
      expect(arWord.hasMatch(guidedConfig.routeButtonLabel), isFalse);
      expect(arWord.hasMatch(guidedConfig.nearbyServicesButtonLabel), isFalse);

      final arConfig = LandmarkDetailPage.configFor(isGuidedMode: false);
      expect(arConfig.showArFeatures, isTrue);
      expect(arConfig.showAudioNarration, isTrue);
      expect(arConfig.primaryGuideInitialTabIndex, 1);
      expect(arConfig.routeContextMode, JourneyContext.arDiscovery);
      expect(arConfig.showExplore3dArButton, isTrue);
      expect(arConfig.showBookLocalGuideButton, isFalse);
      expect(arConfig.routeButtonLabel, contains('AR Journey'));
      expect(arConfig.primaryGuideButtonLabel, contains('Audio Narration'));
    });

    test('ExploreCategories.guidedExtras contains zero AR categories', () {
      final arWord = RegExp(r'\bAR\b', caseSensitive: false);
      for (final cat in ExploreCategories.guidedExtras) {
        expect(cat.id.toLowerCase(), isNot(equals('ar')));
        expect(arWord.hasMatch(cat.label), isFalse);
      }
    });
  });

  group('Site Gallery posting & rendering reliability', () {
    test('encodes and decodes data URI image fallback cleanly', () {
      final bytes = Uint8List.fromList([255, 216, 255, 224, 1, 2, 3, 4]);
      final uri = StorageService.encodeImageDataUri(bytes, ext: 'jpg');
      expect(uri, startsWith('data:image/jpeg;base64,'));

      final decoded = StorageService.tryDecodeDataUri(uri);
      expect(decoded, equals(bytes));
      expect(StorageService.tryDecodeDataUri('https://example.com/a.jpg'), isNull);
    });

    test('sorts gallery photos newest-first using clientCreatedMs before serverTimestamp arrives', () {
      final sorted = FirestoreService.sortGalleryPhotos([
        {'id': 'older', 'clientCreatedMs': 1000},
        {'id': 'newest', 'clientCreatedMs': 3000},
        {'id': 'middle', 'clientCreatedMs': 2000},
      ]);
      expect(sorted.map((e) => e['id']).toList(), ['newest', 'middle', 'older']);
    });

    test('persists gallery photos locally across reloads and deduplicates cloud+local by clientPhotoId', () async {
      await FirestoreService.saveLocalGalleryPhoto('lalibela_1', {
        'id': 'local_1',
        'clientPhotoId': 'photo_100_1',
        'imageUrl': 'data:image/jpeg;base64,/9j/4AAQ',
        'caption': 'At Biete Giyorgis',
        'authorId': 'u1',
        'authorName': 'Hanna',
        'clientCreatedMs': 5000,
        '_isLocalOnly': true,
      });

      final loaded = await FirestoreService.loadLocalGalleryPhotos('lalibela_1');
      expect(loaded.length, 1);
      expect(loaded.first['caption'], 'At Biete Giyorgis');

      final merged = FirestoreService.mergeAndSortGalleryPhotos([
        [
          {
            'id': 'cloud_doc_9',
            'clientPhotoId': 'photo_100_1',
            'imageUrl': 'https://storage.example/photo.jpg',
            'caption': 'At Biete Giyorgis',
            'authorId': 'u1',
            'authorName': 'Hanna',
            'clientCreatedMs': 5000,
          }
        ],
        loaded,
      ]);

      expect(merged.length, 1);
      expect(merged.first['id'], 'cloud_doc_9');

      await FirestoreService.removeLocalGalleryPhoto(
        'lalibela_1',
        clientPhotoId: 'photo_100_1',
      );
      expect(await FirestoreService.loadLocalGalleryPhotos('lalibela_1'), isEmpty);
    });

    test('ensureCompactImageBytes keeps compact images intact', () async {
      final smallBytes = Uint8List.fromList([1, 2, 3, 4, 5]);
      final compact = await StorageService.ensureCompactImageBytes(smallBytes, ext: 'jpeg');
      expect(compact.bytes, equals(smallBytes));
      expect(compact.ext, 'jpeg');
    });
  });
}
