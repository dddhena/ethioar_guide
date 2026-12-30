import 'package:cloud_firestore/cloud_firestore.dart';

import '../l10n/app_localizations.dart';

class GuideProfile {
  final String userId;
  final String fullName;
  final String displayName;
  final String email;
  final String? phoneNumber;
  final String? profileImageUrl;
  final String city;
  final int yearsOfExperience;
  final List<String> languages;
  final List<String> specialties;
  final String bio;
  final List<String> services;
  final Map<String, dynamic> pricing;
  final Map<String, dynamic> availability;
  final bool profileCompleted;
  final double rating;
  final int reviewCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  GuideProfile({
    required this.userId,
    required this.fullName,
    required this.displayName,
    required this.email,
    this.phoneNumber,
    this.profileImageUrl,
    required this.city,
    required this.yearsOfExperience,
    required this.languages,
    required this.specialties,
    required this.bio,
    required this.services,
    required this.pricing,
    required this.availability,
    required this.profileCompleted,
    this.rating = 0.0,
    this.reviewCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory GuideProfile.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};

    List<String> toStringList(dynamic val) {
      if (val is List) return val.map((e) => e.toString()).toList();
      return [];
    }

    DateTime toDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return GuideProfile(
      userId: (data['userId'] ?? doc.id).toString(),
      fullName: (data['fullName'] ?? '').toString(),
      displayName: (data['displayName'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      phoneNumber: data['phoneNumber']?.toString(),
      profileImageUrl: data['profileImageUrl']?.toString(),
      city: (data['city'] ?? '').toString(),
      yearsOfExperience: (data['yearsOfExperience'] as num?)?.toInt() ?? 0,
      languages: toStringList(data['languages']),
      specialties: toStringList(data['specialties']),
      bio: (data['bio'] ?? '').toString(),
      services: toStringList(data['services']),
      pricing: data['pricing'] is Map
          ? Map<String, dynamic>.from(data['pricing'] as Map)
          : {},
      availability: data['availability'] is Map
          ? Map<String, dynamic>.from(data['availability'] as Map)
          : {},
      profileCompleted: data['profileCompleted'] == true,
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (data['reviewCount'] as num?)?.toInt() ?? 0,
      createdAt: toDate(data['createdAt']),
      updatedAt: toDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'fullName': fullName,
      'displayName': displayName,
      'email': email,
      'phoneNumber': phoneNumber,
      'profileImageUrl': profileImageUrl,
      'city': city,
      'yearsOfExperience': yearsOfExperience,
      'languages': languages,
      'specialties': specialties,
      'bio': bio,
      'services': services,
      'pricing': pricing,
      'availability': availability,
      'profileCompleted': profileCompleted,
      'rating': rating,
      'reviewCount': reviewCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  // Helper getters for display
  String get publicName => displayName.isNotEmpty ? displayName : fullName;
  String get languagesLabel => languages.join(' • ');
  String get specialtiesLabel => specialties.join(' • ');
  
  bool get hasPhoto => profileImageUrl != null && profileImageUrl!.isNotEmpty;
  
  String get ratingLabel {
    if (rating == 0) return 'New Guide';
    if (reviewCount > 0) return '${rating.toStringAsFixed(1)} ($reviewCount)';
    return rating.toStringAsFixed(1);
  }
  
  String get experienceLabel => '$yearsOfExperience Years';
  
  Map<String, dynamic> get pricingInfo => pricing;
  String get pricingFormatted {
    final amount = pricing['amount'] ?? 0;
    final type = pricing['type'] ?? 'Per Tour';
    return 'ETB $amount / $type';
  }
  
  String get pricingLabel {
    final amount = pricing['amount'] ?? 0;
    final type = pricing['type'] ?? 'Per Tour';
    return 'ETB $amount / $type';
  }

  String get availabilityLabel {
    final rawDays = availability['days'];
    if (rawDays is! List || rawDays.isEmpty) {
      return 'Contact for availability';
    }
    final days = rawDays
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList();
    if (days.isEmpty) return 'Contact for availability';
    return days.join(', ');
  }

  // Localized display helpers (AppLocalizations-aware)
  String experienceLabelL10n(AppLocalizations l10n) =>
      l10n.tgYearsExp(yearsOfExperience);

  String languagesLabelL10n(AppLocalizations l10n) => languagesLabel;

  String specialtiesLabelL10n(AppLocalizations l10n) => specialtiesLabel;

  String ratingLabelL10n(AppLocalizations l10n) {
    if (rating == 0) return l10n.tgNewGuide;
    if (reviewCount > 0) return '${rating.toStringAsFixed(1)} ($reviewCount)';
    return rating.toStringAsFixed(1);
  }

  String _pricingTypeL10n(AppLocalizations l10n) {
    final t = pricing['type']?.toString() ?? 'Per Tour';
    switch (t.toLowerCase()) {
      case 'per day':
        return l10n.tgPerDay;
      case 'per person':
        return l10n.tgPerPerson;
      default:
        return l10n.tgPerTour;
    }
  }

  String pricingLabelL10n(AppLocalizations l10n) =>
      l10n.tgPriceFormat('${pricing['amount'] ?? 0}', _pricingTypeL10n(l10n));

  String availabilityLabelL10n(AppLocalizations l10n) {
    final rawDays = availability['days'];
    if (rawDays is! List || rawDays.isEmpty) {
      return l10n.tgContactAvailability;
    }
    final days = rawDays
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList();
    if (days.isEmpty) return l10n.tgContactAvailability;
    return days.join(', ');
  }

  GuideProfile copyWith({
    String? userId,
    String? fullName,
    String? displayName,
    String? email,
    String? phoneNumber,
    String? profileImageUrl,
    String? city,
    int? yearsOfExperience,
    List<String>? languages,
    List<String>? specialties,
    String? bio,
    List<String>? services,
    Map<String, dynamic>? pricing,
    Map<String, dynamic>? availability,
    bool? profileCompleted,
    double? rating,
    int? reviewCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return GuideProfile(
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      city: city ?? this.city,
      yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
      languages: languages ?? this.languages,
      specialties: specialties ?? this.specialties,
      bio: bio ?? this.bio,
      services: services ?? this.services,
      pricing: pricing ?? this.pricing,
      availability: availability ?? this.availability,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
