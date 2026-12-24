import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/landmark.dart';
import '../../services/audio_narration_service.dart';
import '../../services/landmark_narration_builder.dart';
import '../../services/location_service.dart';
import '../../theme/ethio_theme.dart';
import '../../utils/destination_video_utils.dart';
import '../../utils/kiri_3d_model_utils.dart';
import '../../widgets/ar/kiri_3d_viewer.dart';
import '../../widgets/explore_categories.dart';
import '../../widgets/navigation/ar_camera_background_view.dart';
import '../../widgets/navigation/destination_video_player.dart';
import '../../widgets/smart_image.dart';
import 'cultural_ar_camera_page.dart';
import 'heritage_3d_explorer_page.dart';

enum ArHologramLayer {
  photoPortal,
  model3d,
  videoScreen,
}

/// Pre-arrival Augmented Reality destination preview ("Experience Before You Go").
/// Projects an interactive holographic portal of the destination (photos, video,
/// KIRI 3D scan, distance/bearing telemetry, and audio story) over the live camera.
class ArDestinationPreviewPage extends StatefulWidget {
  final Landmark landmark;
  final String? distanceLabel;
  final String? directionLabel;
  final ArHologramLayer initialLayer;

  const ArDestinationPreviewPage({
    super.key,
    required this.landmark,
    this.distanceLabel,
    this.directionLabel,
    this.initialLayer = ArHologramLayer.photoPortal,
  });

  @override
  State<ArDestinationPreviewPage> createState() => _ArDestinationPreviewPageState();
}

class _ArDestinationPreviewPageState extends State<ArDestinationPreviewPage>
    with SingleTickerProviderStateMixin {
  final AudioNarrationService _audioService = AudioNarrationService();

  CameraController? _cameraController;
  bool _isCameraReady = false;
  bool _isInitializingCamera = true;

  late ArHologramLayer _activeLayer;
  late AnimationController _floatController;
  StreamSubscription<NarrationVoiceState>? _audioSub;
  bool _isSpeaking = false;

  // Interactive spatial hologram tilt & scale
  Offset _hologramOffset = Offset.zero;
  double _tiltX = 0.0;
  double _tiltY = 0.0;
  double _hologramScale = 1.0;

  // Photo carousel index
  int _photoIndex = 0;

  late final LandmarkNarrationInfo _info;
  late final String _resolved3dUrl;
  late final String _resolvedVideoUrl;
  late final List<String> _photos;

  @override
  void initState() {
    super.initState();
    _info = LandmarkNarrationBuilder.build(widget.landmark.name, widget.landmark);
    final matched3d = LandmarkNarrationBuilder.matchHeritageProfile(
      widget.landmark.name,
      widget.landmark,
    );
    final direct3d = Kiri3DModelUtils.resolveRealModelUrl(widget.landmark.site3dModelUrl);
    _resolved3dUrl = direct3d.isNotEmpty
        ? direct3d
        : Kiri3DModelUtils.resolveRealModelUrl(matched3d?.glbModelUrl ?? '');
    _resolvedVideoUrl = DestinationVideoUtils.extractUrlFromInput(widget.landmark.videoUrl);

    final photoSet = <String>{};
    if (widget.landmark.imageUrl.trim().isNotEmpty) {
      photoSet.add(widget.landmark.imageUrl.trim());
    }
    for (final u in widget.landmark.galleryUrls) {
      if (u.trim().isNotEmpty) photoSet.add(u.trim());
    }
    for (final g in _info.gallery) {
      final url = (g['url'] ?? '').trim();
      if (url.isNotEmpty) photoSet.add(url);
    }
    _photos = photoSet.toList();

    _activeLayer = widget.initialLayer;
    if (_activeLayer == ArHologramLayer.model3d && _resolved3dUrl.isEmpty) {
      _activeLayer = ArHologramLayer.photoPortal;
    }
    if (_activeLayer == ArHologramLayer.videoScreen && _resolvedVideoUrl.isEmpty) {
      _activeLayer = ArHologramLayer.photoPortal;
    }

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    _audioSub = _audioService.stateStream.listen((state) {
      if (mounted) {
        setState(() => _isSpeaking = state == NarrationVoiceState.playing);
      }
    });

    _initCamera();
  }

  @override
  void dispose() {
    _audioSub?.cancel();
    _audioService.stop();
    _cameraController?.dispose();
    _floatController.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty && mounted) {
        final back = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );
        final controller = CameraController(
          back,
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
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isCameraReady = false;
        _isInitializingCamera = false;
      });
    }
  }

  String _computedDistanceLabel() {
    if (widget.distanceLabel != null && widget.distanceLabel!.isNotEmpty) {
      return widget.distanceLabel!;
    }
    final userPos = LocationService.currentLatLng;
    final km = LocationService.calculateDistanceKm(
      userPos.latitude,
      userPos.longitude,
      widget.landmark.latitude,
      widget.landmark.longitude,
    );
    if (km < 1.0) return '${(km * 1000).round()} m away';
    return '${km.toStringAsFixed(1)} km away';
  }

  String _computedDirectionLabel() {
    if (widget.directionLabel != null && widget.directionLabel!.isNotEmpty) {
      return widget.directionLabel!;
    }
    final userPos = LocationService.currentLatLng;
    final bearing = LocationService.calculateBearing(
      userPos.latitude,
      userPos.longitude,
      widget.landmark.latitude,
      widget.landmark.longitude,
    );
    return LocationService.bearingToDirection(bearing);
  }

  Future<void> _toggleAudioStory() async {
    HapticFeedback.selectionClick();
    if (_isSpeaking) {
      await _audioService.stop();
    } else {
      await _audioService.speakStory(_info.fullAudioScript);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lm = widget.landmark;
    final has3d = _resolved3dUrl.isNotEmpty;
    final hasVideo = DestinationVideoUtils.classifySource(_resolvedVideoUrl) !=
            DestinationVideoSourceType.none &&
        DestinationVideoUtils.classifySource(_resolvedVideoUrl) !=
            DestinationVideoSourceType.invalid;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Live Rear Camera or AR Spatial Grid
          ArCameraBackgroundView(
            cameraController: _cameraController,
            isCameraReady: _isCameraReady,
            showScanEffect: true,
          ),

          // Atmospheric AR vignette
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.05,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.45),
                  ],
                ),
              ),
            ),
          ),

          // 2. Floating Interactive AR Hologram Portal
          Center(
            child: GestureDetector(
              onPanUpdate: (details) {
                setState(() {
                  _hologramOffset = Offset(
                    (_hologramOffset.dx + details.delta.dx).clamp(-70.0, 70.0),
                    (_hologramOffset.dy + details.delta.dy).clamp(-70.0, 70.0),
                  );
                  _tiltY = (_hologramOffset.dx / 70.0) * 0.22;
                  _tiltX = -(_hologramOffset.dy / 70.0) * 0.16;
                });
              },
              onDoubleTap: () {
                HapticFeedback.lightImpact();
                setState(() {
                  _hologramOffset = Offset.zero;
                  _tiltX = 0;
                  _tiltY = 0;
                  _hologramScale = _hologramScale == 1.0 ? 1.12 : 1.0;
                });
              },
              child: AnimatedBuilder(
                animation: _floatController,
                builder: (context, child) {
                  final hoverY = math.sin(_floatController.value * math.pi) * 6.0;
                  final matrix = Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateX(_tiltX)
                    ..rotateY(_tiltY)
                    ..scaleByDouble(_hologramScale, _hologramScale, 1.0, 1.0);
                  return Transform.translate(
                    offset: Offset(_hologramOffset.dx, _hologramOffset.dy - hoverY),
                    child: Transform(
                      alignment: Alignment.center,
                      transform: matrix,
                      child: child,
                    ),
                  );
                },
                child: _buildHologramPortal(lm, has3d: has3d, hasVideo: hasVideo),
              ),
            ),
          ),

          // 3. Top HUD
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 14,
            right: 14,
            child: _buildTopHud(lm),
          ),

          if (_isInitializingCamera)
            const Positioned(
              top: 100,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  'Aligning AR Destination Portal...',
                  style: TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),

          // 4. Bottom AR Layer Switcher & Quick Actions
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 14,
            left: 14,
            right: 14,
            child: _buildBottomControls(lm, has3d: has3d, hasVideo: hasVideo),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHud(Landmark lm) {
    return Row(
      children: [
        _circleAction(
          icon: Icons.arrow_back_rounded,
          onTap: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF0E151F).withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Text(
                  ExploreCategories.emojiForCategory(lm.category),
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        lm.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_computedDistanceLabel()} • ${_computedDirectionLabel()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.cyanAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _circleAction(
          icon: _isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
          iconColor: _isSpeaking ? Colors.amberAccent : Colors.greenAccent,
          onTap: _toggleAudioStory,
        ),
      ],
    );
  }

  Widget _circleAction({
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = Colors.white,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xFF0E151F).withValues(alpha: 0.8),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
    );
  }

  Widget _buildHologramPortal(
    Landmark lm, {
    required bool has3d,
    required bool hasVideo,
  }) {
    final width = math.min(MediaQuery.of(context).size.width - 36, 400.0);
    final height = math.min(MediaQuery.of(context).size.height * 0.48, 360.0);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF0D141D).withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: Colors.greenAccent.withValues(alpha: 0.55),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: EthioColors.forestLight.withValues(alpha: 0.35),
            blurRadius: 28,
            spreadRadius: 2,
          ),
          const BoxShadow(
            color: Colors.black54,
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Hologram Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  EthioColors.forest.withValues(alpha: 0.85),
                  const Color(0xFF102A3A).withValues(alpha: 0.85),
                ],
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.view_in_ar_rounded, color: Colors.greenAccent, size: 17),
                const SizedBox(width: 6),
                const Text(
                  'AR DESTINATION PORTAL',
                  style: TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Drag to tilt • 2× tap zoom',
                    style: TextStyle(color: Colors.white70, fontSize: 9.5),
                  ),
                ),
              ],
            ),
          ),

          // Main Hologram Viewport
          Expanded(
            child: _buildLayerViewport(lm, has3d: has3d, hasVideo: hasVideo),
          ),

          // Hologram Footer Info Strip
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            color: const Color(0xFF0A0F16).withValues(alpha: 0.92),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    lm.description.isNotEmpty
                        ? lm.description
                        : 'Previewing ${lm.name} before arrival.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 13),
                      const SizedBox(width: 3),
                      Text(
                        lm.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLayerViewport(
    Landmark lm, {
    required bool has3d,
    required bool hasVideo,
  }) {
    if (_activeLayer == ArHologramLayer.model3d && has3d) {
      return Kiri3dViewer(
        modelUrl: _resolved3dUrl,
        title: lm.name,
        subtitle: lm.city.isNotEmpty ? lm.city : 'AR 3D Preview',
      );
    }

    if (_activeLayer == ArHologramLayer.videoScreen && hasVideo) {
      return DestinationVideoPlayer(
        videoUrl: _resolvedVideoUrl,
        title: lm.name,
        posterImageUrl: lm.imageUrl,
        isMoodful: true,
      );
    }

    // Default: Interactive Photo Portal
    if (_photos.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              EthioColors.forest.withValues(alpha: 0.55),
              const Color(0xFF102432),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ExploreCategories.emojiForCategory(lm.category),
                style: const TextStyle(fontSize: 48),
              ),
              const SizedBox(height: 8),
              Text(
                lm.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                lm.city.isNotEmpty ? lm.city : 'Ethiopian Destination',
                style: const TextStyle(color: Colors.cyanAccent, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        SmartImage(
          url: _photos[_photoIndex % _photos.length],
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            color: const Color(0xFF121C26),
            child: const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 42),
          ),
        ),
        if (_photos.length > 1)
          Positioned(
            bottom: 8,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _photoNavButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: () => setState(() {
                    _photoIndex = (_photoIndex - 1 + _photos.length) % _photos.length;
                  }),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_photoIndex + 1} / ${_photos.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 10),
                _photoNavButton(
                  icon: Icons.chevron_right_rounded,
                  onTap: () => setState(() {
                    _photoIndex = (_photoIndex + 1) % _photos.length;
                  }),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _photoNavButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _buildBottomControls(
    Landmark lm, {
    required bool has3d,
    required bool hasVideo,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Layer Tabs
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: const Color(0xFF0E151F).withValues(alpha: 0.86),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            children: [
              _layerChip(
                icon: Icons.photo_library_rounded,
                label: 'Photos (${_photos.length})',
                selected: _activeLayer == ArHologramLayer.photoPortal,
                onTap: () => setState(() => _activeLayer = ArHologramLayer.photoPortal),
              ),
              if (hasVideo)
                _layerChip(
                  icon: Icons.play_circle_filled_rounded,
                  label: 'Video',
                  selected: _activeLayer == ArHologramLayer.videoScreen,
                  onTap: () => setState(() => _activeLayer = ArHologramLayer.videoScreen),
                ),
              if (has3d)
                _layerChip(
                  icon: Icons.view_in_ar_rounded,
                  label: '3D Model',
                  selected: _activeLayer == ArHologramLayer.model3d,
                  onTap: () => setState(() => _activeLayer = ArHologramLayer.model3d),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.65),
                  foregroundColor: Colors.cyanAccent,
                  side: const BorderSide(color: Colors.cyanAccent),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CulturalArCameraPage(initialLandmark: lm),
                    ),
                  );
                },
                icon: const Icon(Icons.photo_camera_front_rounded, size: 18),
                label: const Text('AR Studio', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 10),
            if (has3d)
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EthioColors.forest,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => Heritage3DExplorerPage(landmark: lm),
                      ),
                    );
                  },
                  icon: const Icon(Icons.threed_rotation_rounded, size: 18),
                  label: const Text('Full 3D View', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _layerChip({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? EthioColors.forest : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: selected ? Colors.white : Colors.white70),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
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
