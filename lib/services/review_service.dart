import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/review.dart';
import '../models/user_interaction.dart';
import 'interaction_service.dart';

class ReviewService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final InteractionService _interactionService = InteractionService();

  static ReviewSummary calculateSummary(
    List<Review> reviews, {
    double fallbackRating = 0.0,
    int fallbackCount = 0,
  }) {
    final counts = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    if (reviews.isEmpty) {
      return ReviewSummary(
        averageRating: fallbackRating,
        reviewCount: fallbackCount,
        starCounts: counts,
      );
    }

    double sum = 0.0;
    for (final r in reviews) {
      sum += r.rating;
      final bucket = r.rating.round().clamp(1, 5);
      counts[bucket] = (counts[bucket] ?? 0) + 1;
    }

    final avg = double.parse((sum / reviews.length).toStringAsFixed(1));
    return ReviewSummary(
      averageRating: avg,
      reviewCount: reviews.length,
      starCounts: counts,
    );
  }

  static List<Review> sortNewestFirst(List<Review> items) {
    final sorted = List<Review>.from(items);
    sorted.sort((a, b) {
      final bTime = b.clientUpdatedMs > 0
          ? b.clientUpdatedMs
          : b.createdAt.millisecondsSinceEpoch;
      final aTime = a.clientUpdatedMs > 0
          ? a.clientUpdatedMs
          : a.createdAt.millisecondsSinceEpoch;
      return bTime.compareTo(aTime);
    });
    return sorted;
  }

  Set<String> _targetIds(String targetId, String? secondaryTargetId) {
    final ids = <String>{};
    if (targetId.trim().isNotEmpty) ids.add(targetId.trim());
    if (secondaryTargetId != null && secondaryTargetId.trim().isNotEmpty) {
      ids.add(secondaryTargetId.trim());
    }
    return ids;
  }

  /// Real-time stream of reviews for any Service, Guide, or Landmark.
  Stream<List<Review>> getReviewsStream({
    required ReviewTargetType targetType,
    required String targetId,
    String? secondaryTargetId,
  }) {
    final ids = _targetIds(targetId, secondaryTargetId);
    if (ids.isEmpty) return Stream.value(const []);

    final Query query = ids.length == 1
        ? _db.collection('reviews').where('targetId', isEqualTo: ids.first)
        : _db.collection('reviews').where('targetId', whereIn: ids.toList());

    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => Review.fromMap(d.id, d.data() as Map<String, dynamic>))
          .where((r) => r.targetType == targetType)
          .toList();
      return sortNewestFirst(list);
    });
  }

  Future<List<Review>> fetchReviews({
    required ReviewTargetType targetType,
    required String targetId,
    String? secondaryTargetId,
  }) async {
    final ids = _targetIds(targetId, secondaryTargetId);
    if (ids.isEmpty) return const [];
    try {
      final Query query = ids.length == 1
          ? _db.collection('reviews').where('targetId', isEqualTo: ids.first)
          : _db.collection('reviews').where('targetId', whereIn: ids.toList());
      final snap = await query.get();
      final list = snap.docs
          .map((d) => Review.fromMap(d.id, d.data() as Map<String, dynamic>))
          .where((r) => r.targetType == targetType)
          .toList();
      return sortNewestFirst(list);
    } catch (_) {
      return const [];
    }
  }

  /// Submits or updates the user's review for a service, guide, or landmark,
  /// recalculates the aggregate rating, and syncs the parent Firestore document.
  Future<Review> submitReview({
    required ReviewTargetType targetType,
    required String targetId,
    String? secondaryTargetId,
    required String targetName,
    required String userId,
    required String userName,
    required double rating,
    required String comment,
    String? verifiedBookingId,
    bool isVerifiedVisit = false,
  }) async {
    final normalizedRating = rating.clamp(1.0, 5.0).toDouble();
    final now = DateTime.now();
    final docId = Review.buildReviewDocId(
      targetType: targetType,
      targetId: targetId,
      userId: userId,
    );

    final reviewRef = _db.collection('reviews').doc(docId);
    final existingSnap = await reviewRef.get();
    final existingCreatedAt = existingSnap.exists && existingSnap.data()?['createdAt'] is Timestamp
        ? (existingSnap.data()!['createdAt'] as Timestamp).toDate()
        : now;

    final review = Review(
      id: docId,
      targetType: targetType,
      targetId: targetId,
      targetName: targetName,
      userId: userId,
      userName: userName.trim().isNotEmpty ? userName.trim() : 'Traveler',
      rating: normalizedRating,
      comment: comment.trim(),
      verifiedBookingId: verifiedBookingId,
      isVerifiedVisit: isVerifiedVisit,
      createdAt: existingCreatedAt,
      updatedAt: now,
      clientUpdatedMs: now.millisecondsSinceEpoch,
    );

    await reviewRef.set({
      ...review.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (targetType == ReviewTargetType.guide &&
        verifiedBookingId != null &&
        verifiedBookingId.isNotEmpty) {
      try {
        await _db.collection('bookings').doc(verifiedBookingId).update({
          'ratingGiven': normalizedRating,
          'reviewText': comment.trim(),
          'reviewedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }

    await _recalculateAndSyncParent(
      targetType: targetType,
      targetId: targetId,
      secondaryTargetId: secondaryTargetId,
    );

    if (targetType == ReviewTargetType.landmark) {
      await _interactionService.trackInteraction(
        touristId: userId,
        attractionId: targetId,
        interactionType: UserInteraction.rating,
        value: normalizedRating,
      );
    }

    return review;
  }

  Future<void> deleteReview({
    required Review review,
    String? secondaryTargetId,
  }) async {
    await _db.collection('reviews').doc(review.id).delete();
    await _recalculateAndSyncParent(
      targetType: review.targetType,
      targetId: review.targetId,
      secondaryTargetId: secondaryTargetId,
    );
  }

  Future<void> _recalculateAndSyncParent({
    required ReviewTargetType targetType,
    required String targetId,
    String? secondaryTargetId,
  }) async {
    final reviews = await fetchReviews(
      targetType: targetType,
      targetId: targetId,
      secondaryTargetId: secondaryTargetId,
    );
    final summary = calculateSummary(reviews);

    final payload = <String, dynamic>{
      'rating': summary.averageRating,
      'reviewCount': summary.reviewCount,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    switch (targetType) {
      case ReviewTargetType.service:
        try {
          await _db.collection('service_providers').doc(targetId).update(payload);
        } catch (_) {}
      case ReviewTargetType.guide:
        for (final id in _targetIds(targetId, secondaryTargetId)) {
          try {
            await _db.collection('guides').doc(id).update(payload);
          } catch (_) {}
          try {
            await _db.collection('guide_profiles').doc(id).update(payload);
          } catch (_) {}
        }
      case ReviewTargetType.landmark:
        try {
          await _db.collection('landmarks').doc(targetId).update({
            'rating': summary.averageRating,
            'reviewCount': summary.reviewCount,
          });
        } catch (_) {}
    }
  }
}
