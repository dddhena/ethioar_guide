import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../l10n/l10n_context.dart';
import '../../models/landmark.dart';
import '../../models/tour_package.dart';
import '../../services/location_service.dart';
import '../../services/routing_service.dart';
import '../../services/theme_service.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/navigation/destination_preview_showcase.dart';
import '../../widgets/navigation/route_map_viewer.dart';
import 'ar_realtime_navigation_page.dart';
import '../guides/guides_list_page.dart';
import '../map_picker.dart';

enum JourneyContext {
  arDiscovery,
  guidedJourney,
}

class RoutePreviewPage extends StatefulWidget {
  final Landmark? destinationLandmark;
  final TourPackage? guidedTour;
  final LatLng? customStartLocation;
  final LatLng? customDestination;
  final String destinationTitle;
  final JourneyContext contextMode;

  const RoutePreviewPage({
    super.key,
    this.destinationLandmark,
    this.guidedTour,
    this.customStartLocation,
    this.customDestination,
    this.destinationTitle = 'Fasil Ghebbi',
    this.contextMode = JourneyContext.arDiscovery,
  });

  @override
  State<RoutePreviewPage> createState() => _RoutePreviewPageState();
}

class _RoutePreviewPageState extends State<RoutePreviewPage> with SingleTickerProviderStateMixin {
  final RoutingService _routingService = RoutingService();
  final ThemeService _themeService = ThemeService();
  final DraggableScrollableController _sheetController = DraggableScrollableController();

  late bool _isMoodfulMode;
  TravelMode _travelMode = TravelMode.driving;
  bool _isLoadingRoute = true;
  bool _isLocatingUser = false;
  bool _isUsingCurrentLocation = false;
  String _startLocationName = '';
  RouteResult? _routeResult;

  // Animation preview state
  bool _isPlayingPreview = false;
  double _animationProgress = 0.0; // 0.0 to 1.0
  double _playbackSpeed = 1.0; // 0.5x, 1.0x, 2.0x
  Timer? _animationTimer;

  LatLng? _currentAnimatedPos;
  double _currentAnimatedHeading = 0.0;

  // Start and End points
  late LatLng _startLocation;
  late LatLng _destinationLocation;
  List<LatLng> _guidedWaypoints = [];
  List<String> _guidedWaypointNames = [];

  @override
  void initState() {
    super.initState();
    _isMoodfulMode = _themeService.isDarkMode ||
        widget.contextMode == JourneyContext.arDiscovery;
    _initializeLocationsAndRoute();
  }

  @override
  void dispose() {
    _animationTimer?.cancel();
    _sheetController.dispose();
    super.dispose();
  }

  Future<void> _initializeLocationsAndRoute() async {
    // 1. Destination Setup
    if (widget.destinationLandmark != null) {
      _destinationLocation = LatLng(
        widget.destinationLandmark!.latitude,
        widget.destinationLandmark!.longitude,
      );
    } else if (widget.customDestination != null) {
      _destinationLocation = widget.customDestination!;
    } else {
      // Default to Fasil Ghebbi, Gondar (12.6074, 37.4697)
      _destinationLocation = const LatLng(12.6074, 37.4697);
    }

    // 2. Starting Point Setup:
    // If a custom start location is provided, use that.
    // Otherwise, use the user's flexible location (live GPS or selected reference location)!
    if (widget.customStartLocation != null) {
      _startLocation = widget.customStartLocation!;
      _startLocationName = l10nStatic.rpDepartureGps(LocationService.getNearestCity(_startLocation.latitude, _startLocation.longitude).name);
      _isUsingCurrentLocation = false;
      _isLocatingUser = false;
    } else {
      _startLocation = LocationService.currentLatLng;
      _startLocationName = LocationService.isUsingCustomLocation
          ? l10nStatic.rpDepartureNamed(LocationService.currentLocationName)
          : l10nStatic.nearbyMyLocation(LocationService.currentLocationName);
      _isUsingCurrentLocation = !LocationService.isUsingCustomLocation;
      _isLocatingUser = false;
    }

    if (widget.contextMode == JourneyContext.guidedJourney && widget.guidedTour != null) {
      _setupGuidedTourWaypoints();
    }

    await _loadRoute();

    // In background, ensure live GPS is fresh if user is not in custom mode
    if (widget.customStartLocation == null && !LocationService.isUsingCustomLocation) {
      _refreshCurrentLocationSilently();
    }
  }

  Future<void> _refreshCurrentLocationSilently() async {
    try {
      final currentPos = await LocationService.getCurrentUserLocation(forceRefresh: true);
      if (mounted && currentPos != null && !LocationService.isUsingCustomLocation && widget.customStartLocation == null) {
        if (_startLocation.latitude != currentPos.latitude || _startLocation.longitude != currentPos.longitude) {
          setState(() {
            _startLocation = currentPos;
            _startLocationName = l10nStatic.nearbyMyLocation(LocationService.currentLocationName);
            _isUsingCurrentLocation = true;
          });
          if (widget.contextMode == JourneyContext.guidedJourney && widget.guidedTour != null) {
            _setupGuidedTourWaypoints();
          }
          await _loadRoute();
        }
      }
    } catch (_) {}
  }

  Future<void> _refreshCurrentLocation() async {
    setState(() {
      _isLocatingUser = true;
      _isLoadingRoute = true;
      _stopAnimation();
    });

    LocationService.resetToLiveGps();
    final currentPos = await LocationService.getCurrentUserLocation(forceRefresh: true);
    if (!mounted) return;

    if (currentPos != null) {
      setState(() {
        _startLocation = currentPos;
        _startLocationName = l10nStatic.nearbyMyLocation(LocationService.currentLocationName);
        _isUsingCurrentLocation = true;
        _isLocatingUser = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.gps_fixed_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Text(context.l10n.rpDepartureUpdated(LocationService.currentLocationName)),
            ],
          ),
          backgroundColor: EthioColors.forest,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      setState(() {
        _isLocatingUser = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.location_off_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(context.l10n.rpGpsFail)),
            ],
          ),
          backgroundColor: EthioColors.terracotta,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 3),
        ),
      );
    }

    if (widget.contextMode == JourneyContext.guidedJourney && widget.guidedTour != null) {
      _setupGuidedTourWaypoints();
    }

    await _loadRoute();
  }

  void _showDeparturePointPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: EthioColors.forest.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.edit_location_alt_rounded, color: EthioColors.forest, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.rpChooseDeparture,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: EthioColors.charcoal),
                          ),
                          Text(
                            context.l10n.rpChooseDepartureSub,
                            style: const TextStyle(fontSize: 12, color: EthioColors.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Option 1: Live GPS
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE8F5E9),
                    child: Icon(Icons.my_location_rounded, color: EthioColors.forest),
                  ),
                  title: Text(context.l10n.rpLiveGps, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(context.l10n.rpDeviceLocation(LocationService.currentLocationName)),
                  trailing: _isUsingCurrentLocation ? const Icon(Icons.check_circle, color: EthioColors.forest) : null,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  tileColor: _isUsingCurrentLocation ? EthioColors.forest.withValues(alpha: 0.08) : null,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _refreshCurrentLocation();
                  },
                ),
                const SizedBox(height: 6),

                // Option 2: Pick on Map
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFF3E0),
                    child: Icon(Icons.map_rounded, color: EthioColors.terracotta),
                  ),
                  title: Text(context.l10n.rpTapMapTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(context.l10n.rpTapMapPoint),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    final selected = await Navigator.of(context).push<LatLng>(
                      MaterialPageRoute(
                        builder: (_) => MapPickerPage(initialPosition: _startLocation),
                      ),
                    );
                    if (selected != null && mounted) {
                      final nearest = LocationService.getNearestCity(selected.latitude, selected.longitude);
                      final name = context.l10n.rpCustomPin(nearest.name);
                      LocationService.setFlexibleLocation(selected, name);
                      setState(() {
                        _startLocation = selected;
                        _startLocationName = name;
                        _isUsingCurrentLocation = false;
                      });
                      if (widget.contextMode == JourneyContext.guidedJourney && widget.guidedTour != null) {
                        _setupGuidedTourWaypoints();
                      }
                      await _loadRoute();
                    }
                  },
                ),
                const Divider(height: 24),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Text(
                    context.l10n.rpExploreCities,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: EthioColors.earth),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: LocationService.ethiopianCities.length,
                    itemBuilder: (context, i) {
                      final city = LocationService.ethiopianCities[i];
                      final isSelected = _startLocationName.contains(city.name);
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          isSelected ? Icons.radio_button_checked : Icons.location_city_rounded,
                          color: isSelected ? EthioColors.forest : Colors.grey.shade600,
                          size: 20,
                        ),
                        title: Text(
                          city.name,
                          style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                        ),
                        subtitle: Text(
                          city.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: Text(
                          '${city.latitude.toStringAsFixed(2)}, ${city.longitude.toStringAsFixed(2)}',
                          style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                        ),
                        onTap: () {
                          Navigator.of(ctx).pop();
                          final cityLatLng = LatLng(city.latitude, city.longitude);
                          LocationService.setFlexibleLocation(cityLatLng, city.name);
                          setState(() {
                            _startLocation = cityLatLng;
                            _startLocationName = city.name;
                            _isUsingCurrentLocation = false;
                          });
                          if (widget.contextMode == JourneyContext.guidedJourney && widget.guidedTour != null) {
                            _setupGuidedTourWaypoints();
                          }
                          _loadRoute();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _swapStartAndDestination() {
    setState(() {
      final tempLoc = _startLocation;
      _startLocation = _destinationLocation;
      _startLocationName = _getDestinationName();
      _destinationLocation = tempLoc;
      _isUsingCurrentLocation = false;
    });

    if (widget.contextMode == JourneyContext.guidedJourney && widget.guidedTour != null) {
      _setupGuidedTourWaypoints();
    }
    _loadRoute();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.rpSwapped),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _setupGuidedTourWaypoints() {
    final dLat = _destinationLocation.latitude - _startLocation.latitude;
    final dLon = _destinationLocation.longitude - _startLocation.longitude;

    _guidedWaypoints = [
      LatLng(_startLocation.latitude + dLat * 0.25, _startLocation.longitude + dLon * 0.25),
      LatLng(_startLocation.latitude + dLat * 0.60, _startLocation.longitude + dLon * 0.60),
      LatLng(_startLocation.latitude + dLat * 0.85, _startLocation.longitude + dLon * 0.85),
    ];
    _guidedWaypointNames = [
      l10nStatic.rpGuideMeetingPoint(widget.guidedTour?.name ?? 'Gondar Plaza'),
      l10nStatic.rpHistoricalStop,
      l10nStatic.rpScenicEntrance,
    ];
  }

  Future<void> _loadRoute() async {
    setState(() {
      _isLoadingRoute = true;
      _stopAnimation();
    });

    try {
      final route = await _routingService.calculateRoute(
        start: _startLocation,
        destination: _destinationLocation,
        mode: _travelMode,
        intermediateWaypoints: _guidedWaypoints.isNotEmpty ? _guidedWaypoints : null,
      );

      if (mounted) {
        setState(() {
          _routeResult = route;
          _isLoadingRoute = false;
          _currentAnimatedPos = route.polylinePoints.isNotEmpty ? route.polylinePoints.first : _startLocation;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingRoute = false);
      }
    }
  }

  void _onModeChanged(TravelMode mode) {
    if (_travelMode == mode) return;
    setState(() => _travelMode = mode);
    _loadRoute();
  }

  // Animation Preview Logic
  void _startOrResumeAnimation() {
    if (_routeResult == null || _routeResult!.polylinePoints.isEmpty) return;

    if (_animationProgress >= 1.0) {
      _animationProgress = 0.0;
    }

    setState(() => _isPlayingPreview = true);

    _animationTimer?.cancel();
    const intervalMs = 30; // Smooth ~33fps
    _animationTimer = Timer.periodic(const Duration(milliseconds: intervalMs), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final baseStep = 0.003;
      final step = baseStep * _playbackSpeed;

      setState(() {
        _animationProgress += step;

        if (_animationProgress >= 1.0) {
          _animationProgress = 1.0;
          _isPlayingPreview = false;
          timer.cancel();
          _updateAnimatedPositionAndHeading(1.0);
          _showArrivalSnackbar();
        } else {
          _updateAnimatedPositionAndHeading(_animationProgress);
        }
      });
    });
  }

  void _pauseAnimation() {
    _animationTimer?.cancel();
    setState(() => _isPlayingPreview = false);
  }

  void _restartAnimation() {
    _animationTimer?.cancel();
    setState(() {
      _animationProgress = 0.0;
      _isPlayingPreview = false;
      _updateAnimatedPositionAndHeading(0.0);
    });
    _startOrResumeAnimation();
  }

  void _stopAnimation() {
    _animationTimer?.cancel();
    _isPlayingPreview = false;
    _animationProgress = 0.0;
  }

  void _setSpeed(double speed) {
    setState(() => _playbackSpeed = speed);
    if (_isPlayingPreview) {
      _startOrResumeAnimation();
    }
  }

  void _updateAnimatedPositionAndHeading(double progress) {
    final points = _routeResult?.polylinePoints ?? [];
    if (points.length < 2) return;

    final exactIdx = progress * (points.length - 1);
    final idx1 = exactIdx.floor().clamp(0, points.length - 1);
    final idx2 = (idx1 + 1).clamp(0, points.length - 1);
    final fraction = exactIdx - idx1;

    final p1 = points[idx1];
    final p2 = points[idx2];

    final lat = p1.latitude + (p2.latitude - p1.latitude) * fraction;
    final lon = p1.longitude + (p2.longitude - p1.longitude) * fraction;
    _currentAnimatedPos = LatLng(lat, lon);

    final dy = p2.latitude - p1.latitude;
    final dx = (p2.longitude - p1.longitude) * math.cos(p1.latitude * math.pi / 180.0);
    _currentAnimatedHeading = math.atan2(dx, dy);
  }

  void _showArrivalSnackbar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: EthioColors.forest,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.l10n.rpRouteCompleted(_getDestinationName()),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getDestinationName() {
    if (widget.destinationLandmark != null) return widget.destinationLandmark!.name;
    if (widget.guidedTour != null) return widget.guidedTour!.name;
    return widget.destinationTitle;
  }

  void _startArJourney() {
    if (_routeResult == null) return;
    _stopAnimation();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ArRealtimeNavigationPage(
          destinationName: _getDestinationName(),
          destinationLocation: _destinationLocation,
          initialRouteResult: _routeResult!,
          destinationLandmark: widget.destinationLandmark,
          travelMode: _travelMode,
        ),
      ),
    );
  }

  void _startGuidedTourBooking() {
    _stopAnimation();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.person_pin_circle_rounded, color: EthioColors.forest, size: 28),
            const SizedBox(width: 10),
            Text(context.l10n.rpItineraryTitle),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.rpPreviewCompleted(_getDestinationName()),
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: EthioColors.sand.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.rpMeetingPoint(_getDestinationName()),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.rpCertifiedGuide,
                    style: const TextStyle(fontSize: 12, color: EthioColors.charcoal),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.rpStandardNav,
                    style: const TextStyle(fontSize: 12, color: EthioColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.commonClose),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: EthioColors.forest,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(context.l10n.rpMeetingConfirmed),
                  backgroundColor: EthioColors.forest,
                ),
              );
            },
            child: Text(context.l10n.rpConfirmMeeting),
          ),
        ],
      ),
    );
  }

  void _toggleMoodfulMode() {
    setState(() => _isMoodfulMode = !_isMoodfulMode);
  }

  void _expandDestinationSheet() {
    if (_sheetController.isAttached) {
      _sheetController.animateTo(
        0.78,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    final mood = _isMoodfulMode;

    return Scaffold(
      backgroundColor: mood ? const Color(0xFF0A0F14) : EthioColors.cream,
      appBar: AppBar(
        title: Text(context.l10n.rpPreviewTitle),
        backgroundColor: mood ? const Color(0xFF0E151E) : Colors.white,
        foregroundColor: mood ? Colors.white : EthioColors.charcoal,
        elevation: mood ? 0 : 1,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ActionChip(
              avatar: Icon(
                mood ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded,
                size: 16,
                color: mood ? Colors.amberAccent : EthioColors.earth,
              ),
              label: Text(
                mood ? context.l10n.rpMoodful : context.l10n.rpDay,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: mood ? Colors.white : EthioColors.charcoal,
                ),
              ),
              backgroundColor: mood
                  ? Colors.white.withValues(alpha: 0.1)
                  : EthioColors.sand,
              side: BorderSide(
                color: mood ? Colors.white24 : EthioColors.divider,
              ),
              onPressed: _toggleMoodfulMode,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: context.l10n.rpRefreshRoute,
            onPressed: _loadRoute,
          ),
        ],
      ),
      body: isDesktop ? _buildSplitDesktopLayout() : _buildMobileLayout(),
    );
  }

  Widget _buildSplitDesktopLayout() {
    final mood = _isMoodfulMode;
    return Container(
      decoration: mood
          ? const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF090E14), Color(0xFF0E1A20)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            )
          : null,
      child: Row(
        children: [
          // Left Sidebar: Google-Maps-style Place Preview + Route Controls
          SizedBox(
            width: 470,
            child: Container(
              color: mood ? const Color(0xFF0E151E) : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              child: SingleChildScrollView(
                child: _buildRouteControlDetails(isDesktop: true),
              ),
            ),
          ),
          VerticalDivider(
            width: 1,
            color: mood ? Colors.white12 : EthioColors.divider,
          ),
          // Right Side: Interactive Map
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: _buildMapSection(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout() {
    final mood = _isMoodfulMode;
    final summaryText = _routeResult != null
        ? _routeResult!.formattedSummary
        : (_isLoadingRoute ? context.l10n.rpCalculating : context.l10n.rpReady);

    return Stack(
      children: [
        // 1. Full-Bleed Interactive Map (Google Maps style)
        Positioned.fill(
          bottom: MediaQuery.of(context).size.height * 0.16,
          child: _buildMapSection(),
        ),

        // 2. Floating Top Glass Destination & Distance Pill
        Positioned(
          top: 10,
          left: 12,
          right: 12,
          child: GestureDetector(
            onTap: _expandDestinationSheet,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: mood
                        ? const Color(0xFF0E1620).withValues(alpha: 0.84)
                        : Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: mood
                          ? Colors.greenAccent.withValues(alpha: 0.28)
                          : EthioColors.divider,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: mood ? 0.35 : 0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: (widget.contextMode == JourneyContext.arDiscovery
                                  ? EthioColors.forestLight
                                  : EthioColors.terracotta)
                              .withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          widget.contextMode == JourneyContext.arDiscovery
                              ? Icons.view_in_ar_rounded
                              : Icons.route_rounded,
                          size: 18,
                          color: mood ? Colors.greenAccent : EthioColors.forest,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _getDestinationName(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: mood ? Colors.white : EthioColors.charcoal,
                              ),
                            ),
                            Text(
                              summaryText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: mood ? Colors.cyanAccent : EthioColors.forest,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: mood
                              ? Colors.white.withValues(alpha: 0.1)
                              : EthioColors.sand,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.keyboard_arrow_up_rounded,
                              size: 16,
                              color: mood ? Colors.white : EthioColors.charcoal,
                            ),
                            Text(
                              context.l10n.rpInfo,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: mood ? Colors.white : EthioColors.charcoal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // 3. Google Maps-style Draggable Bottom Sheet (Media + AR + Route Controls)
        DraggableScrollableSheet(
          controller: _sheetController,
          initialChildSize: 0.48,
          minChildSize: 0.22,
          maxChildSize: 0.92,
          snap: true,
          snapSizes: const [0.22, 0.48, 0.90],
          builder: (context, scrollController) {
            return ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: mood
                        ? const Color(0xFF0D141C).withValues(alpha: 0.94)
                        : Colors.white.withValues(alpha: 0.98),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                    border: Border(
                      top: BorderSide(
                        color: mood
                            ? Colors.greenAccent.withValues(alpha: 0.28)
                            : EthioColors.divider,
                        width: 1.2,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: mood ? 0.55 : 0.16),
                        blurRadius: 20,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4.5,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: mood ? Colors.white24 : Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      _buildRouteControlDetails(isDesktop: false),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildHeaderSummary() {
    final mood = _isMoodfulMode;
    final destName = _getDestinationName();
    final summaryText = _routeResult != null
        ? _routeResult!.formattedSummary
        : (_isLoadingRoute ? context.l10n.rpCalculating : context.l10n.rpReady);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: widget.contextMode == JourneyContext.arDiscovery
                    ? EthioColors.forestLight.withValues(alpha: mood ? 0.22 : 0.12)
                    : EthioColors.terracotta.withValues(alpha: mood ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.contextMode == JourneyContext.arDiscovery
                        ? Icons.view_in_ar_rounded
                        : Icons.groups_rounded,
                    size: 14,
                    color: widget.contextMode == JourneyContext.arDiscovery
                        ? (mood ? Colors.greenAccent : EthioColors.forest)
                        : EthioColors.terracotta,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.contextMode == JourneyContext.arDiscovery
                        ? context.l10n.rpArDiscovery
                        : (widget.guidedTour != null ? context.l10n.rpGuidedTour : context.l10n.rpStandardRoute),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: widget.contextMode == JourneyContext.arDiscovery
                          ? (mood ? Colors.greenAccent : EthioColors.forest)
                          : EthioColors.terracotta,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Icon(
              Icons.verified_rounded,
              size: 16,
              color: mood ? Colors.greenAccent : EthioColors.forest,
            ),
            const SizedBox(width: 4),
            Text(
              context.l10n.rpOsm,
              style: TextStyle(
                fontSize: 11,
                color: mood ? Colors.white60 : EthioColors.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          destName,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: mood ? Colors.white : EthioColors.charcoal,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(
              Icons.route_rounded,
              size: 16,
              color: mood ? Colors.cyanAccent : EthioColors.forest,
            ),
            const SizedBox(width: 6),
            Text(
              summaryText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: mood ? Colors.cyanAccent : EthioColors.charcoal,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMapSection() {
    final mood = _isMoodfulMode;
    if (_isLoadingRoute) {
      return Container(
        decoration: BoxDecoration(
          color: mood ? const Color(0xFF0E1620) : EthioColors.sand,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: mood ? Colors.greenAccent : EthioColors.forest,
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.rpCalculatingGeo,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: mood ? Colors.white70 : EthioColors.earth,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final points = _routeResult?.polylinePoints ?? [_startLocation, _destinationLocation];

    return RouteMapViewer(
      polylinePoints: points,
      startLocation: _startLocation,
      endLocation: _destinationLocation,
      waypoints: _guidedWaypoints,
      waypointLabels: _guidedWaypointNames,
      animatedMarkerPosition: _currentAnimatedPos,
      animatedMarkerHeading: _currentAnimatedHeading,
      travelMode: _travelMode,
      startLabel: _startLocationName,
      destinationLabel: _getDestinationName(),
      isPreviewMode: true,
      onRecenter: () {},
    );
  }

  Widget _buildOriginDestinationCard() {
    final mood = _isMoodfulMode;
    final cardBg = mood
        ? Colors.white.withValues(alpha: 0.05)
        : const Color(0xFFFBF8F2);
    final border = mood ? Colors.white12 : EthioColors.divider;
    final titleColor = mood ? Colors.white : EthioColors.charcoal;
    final labelColor = mood ? Colors.white54 : EthioColors.muted;
    final accent = mood ? Colors.greenAccent : EthioColors.forest;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _isUsingCurrentLocation
                      ? accent.withValues(alpha: 0.16)
                      : (mood ? Colors.white10 : EthioColors.sand),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isUsingCurrentLocation ? Icons.my_location_rounded : Icons.place_outlined,
                  size: 16,
                  color: _isUsingCurrentLocation ? accent : titleColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          context.l10n.rpStartingPointLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: labelColor,
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (_isLocatingUser) ...[
                          SizedBox(
                            width: 10,
                            height: 10,
                            child: CircularProgressIndicator(strokeWidth: 1.5, color: accent),
                          ),
                        ] else if (_isUsingCurrentLocation) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              context.l10n.rpLiveGps,
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: accent),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _startLocationName,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      visualDensity: VisualDensity.compact,
                      foregroundColor: accent,
                    ),
                    icon: const Icon(Icons.edit_location_alt_rounded, size: 16),
                    label: Text(context.l10n.rpChange, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    onPressed: _showDeparturePointPicker,
                  ),
                  IconButton(
                    icon: _isLocatingUser
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: accent),
                          )
                        : Icon(Icons.gps_fixed_rounded, size: 18, color: accent),
                    tooltip: context.l10n.rpResetGps,
                    onPressed: _isLocatingUser ? null : _refreshCurrentLocation,
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 14, top: 2, bottom: 2),
            child: Row(
              children: [
                Container(
                  width: 2,
                  height: 18,
                  color: border,
                ),
                const SizedBox(width: 10),
                InkWell(
                  onTap: _swapStartAndDestination,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: mood ? Colors.white10 : Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.swap_vert_rounded, size: 14, color: accent),
                        const SizedBox(width: 4),
                        Text(
                          context.l10n.rpSwapDirection,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: titleColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  size: 16,
                  color: Colors.redAccent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.rpDestination,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: labelColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _getDestinationName(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRouteControlDetails({required bool isDesktop}) {
    final mood = _isMoodfulMode;
    final routeSummary = _routeResult != null
        ? _routeResult!.formattedSummary
        : (_isLoadingRoute ? context.l10n.rpCalculatingRoute : '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isDesktop) ...[
          _buildHeaderSummary(),
          Divider(height: 26, color: mood ? Colors.white12 : EthioColors.divider),
        ],

        // 0. Google Maps-style Destination Rich Media & AR Showcase
        DestinationPreviewShowcase(
          landmark: widget.destinationLandmark,
          destinationTitle: _getDestinationName(),
          routeSummary: routeSummary,
          isMoodful: mood,
          showArActions: widget.contextMode == JourneyContext.arDiscovery,
        ),

        Divider(height: 28, color: mood ? Colors.white12 : EthioColors.divider),

        // 1. Origin & Destination Summary Card
        _buildOriginDestinationCard(),

        const SizedBox(height: 16),

        // 2. Transportation Mode Selector
        Text(
          context.l10n.rpTransportMode,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
            color: mood ? Colors.white60 : EthioColors.muted,
          ),
        ),
        const SizedBox(height: 10),
        _buildTransportationSelector(),

        const SizedBox(height: 18),

        // 3. Route Animation Controls
        _buildAnimationControlsCard(),

        const SizedBox(height: 18),

        // 4. Guided Tour Waypoint Sequence (only when previewing an active guided tour package)
        if (widget.contextMode == JourneyContext.guidedJourney && widget.guidedTour != null) ...[
          _buildGuidedTourSequenceCard(),
          const SizedBox(height: 18),
        ],

        // 5. Turn-by-Turn Maneuvers Preview Accordion
        if (_routeResult != null && _routeResult!.steps.isNotEmpty) ...[
          _buildTurnByTurnPreview(),
          const SizedBox(height: 18),
        ],

        // 6. Primary Action Button
        _buildPrimaryActionButton(),
      ],
    );
  }

  Widget _buildTransportationSelector() {
    final mood = _isMoodfulMode;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: mood ? Colors.white.withValues(alpha: 0.06) : EthioColors.sand,
        borderRadius: BorderRadius.circular(16),
        border: mood ? Border.all(color: Colors.white12) : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildModeTab(
              mode: TravelMode.driving,
              icon: Icons.directions_car_rounded,
              label: context.l10n.rpDrive,
              isSelected: _travelMode == TravelMode.driving,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _buildModeTab(
              mode: TravelMode.walking,
              icon: Icons.directions_walk_rounded,
              label: context.l10n.rpWalk,
              isSelected: _travelMode == TravelMode.walking,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeTab({
    required TravelMode mode,
    required IconData icon,
    required String label,
    required bool isSelected,
  }) {
    final mood = _isMoodfulMode;
    final unselectedColor = mood ? Colors.white70 : EthioColors.charcoal;
    return InkWell(
      onTap: () => _onModeChanged(mode),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? (mood ? EthioColors.forestLight : EthioColors.forest)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: EthioColors.forest.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? Colors.white : unselectedColor,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : unselectedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimationControlsCard() {
    final mood = _isMoodfulMode;
    final accent = mood ? Colors.greenAccent : EthioColors.forest;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: mood ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFFBF8F2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: mood ? Colors.white12 : EthioColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.smart_display_rounded, color: accent, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.rpRouteAnimation,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: accent,
                      ),
                    ),
                    Text(
                      context.l10n.rpRouteAnimationSub,
                      style: TextStyle(
                        fontSize: 11,
                        color: mood ? Colors.white60 : EthioColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _animationProgress,
              minHeight: 6,
              backgroundColor: mood ? Colors.white12 : EthioColors.divider,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: mood ? EthioColors.forestLight : EthioColors.forest,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _isPlayingPreview ? _pauseAnimation : _startOrResumeAnimation,
                icon: Icon(
                  _isPlayingPreview ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 20,
                ),
                label: Text(
                  _isPlayingPreview
                      ? context.l10n.rpPause
                      : (_animationProgress > 0 ? context.l10n.rpResume : context.l10n.rpPreview),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: mood ? Colors.white : EthioColors.charcoal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  side: BorderSide(color: mood ? Colors.white24 : EthioColors.divider),
                ),
                onPressed: _restartAnimation,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.restart_alt_rounded, size: 18),
                    const SizedBox(width: 4),
                    Text(context.l10n.rpRestart, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const Spacer(),
              _buildSpeedChip(0.5),
              const SizedBox(width: 4),
              _buildSpeedChip(1.0),
              const SizedBox(width: 4),
              _buildSpeedChip(2.0),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSpeedChip(double speed) {
    final mood = _isMoodfulMode;
    final isSelected = _playbackSpeed == speed;
    return InkWell(
      onTap: () => _setSpeed(speed),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? (mood ? Colors.greenAccent : EthioColors.charcoal)
              : (mood ? Colors.white10 : EthioColors.sand),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '$speed×',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isSelected
                ? (mood ? const Color(0xFF0A141C) : Colors.white)
                : (mood ? Colors.white70 : EthioColors.charcoal),
          ),
        ),
      ),
    );
  }

  Widget _buildGuidedTourSequenceCard() {
    final mood = _isMoodfulMode;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: mood ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: mood ? Colors.white12 : EthioColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timeline_rounded, color: EthioColors.terracotta, size: 18),
              const SizedBox(width: 6),
              Text(
                context.l10n.rpItinerary,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: EthioColors.terracotta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildSequenceRow(icon: Icons.person_pin_circle_rounded, text: context.l10n.rpTouristStart(_startLocationName), isFirst: true),
          if (widget.guidedTour != null && widget.guidedTour!.attractions.isNotEmpty)
            for (var i = 0; i < widget.guidedTour!.attractions.length; i++)
              _buildSequenceRow(
                icon: i == widget.guidedTour!.attractions.length - 1
                    ? Icons.flag_rounded
                    : Icons.account_balance_rounded,
                text: widget.guidedTour!.attractions[i],
                isLast: i == widget.guidedTour!.attractions.length - 1,
              )
          else
            _buildSequenceRow(icon: Icons.flag_rounded, text: context.l10n.rpDestLabel(_getDestinationName()), isLast: true),
        ],
      ),
    );
  }

  Widget _buildSequenceRow({
    required IconData icon,
    required String text,
    bool isFirst = false,
    bool isLast = false,
  }) {
    final mood = _isMoodfulMode;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: isLast
                ? (mood ? Colors.greenAccent : EthioColors.forest)
                : (mood ? Colors.white60 : EthioColors.stone),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isLast ? FontWeight.bold : FontWeight.w500,
                color: isLast
                    ? (mood ? Colors.greenAccent : EthioColors.forest)
                    : (mood ? Colors.white70 : EthioColors.charcoal),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTurnByTurnPreview() {
    final mood = _isMoodfulMode;
    final steps = _routeResult?.steps ?? [];
    final borderColor = mood ? Colors.white12 : EthioColors.divider;
    return ExpansionTile(
      iconColor: mood ? Colors.white70 : EthioColors.charcoal,
      collapsedIconColor: mood ? Colors.white60 : EthioColors.charcoal,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor),
      ),
      collapsedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor),
      ),
      tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Icon(
        Icons.turn_right_rounded,
        color: mood ? Colors.greenAccent : EthioColors.forest,
      ),
      title: Text(
        context.l10n.rpSteps(steps.length),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
          color: mood ? Colors.white : EthioColors.charcoal,
        ),
      ),
      subtitle: Text(
        context.l10n.rpTtSub,
        style: TextStyle(
          fontSize: 11,
          color: mood ? Colors.white60 : EthioColors.muted,
        ),
      ),
      children: steps.map((step) {
        return ListTile(
          dense: true,
          leading: _getManeuverIcon(step.maneuverType),
          title: Text(
            step.instruction,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: mood ? Colors.white : EthioColors.charcoal,
            ),
          ),
          trailing: Text(
            step.formattedDistance,
            style: TextStyle(
              fontSize: 12,
              color: mood ? Colors.white60 : EthioColors.muted,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _getManeuverIcon(ManeuverType type) {
    switch (type) {
      case ManeuverType.depart:
        return const Icon(Icons.navigation_rounded, size: 18, color: EthioColors.forest);
      case ManeuverType.turnRight:
      case ManeuverType.turnSharpRight:
      case ManeuverType.turnSlightRight:
        return const Icon(Icons.turn_right_rounded, size: 18, color: EthioColors.terracotta);
      case ManeuverType.turnLeft:
      case ManeuverType.turnSharpLeft:
      case ManeuverType.turnSlightLeft:
        return const Icon(Icons.turn_left_rounded, size: 18, color: EthioColors.terracotta);
      case ManeuverType.roundabout:
        return const Icon(Icons.rotate_right_rounded, size: 18, color: EthioColors.slate);
      case ManeuverType.arrive:
        return const Icon(Icons.flag_rounded, size: 18, color: Colors.red);
      default:
        return const Icon(Icons.straight_rounded, size: 18, color: EthioColors.forest);
    }
  }

  Widget _buildPrimaryActionButton() {
    if (widget.contextMode == JourneyContext.arDiscovery) {
      return ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: EthioColors.forest,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 3,
        ),
        onPressed: _startArJourney,
        icon: const Icon(Icons.view_in_ar_rounded, size: 22),
        label: Text(
          context.l10n.rpStartAr,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      );
    }

    if (widget.guidedTour != null) {
      return ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: EthioColors.earth,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 3,
        ),
        onPressed: _startGuidedTourBooking,
        icon: const Icon(Icons.groups_rounded, size: 22),
        label: Text(
          context.l10n.rpBookGuided,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: EthioColors.forest,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 3,
          ),
          onPressed: _isPlayingPreview ? _pauseAnimation : _startOrResumeAnimation,
          icon: Icon(_isPlayingPreview ? Icons.pause_rounded : Icons.map_rounded, size: 22),
          label: Text(
            _isPlayingPreview ? context.l10n.rpPauseMap : context.l10n.rpFollowMap,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, letterSpacing: 0.4),
          ),
        ),
        if (widget.destinationLandmark != null) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: EthioColors.earth,
              side: const BorderSide(color: EthioColors.earth),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GuidesListPage()),
              );
            },
            icon: const Icon(Icons.hiking_rounded, size: 20),
            label: Text(
              context.l10n.rpFindGuide,
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ],
    );
  }
}
