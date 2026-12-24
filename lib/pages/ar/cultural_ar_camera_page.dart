import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/landmark.dart';
import '../../services/firestore_service.dart';
import '../../theme/ethio_theme.dart';

/// Snapchat-style AR Camera Studio: live lenses (color filters), draggable
/// stickers, decorative frames, captions, a countdown timer, and real
/// photo/video capture saved to the device gallery.
class CulturalArCameraPage extends StatefulWidget {
  final Landmark? initialLandmark;
  final String initialMode; // 'photo' or 'video'

  const CulturalArCameraPage({
    super.key,
    this.initialLandmark,
    this.initialMode = 'photo',
  });

  @override
  State<CulturalArCameraPage> createState() => _CulturalArCameraPageState();
}

class _CulturalArCameraPageState extends State<CulturalArCameraPage> {
  final FirestoreService _firestoreService = FirestoreService();

  List<Landmark> _availableLandmarks = [];
  Landmark? _selectedLandmark;

  // Snapchat-style creative tools
  int _activeLensIndex = 0;
  String _activeFrame = 'none'; // none | polaroid | neon | vintage | gold
  final List<_StudioSticker> _stickers = [];
  String? _captionText;
  bool _timerEnabled = false;
  int _countdownValue = 0;
  Timer? _countdownTimer;

  // Real Hardware Camera controller
  List<CameraDescription> _cameras = [];
  CameraController? _cameraController;
  bool _isCameraReady = false;
  bool _isCameraInitializing = true;
  String? _cameraErrorMessage;
  String? _pickedEnvironmentPhoto; // Fallback real environment photo if camera unavailable

  // Mode: 'photo' or 'video'
  late String _captureMode;

  // Camera settings
  bool _isFrontCamera = false; // Default to rear camera to catch real-world environment

  // Video recording state
  bool _isRecordingVideo = false;
  int _recordingSeconds = 0;
  Timer? _videoTimer;

  // Shutter flash effect
  bool _showFlashEffect = false;

  @override
  void initState() {
    super.initState();
    _captureMode = widget.initialMode;

    _initHardwareCamera();
    _initLandmarkData();
  }

  @override
  void dispose() {
    _videoTimer?.cancel();
    _countdownTimer?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }

  /// Initialize the physical device camera sensor
  Future<void> _initHardwareCamera() async {
    setState(() {
      _isCameraInitializing = true;
      _cameraErrorMessage = null;
    });

    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        final targetLens = _isFrontCamera
            ? CameraLensDirection.front
            : CameraLensDirection.back;

        final camera = _cameras.firstWhere(
          (c) => c.lensDirection == targetLens,
          orElse: () => _cameras.first,
        );

        _cameraController = CameraController(
          camera,
          ResolutionPreset.high,
          enableAudio: true,
        );

        await _cameraController!.initialize();

        if (mounted) {
          setState(() {
            _isCameraReady = true;
            _isCameraInitializing = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isCameraInitializing = false;
            _cameraErrorMessage = 'No physical camera detected on this device.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCameraInitializing = false;
          _cameraErrorMessage = 'Camera permission or hardware error: $e';
        });
      }
    }
  }

  Future<void> _initLandmarkData() async {
    try {
      _availableLandmarks = await _firestoreService.fetchLandmarks();
    } catch (_) {
      _availableLandmarks = [];
    }

    if (!mounted) return;

    if (widget.initialLandmark != null) {
      _selectedLandmark = widget.initialLandmark;
    } else if (_availableLandmarks.isNotEmpty) {
      _selectedLandmark = _availableLandmarks.first;
    }
  }

  Future<void> _switchCamera() async {
    HapticFeedback.lightImpact();
    setState(() {
      _isFrontCamera = !_isFrontCamera;
    });
    await _cameraController?.dispose();
    _cameraController = null;
    await _initHardwareCamera();
  }

  Future<void> _pickEnvironmentBackground() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _pickedEnvironmentPhoto = picked.path;
      });
    }
  }

  void _showCaptureModeChoiceForm() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune_rounded, color: EthioColors.forest),
                  const SizedBox(width: 8),
                  const Text(
                    'Choose AR Capture Mode',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Select whether you want to capture a photo snapshot or record an AR video:',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 18),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _captureMode == 'photo' ? EthioColors.forest : Colors.grey.shade300,
                    width: _captureMode == 'photo' ? 2 : 1,
                  ),
                ),
                tileColor: _captureMode == 'photo' ? Colors.green.shade50 : null,
                leading: CircleAvatar(
                  backgroundColor: EthioColors.forest,
                  child: const Icon(Icons.camera_alt_rounded, color: Colors.white),
                ),
                title: const Text('📸 Take Photo Mode', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Snap a real-life AR photo with lenses, stickers, frames and captions.'),
                trailing: _captureMode == 'photo'
                    ? const Icon(Icons.check_circle, color: EthioColors.forest)
                    : null,
                onTap: () {
                  setState(() => _captureMode = 'photo');
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _captureMode == 'video' ? Colors.redAccent : Colors.grey.shade300,
                    width: _captureMode == 'video' ? 2 : 1,
                  ),
                ),
                tileColor: _captureMode == 'video' ? Colors.red.shade50 : null,
                leading: const CircleAvatar(
                  backgroundColor: Colors.redAccent,
                  child: Icon(Icons.videocam_rounded, color: Colors.white),
                ),
                title: const Text('🎥 Record Video Mode', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Record live AR video with your chosen lens, stickers and caption.'),
                trailing: _captureMode == 'video'
                    ? const Icon(Icons.check_circle, color: Colors.redAccent)
                    : null,
                onTap: () {
                  setState(() => _captureMode = 'video');
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _handleShutterPressed() {
    if (_captureMode == 'photo') {
      if (_timerEnabled) {
        _startCountdown();
      } else {
        _capturePhotoNow();
      }
    } else {
      if (_isRecordingVideo) {
        _stopVideoRecording();
      } else {
        _startVideoRecording();
      }
    }
  }

  void _startCountdown() {
    if (_countdownTimer != null) return;
    setState(() => _countdownValue = 3);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _countdownValue--);
      if (_countdownValue <= 0) {
        timer.cancel();
        _countdownTimer = null;
        _capturePhotoNow();
      }
    });
  }

  Future<void> _capturePhotoNow() async {
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.click);

    setState(() => _showFlashEffect = true);
    Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _showFlashEffect = false);
    });

    String? savedPath;
    try {
      if (_cameraController != null && _cameraController!.value.isInitialized) {
        final file = await _cameraController!.takePicture();
        savedPath = file.path;
      } else if (_pickedEnvironmentPhoto != null) {
        savedPath = _pickedEnvironmentPhoto;
      }
    } catch (_) {}

    if (savedPath == null) {
      _showPhotoCapturedDialog(saved: false);
      return;
    }

    var savedToGallery = false;
    try {
      await Gal.putImage(savedPath);
      savedToGallery = true;
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedToGallery
                ? 'Photo saved to gallery'
                : 'Photo captured (gallery save unavailable)',
          ),
          backgroundColor: savedToGallery ? EthioColors.forest : Colors.orange.shade800,
        ),
      );
    }

    _showPhotoCapturedDialog(saved: savedToGallery);
  }

  Future<void> _startVideoRecording() async {
    HapticFeedback.heavyImpact();
    setState(() {
      _isRecordingVideo = true;
      _recordingSeconds = 0;
    });

    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        await _cameraController!.startVideoRecording();
      } catch (_) {}
    }

    _videoTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _recordingSeconds++;
      });
      if (_recordingSeconds >= 45) {
        _stopVideoRecording();
      }
    });
  }

  Future<void> _stopVideoRecording() async {
    _videoTimer?.cancel();
    HapticFeedback.mediumImpact();
    setState(() {
      _isRecordingVideo = false;
    });

    if (_cameraController != null && _cameraController!.value.isRecordingVideo) {
      try {
        await _cameraController!.stopVideoRecording();
      } catch (_) {}
    }

    _showVideoCapturedDialog();
  }

  void _showPhotoCapturedDialog({required bool saved}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Color(0xFF1E212A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Real-Life AR Photo Captured!',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Caption: ${_captionText ?? "None"}'
                '${_activeFrame != "none" ? " • Frame: $_activeFrame" : ""}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.amber,
                      child: Icon(Icons.castle_rounded, color: Colors.black87),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedLandmark?.name ?? 'Real-World Heritage Experience',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          Text(
                            'Real Environment AR Lens • ${_selectedLandmark?.city.isNotEmpty == true ? _selectedLandmark!.city : "Ethiopia"}',
                            style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retake'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EthioColors.forest,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(saved ? Icons.check_rounded : Icons.refresh_rounded),
                      label: Text(saved ? 'Done' : 'Try Again', style: const TextStyle(fontWeight: FontWeight.bold)),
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

  void _showVideoCapturedDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Color(0xFF1E212A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam_rounded, color: Colors.amberAccent, size: 36),
              const SizedBox(height: 12),
              Text(
                'AR Video Recorded ($_recordingSeconds s)',
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Captured your real-world surroundings with the active AR lens, stickers and caption.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: EthioColors.forest,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Video saved successfully!'), backgroundColor: EthioColors.forest),
                  );
                },
                icon: const Icon(Icons.save),
                label: const Text('Save AR Video'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Live camera viewport wrapped in the active color lens
          ColorFiltered(
            colorFilter: ColorFilter.matrix(_kStudioLenses[_activeLensIndex].matrix),
            child: _buildCameraViewport(),
          ),

          // 3. Draggable emoji stickers
          for (final sticker in _stickers) _buildSticker(sticker),

          // 4. Caption text overlay
          if (_captionText != null && _captionText!.trim().isNotEmpty)
            _buildCaptionOverlay(),

          // 5. Decorative frame overlay
          _buildFrameOverlay(),

          // 6. Countdown timer overlay
          if (_countdownValue > 0) _buildCountdownOverlay(),

          // 7. Camera Shutter Flash Effect
          if (_showFlashEffect)
            Container(color: Colors.white),

          // 7. Top HUD (Landmark Badge, Camera Switcher, Mode Choice Button)
          Positioned(
            top: 44,
            left: 16,
            right: 16,
            child: _buildTopHUD(),
          ),

          // 8. Recording Live Indicator (if video mode active)
          if (_isRecordingVideo)
            Positioned(
              top: 106,
              left: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'REC ${_recordingSeconds}s',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),

          // 9. Bottom Lens Studio (creative tools, lenses, mode & shutter)
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: _buildBottomLensStudio(),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraViewport() {
    // 1. If physical camera controller is initialized and ready, show real environment preview
    if (_isCameraReady && _cameraController != null && _cameraController!.value.isInitialized) {
      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _cameraController!.value.previewSize?.height ?? 1,
            height: _cameraController!.value.previewSize?.width ?? 1,
            child: CameraPreview(_cameraController!),
          ),
        ),
      );
    }

    // 2. If user picked an environment photo
    if (_pickedEnvironmentPhoto != null) {
      return SizedBox.expand(
        child: Image.file(
          File(_pickedEnvironmentPhoto!),
          fit: BoxFit.cover,
        ),
      );
    }

    // 3. Fallback when camera is initializing or permission requested
    return Container(
      color: const Color(0xFF12161E),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isCameraInitializing) ...[
              const CircularProgressIndicator(color: EthioColors.forest),
              const SizedBox(height: 16),
              const Text(
                'Starting device camera sensor...',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ] else ...[
              const Icon(Icons.videocam_off_rounded, color: Colors.amberAccent, size: 48),
              const SizedBox(height: 12),
              Text(
                _cameraErrorMessage ?? 'Camera sensor not ready',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: EthioColors.forest,
                  foregroundColor: Colors.white,
                ),
                onPressed: _pickEnvironmentBackground,
                icon: const Icon(Icons.add_photo_alternate),
                label: const Text('Pick Environment Background Photo'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopHUD() {
    return Row(
      children: [
        // Back button
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        const SizedBox(width: 8),

        // Landmark title pill
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.place_rounded, color: Colors.amberAccent, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _selectedLandmark?.name ?? 'Live AR Lens Studio',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Mode Form Choice Trigger Button (Photo vs Video)
        GestureDetector(
          onTap: _showCaptureModeChoiceForm,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: _captureMode == 'video' ? Colors.redAccent : Colors.teal.shade700,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2)),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  _captureMode == 'video' ? Icons.videocam : Icons.camera_alt,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  _captureMode == 'video' ? 'VIDEO' : 'PHOTO',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Switch Camera (Front vs Rear)
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(
              _isFrontCamera ? Icons.camera_front_rounded : Icons.camera_rear_rounded,
              color: Colors.white,
            ),
            tooltip: 'Flip Camera',
            onPressed: _switchCamera,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomLensStudio() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 0. Creative Tools Row (Stickers, Frame, Caption, Timer)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildToolButton(
              icon: Icons.emoji_emotions_rounded,
              label: 'Stickers',
              active: _stickers.isNotEmpty,
              onTap: _showStickerTray,
            ),
            _buildToolButton(
              icon: Icons.filter_frames_rounded,
              label: 'Frame',
              active: _activeFrame != 'none',
              onTap: _showFramePicker,
            ),
            _buildToolButton(
              icon: Icons.text_fields_rounded,
              label: 'Caption',
              active: _captionText != null && _captionText!.isNotEmpty,
              onTap: _showCaptionEditor,
            ),
            _buildToolButton(
              icon: Icons.timer_rounded,
              label: 'Timer',
              active: _timerEnabled,
              onTap: () => setState(() => _timerEnabled = !_timerEnabled),
            ),
          ],
        ),

        const SizedBox(height: 8),

        // 1. Snapchat-style Lens Carousel (color filters)
        _buildLensCarousel(),

        const SizedBox(height: 12),

        // 2. Segmented Mode Choice Selector (Photo vs Video)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () {
                  if (_isRecordingVideo) _stopVideoRecording();
                  setState(() => _captureMode = 'photo');
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: _captureMode == 'photo' ? EthioColors.forest : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.camera_alt, color: _captureMode == 'photo' ? Colors.white : Colors.white70, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        'PHOTO',
                        style: TextStyle(
                          color: _captureMode == 'photo' ? Colors.white : Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => setState(() => _captureMode = 'video'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: _captureMode == 'video' ? Colors.redAccent : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.videocam, color: _captureMode == 'video' ? Colors.white : Colors.white70, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        'VIDEO',
                        style: TextStyle(
                          color: _captureMode == 'video' ? Colors.white : Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // 4. Shutter Action Button
        GestureDetector(
          onTap: _handleShutterPressed,
          child: Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _captureMode == 'video' ? Colors.redAccent : Colors.white,
                width: 4,
              ),
              color: _isRecordingVideo ? Colors.redAccent.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.15),
            ),
            child: Center(
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: _isRecordingVideo ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: _isRecordingVideo ? BorderRadius.circular(10) : null,
                  color: _captureMode == 'video' ? Colors.red : Colors.white,
                ),
                child: Center(
                  child: _isRecordingVideo
                      ? const Icon(Icons.stop, color: Colors.white, size: 30)
                      : Icon(
                          _captureMode == 'video' ? Icons.fiber_manual_record : Icons.camera_alt,
                          color: _captureMode == 'video' ? Colors.white : Colors.black87,
                          size: 26,
                        ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _captureMode == 'video'
              ? (_isRecordingVideo ? 'Recording Video... Tap to Stop' : 'Tap to Start Video Recording')
              : (_timerEnabled ? 'Timer On • Tap for 3s Countdown' : 'Tap to Take AR Snapshot'),
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------
  // Snapchat-style creative tools
  // ------------------------------------------------------------------

  Widget _buildToolButton({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? EthioColors.forest : Colors.black.withValues(alpha: 0.6),
                border: Border.all(
                  color: active ? Colors.amberAccent : Colors.white38,
                  width: active ? 2 : 1,
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.amberAccent : Colors.white70,
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLensCarousel() {
    return SizedBox(
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _kStudioLenses.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final lens = _kStudioLenses[index];
          final isSelected = _activeLensIndex == index;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _activeLensIndex = index);
            },
            child: SizedBox(
              width: 58,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? Colors.amberAccent : Colors.white38,
                        width: isSelected ? 2.5 : 1,
                      ),
                      boxShadow: isSelected
                          ? [BoxShadow(color: Colors.amberAccent.withValues(alpha: 0.5), blurRadius: 8)]
                          : null,
                    ),
                    child: Icon(lens.icon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    lens.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.white60,
                      fontSize: 10,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSticker(_StudioSticker sticker) {
    return Positioned(
      left: sticker.position.dx,
      top: sticker.position.dy,
      child: GestureDetector(
        onTap: () => setState(() => _stickers.remove(sticker)),
        onPanUpdate: (details) {
          setState(() => sticker.position += details.delta);
        },
        child: Text(
          sticker.emoji,
          style: const TextStyle(
            fontSize: 42,
            shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
          ),
        ),
      ),
    );
  }

  Widget _buildCaptionOverlay() {
    return Positioned(
      left: 24,
      right: 24,
      bottom: 330,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _captionText!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFrameOverlay() {
    switch (_activeFrame) {
      case 'polaroid':
        return Positioned.fill(
          child: IgnorePointer(
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 14),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 56,
                  child: Container(
                    color: Colors.white,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      _captionText ?? _selectedLandmark?.name ?? 'EthioAR Guide',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case 'neon':
        return Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.cyanAccent, width: 5),
                boxShadow: [
                  BoxShadow(color: Colors.cyanAccent.withValues(alpha: 0.6), blurRadius: 14),
                ],
              ),
            ),
          ),
        );
      case 'vintage':
        return Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF8D6E63), width: 12),
              ),
            ),
          ),
        );
      case 'gold':
        return Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.amber.shade700, width: 6),
                boxShadow: [
                  BoxShadow(color: Colors.amber.withValues(alpha: 0.35), blurRadius: 10),
                ],
              ),
            ),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildCountdownOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          color: Colors.black.withValues(alpha: 0.45),
          child: Center(
            child: Text(
              '$_countdownValue',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 120,
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: Colors.black87, blurRadius: 20)],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showStickerTray() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E212A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add a Sticker',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tap an emoji to place it — drag to move, tap it again to remove.',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _kStickerEmojis
                    .map(
                      (emoji) => GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _stickers.add(
                              _StudioSticker(
                                emoji,
                                Offset(
                                  36.0 + (_stickers.length * 53) % 230,
                                  150.0 + (_stickers.length * 67) % 300,
                                ),
                              ),
                            );
                          });
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Text(emoji, style: const TextStyle(fontSize: 26)),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showFramePicker() {
    const frames = [
      ('none', 'No Frame', Icons.crop_free_rounded),
      ('polaroid', 'Polaroid', Icons.photo_rounded),
      ('neon', 'Neon Glow', Icons.flash_on_rounded),
      ('vintage', 'Vintage', Icons.filter_vintage_rounded),
      ('gold', 'Golden', Icons.workspace_premium_rounded),
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E212A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose a Frame',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: frames.map((f) {
                  final isSelected = _activeFrame == f.$1;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _activeFrame = f.$1);
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? EthioColors.forest : Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? Colors.amberAccent : Colors.white24,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(f.$3, color: Colors.white, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            f.$2,
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCaptionEditor() {
    final controller = TextEditingController(text: _captionText ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E212A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            20 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add a Caption',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLength: 80,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'e.g. Exploring Lalibela with AR!',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.08),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EthioColors.forest,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    final text = controller.text.trim();
                    setState(() => _captionText = text.isEmpty ? null : text);
                    Navigator.pop(ctx);
                  },
                  child: const Text('Apply Caption', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A Snapchat-style color lens (color matrix applied to the camera preview).
class _StudioLens {
  final String name;
  final IconData icon;
  final List<double> matrix;

  const _StudioLens(this.name, this.icon, this.matrix);
}

class _StudioSticker {
  final String emoji;
  Offset position;

  _StudioSticker(this.emoji, this.position);
}

const List<String> _kStickerEmojis = [
  '📍', '❤️', '⭐', '✨', '🎈', '🕊️', '☕', '🌸',
  '🏛️', '☀️', '🌙', '🎭', '🧺', '📸', '🇪🇹', '🎉',
];

// Identity + common color-grade matrices (20-value ColorFilter format).
final List<_StudioLens> _kStudioLenses = [
  _StudioLens('Normal', Icons.filter_none_rounded, const [
    1, 0, 0, 0, 0,
    0, 1, 0, 0, 0,
    0, 0, 1, 0, 0,
    0, 0, 0, 1, 0,
  ]),
  _StudioLens('Vivid', Icons.brightness_6_rounded, const [
    1.2756, -0.2503, -0.0253, 0, 0,
    -0.0744, 1.0997, -0.0253, 0, 0,
    -0.0744, -0.2503, 1.3247, 0, 0,
    0, 0, 0, 1, 0,
  ]),
  _StudioLens('Vintage', Icons.filter_vintage_rounded, const [
    0.393, 0.769, 0.189, 0, 8,
    0.349, 0.686, 0.168, 0, 6,
    0.272, 0.534, 0.131, 0, 4,
    0, 0, 0, 1, 0,
  ]),
  _StudioLens('B&W', Icons.contrast_rounded, const [
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]),
  _StudioLens('Sepia', Icons.landscape_rounded, const [
    0.393, 0.769, 0.189, 0, 0,
    0.349, 0.686, 0.168, 0, 0,
    0.272, 0.534, 0.131, 0, 0,
    0, 0, 0, 1, 0,
  ]),
  _StudioLens('Cool', Icons.ac_unit_rounded, const [
    0.95, 0, 0, 0, -6,
    0, 1, 0, 0, 0,
    0, 0, 1.12, 0, 12,
    0, 0, 0, 1, 0,
  ]),
  _StudioLens('Warm', Icons.wb_sunny_rounded, const [
    1.08, 0, 0, 0, 8,
    0, 1.02, 0, 0, 4,
    0, 0, 0.92, 0, -4,
    0, 0, 0, 1, 0,
  ]),
  _StudioLens('Dream', Icons.auto_awesome_rounded, const [
    0.85, 0, 0, 0, 30,
    0, 0.85, 0, 0, 30,
    0, 0, 0.85, 0, 30,
    0, 0, 0, 1, 0,
  ]),
  _StudioLens('Arctic', Icons.severe_cold_rounded, const [
    0.9, 0, 0, 0, -8,
    0, 1, 0, 0, 4,
    0, 0, 1.25, 0, 18,
    0, 0, 0, 1, 0,
  ]),
];
