import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

class ExploreCategory {
  final String id;
  final String label;
  final IconData icon;
  final String emoji;

  const ExploreCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.emoji,
  });
}

abstract final class ExploreCategories {
  static const base = [
    ExploreCategory(id: 'historical', label: 'History', icon: Icons.account_balance, emoji: '🏛️'),
    ExploreCategory(id: 'nature', label: 'Nature', icon: Icons.park, emoji: '🌿'),
    ExploreCategory(id: 'cultural', label: 'Culture', icon: Icons.theater_comedy, emoji: '🎭'),
    ExploreCategory(id: 'museum', label: 'Museum', icon: Icons.museum, emoji: '🏺'),
    ExploreCategory(id: 'religious', label: 'Religious', icon: Icons.church, emoji: '⛪'),
    ExploreCategory(id: 'adventure', label: 'Adventure', icon: Icons.hiking, emoji: '🧗'),
    ExploreCategory(id: 'food', label: 'Food', icon: Icons.restaurant, emoji: '🍽️'),
    ExploreCategory(id: 'hotels', label: 'Hotels', icon: Icons.hotel, emoji: '🏨'),
  ];

  static const guidedExtras = [
    ExploreCategory(id: 'guides', label: 'Tour Guides', icon: Icons.person, emoji: '👤'),
    ExploreCategory(id: 'guided_tours', label: 'Guided Tours', icon: Icons.map, emoji: '🗺️'),
  ];

  static const arExtras = [
    ExploreCategory(id: 'ar', label: 'AR Experiences', icon: Icons.view_in_ar, emoji: '📷'),
    ExploreCategory(id: 'nearby_ar', label: 'Nearby AR', icon: Icons.location_on, emoji: '📍'),
  ];

  static String labelForId(String id, AppLocalizations l10n) {
    switch (id) {
      case 'historical':
        return l10n.catHistory;
      case 'nature':
        return l10n.catNature;
      case 'cultural':
        return l10n.catCulture;
      case 'museum':
        return l10n.catMuseum;
      case 'religious':
        return l10n.catReligious;
      case 'adventure':
        return l10n.catAdventure;
      case 'food':
        return l10n.catFood;
      case 'hotels':
        return l10n.catHotels;
      case 'guides':
        return l10n.catTourGuides;
      case 'guided_tours':
        return l10n.catGuidedTours;
      case 'ar':
        return l10n.catAr;
      case 'nearby_ar':
        return l10n.catNearbyAr;
      default:
        return id;
    }
  }

  /// Localized label for a raw Firestore category string (e.g. "historical",
  /// "heritage site"). Falls back to a capitalized raw value.
  static String localizedLabelFor(String category, AppLocalizations l10n) {
    final lc = category.toLowerCase();
    for (final list in [base, guidedExtras, arExtras]) {
      for (final c in list) {
        if (lc.contains(c.id) || c.id.contains(lc)) return labelForId(c.id, l10n);
      }
    }
    if (lc.contains('herit') || lc.contains('histor')) return l10n.catHistory;
    if (lc.contains('culture')) return l10n.catCulture;
    if (lc.contains('museum') || lc.contains('palace')) return l10n.catMuseum;
    return category.isEmpty ? category : category[0].toUpperCase() + category.substring(1);
  }

  static IconData iconForCategory(String category) {
    final id = category.toLowerCase();
    for (final c in base) {
      if (id.contains(c.id) || c.id.contains(id)) return c.icon;
    }
    if (id.contains('heritage') || id.contains('histor')) return Icons.account_balance;
    if (id.contains('culture')) return Icons.theater_comedy;
    return Icons.place;
  }

  static String emojiForCategory(String category) {
    final id = category.toLowerCase();
    for (final c in base) {
      if (id.contains(c.id) || c.id.contains(id)) return c.emoji;
    }
    return '📍';
  }

  static bool matchesCategory(String landmarkCategory, String filterId) {
    final lc = landmarkCategory.toLowerCase();
    final fid = filterId.toLowerCase();
    if (fid == 'historical') return lc.contains('herit') || lc.contains('histor');
    if (fid == 'cultural') return lc.contains('culture');
    if (fid == 'museum') return lc.contains('museum') || lc.contains('palace');
    return lc.contains(fid);
  }
}
