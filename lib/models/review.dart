import 'package:cloud_firestore/cloud_firestore.dart';

enum ReviewTargetType {
  service,
  guide,
  landmark;

  String get collectionKey => switch (this) {
        ReviewTargetType.service => 'service',
        ReviewTargetType.guide => 'guide',
        ReviewTargetType.landmark => 'landmark',
      };

  String get displayLabel => switch (this) {
        ReviewTargetType.service => 'Service',
        ReviewTargetType.guide => 'Tour Guide',
        ReviewTargetType.landmark => 'Landmark',
      };

  static ReviewTargetType fromString(String? raw) {
    switch (raw?.toLowerCase().trim()) {
      case 'service':
      case 'provider':
        return ReviewTargetType.service;
      case 'guide':
        return ReviewTargetType.guide;
      case 'landmark':
      default:
        return ReviewTargetType.landmark;
    }
  }
}

class Review {
  final String id;
  final ReviewTargetType targetType;
  final String targetId;
  final String targetName;
  final String userId;
  final String userName;
  final double rating;
  final String comment;
  final String? verifiedBookingId;
  final bool isVerifiedVisit;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int clientUpdatedMs;

  const Review({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.targetName,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    this.verifiedBookingId,
    this.isVerifiedVisit = false,
    required this.createdAt,
    this.updatedAt,
    this.clientUpdatedMs = 0,
  });

  static String buildReviewDocId({
    required ReviewTargetType targetType,
    required String targetId,
    required String userId,
  }) {
    final safeTarget = targetId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final safeUser = userId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return '${targetType.collectionKey}_${safeTarget}_$safeUser';
  }

  factory Review.fromMap(String id, Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    DateTime? parseNullableDate(dynamic val) {
      if (val == null) return null;
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val);
      return null;
    }

    final clientMs = (map['clientUpdatedMs'] as num?)?.toInt() ?? 0;
    final parsedCreated = map['createdAt'] != null
        ? parseDate(map['createdAt'])
        : (clientMs > 0
            ? DateTime.fromMillisecondsSinceEpoch(clientMs)
            : DateTime.now());

    return Review(
      id: id,
      targetType: ReviewTargetType.fromString(map['targetType'] as String?),
      targetId: (map['targetId'] ?? '') as String,
      targetName: (map['targetName'] ?? '') as String,
      userId: (map['userId'] ?? map['touristId'] ?? '') as String,
      userName: (map['userName'] ?? map['touristName'] ?? 'Traveler') as String,
      rating: ((map['rating'] ?? 5) as num).toDouble().clamp(1.0, 5.0),
      comment: (map['comment'] ?? '') as String,
      verifiedBookingId: map['verifiedBookingId'] as String?,
      isVerifiedVisit: map['isVerifiedVisit'] == true,
      createdAt: parsedCreated,
      updatedAt: parseNullableDate(map['updatedAt']),
      clientUpdatedMs: clientMs,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'targetType': targetType.collectionKey,
      'targetId': targetId,
      'targetName': targetName,
      'userId': userId,
      'userName': userName,
      'rating': rating,
      'comment': comment.trim(),
      'verifiedBookingId': ?verifiedBookingId,
      'isVerifiedVisit': isVerifiedVisit,
      'clientUpdatedMs': clientUpdatedMs,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}

class ReviewSummary {
  final double averageRating;
  final int reviewCount;
  final Map<int, int> starCounts;

  const ReviewSummary({
    required this.averageRating,
    required this.reviewCount,
    required this.starCounts,
  });

  String get formattedRating =>
      reviewCount == 0 && averageRating == 0 ? 'New' : averageRating.toStringAsFixed(1);
}
