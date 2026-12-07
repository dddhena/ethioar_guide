import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ethioar_guide/models/booking.dart';
import 'package:ethioar_guide/models/guide_profile.dart';
import 'package:ethioar_guide/models/review.dart';
import 'package:ethioar_guide/services/review_service.dart';
import 'package:ethioar_guide/widgets/rating_review_section.dart';

void main() {
  group('Review model & ReviewService summary', () {
    test('builds deterministic per-user review IDs and round-trips all target types', () {
      final id = Review.buildReviewDocId(
        targetType: ReviewTargetType.landmark,
        targetId: 'lalibela-1',
        userId: 'user-99',
      );
      expect(id, 'landmark_lalibela-1_user-99');

      final review = Review(
        id: id,
        targetType: ReviewTargetType.guide,
        targetId: 'guide-1',
        targetName: 'Abebe Guide',
        userId: 'user-99',
        userName: 'Hanna',
        rating: 5.0,
        comment: 'Deep knowledge of Ethiopian history.',
        verifiedBookingId: 'book-123',
        isVerifiedVisit: true,
        createdAt: DateTime(2026, 12, 8, 9, 0),
        clientUpdatedMs: 1796720400000,
      );

      final map = review.toMap();
      final decoded = Review.fromMap(id, map);
      expect(decoded.targetType, ReviewTargetType.guide);
      expect(decoded.rating, 5.0);
      expect(decoded.comment, 'Deep knowledge of Ethiopian history.');
      expect(decoded.isVerifiedVisit, isTrue);
      expect(decoded.verifiedBookingId, 'book-123');
    });

    test('calculates real arithmetic average, reviewCount, and star breakdown', () {
      final fallback = ReviewService.calculateSummary(
        const [],
        fallbackRating: 4.5,
        fallbackCount: 12,
      );
      expect(fallback.averageRating, 4.5);
      expect(fallback.reviewCount, 12);

      final summary = ReviewService.calculateSummary([
        Review(
          id: 'r1',
          targetType: ReviewTargetType.service,
          targetId: 'hotel-1',
          targetName: 'Maribela Hotel',
          userId: 'u1',
          userName: 'Alice',
          rating: 5.0,
          comment: 'Great stay',
          createdAt: DateTime(2026, 12, 1),
        ),
        Review(
          id: 'r2',
          targetType: ReviewTargetType.service,
          targetId: 'hotel-1',
          targetName: 'Maribela Hotel',
          userId: 'u2',
          userName: 'Bob',
          rating: 4.0,
          comment: 'Good view',
          createdAt: DateTime(2026, 12, 2),
        ),
        Review(
          id: 'r3',
          targetType: ReviewTargetType.service,
          targetId: 'hotel-1',
          targetName: 'Maribela Hotel',
          userId: 'u3',
          userName: 'Charlie',
          rating: 5.0,
          comment: 'Amazing hospitality',
          createdAt: DateTime(2026, 12, 3),
        ),
      ]);

      expect(summary.averageRating, 4.7);
      expect(summary.reviewCount, 3);
      expect(summary.starCounts[5], 2);
      expect(summary.starCounts[4], 1);
      expect(summary.starCounts[3], 0);
    });

    test('GuideProfile and Booking track persisted rating & review state', () {
      final profile = GuideProfile(
        userId: 'g1',
        fullName: 'Dawit Bekele',
        displayName: 'Dawit',
        email: 'dawit@example.com',
        city: 'Lalibela',
        yearsOfExperience: 6,
        languages: const ['English', 'Amharic'],
        specialties: const ['History'],
        bio: 'Certified guide',
        services: const ['Church Tour'],
        pricing: const {'amount': 1500, 'type': 'Per Day'},
        availability: const {'days': ['Mon', 'Tue']},
        profileCompleted: true,
        rating: 4.8,
        reviewCount: 15,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 12, 7),
      );
      expect(profile.ratingLabel, '4.8 (15)');

      final newProfile = profile.copyWith();
      expect(newProfile.rating, 4.8);

      final booking = Booking.fromMap('b1', {
        'touristId': 't1',
        'guideId': 'g1',
        'tourId': 'tour1',
        'status': 'completed',
        'paymentStatus': 'paid',
        'ratingGiven': 5,
      });
      expect(booking.hasReview, isTrue);
      expect(booking.ratingGiven, 5.0);
    });
  });

  group('RatingReviewSection widget', () {
    testWidgets('renders live ratings, verified badge, and switches to Edit Rating for current user', (tester) async {
      final stream = Stream.value([
        Review(
          id: 'service_hotel-1_u1',
          targetType: ReviewTargetType.service,
          targetId: 'hotel-1',
          targetName: 'Maribela Hotel Lalibela',
          userId: 'u1',
          userName: 'Selam',
          rating: 5.0,
          comment: 'Clean rooms and helpful staff.',
          isVerifiedVisit: true,
          createdAt: DateTime(2026, 12, 8),
        ),
        Review(
          id: 'service_hotel-1_u2',
          targetType: ReviewTargetType.service,
          targetId: 'hotel-1',
          targetName: 'Maribela Hotel Lalibela',
          userId: 'u2',
          userName: 'Marcus',
          rating: 3.0,
          comment: 'Nice sunset terrace.',
          isVerifiedVisit: false,
          createdAt: DateTime(2026, 12, 7),
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RatingReviewSection(
                targetType: ReviewTargetType.service,
                targetId: 'hotel-1',
                targetName: 'Maribela Hotel Lalibela',
                reviewsStreamOverride: stream,
                currentUserIdOverride: 'u1',
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Ratings & Reviews'), findsOneWidget);
      expect(find.text('4.0'), findsOneWidget);
      expect(find.text('2 reviews'), findsOneWidget);
      expect(find.text('Edit Rating'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('Selam'), findsOneWidget);
      expect(find.text('Clean rooms and helpful staff.'), findsOneWidget);
    });
  });
}
