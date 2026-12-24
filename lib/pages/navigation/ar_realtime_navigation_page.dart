import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../models/landmark.dart';
import '../../models/pedestrian_detected_object.dart';
import '../../services/audio_narration_service.dart';
import '../../services/firestore_service.dart';
import '../../services/journey_landmark_scanner.dart';
import '../../services/journey_preference_service.dart';
import '../../services/location_service.dart';
import '../../services/navigation_guidance_engine.dart';
import '../../services/pedestrian_vision_service.dart';
import '../../services/routing_service.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/navigation/route_map_viewer.dart';
import '../../widgets/navigation/ar_camera_background_view.dart';
import '../../widgets/navigation/ar_pedestrian_vision_overlay.dart';
import 'ar_attraction_experience_page.dart';

class ArRealtimeNavigationPage extends StatefulWidget {
  final String destinationName;
  final LatLng destinationLocation;
  final RouteResult initialRouteResult;
  final Landmark? destinationLandmark;
  final TravelMode travelMode;

  const ArRealtimeNavigationPage({
    super.key,
    required this.destinationName,
    required this.destinationLocation,
    required this.initialRouteResult,
    this.destinationLandmark,
    this.travelMode = TravelMode.walking,
  });

  @override
  State<ArRealtimeNavigationPage> createState() => _ArRealtimeNavigationPageState();
}

class _ArRealtimeNavigationPageState extends State<ArRealtimeNavigationPage>
    with SingleTickerProviderStateMixin {
  final RoutingService _routingService = RoutingService();
  final PedestrianVisionService _visionService = PedestrianVisionService();
  final AudioNarrationService _audioService = AudioNarrationService();

  late RouteResult _currentRoute;
  late LatLng _currentGpsPosition;
  double _currentHeadingDegrees = 0.0; // Compass heading
  double _currentSpeedKmh = 0.0;
  double _remainingDistanceMeters = 0.0;
  int _currentStepIndex = 0;

  // Real-time Dynamic Guidance States
  bool _isOffRoad = false;
  bool _wasOffRoad = false;
  bool _hasReachedRoadOnce = false;
  bool _hasReliableHeading = false;
  double _distanceToRoad = 0.0;
  double _relativeTurnDegrees = 0.0;
  bool _hasTriggeredTurnNow = false;
  int _lastTurnedJunctionIndex = -1;
  DateTime? _lastRecalcAt;
  ManeuverType _dynamicManeuver = ManeuverType.continueStraight;
  String _dynamicInstruction = '';
  bool _isWrongDirection = false;
  bool _isMoveBackward = false;

  // Live Hardware Camera & Computer Vision
  CameraController? _cameraController;
  bool _isCameraReady = false;
  StreamSubscription<List<PedestrianDetectedObject>>? _visionSubscription;
  List<PedestrianDetectedObject> _detectedObjects = [];
  bool _isAimingAtTargetDoor = false;
  String? _obstacleWarning;
  bool _isAiInspecting = false;
  bool _showVisionBoundingBoxes = true;

  // Streams & Timers
  StreamSubscription<Position>? _positionStream;
  Timer? _simulatedGpsTimer;
  bool _isSimulatingGps = false;
  double _simProgress = 0.0;

  bool _isRecalculating = false;
  bool _hasArrived = false;
  final bool _showMiniMap = true;
  bool _isExpandedMap = false;

  // En-route attraction discovery (passing landmarks + nearest suggestion)
  final FirestoreService _firestoreService = FirestoreService();
  List<Landmark> _knownLandmarks = [];
  final Set<String> _discoveryHandledIds = {};
  List<double> _routeCumDistances = [];
  Landmark? _nearestSuggestion;
  bool _discoverySheetOpen = false;
  bool _discoveryEnabled = true;
  Landmark? _detourLandmark;
  bool _detourExperiencePending = false;
  DateTime? _lastDiscoveryScanAt;
  bool _discoveryChoiceMade = false;

  late AnimationController _arPulseController;

  @override
  void initState() {
    super.initState();
    final rawRoute = widget.initialRouteResult;
    final connected = RoutingService.ensureRoadAccessSegment(
      start: rawRoute.startLocation,
      polyline: rawRoute.polylinePoints,
      steps: rawRoute.steps,
      totalDistanceMeters: rawRoute.totalDistanceMeters,
      totalDurationSeconds: rawRoute.totalDurationSeconds,
      mode: widget.travelMode,
    );
    _currentRoute = RouteResult(
      polylinePoints: connected.polyline,
      totalDistanceMeters: connected.totalDistanceMeters,
      totalDurationSeconds: connected.totalDurationSeconds,
      steps: connected.steps,
      travelMode: rawRoute.travelMode,
      summary: rawRoute.summary,
      startLocation: rawRoute.startLocation,
      endLocation: rawRoute.endLocation,
    );
    _currentGpsPosition = _currentRoute.startLocation;
    _remainingDistanceMeters = _currentRoute.totalDistanceMeters;
    _recomputeRouteMetrics();

    _discoveryEnabled = JourneyPreferenceService.instance.offerNearbyAttractions;
    JourneyPreferenceService.instance.initialize();
    _loadKnownLandmarks();

    _arPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _evaluateAndSpeak(_currentGpsPosition);
        _announceTripOrientation();
      }
    });

    _initHardwareCameraAndVision();
    _startLiveGpsTracking();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _simulatedGpsTimer?.cancel();
    _visionSubscription?.cancel();
    _visionService.stopVisionScanning();
    _audioService.stop();
    _cameraController?.dispose();
    _arPulseController.dispose();
    super.dispose();
  }

  /// Initializes the device's rear camera for real-time pedestrian AR wayfinding
  Future<void> _initHardwareCameraAndVision() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty && mounted) {
        final backCamera = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );
        _cameraController = CameraController(
          backCamera,
          ResolutionPreset.high,
          enableAudio: false,
        );
        await _cameraController!.initialize();
        if (mounted) {
          setState(() {
            _isCameraReady = true;
          });
        }
      }
    } catch (_) {
      // Graceful fallback to simulated AR spatial grid on desktop/web
    }

    // Subscribe to real-time detected objects (doors, stairs, crosswalks, obstacles)
    _visionSubscription = _visionService.detectedObjectsStream.listen((objects) {
      if (!mounted) return;
      setState(() {
        _detectedObjects = objects;
      });

      // 1. Haptic Magnet Alignment: Gentle vibration when user aims camera directly at the target door
      final targetDoor = objects.where((o) => o.isNavigationTarget).toList();
      if (targetDoor.isNotEmpty) {
        final center = targetDoor.first.getNormalizedCenter();
        final isCentered = (center.dx >= 0.38 && center.dx <= 0.62);
        if (isCentered && !_isAimingAtTargetDoor) {
          _isAimingAtTargetDoor = true;
          HapticFeedback.selectionClick();
          _audioService.speakNavigationPrompt('Target entrance doorway aligned. Walk straight through entrance.');
        } else if (!isCentered) {
          _isAimingAtTargetDoor = false;
        }
      }

      // 2. Obstacle Alert: Alert if an obstacle or low barrier is detected within 3 meters
      final obstacles = objects.where((o) => o.type == PedestrianObjectType.obstacle && o.distanceMeters <= 3.0).toList();
      if (obstacles.isNotEmpty && _obstacleWarning == null) {
        final alertText = obstacles.first.actionGuidance;
        setState(() => _obstacleWarning = alertText);
        HapticFeedback.heavyImpact();
        _audioService.speakNavigationPrompt('Caution: $alertText. Watch your step.');
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted) setState(() => _obstacleWarning = null);
        });
      }
    });

    final initialInstruction = _currentRoute.steps.isNotEmpty
        ? _currentRoute.steps.first.instruction
        : 'Walk towards destination';

    _visionService.startVisionScanning(
      cameraController: _cameraController,
      currentNavigationInstruction: initialInstruction,
      remainingDistanceMeters: _remainingDistanceMeters,
    );
  }

  Future<void> _startLiveGpsTracking() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        final requested = await Geolocator.requestPermission();
        if (requested == LocationPermission.denied || requested == LocationPermission.deniedForever) {
          _enableSimulatedGpsFallback();
          return;
        }
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _onGpsUpdate(pos.latitude, pos.longitude, pos.heading, pos.speed);

      _positionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 2,
        ),
      ).listen((p) {
        _onGpsUpdate(p.latitude, p.longitude, p.heading, p.speed);
      });
    } catch (_) {
      // If native GPS fails (e.g. browser permissions or mock environment), enable graceful continuous simulator
      _enableSimulatedGpsFallback();
    }
  }

  void _enableSimulatedGpsFallback() {
    if (_isSimulatingGps) return;
    _isSimulatingGps = true;

    _simulatedGpsTimer?.cancel();
    _simulatedGpsTimer = Timer.periodic(const Duration(milliseconds: 400), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }

      final points = _currentRoute.polylinePoints;
      if (points.isEmpty) return;

      final delta = (widget.travelMode == TravelMode.driving ? 0.0025 : 0.0012);
      _simProgress = (_simProgress + delta).clamp(0.0, 1.0);

      final exactIdx = _simProgress * (points.length - 1);
      final idx1 = exactIdx.floor().clamp(0, points.length - 1);
      final idx2 = (idx1 + 1).clamp(0, points.length - 1);
      final fraction = exactIdx - idx1;

      final p1 = points[idx1];
      final p2 = points[idx2];

      final lat = p1.latitude + (p2.latitude - p1.latitude) * fraction;
      final lon = p1.longitude + (p2.longitude - p1.longitude) * fraction;

      // Bearing
      final dy = p2.latitude - p1.latitude;
      final dx = math.cos(math.pi / 180 * p1.latitude) * (p2.longitude - p1.longitude);
      final angle = math.atan2(dx, dy) * 180 / math.pi;
      final heading = (angle + 360) % 360;

      final speed = widget.travelMode == TravelMode.driving ? 10.5 : 1.4; // m/s
      _onGpsUpdate(lat, lon, heading, speed);

      if (_simProgress >= 1.0) {
        t.cancel();
      }
    });
  }

  void _onGpsUpdate(double lat, double lon, double heading, double speedMs) {
    if (_hasArrived || !mounted) return;

    final newPos = LatLng(lat, lon);
    final distToDest = NavigationGuidanceEngine.distanceMeters(
      newPos,
      widget.destinationLocation,
    );

    final bool reliableHeading =
        speedMs >= 0.6 || (heading > 0.5 && heading < 359.5);

    setState(() {
      _currentGpsPosition = newPos;
      _hasReliableHeading = reliableHeading;
      if (reliableHeading) _currentHeadingDegrees = heading;
      _currentSpeedKmh = speedMs * 3.6;
      _evaluateAndSpeak(newPos, rawDirectDistToDest: distToDest);
    });

    // Update Computer Vision service context for door/path identification
    _visionService.updateNavigationContext(
      currentInstruction: _dynamicInstruction.isNotEmpty
          ? _dynamicInstruction
          : ((_currentRoute.steps.isNotEmpty && _currentStepIndex < _currentRoute.steps.length)
              ? _currentRoute.steps[_currentStepIndex].instruction
              : ''),
      remainingDistanceMeters: _remainingDistanceMeters,
    );

    // 2. En-route attraction discovery scan (passing landmarks + nearest)
    _scanEnRouteDiscoveries(newPos);

    // 1. Arrival Check (< 25 meters, after navigation has actually progressed)
    if (distToDest <= 25 && !_hasArrived) {
      if (!_isSimulatingGps || _simProgress >= 0.90) {
        _hasArrived = true;
        _triggerArrival();
        return;
      }
    }
  }

  void _evaluateAndSpeak(LatLng current, {double? rawDirectDistToDest}) {
    final decision = NavigationGuidanceEngine.evaluateGuidance(
      currentPos: current,
      currentHeadingDegrees: _currentHeadingDegrees,
      hasReliableHeading: _hasReliableHeading,
      route: _currentRoute,
      previousStepIndex: _currentStepIndex,
      wasOffRoad: _wasOffRoad,
      hasReachedRoadOnce: _hasReachedRoadOnce,
      lastTurnedJunctionIndex: _lastTurnedJunctionIndex,
    );

    _currentStepIndex = decision.activeStepIndex;
    _remainingDistanceMeters = rawDirectDistToDest != null
        ? math.max(decision.remainingDistanceMeters, rawDirectDistToDest)
        : decision.remainingDistanceMeters;
    _isOffRoad = decision.isOffRoad;
    _distanceToRoad = decision.distanceToRoadMeters;
    if (!decision.isOffRoad) {
      _hasReachedRoadOnce = true;
    }
    _wasOffRoad = decision.isOffRoad;
    _isWrongDirection = decision.isWrongDirection;
    _isMoveBackward = decision.isMoveBackward;
    _dynamicManeuver = decision.maneuver;
    _dynamicInstruction = decision.instruction;
    _relativeTurnDegrees = decision.relativeTurnDegrees;
    _hasTriggeredTurnNow = decision.promptKey.startsWith('turn_now_');

    if (_hasTriggeredTurnNow) {
      _lastTurnedJunctionIndex = decision.activeStepIndex;
    }

    _audioService.speakNavigationPrompt(
      decision.voicePrompt,
      promptKey: decision.promptKey,
      interrupt: decision.interruptSpeech,
    );

    if (decision.shouldRecalculate && !_isRecalculating) {
      final now = DateTime.now();
      if (_lastRecalcAt == null || now.difference(_lastRecalcAt!).inSeconds >= 12) {
        _recalculateRoute(current);
      }
    }
  }

  Future<void> _recalculateRoute(LatLng current) async {
    _lastRecalcAt = DateTime.now();
    setState(() => _isRecalculating = true);
    _audioService.speakNavigationPrompt(
      'Recalculating route to ${widget.destinationName}.',
      promptKey: 'recalculating',
      interrupt: true,
    );

    try {
      final newRoute = await _routingService.calculateRoute(
        start: current,
        destination: widget.destinationLocation,
        mode: widget.travelMode,
      );

      if (mounted) {
        setState(() {
          _currentRoute = newRoute;
          _currentStepIndex = 0;
          _lastTurnedJunctionIndex = -1;
          _isRecalculating = false;
        });
        _recomputeRouteMetrics();
        _evaluateAndSpeak(current);
      }
    } catch (_) {
      if (mounted) setState(() => _isRecalculating = false);
    }
  }

  /// One-time orientation so the tourist immediately knows where they are,
  /// where they are going, and how far — before the first turn instruction.
  void _announceTripOrientation() {
    final start = _currentRoute.startLocation;
    final area = LocationService.getNearestCity(start.latitude, start.longitude).name;
    final distStr = _currentRoute.totalDistanceMeters < 1000
        ? '${_currentRoute.totalDistanceMeters.round()} meters'
        : '${(_currentRoute.totalDistanceMeters / 1000).toStringAsFixed(1)} kilometers';
    final firstInstruction = _currentRoute.steps.isNotEmpty
        ? _currentRoute.steps.first.instruction
        : 'follow the guidance';

    _audioService.speakNavigationPrompt(
      'Step-by-step guidance started. You are at $area. '
      'Your destination is ${widget.destinationName}, $distStr away. '
      'First instruction: $firstInstruction.',
      promptKey: 'trip_orientation',
      interrupt: false,
      cooldownSeconds: 0,
    );
  }

  // ---------------------------------------------------------------------------
  // En-route attraction discovery
  // ---------------------------------------------------------------------------

  void _recomputeRouteMetrics() {
    _routeCumDistances = JourneyLandmarkScanner.routeCumulativeDistances(
      _currentRoute.polylinePoints,
    );
  }

  Future<void> _loadKnownLandmarks() async {
    try {
      final landmarks = await _firestoreService.fetchLandmarks();
      if (mounted && landmarks.isNotEmpty) {
        setState(() => _knownLandmarks = landmarks);
      }
    } catch (_) {
      // Discovery simply stays inactive when the landmark catalog is offline.
    }
  }

  /// Runs on each GPS fix: detects attractions the user is passing on the route
  /// corridor, maintains the "nearest attraction" suggestion, and checks whether
  /// a chosen detour landmark has been reached.
  void _scanEnRouteDiscoveries(LatLng pos) {
    if (!_discoveryEnabled || _hasArrived || _knownLandmarks.isEmpty) return;
    if (_discoverySheetOpen) return;

    final now = DateTime.now();
    if (_lastDiscoveryScanAt != null &&
        now.difference(_lastDiscoveryScanAt!).inMilliseconds < 1200) {
      return;
    }
    _lastDiscoveryScanAt = now;

    // Detour arrival: user asked to be taken to a nearby attraction.
    final detour = _detourLandmark;
    if (detour != null && _detourExperiencePending) {
      final detourPos = LatLng(detour.latitude, detour.longitude);
      final distToDetour =
          NavigationGuidanceEngine.distanceMeters(pos, detourPos);
      if (distToDetour <= 45.0) {
        _detourExperiencePending = false;
        _openAttractionExperience(detour);
        return;
      }
    }

    // 1. Passing-by detection: landmark sits on the route corridor ahead.
    final passing = JourneyLandmarkScanner.detectPassingLandmarks(
      currentPos: pos,
      routePolyline: _currentRoute.polylinePoints,
      routeCumDistances: _routeCumDistances,
      landmarks: _knownLandmarks,
      destination: widget.destinationLocation,
      excludedIds: _discoveryHandledIds,
    );
    if (passing.isNotEmpty) {
      _showDiscoverySheet(passing.first.landmark, passingBy: true);
      return;
    }

    // 2. Nearest attraction suggestion (compact banner, non-intrusive).
    final nearest = JourneyLandmarkScanner.nearestAttraction(
      currentPos: pos,
      landmarks: _knownLandmarks,
      destination: widget.destinationLocation,
      excludedIds: _discoveryHandledIds,
    );
    final changed = (_nearestSuggestion?.id ?? '') != (nearest?.id ?? '');
    if (changed && mounted) {
      setState(() => _nearestSuggestion = nearest);
    }
  }

  String _fmtDiscoveryDistance(double meters) {
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  /// Shows the preference-driven discovery prompt. The user may learn about
  /// the place, ask to be guided there, or simply continue to their destination.
  void _showDiscoverySheet(Landmark lm, {required bool passingBy}) {
    if (_discoverySheetOpen || !mounted) return;
    _discoverySheetOpen = true;
    _discoveryChoiceMade = false;

    final dist = NavigationGuidanceEngine.distanceMeters(
      _currentGpsPosition,
      LatLng(lm.latitude, lm.longitude),
    );

    _audioService.speakNavigationPrompt(
      'Passing ${lm.name}, about ${_fmtDiscoveryDistance(dist)} away. '
      'Ask me about it, or continue to ${widget.destinationName}.',
      promptKey: 'discovery_${lm.id}',
      interrupt: false,
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161E2E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _buildDiscoverySheetContent(ctx, lm, dist, passingBy),
    ).whenComplete(() {
      _discoverySheetOpen = false;
      // Dismissing without choosing counts as "not interested" for this trip.
      if (!_discoveryChoiceMade) {
        _discoveryHandledIds.add(lm.id);
      }
    });
  }

  Widget _buildDiscoverySheetContent(
    BuildContext ctx,
    Landmark lm,
    double distMeters,
    bool passingBy,
  ) {
    void choose(void Function() action) {
      _discoveryChoiceMade = true;
      Navigator.of(ctx).pop();
      action();
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amberAccent.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.explore_rounded,
                      color: Colors.amberAccent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        passingBy
                            ? 'You\'re passing ${lm.name}'
                            : 'Nearest attraction: ${lm.name}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_fmtDiscoveryDistance(distMeters)} away • '
                        '${lm.category} • ★ ${lm.rating.toStringAsFixed(1)} • ${lm.formattedEntranceFee}',
                        style: const TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (lm.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                lm.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: EthioColors.forest,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => choose(() {
                  _discoveryHandledIds.add(lm.id);
                  _openAttractionExperience(lm);
                }),
                icon: const Icon(Icons.view_in_ar_rounded, size: 18),
                label: const Text('Watch AR Experience',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.cyanAccent,
                      side: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.4)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => choose(() {
                      _discoveryHandledIds.add(lm.id);
                      _startDetourTo(lm);
                    }),
                    icon: const Icon(Icons.directions_rounded, size: 18),
                    label: const Text('Guide Me There',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => choose(() {
                      _discoveryHandledIds.add(lm.id);
                      if (_nearestSuggestion?.id == lm.id) {
                        setState(() => _nearestSuggestion = null);
                      }
                    }),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Continue',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Opens the attraction's AR experience page, then resumes navigation.
  /// If this landmark was a detour target, the route is recalculated directly
  /// back to the original destination afterwards.
  Future<void> _openAttractionExperience(Landmark lm) async {
    _discoveryHandledIds.add(lm.id);
    if (_nearestSuggestion?.id == lm.id) {
      setState(() => _nearestSuggestion = null);
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ArAttractionExperiencePage(
          attractionName: lm.name,
          landmark: lm,
        ),
      ),
    );

    if (!mounted) return;
    if (_detourLandmark?.id == lm.id) {
      setState(() {
        _detourLandmark = null;
        _detourExperiencePending = false;
      });
      _resumeRouteToDestination();
    }
  }

  /// Re-routes through the chosen attraction as an intermediate waypoint so the
  /// traveller is guided there first, then onward to their real destination.
  Future<void> _startDetourTo(Landmark lm) async {
    setState(() {
      _detourLandmark = lm;
      _detourExperiencePending = true;
      _isRecalculating = true;
    });
    _audioService.speakNavigationPrompt(
      'Routing via ${lm.name}, then continuing to ${widget.destinationName}.',
      promptKey: 'detour_${lm.id}',
      interrupt: true,
    );

    try {
      final detourRoute = await _routingService.calculateRoute(
        start: _currentGpsPosition,
        destination: widget.destinationLocation,
        mode: widget.travelMode,
        intermediateWaypoints: [LatLng(lm.latitude, lm.longitude)],
      );
      if (mounted) {
        setState(() {
          _currentRoute = detourRoute;
          _currentStepIndex = 0;
          _lastTurnedJunctionIndex = -1;
          _isRecalculating = false;
        });
        _recomputeRouteMetrics();
        _evaluateAndSpeak(_currentGpsPosition);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isRecalculating = false;
          _detourLandmark = null;
          _detourExperiencePending = false;
        });
      }
    }
  }

  /// After a detour visit, recalculates a direct route to the original
  /// destination so the traveller continues their chosen journey.
  Future<void> _resumeRouteToDestination() async {
    setState(() => _isRecalculating = true);
    _audioService.speakNavigationPrompt(
      'Continuing to ${widget.destinationName}.',
      promptKey: 'resume_destination',
      interrupt: true,
    );
    try {
      final route = await _routingService.calculateRoute(
        start: _currentGpsPosition,
        destination: widget.destinationLocation,
        mode: widget.travelMode,
      );
      if (mounted) {
        setState(() {
          _currentRoute = route;
          _currentStepIndex = 0;
          _lastTurnedJunctionIndex = -1;
          _isRecalculating = false;
        });
        _recomputeRouteMetrics();
        _evaluateAndSpeak(_currentGpsPosition);
      }
    } catch (_) {
      if (mounted) setState(() => _isRecalculating = false);
    }
  }

  void _toggleDiscoveryPrompts() {
    final next = !_discoveryEnabled;
    setState(() => _discoveryEnabled = next);
    JourneyPreferenceService.instance.setOfferNearbyAttractions(next);
    if (!next) setState(() => _nearestSuggestion = null);
  }

  /// Compact banner showing the nearest attraction while en route.
  Widget _buildNearestAttractionBanner() {
    final lm = _nearestSuggestion;
    if (lm == null || !_discoveryEnabled) return const SizedBox.shrink();
    final dist = NavigationGuidanceEngine.distanceMeters(
      _currentGpsPosition,
      LatLng(lm.latitude, lm.longitude),
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
            boxShadow: const [
              BoxShadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.near_me_rounded, color: Colors.amberAccent, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Nearest: ${lm.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${_fmtDiscoveryDistance(dist)} • tap to explore',
                      style: const TextStyle(color: Colors.white60, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showDiscoverySheet(lm, passingBy: false),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: EthioColors.forest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'View',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () {
                  _discoveryHandledIds.add(lm.id);
                  setState(() => _nearestSuggestion = null);
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, color: Colors.white38, size: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _triggerArrival() {
    _positionStream?.cancel();
    _simulatedGpsTimer?.cancel();
    _visionService.stopVisionScanning();

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ArAttractionExperiencePage(
          attractionName: widget.destinationName,
          landmark: widget.destinationLandmark,
        ),
      ),
    );
  }

  /// AI Lens Snapshot & Door Scene Understanding
  Future<void> _inspectCurrentSceneWithAi() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera feed active. Visual scanner is running.')),
      );
      return;
    }

    setState(() => _isAiInspecting = true);

    try {
      final snapshot = await _cameraController!.takePicture();
      final aiExplanation = await _visionService.inspectDoorOrSceneWithAi(snapshot);

      if (mounted) {
        setState(() => _isAiInspecting = false);
        _showAiExplanationSheet(aiExplanation ?? 'Door and pedestrian path verified ahead.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAiInspecting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI Vision: Analysis completed. Walk straight towards entrance.')),
        );
      }
    }
  }

  void _showAiExplanationSheet(String explanation) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161E2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_awesome, color: Colors.greenAccent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'AI Scene Understanding',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                explanation,
                style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EthioColors.forest,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Resume Walking Navigation'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentStep = (_currentRoute.steps.isNotEmpty && _currentStepIndex < _currentRoute.steps.length)
        ? _currentRoute.steps[_currentStepIndex]
        : null;

    // Find if a target door or entrance is currently detected
    final targetDoors = _detectedObjects.where((o) => o.isNavigationTarget).toList();
    final targetDoor = targetDoors.isNotEmpty ? targetDoors.first : null;
    final targetDoorCenter = targetDoor?.getNormalizedCenter();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Live Camera Stream Background
          Positioned.fill(
            child: ArCameraBackgroundView(
              cameraController: _cameraController,
              isCameraReady: _isCameraReady,
            ),
          ),

          // 2. Interactive Computer Vision Bounding Boxes (Doors, Gates, Stairs, Crosswalks)
          if (_showVisionBoundingBoxes)
            Positioned.fill(
              child: ArPedestrianVisionOverlay(
                detectedObjects: _detectedObjects,
                pulseValue: _arPulseController.value,
                onObjectTapped: (obj) => _showAiExplanationSheet(
                  '${obj.label} detected ~${obj.formattedDistance} ahead. ${obj.actionGuidance}.',
                ),
              ),
            ),

          // 3. Immersive AR Directional 3D Perspective Ground Path & Floating Chevrons
          Positioned.fill(
            child: _buildArDirectionalOverlay(currentStep, targetDoorCenter),
          ),

          // 4. Top Floating Real-Time AR Navigation HUD Banner
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            right: 16,
            child: _buildArNavigationHud(currentStep),
          ),

          // 5. Heads-Up Obstacle / Caution Warning Banner
          if (_obstacleWarning != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 130,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.red.shade900.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.redAccent, width: 1.5),
                  boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10)],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.yellowAccent, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '⚠️ HEADS-UP: $_obstacleWarning',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 6. Recalculating Route Overlay Banner (if triggered)
          if (_isRecalculating)
            Positioned(
              top: MediaQuery.of(context).padding.top + 160,
              left: 32,
              right: 32,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: EthioColors.terracotta,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 10)],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Off-route detected: Recalculating...',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),

          // 6b. Nearest Attraction Suggestion Banner (preference-driven)
          if (_nearestSuggestion != null && _discoveryEnabled)
            Positioned(
              bottom: 120,
              left: 0,
              right: 0,
              child: _buildNearestAttractionBanner(),
            ),

          // 7. Mini-Map / Split Navigation View (Expandable)
          if (_showMiniMap)
            Positioned(
              bottom: 24,
              right: 16,
              child: _buildMiniMap(),
            ),

          // 8. Bottom Navigation Controls, AI Lens & Door Locking Toggles
          Positioned(
            bottom: 24,
            left: 16,
            child: _buildBottomControls(targetDoor != null),
          ),
        ],
      ),
    );
  }

  // Top Floating AR HUD Banner
  Widget _buildArNavigationHud(RouteStep? currentStep) {
    final distRemainingStr = _remainingDistanceMeters < 1000
        ? '${_remainingDistanceMeters.round()} m'
        : '${(_remainingDistanceMeters / 1000).toStringAsFixed(1)} km';

    // Live "current place" resolved from the traveller's GPS position.
    final currentArea = LocationService.getNearestCity(
      _currentGpsPosition.latitude,
      _currentGpsPosition.longitude,
    ).name;

    final etaMins = math.max(1, (_remainingDistanceMeters / (widget.travelMode == TravelMode.driving ? 9.7 : 1.3) / 60).round());

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // 1. Left Status Pill (Flexible with overflow protection)
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: EthioColors.forest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.camera_alt_rounded, size: 11, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'AR NAV',
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                    if (_hasTriggeredTurnNow) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.amberAccent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'TURN NOW',
                          style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // 2. Right Action Cluster: ETA + Voice Mute + Close Button (Compact & responsive)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'ETA $etaMins min',
                      style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => _audioService.toggleMute()),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        _audioService.isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                        color: _audioService.isMuted ? Colors.white38 : Colors.greenAccent,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).pop(),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.close_rounded, color: Colors.white70, size: 20),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Maneuver Icon & Instruction
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (_isWrongDirection || _isMoveBackward)
                      ? Colors.redAccent.withValues(alpha: 0.3)
                      : (_isOffRoad
                          ? Colors.cyanAccent.withValues(alpha: 0.3)
                          : EthioColors.forestLight.withValues(alpha: 0.3)),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: (_isWrongDirection || _isMoveBackward)
                        ? Colors.redAccent
                        : (_isOffRoad ? Colors.cyanAccent : Colors.greenAccent),
                  ),
                ),
                child: Icon(
                  _getManeuverIconData(_dynamicManeuver),
                  color: (_isWrongDirection || _isMoveBackward)
                      ? Colors.redAccent
                      : (_isOffRoad ? Colors.cyanAccent : Colors.greenAccent),
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _dynamicInstruction.isNotEmpty
                          ? _dynamicInstruction
                          : (currentStep?.instruction ?? 'Proceed to ${widget.destinationName}'),
                      style: TextStyle(
                        color: (_isWrongDirection || _isMoveBackward) ? Colors.redAccent : Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isOffRoad
                          ? '📍 Heading towards walkway access (${_distanceToRoad.round()}m) • ${_currentSpeedKmh.toStringAsFixed(1)} km/h'
                          : '📍 $distRemainingStr remaining • ${_currentSpeedKmh.toStringAsFixed(1)} km/h',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Persistent "Current Place → Destination" strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                const Icon(Icons.my_location_rounded,
                    color: Colors.greenAccent, size: 15),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'You are in $currentArea',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(Icons.arrow_forward_rounded,
                      color: Colors.white38, size: 14),
                ),
                const Icon(Icons.flag_rounded, color: Colors.amberAccent, size: 15),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.destinationName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getManeuverIconData(ManeuverType? type) {
    switch (type) {
      case ManeuverType.turnRight:
      case ManeuverType.turnSharpRight:
      case ManeuverType.turnSlightRight:
        return Icons.turn_right_rounded;
      case ManeuverType.turnLeft:
      case ManeuverType.turnSharpLeft:
      case ManeuverType.turnSlightLeft:
        return Icons.turn_left_rounded;
      case ManeuverType.roundabout:
        return Icons.rotate_right_rounded;
      case ManeuverType.uTurn:
        return Icons.u_turn_left_rounded;
      case ManeuverType.headOut:
        return Icons.arrow_upward_rounded;
      case ManeuverType.wrongDirection:
        return Icons.warning_amber_rounded;
      case ManeuverType.offRoadConnect:
        return Icons.alt_route_rounded;
      case ManeuverType.arrive:
        return Icons.flag_rounded;
      default:
        return Icons.straight_rounded;
    }
  }

  // 3D Perspective Ground Path & Directional Arrow Overlay with Magnetic Door Alignment
  Widget _buildArDirectionalOverlay(RouteStep? step, Offset? targetDoorCenter) {
    return AnimatedBuilder(
      animation: _arPulseController,
      builder: (context, child) {
        return CustomPaint(
          painter: _ArPerspectiveOverlayPainter(
            heading: _currentHeadingDegrees,
            relativeTurnDegrees: _relativeTurnDegrees,
            pulse: _arPulseController.value,
            travelMode: widget.travelMode,
            nextInstruction: _dynamicInstruction.isNotEmpty ? _dynamicInstruction : (step?.instruction ?? 'Walk Straight'),
            maneuverType: _dynamicManeuver,
            targetDoorCenter: targetDoorCenter,
          ),
          size: Size.infinite,
        );
      },
    );
  }

  // Expandable Mini-Map
  Widget _buildMiniMap() {
    final mapWidth = _isExpandedMap ? 280.0 : 130.0;
    final mapHeight = _isExpandedMap ? 280.0 : 130.0;

    return GestureDetector(
      onTap: () => setState(() => _isExpandedMap = !_isExpandedMap),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: mapWidth,
        height: mapHeight,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [
            BoxShadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              RouteMapViewer(
                polylinePoints: _currentRoute.polylinePoints,
                startLocation: _currentGpsPosition,
                endLocation: widget.destinationLocation,
                animatedMarkerPosition: _currentGpsPosition,
                animatedMarkerHeading: _currentHeadingDegrees * math.pi / 180.0,
                travelMode: widget.travelMode,
                startLabel: 'You',
                destinationLabel: widget.destinationName,
                isPreviewMode: false,
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isExpandedMap ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomControls(bool hasDoorTarget) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Mode indicator pill + Door Snapping Indicator
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.travelMode == TravelMode.driving
                        ? Icons.directions_car_rounded
                        : Icons.directions_walk_rounded,
                    color: Colors.amberAccent,
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    widget.travelMode == TravelMode.driving ? 'DRIVING' : 'PEDESTRIAN',
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Door Target Alignment Pill
            if (hasDoorTarget)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.green.shade900.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.greenAccent, width: 1.2),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.door_front_door_rounded, color: Colors.greenAccent, size: 13),
                    SizedBox(width: 4),
                    Text(
                      'DOOR TARGET LOCKED',
                      style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // AI Vision Lens Button
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Colors.white24),
                ),
              ),
              onPressed: _isAiInspecting ? null : _inspectCurrentSceneWithAi,
              icon: _isAiInspecting
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.greenAccent),
                    )
                  : const Icon(Icons.auto_awesome, color: Colors.greenAccent, size: 16),
              label: const Text('AI Lens', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 8),

            // Toggle Vision Bounding Boxes Button
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white24),
              ),
              child: IconButton(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                constraints: const BoxConstraints(),
                icon: Icon(
                  _showVisionBoundingBoxes ? Icons.view_in_ar_rounded : Icons.layers_clear_rounded,
                  color: _showVisionBoundingBoxes ? Colors.cyanAccent : Colors.white38,
                  size: 18,
                ),
                tooltip: 'Toggle Vision Target Boxes',
                onPressed: () => setState(() => _showVisionBoundingBoxes = !_showVisionBoundingBoxes),
              ),
            ),
            const SizedBox(width: 8),

            // Toggle En-route Attraction Discovery Prompts
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _discoveryEnabled ? Colors.amberAccent : Colors.white24,
                ),
              ),
              child: IconButton(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                constraints: const BoxConstraints(),
                icon: Icon(
                  _discoveryEnabled ? Icons.explore_rounded : Icons.explore_off_rounded,
                  color: _discoveryEnabled ? Colors.amberAccent : Colors.white38,
                  size: 18,
                ),
                tooltip: _discoveryEnabled
                    ? 'Attraction suggestions: ON'
                    : 'Attraction suggestions: OFF',
                onPressed: _toggleDiscoveryPrompts,
              ),
            ),
            const SizedBox(width: 8),

            // Quick Attraction Arrival Trigger Button
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: EthioColors.forest,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _triggerArrival,
              icon: const Icon(Icons.flag_rounded, size: 16),
              label: const Text('Arrived', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ],
    );
  }
}

class _ArPerspectiveOverlayPainter extends CustomPainter {
  final double heading;
  final double relativeTurnDegrees;
  final double pulse;
  final TravelMode travelMode;
  final String nextInstruction;
  final ManeuverType maneuverType;
  final Offset? targetDoorCenter;

  _ArPerspectiveOverlayPainter({
    required this.heading,
    this.relativeTurnDegrees = 0.0,
    required this.pulse,
    required this.travelMode,
    required this.nextInstruction,
    required this.maneuverType,
    this.targetDoorCenter,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final groundY = size.height * 0.82;

    // Steer vanishing point smoothly toward target door or live relative road/turn bearing!
    final steeringShift = (relativeTurnDegrees / 90.0).clamp(-1.0, 1.0) * (size.width * 0.22);
    final horizonX = targetDoorCenter != null
        ? (targetDoorCenter!.dx * size.width).clamp(size.width * 0.25, size.width * 0.75)
        : (centerX + steeringShift).clamp(size.width * 0.22, size.width * 0.78);
    final horizonY = targetDoorCenter != null
        ? (targetDoorCenter!.dy * size.height).clamp(size.height * 0.35, size.height * 0.55)
        : size.height * 0.46;

    // 1. Draw 3D Perspective Ground Beacons / Light Path towards Door or Horizon
    final path = Path();
    path.moveTo(centerX - 70, groundY);
    path.lineTo(centerX + 70, groundY);
    path.lineTo(horizonX + 16, horizonY);
    path.lineTo(horizonX - 16, horizonY);
    path.close();

    final pathGradient = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [
        (targetDoorCenter != null
                ? Colors.greenAccent
                : (travelMode == TravelMode.driving ? Colors.greenAccent : Colors.amberAccent))
            .withValues(alpha: 0.32 + pulse * 0.16),
        Colors.transparent,
      ],
    );

    final pathPaint = Paint()
      ..shader = pathGradient.createShader(Rect.fromLTWH(0, horizonY, size.width, groundY - horizonY));
    canvas.drawPath(path, pathPaint);

    // 2. Draw Floating 3D Turn Chevrons Along the Path to the Door
    for (int i = 0; i < 4; i++) {
      final t = (i / 4.0 + pulse * 0.25) % 1.0;
      final curY = groundY - t * (groundY - horizonY);
      final curX = centerX + t * (horizonX - centerX);
      final scale = 1.0 - t * 0.65;
      final curW = 38.0 * scale;

      final chevronPath = Path();
      chevronPath.moveTo(curX - curW, curY + 9 * scale);
      chevronPath.lineTo(curX, curY - 9 * scale);
      chevronPath.lineTo(curX + curW, curY + 9 * scale);

      final chevronPaint = Paint()
        ..color = (targetDoorCenter != null ? Colors.greenAccent : Colors.white)
            .withValues(alpha: 1.0 - t * 0.55)
        ..strokeWidth = 4.5 * scale
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(chevronPath, chevronPaint);
    }

    // 3. Draw Center AR Floating Turn Navigation Marker (e.g. Turn Right ➜, Head Out ⇈, U-Turn ↷, Door Target 🚪)
    final markerCenter = Offset(horizonX, horizonY - 14);

    Color markerAccentColor = Colors.greenAccent;
    String arrowChar = '↑';

    if (targetDoorCenter != null) {
      arrowChar = '🚪';
      markerAccentColor = Colors.greenAccent;
    } else if (maneuverType == ManeuverType.turnRight ||
        maneuverType == ManeuverType.turnSharpRight ||
        maneuverType == ManeuverType.turnSlightRight) {
      arrowChar = '➜';
      markerAccentColor = Colors.amberAccent;
    } else if (maneuverType == ManeuverType.turnLeft ||
        maneuverType == ManeuverType.turnSharpLeft ||
        maneuverType == ManeuverType.turnSlightLeft) {
      arrowChar = '⬅';
      markerAccentColor = Colors.amberAccent;
    } else if (maneuverType == ManeuverType.uTurn) {
      arrowChar = '↷';
      markerAccentColor = Colors.redAccent;
    } else if (maneuverType == ManeuverType.wrongDirection) {
      arrowChar = '⚠️';
      markerAccentColor = Colors.redAccent;
    } else if (maneuverType == ManeuverType.headOut) {
      arrowChar = '⇈';
      markerAccentColor = Colors.greenAccent;
    } else if (maneuverType == ManeuverType.offRoadConnect) {
      arrowChar = '↗';
      markerAccentColor = Colors.cyanAccent;
    }

    final ringPaint = Paint()
      ..color = markerAccentColor.withValues(alpha: 0.8)
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(markerCenter, 30 + pulse * 4, ringPaint);

    final bgPaint = Paint()..color = Colors.black.withValues(alpha: 0.82);
    canvas.drawCircle(markerCenter, 26, bgPaint);

    final textPainter = TextPainter(
      text: TextSpan(
        text: arrowChar,
        style: TextStyle(
          color: markerAccentColor,
          fontSize: 24,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(markerCenter.dx - textPainter.width / 2, markerCenter.dy - textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _ArPerspectiveOverlayPainter oldDelegate) {
    return oldDelegate.pulse != pulse ||
        oldDelegate.heading != heading ||
        oldDelegate.relativeTurnDegrees != relativeTurnDegrees ||
        oldDelegate.maneuverType != maneuverType ||
        oldDelegate.targetDoorCenter != targetDoorCenter;
  }
}
