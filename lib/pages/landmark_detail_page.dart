import 'package:flutter/material.dart';
import '../l10n/l10n_context.dart';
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
import '../utils/kiri_3d_model_utils.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? EthioColors.darkCard : Colors.white;
    final borderColor =
        isDark ? EthioColors.darkOutline : EthioColors.divider.withValues(alpha: 0.7);
    final titleColor = isDark ? EthioColors.darkText : EthioColors.charcoal;
    final mutedColor = isDark ? EthioColors.darkMuted : EthioColors.muted;
    final sectionColor = isDark ? EthioColors.skyAccent : EthioColors.forest;

    Widget sectionCard({required Widget child, EdgeInsets? padding}) {
      return Container(
        padding: padding ?? const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor),
        ),
        child: child,
      );
    }

    Widget sectionLabel(String text) {
      return Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: sectionColor,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(landmark.name),
        actions: [
          FavoriteButton(attractionId: landmark.id, compact: true),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Hero photo ──────────────────────────────────────────────
            PlaceImage(
              landmark: landmark,
              height: 230,
              borderRadius: BorderRadius.circular(20),
            ),
            const SizedBox(height: 16),

            // ── Info card: category, rating, city, fee ──────────────────
            sectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: sectionColor.withValues(alpha: isDark ? 0.18 : 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ExploreCategories.emojiForCategory(landmark.category),
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              landmark.category.capitalize(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: sectionColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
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
                          return Text(
                            '${summary.averageRating.toStringAsFixed(1)} (${summary.reviewCount})',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  if (landmark.city.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined, size: 16, color: mutedColor),
                        const SizedBox(width: 5),
                        Text(
                          landmark.city,
                          style: TextStyle(fontSize: 13, color: mutedColor),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.confirmation_number_outlined,
                        size: 16,
                        color: landmark.entranceFee > 0 ? Colors.amber.shade700 : Colors.green.shade700,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Entrance fee: ',
                        style: TextStyle(fontSize: 13, color: mutedColor),
                      ),
                      Text(
                        landmark.formattedEntranceFee,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : EthioColors.charcoal,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        landmark.entranceFee > 0 ? 'Verified' : 'Free entry',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: landmark.entranceFee > 0
                              ? Colors.amber.shade600
                              : Colors.green.shade600,
                        ),
                      ),
                    ],
                  ),
                  if (landmark.galleryUrls.isNotEmpty ||
                      landmark.videoUrl.isNotEmpty ||
                      landmark.site3dModelUrl.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (landmark.galleryUrls.isNotEmpty)
                          _miniChip(Icons.photo_library_outlined, '${landmark.galleryUrls.length} photos', mutedColor),
                        if (landmark.videoUrl.isNotEmpty)
                          _miniChip(Icons.videocam_outlined, 'Video', mutedColor),
                        if (landmark.site3dModelUrl.trim().isNotEmpty)
                          _miniChip(Icons.view_in_ar_rounded, '3D Model', mutedColor),
                        if (landmark.history.trim().isNotEmpty)
                          _miniChip(Icons.history_edu_outlined, 'History', mutedColor),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── About / description ─────────────────────────────────────
            sectionLabel('About this place'),
            sectionCard(
              child: Text(
                landmark.description,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.6,
                  color: isDark ? EthioColors.darkText : EthioColors.charcoal,
                ),
              ),
            ),

            // ── Admin-verified history ──────────────────────────────────
            if (landmark.history.trim().isNotEmpty) ...[
              const SizedBox(height: 18),
              sectionLabel('History & Story'),
              sectionCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.account_balance_rounded, size: 18, color: sectionColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        landmark.history,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: isDark ? EthioColors.darkText : EthioColors.charcoal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),

            // ── Experience actions ──────────────────────────────────────
            sectionLabel('Experience this place'),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: EthioColors.forest,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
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
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: EthioColors.slate,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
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
                    icon: Icon(showAr ? Icons.route_rounded : Icons.map_rounded, size: 18),
                    label: Text(
                      config.routeButtonLabel,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark ? Colors.tealAccent : Colors.teal.shade800,
                      side: BorderSide(
                        color: isDark ? Colors.tealAccent.withValues(alpha: 0.5) : Colors.teal.shade400,
                      ),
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
                    icon: const Icon(Icons.storefront_outlined, size: 18),
                    label: Text(
                      config.nearbyServicesButtonLabel,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (config.showExplore3dArButton)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: EthioColors.terracotta,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Heritage3DExplorerPage(landmark: landmark),
                    ),
                  );
                },
                icon: const Icon(Icons.view_in_ar_rounded),
                label: Text(
                  Kiri3DModelUtils.resolveRealModelUrl(landmark.site3dModelUrl).isNotEmpty
                      ? 'Explore Real 3D View (KIRI Engine)'
                      : 'Explore 3D View (KIRI Engine)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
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
                label: Text(context.l10n.landmarkBookGuide, style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: FavoriteButton(attractionId: landmark.id)),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => AddToTripSheet.show(context, landmark),
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(context.l10n.landmarkAddToTrip),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Reviews ────────────────────────────────────────────────
            sectionLabel('Reviews & Ratings'),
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

  Widget _miniChip(IconData icon, String label, Color mutedColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: mutedColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: mutedColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: mutedColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: mutedColor, fontWeight: FontWeight.w600),
          ),
        ],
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
