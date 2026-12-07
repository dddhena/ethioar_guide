import 'package:flutter/material.dart';
import '../models/landmark.dart';
import '../models/review.dart';
import '../models/user_interaction.dart';
import '../services/auth_service.dart';
import '../services/interaction_service.dart';
import '../services/journey_preference_service.dart';
import '../services/location_service.dart';
import '../services/review_service.dart';
import '../theme/ethio_theme.dart';
import '../widgets/add_to_trip_sheet.dart';
import '../widgets/explore_categories.dart';
import '../widgets/favorite_button.dart';
import '../widgets/place_image.dart';
import '../widgets/rating_review_section.dart';
import 'guides/guides_list_page.dart';
import 'navigation/ar_attraction_experience_page.dart';
import 'navigation/route_preview_page.dart';
import '../models/heritage_3d_landmark.dart';
import 'ar/heritage_3d_explorer_page.dart';

class LandmarkDetailModeConfig {
  final bool showArFeatures;
  final bool showAudioNarration;
  final JourneyContext routeContextMode;
  final String primaryGuideButtonLabel;
  final IconData primaryGuideButtonIcon;
  final int primaryGuideInitialTabIndex;
  final String routeButtonLabel;
  final String nearbyServicesButtonLabel;
  final bool showExplore3dArButton;
  final bool showBookLocalGuideButton;

  const LandmarkDetailModeConfig({
    required this.showArFeatures,
    required this.showAudioNarration,
    required this.routeContextMode,
    required this.primaryGuideButtonLabel,
    required this.primaryGuideButtonIcon,
    required this.primaryGuideInitialTabIndex,
    required this.routeButtonLabel,
    required this.nearbyServicesButtonLabel,
    required this.showExplore3dArButton,
    required this.showBookLocalGuideButton,
  });

  factory LandmarkDetailModeConfig.forMode({required bool isGuidedMode}) {
    if (isGuidedMode) {
      return const LandmarkDetailModeConfig(
        showArFeatures: false,
        showAudioNarration: false,
        routeContextMode: JourneyContext.guidedJourney,
        primaryGuideButtonLabel: 'Landmark Info & Site Gallery',
        primaryGuideButtonIcon: Icons.account_balance_rounded,
        primaryGuideInitialTabIndex: 0,
        routeButtonLabel: 'Preview Route & Map',
        nearbyServicesButtonLabel: 'Nearby Services & Map Guide',
        showExplore3dArButton: false,
        showBookLocalGuideButton: true,
      );
    }
    return const LandmarkDetailModeConfig(
      showArFeatures: true,
      showAudioNarration: true,
      routeContextMode: JourneyContext.arDiscovery,
      primaryGuideButtonLabel: 'Audio Narration & Site Guide',
      primaryGuideButtonIcon: Icons.headphones_rounded,
      primaryGuideInitialTabIndex: 1,
      routeButtonLabel: 'Preview Route & AR Journey',
      nearbyServicesButtonLabel: 'Nearby Services & AR Guide',
      showExplore3dArButton: true,
      showBookLocalGuideButton: false,
    );
  }
}

class LandmarkDetailPage extends StatelessWidget {
  final Landmark landmark;
  final bool? isGuidedModeOverride;

  const LandmarkDetailPage({
    super.key,
    required this.landmark,
    this.isGuidedModeOverride,
  });

  static LandmarkDetailModeConfig configFor({required bool isGuidedMode}) =>
      LandmarkDetailModeConfig.forMode(isGuidedMode: isGuidedMode);

  @override
  Widget build(BuildContext context) {
    final isGuided = isGuidedModeOverride ?? JourneyPreferenceService.instance.isGuidedMode;
    final config = configFor(isGuidedMode: isGuided);
    final showAr = config.showArFeatures;
    return Scaffold(
      backgroundColor: EthioColors.cream,
      appBar: AppBar(
        title: Text(landmark.name),
        actions: [
          FavoriteButton(attractionId: landmark.id, compact: true),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PlaceImage(landmark: landmark, height: 220),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  '${ExploreCategories.emojiForCategory(landmark.category)} ${landmark.category.capitalize()}',
                  style: TextStyle(color: EthioColors.muted, fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                const Icon(Icons.star, color: Colors.amber, size: 18),
                const SizedBox(width: 4),
                StreamBuilder<List<Review>>(
                  stream: ReviewService().getReviewsStream(
                    targetType: ReviewTargetType.landmark,
                    targetId: landmark.id,
                  ),
                  builder: (context, snapshot) {
                    final summary = ReviewService.calculateSummary(
                      snapshot.data ?? const <Review>[],
                      fallbackRating: landmark.rating,
                      fallbackCount: landmark.reviewCount,
                    );
                    return Text('${summary.averageRating.toStringAsFixed(1)} (${summary.reviewCount})');
                  },
                ),
              ],
            ),
            if (landmark.city.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 16, color: EthioColors.muted),
                  const SizedBox(width: 4),
                  Text(landmark.city, style: const TextStyle(color: EthioColors.muted)),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: landmark.entranceFee > 0 ? Colors.amber.shade50 : Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: landmark.entranceFee > 0 ? Colors.amber.shade300 : Colors.green.shade300,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 18,
                    color: landmark.entranceFee > 0 ? Colors.amber.shade900 : Colors.green.shade800,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Entrance Fee: ',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: landmark.entranceFee > 0 ? Colors.amber.shade900 : Colors.green.shade800,
                    ),
                  ),
                  Text(
                    landmark.formattedEntranceFee,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: landmark.entranceFee > 0 ? Colors.amber.shade900 : Colors.green.shade800,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    landmark.entranceFee > 0 ? 'Admin verified' : 'Open access',
                    style: TextStyle(
                      fontSize: 11,
                      color: landmark.entranceFee > 0 ? Colors.amber.shade800 : Colors.green.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(landmark.description, style: const TextStyle(fontSize: 16, height: 1.5)),
            const SizedBox(height: 24),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: EthioColors.forest,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ArAttractionExperiencePage(
                      attractionName: landmark.name,
                      landmark: landmark,
                      initialTabIndex: config.primaryGuideInitialTabIndex,
                      showArFeatures: showAr,
                    ),
                  ),
                );
              },
              icon: Icon(config.primaryGuideButtonIcon),
              label: Text(
                config.primaryGuideButtonLabel,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: EthioColors.slate,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RoutePreviewPage(
                      destinationLandmark: landmark,
                      destinationTitle: landmark.name,
                      contextMode: config.routeContextMode,
                    ),
                  ),
                );
              },
              icon: Icon(showAr ? Icons.route_rounded : Icons.map_rounded),
              label: Text(
                config.routeButtonLabel,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.teal.shade800,
                side: BorderSide(color: Colors.teal.shade400),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ArAttractionExperiencePage(
                      attractionName: landmark.name,
                      landmark: landmark,
                      initialTabIndex: 4, // Nearby Services
                      showArFeatures: showAr,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.storefront_outlined),
              label: Text(
                config.nearbyServicesButtonLabel,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            if (config.showExplore3dArButton)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: EthioColors.terracotta,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  final match = Heritage3DLandmark.sampleHeritageModels.firstWhere(
                    (m) =>
                        m.name.toLowerCase().contains(landmark.name.toLowerCase()) ||
                        landmark.name.toLowerCase().contains(m.name.toLowerCase()) ||
                        (landmark.city.isNotEmpty && m.location.toLowerCase().contains(landmark.city.toLowerCase())),
                    orElse: () => Heritage3DLandmark.sampleHeritageModels.first,
                  );
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Heritage3DExplorerPage(initialLandmark: match),
                    ),
                  );
                },
                icon: const Icon(Icons.view_in_ar_rounded),
                label: const Text('Explore in 3D & AR Time-Machine', style: TextStyle(fontWeight: FontWeight.bold)),
              )
            else
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: EthioColors.terracotta,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const GuidesListPage()),
                  );
                },
                icon: const Icon(Icons.hiking_rounded),
                label: const Text('Book a Local Tour Guide', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: FavoriteButton(attractionId: landmark.id)),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => AddToTripSheet.show(context, landmark),
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: const Text('Add to Trip'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            RatingReviewSection(
              targetType: ReviewTargetType.landmark,
              targetId: landmark.id,
              targetName: landmark.name,
              fallbackRating: landmark.rating,
              fallbackReviewCount: landmark.reviewCount,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

extension _Capitalize on String {
  String capitalize() {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1);
  }
}

/// Tracks a view interaction when opening landmark details.
Future<void> trackLandmarkView(Landmark landmark) async {
  final uid = AuthService().currentUser?.uid;
  if (uid == null) return;
  await InteractionService().trackInteraction(
    touristId: uid,
    attractionId: landmark.id,
    interactionType: UserInteraction.view,
  );
}

String formatLandmarkDistance(Landmark landmark, double userLat, double userLon) {
  final km = LocationService.calculateDistanceKm(userLat, userLon, landmark.latitude, landmark.longitude);
  if (km < 1) return '${(km * 1000).round()} m';
  return '${km.toStringAsFixed(1)} km';
}
