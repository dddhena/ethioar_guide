import 'package:flutter/material.dart';
import '../../models/recommendation_result.dart';
import '../../pages/landmark_detail_page.dart';
import '../../pages/recommendations_page.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/location_service.dart';
import '../../services/recommendation_service.dart';
import '../../services/weather_service.dart';
import '../../l10n/l10n_context.dart';
import '../../theme/ethio_theme.dart';
import '../place_image.dart';

class RecommendedPlacesSection extends StatefulWidget {
  final String title;
  final bool showHeader;

  const RecommendedPlacesSection({
    super.key,
    this.title = '',
    this.showHeader = true,
  });

  @override
  State<RecommendedPlacesSection> createState() => _RecommendedPlacesSectionState();
}

class _RecommendedPlacesSectionState extends State<RecommendedPlacesSection> {
  final _fs = FirestoreService();
  final _auth = AuthService();
  final _recService = RecommendationService();
  final _weatherService = WeatherService();

  bool _loading = true;
  List<RecommendationResult> _recommendations = [];
  final Map<String, WeatherData> _weatherCache = {};

  double _userLat = 9.032;
  double _userLon = 38.747;

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    try {
      final pos = await LocationService.getCurrentPositionWeb();
      if (pos != null) {
        _userLat = pos['latitude']!;
        _userLon = pos['longitude']!;
      }

      final landmarks = await _fs.fetchLandmarks();
      if (landmarks.isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      final uid = _auth.currentUser?.uid;
      List<RecommendationResult> results;
      if (uid != null) {
        results = await _recService.getPersonalizedRecommendations(
          touristId: uid,
          landmarks: landmarks,
          userLatitude: _userLat,
          userLongitude: _userLon,
        );
      } else {
        results = _recService.getPopularAttractions(
          landmarks: landmarks,
          userLatitude: _userLat,
          userLongitude: _userLon,
        );
      }

      if (results.isEmpty) {
        results = _recService.getPopularAttractions(
          landmarks: landmarks,
          userLatitude: _userLat,
          userLongitude: _userLon,
        );
      }

      // Take top 6 recommendations
      _recommendations = results.take(6).toList();

      // Fetch weather for each unique city/coordinate in parallel
      for (final rec in _recommendations) {
        final lm = rec.landmark;
        final key = '${lm.latitude.toStringAsFixed(2)},${lm.longitude.toStringAsFixed(2)}';
        if (!_weatherCache.containsKey(key)) {
          _weatherService.getWeatherWithFallback(lm.latitude, lm.longitude).then((w) {
            if (mounted) {
              setState(() {
                _weatherCache[key] = w;
              });
            }
          });
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('Error loading recommended places: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _getWeatherIcon(String condition) {
    final c = condition.toLowerCase();
    if (c.contains('sun') || c.contains('clear')) return '☀️';
    if (c.contains('rain') || c.contains('drizzle')) return '🌧️';
    if (c.contains('storm') || c.contains('thunder')) return '⛈️';
    if (c.contains('snow')) return '❄️';
    if (c.contains('fog') || c.contains('mist')) return '🌫️';
    return '⛅';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) _buildHeader(),
          const SizedBox(height: 12),
          const SizedBox(
            height: 220,
            child: Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2, color: EthioColors.forest),
              ),
            ),
          ),
        ],
      );
    }

    if (_recommendations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showHeader) _buildHeader(),
        const SizedBox(height: 12),
        SizedBox(
          height: 248,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: _recommendations.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final rec = _recommendations[index];
              final lm = rec.landmark;
              final key = '${lm.latitude.toStringAsFixed(2)},${lm.longitude.toStringAsFixed(2)}';
              final weather = _weatherCache[key];

              return _RecommendedCard(
                recommendation: rec,
                weather: weather,
                weatherIcon: weather != null ? _getWeatherIcon(weather.condition) : '☀️',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => LandmarkDetailPage(landmark: lm)),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? EthioColors.skyAccent : EthioColors.forest;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 16, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.title.isNotEmpty
                      ? widget.title
                      : context.l10n.dashRecommendedPlaces,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RecommendationsPage()),
            );
          },
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: accent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l10n.dashSeeAll, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              SizedBox(width: 2),
              Icon(Icons.arrow_forward_ios_rounded, size: 11),
            ],
          ),
        ),
      ],
    );
  }
}

class _RecommendedCard extends StatelessWidget {
  final RecommendationResult recommendation;
  final WeatherData? weather;
  final String weatherIcon;
  final VoidCallback onTap;

  const _RecommendedCard({
    required this.recommendation,
    required this.weather,
    required this.weatherIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lm = recommendation.landmark;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? EthioColors.darkCard : Colors.white;
    final borderColor = isDark ? EthioColors.darkOutline : EthioColors.divider.withValues(alpha: 0.75);
    final titleColor = isDark ? EthioColors.darkText : EthioColors.charcoal;
    final mutedColor = isDark ? EthioColors.darkMuted : EthioColors.muted;
    final chipBg = isDark
        ? EthioColors.forestLight.withValues(alpha: 0.16)
        : EthioColors.sand;
    final chipText = isDark ? EthioColors.skyAccent : EthioColors.earth;

    return Container(
      width: 204,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: EthioColors.cardShadow,
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image container with temperature overlay
              Stack(
                children: [
                  PlaceImage(
                    landmark: lm,
                    height: 118,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  // Weather / Temperature badge at top right
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(weatherIcon, style: const TextStyle(fontSize: 11.5)),
                          const SizedBox(width: 4),
                          Text(
                            weather != null ? '${weather!.temperature.round()}°C' : '22°C',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Category tag at top left
                  if (lm.category.isNotEmpty)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 110),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: EthioColors.brandDeep.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            lm.category.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              // Content details
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lm.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.location_on_rounded, size: 12.5, color: mutedColor),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              lm.city.isNotEmpty ? lm.city : 'Ethiopia',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: mutedColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // Recommendation reason
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                        decoration: BoxDecoration(
                          color: chipBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.stars_rounded, size: 12, color: EthioColors.terracotta),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                recommendation.primaryReason,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: chipText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
