import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ethioar_guide/models/landmark.dart';
import 'package:ethioar_guide/pages/navigation/route_preview_page.dart';
import 'package:ethioar_guide/utils/destination_video_utils.dart';
import 'package:ethioar_guide/widgets/navigation/destination_preview_showcase.dart';

void main() {
  group('Landmark media fields & DestinationVideoUtils', () {
    test('Landmark serializes videoUrl and galleryUrls cleanly', () {
      final lm = Landmark.fromMap('dorm-1', {
        'name': 'University Dormitory',
        'description': 'Student residence building with courtyard',
        'latitude': 8.9833,
        'longitude': 37.8500,
        'city': 'Ambo',
        'category': 'hotels',
        'imageUrl': 'https://example.com/dorm_main.jpg',
        'videoUrl': 'https://youtu.be/dQw4w9WgXcQ',
        'galleryUrls': [
          'https://example.com/dorm_room.jpg',
          ' https://example.com/dorm_hall.jpg ',
          '',
        ],
        'site3dModelUrl': 'https://www.kiriengine.app/share/shareModel?taskId=dorm3d',
      });

      expect(lm.videoUrl, 'https://youtu.be/dQw4w9WgXcQ');
      expect(lm.galleryUrls, [
        'https://example.com/dorm_room.jpg',
        'https://example.com/dorm_hall.jpg',
      ]);

      final mapped = lm.toMap();
      expect(mapped['videoUrl'], 'https://youtu.be/dQw4w9WgXcQ');
      expect(mapped['galleryUrls'], hasLength(2));

      final updated = lm.copyWith(videoUrl: 'https://example.com/tour.mp4');
      expect(updated.videoUrl, 'https://example.com/tour.mp4');
      expect(updated.galleryUrls, hasLength(2));
    });

    test('DestinationVideoUtils classifies YouTube, Vimeo, and direct MP4 URLs', () {
      expect(
        DestinationVideoUtils.classifySource('https://www.youtube.com/watch?v=abc123XYZ'),
        DestinationVideoSourceType.youtube,
      );
      expect(
        DestinationVideoUtils.resolveEmbedUrl('https://youtu.be/abc123XYZ'),
        'https://www.youtube.com/embed/abc123XYZ?rel=0&playsinline=1',
      );
      expect(
        DestinationVideoUtils.classifySource('https://vimeo.com/76979871'),
        DestinationVideoSourceType.vimeo,
      );
      expect(
        DestinationVideoUtils.resolveEmbedUrl('https://vimeo.com/76979871'),
        'https://player.vimeo.com/video/76979871',
      );
      expect(
        DestinationVideoUtils.classifySource('https://cdn.example.com/dorm-tour.mp4?token=1'),
        DestinationVideoSourceType.directVideo,
      );
      expect(
        DestinationVideoUtils.classifySource('not a url'),
        DestinationVideoSourceType.invalid,
      );
      expect(DestinationVideoUtils.validateAdminInput('not a url'), isNotNull);
      expect(DestinationVideoUtils.validateAdminInput('https://youtu.be/abc123XYZ'), isNull);
    });
  });

  group('Google-Maps-style DestinationPreviewShowcase & RoutePreviewPage', () {
    final dormLandmark = Landmark(
      id: 'dorm-ambo',
      name: 'Ambo Campus Dormitory',
      description: 'Modern student housing near the main engineering quad.',
      latitude: 8.9833,
      longitude: 37.8500,
      city: 'Ambo',
      category: 'hotels',
      rating: 4.5,
      reviewCount: 18,
      imageUrl: 'https://example.com/dorm1.jpg',
      galleryUrls: const ['https://example.com/dorm2.jpg'],
      videoUrl: 'https://example.com/dorm_walkthrough.mp4',
      site3dModelUrl: 'https://www.kiriengine.app/share/shareModel?taskId=dorm3d',
    );

    testWidgets('DestinationPreviewShowcase switches between Photos, Video, 3D View, and AR Mode',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          home: Scaffold(
            body: SingleChildScrollView(
              child: DestinationPreviewShowcase(
                landmark: dormLandmark,
                destinationTitle: dormLandmark.name,
                routeSummary: '450 m • 6 min walk',
                isMoodful: true,
                showArActions: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Ambo Campus Dormitory'), findsWidgets);
      expect(find.text('Photos (2)'), findsOneWidget);
      expect(find.text('Video'), findsOneWidget);
      expect(find.text('3D View'), findsOneWidget);
      expect(find.text('AR Mode'), findsOneWidget);

      await tester.tap(find.text('AR Mode'));
      await tester.pump();
      expect(find.text('PRE-ARRIVAL AR EXPERIENCE'), findsOneWidget);
      expect(find.text('Experience in AR Camera'), findsOneWidget);
    });

    testWidgets('RoutePreviewPage renders Preview Your Journey with Moodful toggle & bottom sheet',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          home: RoutePreviewPage(
            destinationLandmark: dormLandmark,
            destinationTitle: dormLandmark.name,
            contextMode: JourneyContext.arDiscovery,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Preview Your Journey'), findsOneWidget);
      expect(find.text('Moodful'), findsOneWidget);
      expect(find.text('Ambo Campus Dormitory'), findsWidgets);
      expect(find.byType(DestinationPreviewShowcase), findsOneWidget);

      // Toggle Moodful -> Day mode
      await tester.tap(find.text('Moodful'));
      await tester.pump();
      expect(find.text('Day'), findsOneWidget);
    });
  });
}
