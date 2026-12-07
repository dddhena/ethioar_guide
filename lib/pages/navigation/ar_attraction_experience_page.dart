import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/landmark.dart';
import '../../services/audio_narration_service.dart';
import '../../services/firestore_service.dart';
import '../../services/landmark_narration_builder.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/navigation/ar_camera_background_view.dart';
import '../../widgets/place_image.dart';
import '../ar/cultural_ar_camera_page.dart';

class ArAttractionExperiencePage extends StatefulWidget {
  final String attractionName;
  final Landmark? landmark;
  final int initialTabIndex;

  const ArAttractionExperiencePage({
    super.key,
    required this.attractionName,
    this.landmark,
    this.initialTabIndex = 0,
  });

  @override
  State<ArAttractionExperiencePage> createState() => _ArAttractionExperiencePageState();
}

class _ArAttractionExperiencePageState extends State<ArAttractionExperiencePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Audio narration powered by AudioNarrationService + real wall-clock Stopwatch
  final AudioNarrationService _audioService = AudioNarrationService();
  final FirestoreService _firestoreService = FirestoreService();
  StreamSubscription<NarrationVoiceState>? _voiceStateSub;
  StreamSubscription<double>? _voiceProgressSub;

  final Stopwatch _clockStopwatch = Stopwatch();
  Timer? _clockTimer;
  Duration _seekOffset = Duration.zero;
  Duration _elapsedDuration = Duration.zero;
  late Duration _estimatedDuration;
  double _ttsWordProgress = 0.0;
  bool _isPlayingAudio = false;
  bool _isPausedAudio = false;

  Landmark? _resolvedLandmark;
  late LandmarkNarrationInfo _info;

  // AR Marker Scanner state
  bool _isScanning = false;
  bool _markerDetected = false;

  // AR Tag interaction state
  int _selectedArTagIndex = 0;

  @override
  void initState() {
    super.initState();
    final safeTab = widget.initialTabIndex.clamp(0, 3);
    _tabController = TabController(length: 4, vsync: this, initialIndex: safeTab);

    _resolvedLandmark = widget.landmark;
    _rebuildLandmarkInfo();
    _resolveRealLandmarkFromFirestore();

    _voiceStateSub = _audioService.stateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        if (state == NarrationVoiceState.playing) {
          _isPlayingAudio = true;
          _isPausedAudio = false;
          if (!_clockStopwatch.isRunning) {
            _clockStopwatch.start();
          }
          _startClockTicker();
        } else if (state == NarrationVoiceState.paused) {
          _isPlayingAudio = false;
          _isPausedAudio = true;
          _clockStopwatch.stop();
          _syncClockState();
        } else {
          // Stopped or completed
          final wasPlaying = _isPlayingAudio;
          _isPlayingAudio = false;
          _isPausedAudio = false;
          _clockStopwatch.stop();
          if (wasPlaying && _ttsWordProgress >= 0.95) {
            _elapsedDuration = _effectiveTotalDuration;
          } else {
            _syncClockState();
          }
          _clockTimer?.cancel();
        }
      });
    });

    _voiceProgressSub = _audioService.progressStream.listen((progress) {
      if (!mounted) return;
      setState(() {
        _ttsWordProgress = progress;
      });
    });
  }

  void _rebuildLandmarkInfo() {
    _info = LandmarkNarrationBuilder.build(widget.attractionName, _resolvedLandmark);
    _estimatedDuration = AudioNarrationService.estimateDuration(_info.fullAudioScript);
  }

  Future<void> _resolveRealLandmarkFromFirestore() async {
    try {
      final all = await _firestoreService.fetchLandmarks();
      if (!mounted || all.isEmpty) return;

      Landmark? match;
      if (_resolvedLandmark != null) {
        for (final lm in all) {
          if (lm.id == _resolvedLandmark!.id) {
            match = lm;
            break;
          }
        }
      }
      if (match == null) {
        final target = widget.attractionName.trim().toLowerCase();
        for (final lm in all) {
          final n = lm.name.trim().toLowerCase();
          if (n == target || n.contains(target) || target.contains(n)) {
            match = lm;
            break;
          }
        }
      }

      if (match != null && mounted) {
        setState(() {
          _resolvedLandmark = match;
          _rebuildLandmarkInfo();
        });
      }
    } catch (_) {}
  }

  void _startClockTicker() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(() {
        _syncClockState();
      });
    });
  }

  void _syncClockState() {
    _elapsedDuration = _seekOffset + _clockStopwatch.elapsed;
  }

  Duration get _effectiveTotalDuration {
    if (_estimatedDuration <= Duration.zero) {
      return const Duration(seconds: 1);
    }
    return _elapsedDuration > _estimatedDuration ? _elapsedDuration : _estimatedDuration;
  }

  double get _sliderFraction {
    final totalMs = _effectiveTotalDuration.inMilliseconds;
    if (totalMs <= 0) return 0.0;
    if (_isPlayingAudio || _isPausedAudio || _elapsedDuration > Duration.zero) {
      return (_elapsedDuration.inMilliseconds / totalMs).clamp(0.0, 1.0);
    }
    return _ttsWordProgress.clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _clockStopwatch.stop();
    _voiceStateSub?.cancel();
    _voiceProgressSub?.cancel();
    _audioService.stop();
    _tabController.dispose();
    super.dispose();
  }

  void _toggleAudio() async {
    if (_isPlayingAudio) {
      await _audioService.pause();
    } else if (_isPausedAudio) {
      _clockStopwatch.start();
      _startClockTicker();
      await _audioService.resumeOrPlayStory(_info.fullAudioScript);
    } else {
      _seekOffset = Duration.zero;
      _elapsedDuration = Duration.zero;
      _ttsWordProgress = 0.0;
      _clockStopwatch
        ..reset()
        ..start();
      _startClockTicker();
      await _audioService.speakStory(_info.fullAudioScript);
    }
  }

  void _restartAudio() async {
    await _audioService.stop();
    if (!mounted) return;
    setState(() {
      _seekOffset = Duration.zero;
      _elapsedDuration = Duration.zero;
      _ttsWordProgress = 0.0;
      _isPausedAudio = false;
      _clockStopwatch
        ..reset()
        ..start();
    });
    _startClockTicker();
    await _audioService.speakStory(_info.fullAudioScript);
  }

  Future<void> _seekToFraction(double fraction) async {
    final clamped = fraction.clamp(0.0, 0.98);
    final newOffset = Duration(
      milliseconds: (_estimatedDuration.inMilliseconds * clamped).round(),
    );
    setState(() {
      _seekOffset = newOffset;
      _elapsedDuration = newOffset;
      _ttsWordProgress = clamped;
      _clockStopwatch.reset();
      if (_isPlayingAudio) {
        _clockStopwatch.start();
      }
    });
    if (_isPlayingAudio) {
      await _audioService.speakStoryFromProgress(_info.fullAudioScript, clamped);
    }
  }

  void _simulateScan() {
    setState(() {
      _isScanning = true;
      _markerDetected = false;
    });

    Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isScanning = false;
          _markerDetected = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EthioColors.cream,
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.account_balance_rounded, color: EthioColors.forest),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _info.name,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        bottom: TabBar(
          controller: _tabController,
          labelColor: EthioColors.forest,
          unselectedLabelColor: EthioColors.muted,
          indicatorColor: EthioColors.forest,
          indicatorWeight: 3,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.info_outline_rounded), text: 'Landmark Info'),
            Tab(icon: Icon(Icons.headphones_rounded), text: 'Audio Narration'),
            Tab(icon: Icon(Icons.view_in_ar_rounded), text: 'AR Experience'),
            Tab(icon: Icon(Icons.photo_library_outlined), text: 'Site Gallery'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHistoricalInfoTab(),
          _buildAudioGuideTab(),
          _buildArExperienceTab(),
          _buildHistoricalPhotosTab(),
        ],
      ),
    );
  }

  // 1. Real Landmark Information Tab
  Widget _buildHistoricalInfoTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_resolvedLandmark != null) ...[
            PlaceImage(landmark: _resolvedLandmark!, height: 190),
            const SizedBox(height: 16),
          ] else if (_info.heroImageUrl != null && _info.heroImageUrl!.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                _info.heroImageUrl!,
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Header Welcome Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2D5A3D), Color(0xFF1E3E2A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.location_on_rounded, color: Colors.amber, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _info.amharicName.isNotEmpty
                            ? '${_info.name} (${_info.amharicName})'
                            : _info.name,
                        style: const TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${_info.locationLabel} • ${_info.categoryLabel}',
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Colors.amberAccent),
                  icon: const Icon(Icons.headphones_rounded, size: 18),
                  label: const Text('Listen'),
                  onPressed: () => _tabController.animateTo(1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Key Facts Grid (Real Data)
          Row(
            children: [
              Expanded(
                child: _buildFactCard(
                  icon: Icons.history_edu_rounded,
                  label: 'Era / Type',
                  value: _info.eraLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildFactCard(
                  icon: Icons.confirmation_number_outlined,
                  label: 'Entry Fee',
                  value: _info.entranceFeeLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildFactCard(
                  icon: Icons.star_rounded,
                  label: 'Rating',
                  value: _info.ratingLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          _buildAllLandmarkDetailsCard(),
          const SizedBox(height: 20),

          const Text(
            'Highlights & Site Details',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: EthioColors.charcoal),
          ),
          const SizedBox(height: 12),

          ..._info.highlights.map((h) => _buildHighlightCard(h)),
        ],
      ),
    );
  }

  Widget _buildAllLandmarkDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: EthioColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.verified_outlined, size: 18, color: EthioColors.forest),
              SizedBox(width: 8),
              Text(
                'LANDMARK INFORMATION',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: EthioColors.forest,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Text(
            _info.description,
            style: const TextStyle(fontSize: 14, height: 1.55, color: EthioColors.charcoal),
          ),
          const Divider(height: 22),
          _buildMetaRow(Icons.location_city_rounded, 'Location', _info.locationLabel),
          _buildMetaRow(Icons.category_outlined, 'Category', _info.categoryLabel),
          _buildMetaRow(Icons.architecture_rounded, 'Style', _info.styleLabel),
          _buildMetaRow(Icons.workspace_premium_outlined, 'Significance', _info.significanceLabel),
          _buildMetaRow(Icons.confirmation_number_outlined, 'Entrance Fee', _info.entranceFeeLabel),
          _buildMetaRow(Icons.wb_sunny_outlined, 'Environment', _info.weatherSettingLabel),
          _buildMetaRow(Icons.my_location_rounded, 'GPS Coordinates', _info.coordinatesLabel),
          _buildMetaRow(Icons.shield_outlined, 'Preservation', _info.preservationNote),
          if (_info.culturalAttires.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Cultural Attire at Site:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _info.culturalAttires
                  .map((a) => Chip(
                        label: Text(a.name, style: const TextStyle(fontSize: 11)),
                        backgroundColor: EthioColors.cream,
                      ))
                  .toList(),
            ),
          ],
          if (_info.nativeAnimals.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Native Wildlife:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _info.nativeAnimals
                  .map((ani) => Chip(
                        label: Text('${ani.name} (${ani.species})', style: const TextStyle(fontSize: 11)),
                        backgroundColor: Colors.teal.shade50,
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetaRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: EthioColors.forest),
          const SizedBox(width: 8),
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: EthioColors.muted, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12.5, color: EthioColors.charcoal, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFactCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EthioColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: EthioColors.forest),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 11, color: EthioColors.muted)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: EthioColors.charcoal),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightCard(LandmarkHighlight h) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EthioColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: EthioColors.forestLight.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.place_rounded, color: EthioColors.forest, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        h.title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: EthioColors.sand,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          h.badge,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: EthioColors.charcoal),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(h.detail, style: const TextStyle(fontSize: 12, height: 1.4, color: EthioColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 2. Real-Clock Audio Guide Tab with Complete Landmark Details
  Widget _buildAudioGuideTab() {
    final totalDuration = _effectiveTotalDuration;
    final elapsedText = AudioNarrationService.formatClock(_elapsedDuration);
    final totalText = AudioNarrationService.formatClock(totalDuration);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Landmark Visual Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: EthioColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_resolvedLandmark != null) ...[
                      PlaceImage(landmark: _resolvedLandmark!, height: 160),
                      const SizedBox(height: 12),
                    ] else if (_info.heroImageUrl != null && _info.heroImageUrl!.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          _info.heroImageUrl!,
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [Color(0xFF3D7A52), Color(0xFF2D5A3D)],
                            ),
                          ),
                          child: const Icon(Icons.headphones_rounded, size: 24, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _info.name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: EthioColors.charcoal),
                              ),
                              if (_info.amharicName.isNotEmpty)
                                Text(
                                  _info.amharicName,
                                  style: const TextStyle(fontSize: 13, color: EthioColors.forest, fontWeight: FontWeight.w600),
                                ),
                              Text(
                                '${_info.locationLabel} • ${_info.categoryLabel}',
                                style: const TextStyle(fontSize: 12.5, color: EthioColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _chipBadge(Icons.star_rounded, _info.ratingLabel, Colors.amber.shade50, Colors.amber.shade900),
                        _chipBadge(Icons.confirmation_number_outlined, _info.entranceFeeLabel, Colors.teal.shade50, Colors.teal.shade900),
                        _chipBadge(Icons.history_edu_rounded, _info.eraLabel, EthioColors.cream, EthioColors.charcoal),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Real-Clock Audio Narration Player Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: EthioColors.divider),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'REAL-TIME AUDIO GUIDE',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: EthioColors.forest, letterSpacing: 0.8),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: _isPlayingAudio ? Colors.green.shade50 : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _isPlayingAudio
                                ? 'PLAYING'
                                : _isPausedAudio
                                    ? 'PAUSED'
                                    : 'READY',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _isPlayingAudio ? Colors.green.shade800 : Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Audio Waveform synced to playing state & real progress
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(24, (i) {
                        final height = _isPlayingAudio
                            ? (12.0 + ((i * 7 + _elapsedDuration.inSeconds * 5) % 28))
                            : 8.0;
                        return Container(
                          width: 4,
                          height: height,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: (i / 24) <= _sliderFraction ? EthioColors.forest : EthioColors.divider,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),

                    Slider(
                      value: _sliderFraction,
                      onChanged: _seekToFraction,
                      activeColor: EthioColors.forest,
                      inactiveColor: EthioColors.divider,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            elapsedText,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              fontFeatures: [FontFeature.tabularFigures()],
                              color: EthioColors.charcoal,
                            ),
                          ),
                          Text(
                            totalText,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                              color: EthioColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: EthioColors.forest,
                            side: const BorderSide(color: EthioColors.forest),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: _restartAudio,
                          icon: const Icon(Icons.replay_rounded, size: 20),
                          label: const Text('Restart', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: EthioColors.forest,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: _toggleAudio,
                          icon: Icon(_isPlayingAudio ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 24),
                          label: Text(
                            _isPlayingAudio
                                ? 'Pause'
                                : _isPausedAudio
                                    ? 'Resume'
                                    : 'Play Narration',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          tooltip: _audioService.isMuted ? 'Unmute' : 'Mute',
                          icon: Icon(
                            _audioService.isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                            color: _audioService.isMuted ? Colors.red : EthioColors.forest,
                          ),
                          onPressed: () {
                            setState(() {
                              _audioService.toggleMute();
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Transcript Read-Along Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: EthioColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.article_rounded, size: 16, color: EthioColors.forest),
                        SizedBox(width: 6),
                        Text(
                          'FULL AUDIO TRANSCRIPT',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: EthioColors.muted, letterSpacing: 0.8),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _info.fullAudioScript,
                      style: const TextStyle(fontSize: 13.5, height: 1.55, color: EthioColors.charcoal),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Complete Real Landmark Metadata Displayed on Audio Narration Page
              _buildAllLandmarkDetailsCard(),

              if (_info.highlights.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Key Site Highlights',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: EthioColors.charcoal),
                ),
                const SizedBox(height: 10),
                ..._info.highlights.map((h) => _buildHighlightCard(h)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _chipBadge(IconData icon, String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: fg),
          ),
        ],
      ),
    );
  }

  // 3. AR Experience & Marker Scanning Tab
  Widget _buildArExperienceTab() {
    final highlights = _info.highlights;
    final firstPin = highlights.isNotEmpty ? highlights.first : null;
    final secondPin = highlights.length > 1 ? highlights[1] : null;
    final selectedHighlight = highlights.isNotEmpty
        ? highlights[_selectedArTagIndex.clamp(0, highlights.length - 1)]
        : null;

    return Stack(
      children: [
        const Positioned.fill(
          child: ArCameraBackgroundView(),
        ),

        if (firstPin != null)
          Positioned(
            top: 72,
            left: 24,
            right: 90,
            child: _buildFloatingArPin(
              title: firstPin.title,
              distance: firstPin.distanceHint.isNotEmpty ? firstPin.distanceHint : _info.locationLabel,
              isSelected: _selectedArTagIndex == 0,
              onTap: () => setState(() => _selectedArTagIndex = 0),
            ),
          ),

        if (secondPin != null)
          Positioned(
            top: 164,
            left: 90,
            right: 24,
            child: _buildFloatingArPin(
              title: secondPin.title,
              distance: secondPin.distanceHint.isNotEmpty ? secondPin.distanceHint : _info.categoryLabel,
              isSelected: _selectedArTagIndex == 1,
              onTap: () => setState(() => _selectedArTagIndex = 1),
            ),
          ),

        Positioned(
          bottom: 24,
          left: 20,
          right: 20,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (selectedHighlight != null) ...[
                  Text(
                    selectedHighlight.title,
                    style: const TextStyle(color: Colors.amberAccent, fontSize: 13.5, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedHighlight.detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                ] else ...[
                  Row(
                    children: [
                      const Icon(Icons.view_in_ar_rounded, color: Colors.amber, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Exploring ${_info.name} in AR',
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        onPressed: _simulateScan,
                        icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                        label: Text(_isScanning ? 'Scanning Marker...' : 'Scan Marker'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: EthioColors.forest,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CulturalArCameraPage(initialLandmark: _resolvedLandmark),
                            ),
                          );
                        },
                        icon: const Icon(Icons.auto_awesome, size: 18),
                        label: const Text('AR Cultural Lens'),
                      ),
                    ),
                  ],
                ),
                if (_markerDetected) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.greenAccent),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.greenAccent, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Site Verified: "${_info.name}" (${_info.locationLabel})',
                            style: const TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFloatingArPin({
    required String title,
    required String distance,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? EthioColors.forest.withValues(alpha: 0.9) : Colors.black.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isSelected ? Colors.amber : Colors.white54, width: 1.5),
          boxShadow: const [
            BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.museum_rounded, color: Colors.amber, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    distance,
                    style: const TextStyle(color: Colors.amberAccent, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 4. Site Gallery Tab
  Widget _buildHistoricalPhotosTab() {
    if (_info.gallery.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.photo_library_outlined, size: 56, color: EthioColors.stone),
              const SizedBox(height: 12),
              Text(
                _info.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                'No gallery photos uploaded yet for ${_info.locationLabel}. Check Landmark Info & Audio Narration for full historical details.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: EthioColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: _info.gallery.length,
      separatorBuilder: (_, _) => const SizedBox(height: 20),
      itemBuilder: (context, idx) {
        final item = _info.gallery[idx];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: EthioColors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.network(
                item['url']!,
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 200,
                  color: EthioColors.sand,
                  child: const Center(child: Icon(Icons.account_balance_rounded, size: 48, color: EthioColors.stone)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: EthioColors.sand,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item['year']!,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: EthioColors.earth),
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.photo_camera_outlined, size: 18, color: EthioColors.muted),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item['caption']!,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: EthioColors.charcoal),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
