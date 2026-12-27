import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/landmark.dart';
import '../../models/service_provider.dart';
import '../../services/audio_narration_service.dart';
import '../../services/landmark_narration_builder.dart';
import '../../services/firestore_service.dart';
import '../../services/gemini_service.dart';
import '../../services/location_service.dart';
import '../../services/service_provider_service.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/explore_categories.dart';
import '../../widgets/navigation/ar_camera_background_view.dart';
import '../../widgets/smart_image.dart';
import '../emergency/emergency_sos_dialog.dart';
import '../landmark_detail_page.dart';
import '../navigation/route_preview_page.dart';
import '../nearby_landmarks_page.dart';
import '../providers/provider_details_page.dart';
import 'ar_destination_preview_page.dart';
import 'ar_marker_scanner_sheet.dart';
import 'cultural_ar_camera_page.dart';
import 'heritage_3d_explorer_page.dart';

enum ArLensMode {
  discover,
  identify,
  heritage3d,
}

/// Unified Real-Life Augmented Reality Tourist Camera.
///
/// Launched whenever the tourist taps "Open Camera" or "AR View".
/// Combines:
/// 1. Discover Mode: Live rear camera with GPS + compass floating AR landmark pins.
/// 2. Identify Mode: AI visual recognition (Gemini Vision) + plaque/marker scanning + TTS audio story.
/// 3. 3D Heritage Mode: On-site 3D monument previews & time-machine reconstruction.
/// 4. Cultural Studio Shortcut: Snapchat-style AR camera lenses.
class ArTouristLensPage extends StatefulWidget {
  final Landmark? initialLandmark;
  final ArLensMode initialMode;

  const ArTouristLensPage({
    super.key,
    this.initialLandmark,
    this.initialMode = ArLensMode.discover,
  });

  @override
  State<ArTouristLensPage> createState() => _ArTouristLensPageState();
}

class _ArTouristLensPageState extends State<ArTouristLensPage>
    with SingleTickerProviderStateMixin {
  final FirestoreService _firestoreService = FirestoreService();
  final GeminiService _geminiService = GeminiService();
  final AudioNarrationService _audioService = AudioNarrationService();
  final ImagePicker _imagePicker = ImagePicker();

  late ArLensMode _activeMode;
  late AnimationController _pulseController;

  // Hardware Camera
  CameraController? _cameraController;
  bool _isCameraReady = false;
  bool _isInitializingCamera = true;

  // Location & Compass State
  double _userLat = 9.0320;
  double _userLon = 38.7469;
  String _locationLabel = 'Locating...';
  double _compassHeading = 0.0; // 0..360 degrees (0 = North)
  StreamSubscription<Position>? _positionSub;

  // Nearby Landmarks
  List<NearbyLandmark> _nearbyLandmarks = [];
  NearbyLandmark? _selectedPin;
  bool _loadingLandmarks = true;

  // Nearby verified service providers (hotels, restaurants, transport)
  final ServiceProviderService _providerService = ServiceProviderService();
  List<ServiceProvider> _allProviders = [];
  List<NearbyServiceEntry> _nearbyProviders = [];

  // AI Visual Identify State
  bool _isIdentifying = false;
  String? _aiIdentificationResult;
  Uint8List? _lastCapturedPreviewBytes;

  // Audio state
  bool _isAudioSpeaking = false;
  StreamSubscription<NarrationVoiceState>? _audioStateSub;

  // One-time orientation announcement so the tourist always knows
  // "where am I / where am I going" the moment the camera opens.
  bool _orientationAnnounced = false;

  @override
  void initState() {
    super.initState();
    _activeMode = widget.initialMode;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _audioStateSub = _audioService.stateStream.listen((state) {
      if (mounted) {
        setState(() => _isAudioSpeaking = state == NarrationVoiceState.playing);
      }
    });

    _initCamera();
    _initLocationAndLandmarks();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _audioStateSub?.cancel();
    _audioService.stop();
    _cameraController?.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty && mounted) {
        final backCamera = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );
        final controller = CameraController(
          backCamera,
          ResolutionPreset.high,
          enableAudio: false,
        );
        await controller.initialize();
        if (!mounted) {
          await controller.dispose();
          return;
        }
        setState(() {
          _cameraController = controller;
          _isCameraReady = true;
          _isInitializingCamera = false;
        });
        return;
      }
    } catch (_) {
      // Graceful fallback to simulated spatial canvas
    }
    if (mounted) {
      setState(() {
        _isCameraReady = false;
        _isInitializingCamera = false;
      });
    }
  }

  Future<void> _initLocationAndLandmarks() async {
    try {
      final pos = await LocationService.getCurrentPositionWeb();
      if (pos != null && mounted) {
        _userLat = pos['latitude']!;
        _userLon = pos['longitude']!;
        _locationLabel = LocationService.currentCityName;
      }

      final allLandmarks = await _firestoreService.fetchLandmarks();
      _recomputeNearby(allLandmarks);

      // Load admin-verified service providers for the AR "Nearby Services" row
      try {
        _allProviders = await _providerService.fetchApprovedProviders();
        _recomputeNearbyProviders();
      } catch (_) {}

      // Listen for live GPS & heading updates while walking
      try {
        final permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.always ||
            permission == LocationPermission.whileInUse) {
          _positionSub = Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
            ),
          ).listen((p) {
            if (!mounted) return;
            _userLat = p.latitude;
            _userLon = p.longitude;
            if (p.heading > 0 && p.heading <= 360) {
              _compassHeading = p.heading;
            }
            _recomputeNearby(allLandmarks);
            _recomputeNearbyProviders();
          });
        }
      } catch (_) {}
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingLandmarks = false;
          _locationLabel = LocationService.currentCityName;
        });
      }
    }
  }

  void _recomputeNearby(List<Landmark> allLandmarks) {
    final sorted = LocationService.getNearbyLandmarks(
      currentLat: _userLat,
      currentLon: _userLon,
      landmarks: allLandmarks,
      maxRadiusKm: null,
    );

    if (widget.initialLandmark != null && sorted.isNotEmpty) {
      final matchIdx = sorted.indexWhere((n) => n.landmark.id == widget.initialLandmark!.id);
      if (matchIdx > 0) {
        final item = sorted.removeAt(matchIdx);
        sorted.insert(0, item);
      }
    }

    if (!mounted) return;
    setState(() {
      _nearbyLandmarks = sorted;
      _loadingLandmarks = false;
      if (_selectedPin == null && sorted.isNotEmpty) {
        _selectedPin = sorted.first;
        // Align initial camera compass toward nearest landmark for immediate visibility
        _compassHeading = sorted.first.bearingDegrees;
      }
    });

    _announceOrientationOnce();
  }

  /// Re-filters admin-verified providers to those within
  /// [ServiceProviderService.defaultNearbyRadiusKm] of the tourist,
  /// nearest first. Runs on init and every GPS update.
  void _recomputeNearbyProviders() {
    if (_allProviders.isEmpty) return;
    final sorted = ServiceProviderService.filterNearbyProviders(
      providers: _allProviders,
      originLatitude: _userLat,
      originLongitude: _userLon,
    );
    if (!mounted) return;
    setState(() => _nearbyProviders = sorted);
  }

  String _formatProviderDistance(double km) {
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  /// Speaks a one-time "you are here / nearest attraction" orientation so the
  /// tourist immediately knows where they are and what surrounds them.
  void _announceOrientationOnce() {
    if (_orientationAnnounced || _nearbyLandmarks.isEmpty) return;
    _orientationAnnounced = true;

    final nearest = _nearbyLandmarks.first;
    final area = _locationLabel.isNotEmpty && _locationLabel != 'Locating...'
        ? _locationLabel
        : (nearest.landmark.city.isNotEmpty ? nearest.landmark.city : 'Ethiopia');

    _audioService.speakNavigationPrompt(
      'Welcome to EthioAR Guide. You are in $area. '
      'The nearest attraction is ${nearest.landmark.name}, '
      '${nearest.formattedDistance} ${nearest.direction}. '
      'Point your camera toward the glowing pin to explore it.',
      promptKey: 'lens_orientation',
      interrupt: false,
      cooldownSeconds: 0,
    );
  }

  /// Smallest signed angle difference in [-180, 180]
  double _signedAngleDiff(double targetDeg, double headingDeg) {
    var diff = (targetDeg - headingDeg) % 360;
    if (diff > 180) diff -= 360;
    if (diff < -180) diff += 360;
    return diff;
  }

  String _cardinalLabel(double deg) {
    final normalized = (deg % 360 + 360) % 360;
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return dirs[((normalized + 22.5) ~/ 45) % 8];
  }

  Future<void> _identifySceneWithAi() async {
    setState(() {
      _isIdentifying = true;
      _aiIdentificationResult = null;
    });

    try {
      Uint8List? imageBytes;

      if (_isCameraReady &&
          _cameraController != null &&
          _cameraController!.value.isInitialized) {
        final file = await _cameraController!.takePicture();
        imageBytes = await file.readAsBytes();
      } else {
        final picked = await _imagePicker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1280,
          imageQuality: 85,
        );
        if (picked != null) {
          imageBytes = await picked.readAsBytes();
        }
      }

      if (imageBytes == null) {
        if (mounted) {
          setState(() => _isIdentifying = false);
        }
        return;
      }

      if (mounted) {
        setState(() => _lastCapturedPreviewBytes = imageBytes);
      }

      final nearestName = _nearbyLandmarks.isNotEmpty
          ? _nearbyLandmarks.first.landmark.name
          : 'Ethiopia';
      final prompt =
          'You are an Augmented Reality Tourist Guide in $_locationLabel (near $nearestName). '
          'Examine this camera photo and tell the tourist in 3 concise sentences: '
          '1. What monument, building, artifact, sign, or cultural scene is visible (translate any Amharic/Ge\'ez text if present). '
          '2. Its historical or cultural significance. '
          '3. One practical visitor tip or safety note.';

      final result = await _geminiService.describeImage(
        bytes: imageBytes,
        prompt: prompt,
      );

      if (!mounted) return;
      setState(() {
        _isIdentifying = false;
        _aiIdentificationResult = result;
      });
      HapticFeedback.mediumImpact();
      await _audioService.speakStory(result);
    } catch (e) {
      if (!mounted) return;
      final fallback = _nearbyLandmarks.isNotEmpty
          ? 'You are near ${_nearbyLandmarks.first.landmark.name} in ${_nearbyLandmarks.first.landmark.city}. ${_nearbyLandmarks.first.landmark.description}'
          : 'Point the camera steadily at a landmark, sign, or artifact to hear its story.';
      setState(() {
        _isIdentifying = false;
        _aiIdentificationResult = fallback;
      });
    }
  }

  void _openLandmarkQuickSheet(NearbyLandmark item) {
    final lm = item.landmark;
    HapticFeedback.selectionClick();
    setState(() => _selectedPin = item);

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141923),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (lm.imageUrl.trim().isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 130,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        SmartImage(
                          url: lm.imageUrl.trim(),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.6),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 8,
                          left: 10,
                          child: Wrap(
                            spacing: 6,
                            children: [
                              if (lm.videoUrl.trim().isNotEmpty)
                                _quickMediaTag(Icons.play_circle_fill, 'Video'),
                              if (lm.site3dModelUrl.trim().isNotEmpty)
                                _quickMediaTag(Icons.view_in_ar_rounded, '3D Scan'),
                              _quickMediaTag(Icons.auto_awesome, 'AR Portal'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: EthioColors.forest.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      ExploreCategories.emojiForCategory(lm.category),
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lm.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${lm.city.isNotEmpty ? "${lm.city} • " : ""}${item.formattedDistance} • ${item.direction}',
                          style: const TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                        const SizedBox(width: 3),
                        Text(
                          lm.rating.toStringAsFixed(1),
                          style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                lm.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 16),

              // Primary AR Actions
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EthioColors.forest,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => RoutePreviewPage(
                              destinationLandmark: lm,
                              destinationTitle: lm.name,
                              contextMode: JourneyContext.arDiscovery,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.route_rounded, size: 18),
                      label: const Text('Preview Journey', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.cyanAccent,
                        side: const BorderSide(color: Colors.cyanAccent),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ArDestinationPreviewPage(
                              landmark: lm,
                              distanceLabel: item.formattedDistance,
                              directionLabel: item.direction,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.view_in_ar_rounded, size: 18),
                      label: const Text('AR Hologram', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.greenAccent,
                    side: BorderSide(color: Colors.greenAccent.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    final info = LandmarkNarrationBuilder.build(lm.name, lm);
                    _audioService.speakStory(info.fullAudioScript);
                  },
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: const Text('Listen to Audio Story', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 10),

              // Secondary Shortcuts: 3D Explorer, Cultural Studio, Full Details
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: Colors.amberAccent),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => Heritage3DExplorerPage(landmark: lm),
                          ),
                        );
                      },
                      icon: const Icon(Icons.view_in_ar_rounded, size: 16),
                      label: const Text('3D View', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: Colors.cyanAccent),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CulturalArCameraPage(initialLandmark: lm),
                          ),
                        );
                      },
                      icon: const Icon(Icons.photo_camera_front_rounded, size: 16),
                      label: const Text('Cultural Photo', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: Colors.white70),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LandmarkDetailPage(landmark: lm),
                          ),
                        );
                      },
                      icon: const Icon(Icons.info_outline_rounded, size: 16),
                      label: const Text('Details', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _quickMediaTag(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.greenAccent, size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  void _openCulturalStudio() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CulturalArCameraPage(
          initialLandmark: _selectedPin?.landmark ??
              (_nearbyLandmarks.isNotEmpty ? _nearbyLandmarks.first.landmark : widget.initialLandmark),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        // Allow horizontal pan to smoothly rotate AR compass view indoors or on desktop
        onHorizontalDragUpdate: _activeMode == ArLensMode.discover
            ? (details) {
                setState(() {
                  _compassHeading = (_compassHeading - details.delta.dx * 0.45) % 360;
                  if (_compassHeading < 0) _compassHeading += 360;
                });
              }
            : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Live Rear Hardware Camera Background (or fallback spatial grid)
            ArCameraBackgroundView(
              cameraController: _cameraController,
              isCameraReady: _isCameraReady,
              showScanEffect: _activeMode == ArLensMode.identify,
            ),

            // 2. If user snapped a photo on a device without live camera stream, show preview during Identify
            if (_activeMode == ArLensMode.identify &&
                !_isCameraReady &&
                _lastCapturedPreviewBytes != null)
              Opacity(
                opacity: 0.88,
                child: Image.memory(
                  _lastCapturedPreviewBytes!,
                  fit: BoxFit.cover,
                ),
              ),

            // 3. Mode-Specific AR Spatial Overlay
            if (_activeMode == ArLensMode.discover) _buildDiscoverPinsOverlay(),
            if (_activeMode == ArLensMode.identify) _buildIdentifyReticleOverlay(),
            if (_activeMode == ArLensMode.heritage3d) _buildHeritage3DOverlay(),

            // 4. Top Tourist HUD Bar
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              left: 14,
              right: 14,
              child: _buildTopHud(),
            ),

            // 5. Compass Strip (in Discover Mode)
            if (_activeMode == ArLensMode.discover)
              Positioned(
                top: MediaQuery.of(context).padding.top + 64,
                left: 14,
                right: 14,
                child: _buildCompassStrip(),
              ),

            // 6. Camera initializing notice
            if (_isInitializingCamera)
              const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.greenAccent),
                    SizedBox(height: 10),
                    Text(
                      'Starting AR Tourist Camera...',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),

            // 7. Bottom Mode Switcher & Contextual Controls
            Positioned(
              bottom: MediaQuery.of(context).padding.bottom + 14,
              left: 14,
              right: 14,
              child: _buildBottomPanel(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHud() {
    final areaLabel = (_locationLabel.isNotEmpty && _locationLabel != 'Locating...')
        ? _locationLabel
        : 'Locating...';
    final nearestText = _nearbyLandmarks.isNotEmpty
        ? '${_nearbyLandmarks.first.landmark.name} (${_nearbyLandmarks.first.formattedDistance})'
        : 'Finding nearest attraction...';

    return Row(
      children: [
        // Back Button
        _hudCircleButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back',
          onTap: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 8),

        // Live Area / Nearest Landmark Pill
        Expanded(
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NearbyLandmarksPage()),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.70),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on_rounded, color: Colors.greenAccent, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'You are in $areaLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Heading to: $nearestText',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white54, size: 16),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Audio Mute / Stop Toggle
        _hudCircleButton(
          icon: _isAudioSpeaking
              ? Icons.stop_rounded
              : (_audioService.isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
          iconColor: _isAudioSpeaking
              ? Colors.amberAccent
              : (_audioService.isMuted ? Colors.white54 : Colors.greenAccent),
          tooltip: _isAudioSpeaking ? 'Stop Audio Narration' : 'Toggle Voice Narration',
          onTap: () {
            if (_isAudioSpeaking) {
              _audioService.stop();
            } else {
              setState(() => _audioService.toggleMute());
            }
          },
        ),
        const SizedBox(width: 8),

        // Quick Emergency SOS Button
        _hudCircleButton(
          icon: Icons.emergency_rounded,
          iconColor: Colors.redAccent,
          borderColor: Colors.redAccent.withValues(alpha: 0.6),
          tooltip: 'Emergency SOS Help',
          onTap: () => EmergencySosDialog.show(context),
        ),
      ],
    );
  }

  Widget _hudCircleButton({
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = Colors.white,
    Color? borderColor,
    String? tooltip,
  }) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.70),
            shape: BoxShape.circle,
            border: Border.all(color: borderColor ?? Colors.white24),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
      ),
    );
  }

  Widget _buildCompassStrip() {
    final cardinal = _cardinalLabel(_compassHeading);
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.explore_rounded, color: Colors.cyanAccent, size: 15),
            const SizedBox(width: 6),
            Text(
              'Facing $cardinal (${_compassHeading.round()}°) • Drag view to scan 360°',
              style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  /// 1. DISCOVER MODE: Floating AR Landmark Pins projected onto the camera view
  Widget _buildDiscoverPinsOverlay() {
    if (_loadingLandmarks) {
      return const SizedBox.shrink();
    }

    if (_nearbyLandmarks.isEmpty) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white24),
          ),
          child: const Text(
            'No landmarks loaded yet. Switch to "Identify" to scan any monument or building with AI Vision!',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final visiblePins = <Widget>[];
        final topPins = _nearbyLandmarks.take(6).toList();

        for (int i = 0; i < topPins.length; i++) {
          final item = topPins[i];
          final angleDiff = _signedAngleDiff(item.bearingDegrees, _compassHeading);

          // Show landmarks within a ±65° field of view
          if (angleDiff.abs() <= 65) {
            final normalizedX = 0.5 + (angleDiff / 130.0); // 0.0 .. 1.0
            final pinWidth = 178.0;
            final left = (normalizedX * w - pinWidth / 2).clamp(12.0, w - pinWidth - 12.0);
            // Stagger vertical height by index so nearby pins don't overlap
            final top = (h * 0.25) + (i % 3) * 76.0;
            final isSelected = _selectedPin?.landmark.id == item.landmark.id;

            visiblePins.add(
              Positioned(
                left: left,
                top: top,
                width: pinWidth,
                child: _buildFloatingArPin(item, isSelected),
              ),
            );
          }
        }

        if (visiblePins.isEmpty) {
          final nearest = _nearbyLandmarks.first;
          final angleDiff = _signedAngleDiff(nearest.bearingDegrees, _compassHeading);
          final turnHint = angleDiff > 0 ? 'Turn right ➜' : '⬅ Turn left';
          return Center(
            child: GestureDetector(
              onTap: () => setState(() => _compassHeading = nearest.bearingDegrees),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.6)),
                ),
                child: Text(
                  '$turnHint for ${nearest.landmark.name} (${nearest.formattedDistance})',
                  style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ),
          );
        }

        return Stack(children: visiblePins);
      },
    );
  }

  Widget _buildFloatingArPin(NearbyLandmark item, bool isSelected) {
    final lm = item.landmark;
    return GestureDetector(
      onTap: () => _openLandmarkQuickSheet(item),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? EthioColors.forest.withValues(alpha: 0.92)
                  : Colors.black.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? Colors.greenAccent : Colors.white38,
                width: isSelected ? 1.8 : 1.0,
              ),
              boxShadow: const [
                BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 4)),
              ],
            ),
            child: Row(
              children: [
                Text(
                  ExploreCategories.emojiForCategory(lm.category),
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lm.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${item.formattedDistance} • Tap for AR',
                        style: TextStyle(
                          color: isSelected ? Colors.greenAccent : Colors.cyanAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // AR Pin Anchor Stem
          Container(
            width: 2,
            height: 14,
            color: isSelected ? Colors.greenAccent : Colors.white54,
          ),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isSelected ? Colors.greenAccent : Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  /// 2. IDENTIFY MODE: AI Monument & Sign Recognition Reticle
  Widget _buildIdentifyReticleOverlay() {
    return Stack(
      children: [
        Center(
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              final size = 210.0 + _pulseController.value * 12;
              return Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: _isIdentifying
                        ? Colors.amberAccent
                        : Colors.greenAccent.withValues(alpha: 0.75),
                    width: 2.2,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isIdentifying ? Icons.auto_awesome : Icons.center_focus_strong_rounded,
                        color: _isIdentifying ? Colors.amberAccent : Colors.white70,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _isIdentifying
                              ? 'Analyzing monument & text...'
                              : 'Point at landmark, artifact, or sign',
                          style: const TextStyle(color: Colors.white, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Floating AI Identification Result Card
        if (_aiIdentificationResult != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 190,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF141923).withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.6)),
                boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 14)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Colors.greenAccent, size: 18),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'AI Tourist Identification',
                          style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                      InkWell(
                        onTap: () => _audioService.speakStory(_aiIdentificationResult!),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.volume_up_rounded, color: Colors.white, size: 18),
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() => _aiIdentificationResult = null),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.close_rounded, color: Colors.white54, size: 18),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _aiIdentificationResult!,
                    style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// 3. 3D HERITAGE MODE: Floating Time-Machine Heritage Selector over Camera.
  /// Lists only real Firestore landmarks that have a 3D model URL or a
  /// matched heritage profile — no hardcoded demo monuments.
  Widget _buildHeritage3DOverlay() {
    final landmarks = _nearbyLandmarks
        .map((item) => item.landmark)
        .where((lm) =>
            lm.site3dModelUrl.trim().isNotEmpty ||
            LandmarkNarrationBuilder.matchHeritageProfile(lm.name, lm) != null)
        .toList();

    if (landmarks.isEmpty) {
      return Positioned(
        left: 24,
        right: 24,
        bottom: 190,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF141923).withValues(alpha: 0.90),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white24),
          ),
          child: const Row(
            children: [
              Icon(Icons.view_in_ar_outlined, color: Colors.amberAccent, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No 3D heritage models available for nearby places yet. Admins can attach a 3D model URL to a landmark.',
                  style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Positioned(
      left: 14,
      right: 14,
      bottom: 168,
      child: SizedBox(
        height: 158,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: landmarks.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final lm = landmarks[index];
            final profile =
                LandmarkNarrationBuilder.matchHeritageProfile(lm.name, lm);
            final period = profile?.period ?? lm.category;
            return Container(
              width: 240,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF141923).withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.view_in_ar_rounded, color: Colors.amberAccent, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          lm.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${lm.city.isNotEmpty ? lm.city : 'Ethiopia'} • $period',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.amberAccent, fontSize: 11),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lm.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.3),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EthioColors.terracotta,
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => Heritage3DExplorerPage(landmark: lm),
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 14),
                      label: const Text('Launch 3D Time-Machine', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Bottom Control Bar: Contextual Primary Action + 4-Mode Camera Switcher
  Widget _buildBottomPanel() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Contextual Action Row per Mode
        if (_activeMode == ArLensMode.discover &&
            (_nearbyLandmarks.isNotEmpty || _nearbyProviders.isNotEmpty))
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_nearbyLandmarks.isNotEmpty)
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: math.min(5, _nearbyLandmarks.length),
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final item = _nearbyLandmarks[index];
                      final isSelected = _selectedPin?.landmark.id == item.landmark.id;
                      return ActionChip(
                        backgroundColor: isSelected ? EthioColors.forest : Colors.black.withValues(alpha: 0.78),
                        side: BorderSide(color: isSelected ? Colors.greenAccent : Colors.white24),
                        avatar: Text(ExploreCategories.emojiForCategory(item.landmark.category)),
                        label: Text(
                          '${item.landmark.name} (${item.formattedDistance})',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        onPressed: () {
                          setState(() => _compassHeading = item.bearingDegrees);
                          _openLandmarkQuickSheet(item);
                        },
                      );
                    },
                  ),
                ),
              if (_nearbyLandmarks.isNotEmpty && _nearbyProviders.isNotEmpty)
                const SizedBox(height: 6),
              // Verified service providers near the tourist (AR Discover mode)
              if (_nearbyProviders.isNotEmpty)
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: math.min(8, _nearbyProviders.length),
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final entry = _nearbyProviders[index];
                      final p = entry.provider;
                      return ActionChip(
                        backgroundColor: Colors.teal.shade900.withValues(alpha: 0.85),
                        side: const BorderSide(color: Colors.tealAccent),
                        avatar: Text(p.typeIcon, style: const TextStyle(fontSize: 15)),
                        label: Text(
                          '${p.businessName} • ${_formatProviderDistance(entry.distanceKm)}',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProviderDetailsPage(provider: p),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          )
        else if (_activeMode == ArLensMode.identify)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: EthioColors.forest,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
                onPressed: _isIdentifying ? null : _identifySceneWithAi,
                icon: _isIdentifying
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.auto_awesome, size: 18),
                label: Text(
                  _isIdentifying ? 'Identifying...' : 'Identify Monument / Sign',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.65),
                  foregroundColor: Colors.amberAccent,
                  side: const BorderSide(color: Colors.amberAccent),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
                onPressed: () => ArMarkerScannerSheet.show(context),
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                label: const Text('Scan Marker', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),

        const SizedBox(height: 10),

        // 4-Mode Camera Switcher Bar
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            children: [
              _modeTab(
                label: 'Nearby AR',
                icon: Icons.explore_rounded,
                selected: _activeMode == ArLensMode.discover,
                onTap: () => setState(() => _activeMode = ArLensMode.discover),
              ),
              _modeTab(
                label: 'Identify',
                icon: Icons.document_scanner_rounded,
                selected: _activeMode == ArLensMode.identify,
                onTap: () => setState(() => _activeMode = ArLensMode.identify),
              ),
              _modeTab(
                label: '3D AR',
                icon: Icons.view_in_ar_rounded,
                selected: _activeMode == ArLensMode.heritage3d,
                onTap: () => setState(() => _activeMode = ArLensMode.heritage3d),
              ),
              _modeTab(
                label: 'Studio',
                icon: Icons.photo_camera_front_rounded,
                selected: false,
                onTap: _openCulturalStudio,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _modeTab({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? EthioColors.forest : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? Colors.white : Colors.white60,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white70,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
