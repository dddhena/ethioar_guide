import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/heritage_3d_landmark.dart';
import '../../services/audio_narration_service.dart';
import '../../services/gemini_service.dart';
import '../../services/storage_service.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/navigation/ar_camera_background_view.dart';
import 'heritage_3d_explorer_page.dart';

class ArMarkerScannerSheet extends StatefulWidget {
  const ArMarkerScannerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ArMarkerScannerSheet(),
    );
  }

  @override
  State<ArMarkerScannerSheet> createState() => _ArMarkerScannerSheetState();
}

class _ArMarkerScannerSheetState extends State<ArMarkerScannerSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _scanLineController;
  final StorageService _storage = StorageService();
  final GeminiService _gemini = GeminiService();
  final AudioNarrationService _audioService = AudioNarrationService();

  bool _isScanning = false;
  bool _markerDetected = false;
  Heritage3DLandmark? _detectedLandmark;
  String? _recognitionSummary;

  @override
  void initState() {
    super.initState();
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    super.dispose();
  }

  Heritage3DLandmark _matchLandmarkFromText(String text) {
    final lower = text.toLowerCase();
    for (final m in Heritage3DLandmark.sampleHeritageModels) {
      if (lower.contains('axum') || lower.contains('aksum') || lower.contains('obelisk') || lower.contains('stele')) {
        if (m.id == 'axum-obelisk') return m;
      }
      if (lower.contains('fasil') || lower.contains('gondar') || lower.contains('castle')) {
        if (m.id == 'fasil-ghebbi') return m;
      }
      if (lower.contains('lucy') || lower.contains('dinkenesh') || lower.contains('fossil') || lower.contains('museum')) {
        if (m.id == 'lucy-dinkenesh') return m;
      }
      if (lower.contains('lalibela') || lower.contains('giyorgis') || lower.contains('rock') || lower.contains('church')) {
        if (m.id == 'lalibela-bete-giyorgis') return m;
      }
    }
    return Heritage3DLandmark.sampleHeritageModels.first;
  }

  Future<void> _captureAndScanMarker(ImageSource source) async {
    final file = await _storage.pickImage(source: source);
    if (file == null || !mounted) return;

    setState(() {
      _isScanning = true;
      _markerDetected = false;
      _recognitionSummary = null;
    });

    try {
      final bytes = await file.readAsBytes();
      final result = await _gemini.describeImage(
        bytes: bytes,
        prompt:
            'You are an Ethiopian Heritage AR Plaque & Monument Scanner. Examine this marker, sign, QR board, inscription, or monument photo and provide: 1) Which Ethiopian landmark/artifact it depicts (translate any Amharic/Ge\'ez/English sign text), and 2) Key historical facts in 2-3 clear sentences.',
      );

      if (!mounted) return;
      final matched = _matchLandmarkFromText(result);
      setState(() {
        _isScanning = false;
        _markerDetected = true;
        _detectedLandmark = matched;
        _recognitionSummary = result;
      });
    } catch (_) {
      if (!mounted) return;
      final fallback = Heritage3DLandmark.sampleHeritageModels.first;
      setState(() {
        _isScanning = false;
        _markerDetected = true;
        _detectedLandmark = fallback;
        _recognitionSummary =
            'Photo captured! Offline fallback matched ${fallback.name} (${fallback.location}). Connect to internet for live AI plaque OCR & translation.';
      });
    }
  }

  void _open3DModel(Heritage3DLandmark landmark) {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Heritage3DExplorerPage(initialLandmark: landmark),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Color(0xFF12141A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.document_scanner, color: Colors.amberAccent),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'AR Marker & Plaque Scanner',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white60),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const ArCameraBackgroundView(
                          autoInitCamera: true,
                          showScanEffect: false,
                        ),
                        Center(
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: _markerDetected ? Colors.greenAccent : Colors.amberAccent,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Stack(
                              children: [
                                if (_isScanning || !_markerDetected)
                                  AnimatedBuilder(
                                    animation: _scanLineController,
                                    builder: (context, _) {
                                      return Positioned(
                                        top: _scanLineController.value * 214,
                                        left: 0,
                                        right: 0,
                                        child: Container(
                                          height: 3,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.amber.withValues(alpha: 0.1),
                                                Colors.amberAccent,
                                                Colors.amber.withValues(alpha: 0.1),
                                              ],
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.amberAccent.withValues(alpha: 0.8),
                                                blurRadius: 10,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 22,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isScanning
                              ? Icons.hourglass_top
                              : _markerDetected
                                  ? Icons.check_circle
                                  : Icons.sensors,
                          color: _markerDetected ? Colors.greenAccent : Colors.amberAccent,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isScanning
                              ? 'Analyzing plaque & monument...'
                              : _markerDetected
                                  ? 'Heritage Marker Recognized!'
                                  : 'Capture plaque, inscription, or monument below',
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 28,
                  left: 30,
                  right: 30,
                  child: _markerDetected && _detectedLandmark != null
                      ? Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E222B),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.greenAccent, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.6),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'MARKER MATCHED',
                                      style: TextStyle(
                                        color: Colors.greenAccent,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: const Icon(Icons.volume_up_rounded, color: Colors.amberAccent, size: 20),
                                    tooltip: 'Read Explanation Aloud',
                                    onPressed: () {
                                      _audioService.speakStory(
                                        _recognitionSummary ?? _detectedLandmark!.description,
                                      );
                                    },
                                  ),
                                ],
                              ),
                              Text(
                                '${_detectedLandmark!.name} (${_detectedLandmark!.amharicName})',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (_recognitionSummary != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  _recognitionSummary!,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(color: Colors.white38),
                                      ),
                                      onPressed: () => setState(() {
                                        _markerDetected = false;
                                        _recognitionSummary = null;
                                      }),
                                      child: const Text('Scan Another'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 2,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _open3DModel(_detectedLandmark!),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: EthioColors.terracotta,
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: const Icon(Icons.view_in_ar, size: 18),
                                      label: const Text('3D & AR Explorer', style: TextStyle(fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: EthioColors.forest,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  onPressed: _isScanning
                                      ? null
                                      : () => _captureAndScanMarker(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt_rounded, size: 18),
                                  label: Text(_isScanning ? 'Scanning...' : 'Scan with Camera'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.amberAccent,
                                  side: const BorderSide(color: Colors.amberAccent),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                ),
                                onPressed: _isScanning
                                    ? null
                                    : () => _captureAndScanMarker(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined, size: 18),
                                label: const Text('Photo'),
                              ),
                            ],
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
}
