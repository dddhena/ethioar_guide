import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_context.dart';
import '../../models/landmark.dart';
import '../../models/review.dart';
import '../../models/service_provider.dart';
import '../../services/audio_narration_service.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/gemini_service.dart';
import '../../services/history_video_service.dart';
import '../../services/journey_preference_service.dart';
import '../../services/landmark_narration_builder.dart';
import '../../services/location_service.dart';
import '../../services/service_provider_service.dart';
import '../../services/storage_service.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/navigation/ar_camera_background_view.dart';
import '../../widgets/navigation/history_video_player.dart';
import '../../widgets/place_image.dart';
import '../../widgets/rating_review_section.dart';
import '../../widgets/smart_image.dart';
import '../../widgets/snackbar_helper.dart';
import '../ar/cultural_ar_camera_page.dart';
import '../ar/heritage_3d_explorer_page.dart';
import '../providers/provider_details_page.dart';
import 'route_preview_page.dart';

class ArAttractionExperiencePage extends StatefulWidget {
  final String attractionName;
  final Landmark? landmark;
  final int initialTabIndex;
  final bool? showArFeatures;

  const ArAttractionExperiencePage({
    super.key,
    required this.attractionName,
    this.landmark,
    this.initialTabIndex = 0,
    this.showArFeatures,
  });

  @override
  State<ArAttractionExperiencePage> createState() => _ArAttractionExperiencePageState();
}

class _ArAttractionExperiencePageState extends State<ArAttractionExperiencePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Services
  final AudioNarrationService _audioService = AudioNarrationService();
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();
  final GeminiService _geminiService = GeminiService();
  final ServiceProviderService _providerService = ServiceProviderService();
  final AuthService _auth = AuthService();

  // Audio playback & real clock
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

  // Resolved landmark & narration details
  Landmark? _resolvedLandmark;
  late LandmarkNarrationInfo _info;
  late String _galleryKey;

  // Real Scan Marker state
  bool _isScanningMarker = false;
  String? _markerScanResult;
  bool _markerRecognized = false;

  // Site Gallery upload state
  bool _uploadingPhoto = false;
  final List<Map<String, dynamic>> _optimisticGalleryPhotos = [];

  // Nearby Services state
  bool _loadingServices = true;
  List<ServiceProvider> _approvedProviders = [];
  List<NearbyServiceEntry> _nearbyServices = [];
  String _serviceFilter = 'all';
  double _nearbyRadiusKm = ServiceProviderService.defaultNearbyRadiusKm;

  int _selectedArTagIndex = 0;

  // Guided History Tour (chaptered narration synced with visuals)
  int _activeChapterIndex = -1;
  bool _tourPlaying = false;
  Timer? _tourAdvanceTimer;

  // AI-generated history video state
  bool _generatingHistoryVideo = false;
  File? _historyVideoFile;
  String? _historyVideoError;

  bool get _showArFeatures =>
      widget.showArFeatures ?? !JourneyPreferenceService.instance.isGuidedMode;

  int _resolveTabIndex(int logicalTab) {
    if (_showArFeatures) return logicalTab.clamp(0, 4);
    switch (logicalTab) {
      case 0:
      case 1:
      case 2:
        return 0; // Landmark Info (no Audio Narration or AR Experience in Human Guide mode)
      case 3:
        return 1; // Site Gallery
      case 4:
        return 2; // Nearby Services
      default:
        return 0;
    }
  }

  @override
  void initState() {
    super.initState();
    final safeTab = _resolveTabIndex(widget.initialTabIndex);
    _tabController = TabController(
      length: _showArFeatures ? 5 : 3,
      vsync: this,
      initialIndex: safeTab,
    );

    _resolvedLandmark = widget.landmark;
    _rebuildLandmarkInfo();
    _resolveRealLandmarkFromFirestore();
    _loadNearbyServices();
    _checkCachedHistoryVideo();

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
          // A chapter finished naturally → advance the guided history tour.
          if (_tourPlaying && _activeChapterIndex >= 0) {
            _scheduleTourAdvance();
          }
        }
      });
    });

    _voiceProgressSub = _audioService.progressStream.listen((progress) {
      if (!mounted) return;
      setState(() => _ttsWordProgress = progress);
    });
  }

  void _rebuildLandmarkInfo() {
    _info = LandmarkNarrationBuilder.build(widget.attractionName, _resolvedLandmark);
    _estimatedDuration = AudioNarrationService.estimateDuration(_info.fullAudioScript);
    _galleryKey = _firestoreService.resolveLandmarkGalleryKey(widget.attractionName, _resolvedLandmark);
  }

  LatLng _resolveLandmarkBaseLatLng() {
    if (_resolvedLandmark != null &&
        (_resolvedLandmark!.latitude != 0 || _resolvedLandmark!.longitude != 0)) {
      return LatLng(_resolvedLandmark!.latitude, _resolvedLandmark!.longitude);
    }
    final locLower = _info.locationLabel.toLowerCase();
    for (final c in LocationService.ethiopianCities) {
      if (locLower.contains(c.name.toLowerCase())) {
        return LatLng(c.latitude, c.longitude);
      }
    }
    return LocationService.currentLatLng;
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
        _loadNearbyServices();
      }
    } catch (_) {}
  }

  Future<void> _loadNearbyServices() async {
    if (mounted) setState(() => _loadingServices = true);
    try {
      final providers = await _providerService.fetchApprovedProviders();
      if (!mounted) return;
      _approvedProviders = providers;
      _recomputeNearbyServices();
    } catch (_) {
      if (mounted) setState(() => _loadingServices = false);
    }
  }

  void _recomputeNearbyServices() {
    final base = _resolveLandmarkBaseLatLng();
    final filtered = ServiceProviderService.filterNearbyProviders(
      providers: _approvedProviders,
      originLatitude: base.latitude,
      originLongitude: base.longitude,
      maxDistanceKm: _nearbyRadiusKm,
    );
    if (mounted) {
      setState(() {
        _nearbyServices = filtered;
        _loadingServices = false;
      });
    }
  }

  void _startClockTicker() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(_syncClockState);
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
    _tourAdvanceTimer?.cancel();
    _clockStopwatch.stop();
    _voiceStateSub?.cancel();
    _voiceProgressSub?.cancel();
    _audioService.stop();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _speakWithFeedback(Future<void> Function() action) async {
    await action();
    if (mounted && _audioService.lastError != null && _audioService.lastError!.isNotEmpty) {
      SnackbarHelper.show(context, _audioService.lastError!);
    }
  }

  void _cancelTour() {
    _tourAdvanceTimer?.cancel();
    _tourPlaying = false;
  }

  /// Builds chaptered history-tour segments: a visual (image) + narration script
  /// per chapter, derived from the resolved [LandmarkNarrationInfo].
  List<({String title, String badge, String script, String? imageUrl})>
      get _historyChapters {
    final chapters =
        <({String title, String badge, String script, String? imageUrl})>[];
    final hero = _info.heroImageUrl;
    String? imgAt(int i) {
      if (_info.gallery.isNotEmpty) {
        return _info.gallery[i % _info.gallery.length]['url'];
      }
      return hero;
    }

    // Admin-verified history takes priority — it is the correct information
    // the site admin wrote when uploading/editing the landmark.
    final adminHistory = _resolvedLandmark?.history.trim() ?? '';
    if (adminHistory.isNotEmpty) {
      chapters.add((
        title: context.l10n.exHistoryOf(_info.name),
        badge: context.l10n.exVerifiedAdmin,
        script: adminHistory.length > 3000
            ? '${adminHistory.substring(0, 3000)}…'
            : adminHistory,
        imageUrl: imgAt(0),
      ));
    }

    chapters.add((
      title: context.l10n.exWelcomeOverview,
      badge: '${_info.eraLabel} • ${_info.locationLabel}',
      script:
          'Welcome to ${_info.name}${_info.amharicName.isNotEmpty ? ', known locally as ${_info.amharicName},' : ','} '
          'located in ${_info.locationLabel}. ${_info.description} '
          'This is a ${_info.categoryLabel} destination, ${_info.eraLabel}, '
          'known for ${_info.significanceLabel}.',
      imageUrl: imgAt(0),
    ));

    final highlights = _info.highlights.take(6).toList();
    for (var i = 0; i < highlights.length; i++) {
      final h = highlights[i];
      chapters.add((
        title: h.title,
        badge: h.badge,
        script:
            'Now observing ${h.title}. ${h.detail} '
            'This is ${h.badge}.${h.distanceHint.isNotEmpty ? ' Located ${h.distanceHint}.' : ''}',
        imageUrl: imgAt(i + 1),
      ));
    }

    chapters.add((
      title: context.l10n.exPlanVisit,
      badge: context.l10n.exPracticalInfo,
      script:
          'Before you leave, here is what you need to know. '
          'Entry is ${_info.entranceFeeLabel}. ${_info.weatherSettingLabel}. '
          'Visitor rating is ${_info.ratingLabel}. '
          'Coordinates: ${_info.coordinatesLabel}. ${_info.preservationNote}',
      imageUrl: imgAt(highlights.length + 1),
    ));

    return chapters;
  }

  /// Plays one history-tour chapter. When [autoAdvance] is true, playback
  /// continues automatically into the next chapter until the tour ends.
  Future<void> _playChapter(int index, {bool autoAdvance = false}) async {
    final chapters = _historyChapters;
    if (index < 0 || index >= chapters.length) {
      _cancelTour();
      if (mounted) setState(() => _activeChapterIndex = -1);
      return;
    }
    _tourAdvanceTimer?.cancel();
    setState(() {
      _activeChapterIndex = index;
      _tourPlaying = autoAdvance;
      _isPlayingAudio = true;
      _isPausedAudio = false;
    });
    final ch = chapters[index];
    await _speakWithFeedback(() => _audioService.speakStory(ch.script));
  }

  /// Called when narration stops; if a tour is active, move to the next
  /// chapter after a short delay (cancels itself if playback restarted).
  void _scheduleTourAdvance() {
    _tourAdvanceTimer?.cancel();
    _tourAdvanceTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted || !_tourPlaying) return;
      if (_audioService.state == NarrationVoiceState.playing ||
          _audioService.state == NarrationVoiceState.paused) {
        return;
      }
      _playChapter(_activeChapterIndex + 1, autoAdvance: true);
    });
  }

  // -------------------------------------------------------------------------
  // AI-generated history video (Gemini Omni Flash)
  // -------------------------------------------------------------------------

  Future<void> _checkCachedHistoryVideo() async {
    if (kIsWeb) return;
    try {
      final key = _resolvedLandmark?.id.isNotEmpty == true
          ? _resolvedLandmark!.id
          : widget.attractionName;
      final file = await HistoryVideoService.peekCachedVideo(landmarkKey: key);
      if (mounted && file != null) {
        setState(() => _historyVideoFile = file);
      }
    } catch (_) {}
  }

  Future<void> _generateOrPlayHistoryVideo() async {
    if (kIsWeb) {
      SnackbarHelper.show(context, context.l10n.exAiWebUnsupported);
      return;
    }
    if (_generatingHistoryVideo) return;

    // Already generated → just play.
    if (_historyVideoFile != null) {
      _openHistoryVideo();
      return;
    }

    setState(() {
      _generatingHistoryVideo = true;
      _historyVideoError = null;
    });

    final result = await HistoryVideoService.generateHistoryVideo(
      attractionName: widget.attractionName,
      landmark: _resolvedLandmark,
      info: _info,
    );

    if (!mounted) return;
    setState(() {
      _generatingHistoryVideo = false;
      if (result.isSuccess) {
        _historyVideoFile = result.file;
        _historyVideoError = null;
      } else {
        _historyVideoError = result.error;
      }
    });

    if (result.isSuccess) {
      _openHistoryVideo();
    } else if (result.error != null) {
      SnackbarHelper.show(context, result.error!);
    }
  }

  void _openHistoryVideo() {
    final file = _historyVideoFile;
    if (file == null) return;
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => HistoryVideoPlayerPage(
          videoFile: file,
          title: _info.name,
        ),
      ),
    );
  }

  void _toggleAudio() async {
    _cancelTour();
    if (_isPlayingAudio) {
      await _audioService.pause();
    } else if (_isPausedAudio) {
      _clockStopwatch.start();
      _startClockTicker();
      await _speakWithFeedback(() => _audioService.resumeOrPlayStory(_info.fullAudioScript));
    } else {
      _seekOffset = Duration.zero;
      _elapsedDuration = Duration.zero;
      _ttsWordProgress = 0.0;
      _clockStopwatch
        ..reset()
        ..start();
      _startClockTicker();
      await _speakWithFeedback(() => _audioService.speakStory(_info.fullAudioScript));
    }
  }

  void _restartAudio() async {
    _cancelTour();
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
    await _speakWithFeedback(() => _audioService.speakStory(_info.fullAudioScript));
  }

  Future<void> _seekToFraction(double fraction) async {
    _cancelTour();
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
      await _speakWithFeedback(() => _audioService.speakStoryFromProgress(_info.fullAudioScript, clamped));
    }
  }

  Future<void> _runRealMarkerScan(ImageSource source) async {
    final file = await _storageService.pickImage(source: source);
    if (file == null || !mounted) return;

    setState(() {
      _isScanningMarker = true;
      _markerRecognized = false;
      _markerScanResult = null;
    });

    try {
      final bytes = await file.readAsBytes();
      final result = await _geminiService.describeImage(
        bytes: bytes,
        prompt:
            'The tourist is visiting ${_info.name} in ${_info.locationLabel}. '
            'Examine this photo of an attraction plaque, gate, inscription, QR/information board, or monument structure. '
            'In 3 concise sentences: 1) Identify the marker/feature and translate any visible Amharic/Ge\'ez/English sign text, '
            '2) Explain its historical connection to ${_info.name}, and 3) Share a helpful on-site detail.',
      );

      if (!mounted) return;
      setState(() {
        _isScanningMarker = false;
        _markerRecognized = true;
        _markerScanResult = result;
      });
    } catch (_) {
      if (!mounted) return;
      final firstHighlight = _info.highlights.isNotEmpty
          ? '${_info.highlights.first.title}: ${_info.highlights.first.detail}'
          : _info.description;
      setState(() {
        _isScanningMarker = false;
        _markerRecognized = true;
        _markerScanResult =
            'Photo captured at ${_info.name} (${_info.locationLabel}). Highlight matched: $firstHighlight';
      });
    }
  }

  void _promptMarkerScanSource() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                context.l10n.exScanMarker,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                context.l10n.exScanMarkerSub,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: EthioColors.muted),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: EthioColors.forest),
              title: Text(context.l10n.exScanCamera),
              onTap: () {
                Navigator.pop(ctx);
                _runRealMarkerScan(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: EthioColors.slate),
              title: Text(context.l10n.exChoosePhoto),
              onTap: () {
                Navigator.pop(ctx);
                _runRealMarkerScan(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _captureAndPostGalleryPhoto(ImageSource source) async {
    final user = _auth.currentUser;
    if (user == null) {
      SnackbarHelper.show(context, context.l10n.exLoginToPost);
      return;
    }

    XFile? file;
    try {
      file = await _storageService.pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 58,
      );
    } catch (_) {
      if (!mounted) return;
      if (source == ImageSource.camera) {
        SnackbarHelper.show(
          context,
          context.l10n.exCameraUnavailable,
        );
        try {
          file = await _storageService.pickImage(
            source: ImageSource.gallery,
            maxWidth: 720,
            maxHeight: 720,
            imageQuality: 58,
          );
        } catch (galleryErr) {
          if (mounted) {
            SnackbarHelper.show(context, context.l10n.exPickFailed('$galleryErr'));
          }
          return;
        }
      } else {
        SnackbarHelper.show(context, context.l10n.exGalleryAccess);
        return;
      }
    }
    if (file == null || !mounted) return;

    final previewBytes = await file.readAsBytes();
    if (!mounted) return;

    final captionCtrl = TextEditingController();
    final shouldPost = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.exPostPhotoTitle(_info.name)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  previewBytes,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: captionCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: context.l10n.exCaptionLabel,
                  hintText: context.l10n.exCaptionHint,
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.commonCancel),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: EthioColors.forest,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.cloud_upload_outlined, size: 18),
            label: Text(context.l10n.exPostPhoto),
          ),
        ],
      ),
    );

    final caption = captionCtrl.text.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) => captionCtrl.dispose());
    if (shouldPost != true || !mounted) return;

    final l10n = context.l10n;
    setState(() => _uploadingPhoto = true);
    try {
      final imageUrl = await _storageService.uploadLandmarkCommunityPhoto(
        _galleryKey,
        file,
        preloadedBytes: previewBytes,
      );
      final finalCaption = caption.isNotEmpty ? caption : l10n.exDefaultCaption(_info.name);
      final authorName = user.displayName ?? user.email?.split('@').first ?? l10n.rrTraveler;
      final altKey = _firestoreService.resolveLandmarkGalleryKey(widget.attractionName, null);
      final result = await _firestoreService.addLandmarkGalleryPhoto(
        landmarkKey: _galleryKey,
        altKey: altKey != _galleryKey ? altKey : null,
        imageUrl: imageUrl,
        caption: finalCaption,
        authorId: user.uid,
        authorName: authorName,
        landmarkName: _info.name,
      );
      if (mounted) {
        setState(() {
          _optimisticGalleryPhotos.insert(0, {
            'id': result.docId,
            'clientPhotoId': result.clientPhotoId,
            'imageUrl': imageUrl,
            'caption': finalCaption,
            'authorId': user.uid,
            'authorName': authorName,
            'landmarkName': _info.name,
            'clientCreatedMs': DateTime.now().millisecondsSinceEpoch,
          });
        });
        SnackbarHelper.show(
          context,
          result.savedToCloud
              ? l10n.exPhotoPosted(_info.name)
              : l10n.exPhotoSavedLocal(_info.name),
        );
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.show(context, l10n.exUploadFailed('$e'));
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _openGuideToService(ServiceProvider provider) {
    final base = _resolveLandmarkBaseLatLng();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoutePreviewPage(
          customStartLocation: base,
          customDestination: LatLng(provider.latitude, provider.longitude),
          destinationTitle: provider.businessName,
          contextMode: _showArFeatures
              ? JourneyContext.arDiscovery
              : JourneyContext.guidedJourney,
        ),
      ),
    );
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
          tabs: [
            Tab(icon: Icon(Icons.info_outline_rounded), text: context.l10n.exTabInfo),
            if (_showArFeatures) ...[
              Tab(icon: Icon(Icons.headphones_rounded), text: context.l10n.exTabAudio),
              Tab(icon: Icon(Icons.view_in_ar_rounded), text: context.l10n.exTabAr),
            ],
            Tab(icon: Icon(Icons.photo_library_outlined), text: context.l10n.exTabGallery),
            Tab(icon: Icon(Icons.storefront_outlined), text: context.l10n.exTabNearby),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHistoricalInfoTab(),
          if (_showArFeatures) ...[
            _buildAudioGuideTab(),
            _buildArExperienceTab(),
          ],
          _buildSiteGalleryTab(),
          _buildNearbyServicesTab(),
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
              child: SmartImage(
                url: _info.heroImageUrl!,
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 16),
          ],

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
                if (_showArFeatures)
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.amberAccent),
                    icon: const Icon(Icons.headphones_rounded, size: 18),
                    label: Text(context.l10n.exListen),
                    onPressed: () => _tabController.animateTo(_resolveTabIndex(1)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: _buildFactCard(
                  icon: Icons.history_edu_rounded,
                  label: context.l10n.exEraType,
                  value: _info.eraLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildFactCard(
                  icon: Icons.confirmation_number_outlined,
                  label: context.l10n.exEntryFee,
                  value: _info.entranceFeeLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildFactCard(
                  icon: Icons.star_rounded,
                  label: context.l10n.exRating,
                  value: _info.ratingLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Direct jump card to Nearby Services
          Card(
            color: Colors.teal.shade50,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.teal.shade200),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.teal.shade700,
                child: const Icon(Icons.directions_rounded, color: Colors.white),
              ),
              title: Text(
                context.l10n.exNearbyCount(_nearbyServices.length),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.teal.shade900),
              ),
              subtitle: Text(
                _showArFeatures
                    ? context.l10n.exNearbySubAr
                    : context.l10n.exNearbySubMap,
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _tabController.animateTo(_resolveTabIndex(4)),
            ),
          ),
          const SizedBox(height: 16),

          _buildAllLandmarkDetailsCard(),
          const SizedBox(height: 20),

          Text(
            context.l10n.exHighlights,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: EthioColors.charcoal),
          ),
          const SizedBox(height: 12),

          ..._info.highlights.map((h) => _buildHighlightCard(h)),
          const SizedBox(height: 20),
          RatingReviewSection(
            targetType: ReviewTargetType.landmark,
            targetId: _resolvedLandmark?.id ?? _galleryKey,
            targetName: _info.name,
            fallbackRating: _resolvedLandmark?.rating ?? 4.5,
            fallbackReviewCount: _resolvedLandmark?.reviewCount ?? 0,
          ),
          const SizedBox(height: 16),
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
          Row(
            children: [
              const Icon(Icons.verified_outlined, size: 18, color: EthioColors.forest),
              const SizedBox(width: 8),
              Text(
                context.l10n.exInfoHeader,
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
          _buildMetaRow(Icons.location_city_rounded, context.l10n.landmarkLocation, _info.locationLabel),
          _buildMetaRow(Icons.category_outlined, context.l10n.exMetaCategory, _info.categoryLabel),
          _buildMetaRow(Icons.architecture_rounded, context.l10n.exMetaStyle, _info.styleLabel),
          _buildMetaRow(Icons.workspace_premium_outlined, context.l10n.exMetaSignificance, _info.significanceLabel),
          _buildMetaRow(Icons.confirmation_number_outlined, context.l10n.exEntryFee, _info.entranceFeeLabel),
          _buildMetaRow(Icons.wb_sunny_outlined, context.l10n.exMetaEnvironment, _info.weatherSettingLabel),
          _buildMetaRow(Icons.my_location_rounded, context.l10n.exMetaGps, _info.coordinatesLabel),
          _buildMetaRow(Icons.shield_outlined, context.l10n.exMetaPreservation, _info.preservationNote),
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
                        child: SmartImage(
                          url: _info.heroImageUrl!,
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
                        Text(
                          context.l10n.exRealTimeAudio,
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
                                ? context.l10n.exPlaying
                                : _isPausedAudio
                                    ? context.l10n.exPaused
                                    : context.l10n.exReady,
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
                          label: Text(context.l10n.exRestart, style: const TextStyle(fontWeight: FontWeight.bold)),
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
                                ? context.l10n.exPause
                                : _isPausedAudio
                                    ? context.l10n.exResume
                                    : context.l10n.exPlayNarration,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          tooltip: _audioService.isMuted ? context.l10n.exUnmute : context.l10n.exMute,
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

              _buildHistoryTourSection(),
              const SizedBox(height: 16),

              _buildAiHistoryVideoCard(),
              const SizedBox(height: 16),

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
                    Row(
                      children: [
                        const Icon(Icons.article_rounded, size: 16, color: EthioColors.forest),
                        const SizedBox(width: 6),
                        Text(
                          context.l10n.exFullTranscript,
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

              _buildAllLandmarkDetailsCard(),

              if (_info.highlights.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  context.l10n.exKeyHighlights,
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

  /// Guided History Tour: chaptered narration where each chapter pairs a
  /// visual (site photo / gallery image) with its spoken history segment.
  Widget _buildHistoryTourSection() {
    final chapters = _historyChapters;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EthioColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_stories_rounded,
                  size: 16, color: EthioColors.forest),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.l10n.exGuidedTour,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: EthioColors.muted,
                      letterSpacing: 0.8),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: EthioColors.forest,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _playChapter(0, autoAdvance: true),
                icon: const Icon(Icons.play_circle_fill_rounded, size: 16),
                label: Text(context.l10n.exPlayAll,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.exChaptersHint,
            style: const TextStyle(fontSize: 11.5, color: EthioColors.muted),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 148,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: chapters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) =>
                  _buildChapterCard(chapters[i], i),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChapterCard(
      ({String title, String badge, String script, String? imageUrl}) ch, int index) {
    final isActive = _activeChapterIndex == index;
    return GestureDetector(
      onTap: () => _playChapter(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 150,
        decoration: BoxDecoration(
          color: isActive ? EthioColors.forest.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive ? EthioColors.forest : EthioColors.divider,
            width: isActive ? 1.6 : 1.0,
          ),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(13)),
              child: SizedBox(
                height: 74,
                width: double.infinity,
                child: (ch.imageUrl != null && ch.imageUrl!.isNotEmpty)
                    ? SmartImage(
                        url: ch.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _chapterPlaceholder(),
                      )
                    : _chapterPlaceholder(),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${index + 1}.',
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: EthioColors.forest),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            ch.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: isActive
                                  ? EthioColors.forest
                                  : EthioColors.charcoal,
                            ),
                          ),
                        ),
                        Icon(
                          isActive && _isPlayingAudio
                              ? Icons.graphic_eq_rounded
                              : Icons.play_arrow_rounded,
                          size: 15,
                          color: isActive
                              ? EthioColors.forest
                              : EthioColors.muted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ch.badge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 9.5, color: EthioColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// AI-generated cinematic history video card (Gemini Omni Flash).
  Widget _buildAiHistoryVideoCard() {
    final hasVideo = _historyVideoFile != null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B2A3A), Color(0xFF101820)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.4)),
      ),
      child: Column(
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
                child: const Icon(Icons.movie_creation_rounded,
                    color: Colors.amberAccent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.exAiVideo,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.amberAccent,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      context.l10n.exAiVideoSub,
                      style: TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_historyVideoError != null) ...[
            const SizedBox(height: 10),
            Text(
              _historyVideoError!,
              style: const TextStyle(fontSize: 11.5, color: Colors.orangeAccent),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: hasVideo
                    ? EthioColors.forest
                    : Colors.amberAccent,
                foregroundColor: hasVideo ? Colors.white : Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _generatingHistoryVideo
                  ? null
                  : _generateOrPlayHistoryVideo,
              icon: _generatingHistoryVideo
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.black54),
                    )
                  : Icon(hasVideo ? Icons.play_circle_fill_rounded : Icons.auto_awesome_rounded,
                      size: 20),
              label: Text(
                _generatingHistoryVideo
                    ? context.l10n.exAiVisualizing
                    : hasVideo
                        ? context.l10n.exWatchAiVideo
                        : context.l10n.exGenerateAiVideo,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chapterPlaceholder() {
    return Container(
      color: EthioColors.cream,
      child: const Center(
        child: Icon(Icons.account_balance_rounded,
            color: EthioColors.forest, size: 26),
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

  // 3. AR Experience & Real Marker/Plaque Recognition Tab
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
            top: 64,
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
            top: 150,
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
          bottom: 20,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_markerRecognized && _markerScanResult != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.6)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.verified, color: Colors.greenAccent, size: 16),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                context.l10n.exMarkerExplanation,
                                style: TextStyle(color: Colors.greenAccent, fontSize: 12.5, fontWeight: FontWeight.bold),
                              ),
                            ),
                            InkWell(
                              onTap: () => _speakWithFeedback(() => _audioService.speakStory(_markerScanResult!)),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.volume_up_rounded, color: Colors.amberAccent, size: 18),
                              ),
                            ),
                            InkWell(
                              onTap: () => setState(() => _markerRecognized = false),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.close, color: Colors.white60, size: 16),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _markerScanResult!,
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ] else if (selectedHighlight != null) ...[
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
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                        ),
                        onPressed: _isScanningMarker ? null : _promptMarkerScanSource,
                        icon: _isScanningMarker
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(color: Colors.amberAccent, strokeWidth: 2),
                              )
                            : const Icon(Icons.qr_code_scanner_rounded, size: 16),
                        label: Text(
                          _isScanningMarker ? context.l10n.exScan : context.l10n.exMarker,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.amberAccent,
                          side: const BorderSide(color: Colors.amberAccent),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                        ),
                        onPressed: () {
                          final base = _resolveLandmarkBaseLatLng();
                          final targetLandmark = _resolvedLandmark ??
                              Landmark(
                                id: _galleryKey,
                                name: _info.name,
                                description: _info.description,
                                latitude: base.latitude,
                                longitude: base.longitude,
                                city: _info.locationLabel,
                                imageUrl: _info.heroImageUrl ?? '',
                              );
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => Heritage3DExplorerPage(landmark: targetLandmark),
                            ),
                          );
                        },
                        icon: const Icon(Icons.view_in_ar_rounded, size: 16),
                        label: Text(context.l10n.exView3d, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: EthioColors.forest,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CulturalArCameraPage(initialLandmark: _resolvedLandmark),
                            ),
                          );
                        },
                        icon: const Icon(Icons.auto_awesome, size: 16),
                        label: Text(context.l10n.exArLens, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                ),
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

  // 4. Functional Site Gallery Tab (Take & Post Live Visitor Photos)
  Widget _buildSiteGalleryTab() {
    final uid = _auth.currentUser?.uid;

    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: EthioColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.camera_enhance_rounded, color: EthioColors.forest, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.l10n.exPostPhotoTo(_info.name),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n.exGalleryHint,
                style: const TextStyle(fontSize: 12, color: EthioColors.muted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EthioColors.forest,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: _uploadingPhoto
                          ? null
                          : () => _captureAndPostGalleryPhoto(ImageSource.camera),
                      icon: _uploadingPhoto
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.camera_alt_rounded, size: 18),
                      label: Text(_uploadingPhoto ? context.l10n.exUploading : context.l10n.exTakePostPhoto),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: EthioColors.forest,
                      side: const BorderSide(color: EthioColors.forest),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    onPressed: _uploadingPhoto
                        ? null
                        : () => _captureAndPostGalleryPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(context.l10n.exGallery),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _firestoreService.getLandmarkGalleryStream(
              _galleryKey,
              userId: uid,
              altKey: _firestoreService.resolveLandmarkGalleryKey(widget.attractionName, null),
            ),
            builder: (context, snapshot) {
              final streamPhotos = snapshot.data ?? [];
              final existingKeys = <String>{
                for (final p in streamPhotos) ...[
                  if ((p['id'] as String? ?? '').isNotEmpty) p['id'] as String,
                  if ((p['clientPhotoId'] as String? ?? '').isNotEmpty) p['clientPhotoId'] as String,
                ],
              };
              final mergedOptimistic = _optimisticGalleryPhotos
                  .where((p) {
                    final id = p['id'] as String? ?? '';
                    final cid = p['clientPhotoId'] as String? ?? '';
                    return !existingKeys.contains(id) && !existingKeys.contains(cid);
                  })
                  .toList();
              final communityPhotos = [...mergedOptimistic, ...streamPhotos];
              final curatedPhotos = _info.gallery;

              if (snapshot.connectionState == ConnectionState.waiting &&
                  communityPhotos.isEmpty &&
                  curatedPhotos.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError && communityPhotos.isEmpty && curatedPhotos.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_off_outlined, size: 48, color: Colors.orange.shade600),
                        const SizedBox(height: 10),
                        Text(
                          context.l10n.exGalleryLoadError('${snapshot.error}'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: EthioColors.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (communityPhotos.isEmpty && curatedPhotos.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.photo_camera_back_outlined, size: 56, color: EthioColors.stone),
                        const SizedBox(height: 12),
                        Text(
                          context.l10n.exFirstPhoto,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.l10n.exFirstPhotoHint(_info.name),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: EthioColors.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final combined = <Map<String, dynamic>>[
                ...communityPhotos.map((p) => {...p, '_isCommunity': true}),
                ...curatedPhotos.map((p) => {
                      'imageUrl': p['url'] ?? '',
                      'caption': p['caption'] ?? '',
                      'year': p['year'] ?? '',
                      'authorName': 'Official Landmark Archive',
                      '_isCommunity': false,
                    }),
              ];

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                itemCount: combined.length,
                separatorBuilder: (_, _) => const SizedBox(height: 16),
                itemBuilder: (context, idx) {
                  final item = combined[idx];
                  final isCommunity = item['_isCommunity'] == true;
                  final imageUrl = item['imageUrl'] as String? ?? '';
                  final caption = item['caption'] as String? ?? '';
                  final authorName = item['authorName'] as String? ?? context.l10n.rrTraveler;
                  final authorId = item['authorId'] as String? ?? '';
                  final photoId = item['id'] as String? ?? '';
                  final rawTs = item['createdAt'];
                  String dateLabel = item['year'] as String? ?? '';
                  if (rawTs is Timestamp) {
                    final dt = rawTs.toDate();
                    dateLabel = '${dt.day}/${dt.month}/${dt.year}';
                  } else if (isCommunity && dateLabel.isEmpty) {
                    dateLabel = context.l10n.exJustNow;
                  }

                  return GestureDetector(
                    onTap: () {
                      if (imageUrl.isEmpty) return;
                      showDialog(
                        context: context,
                        builder: (ctx) => Dialog(
                          backgroundColor: Colors.black,
                          insetPadding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InteractiveViewer(
                                child: _buildGalleryImageWidget(
                                  imageUrl,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              if (caption.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(caption, style: const TextStyle(color: Colors.white)),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: EthioColors.divider),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildGalleryImageWidget(
                            imageUrl,
                            height: 220,
                            fit: BoxFit.cover,
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isCommunity ? Colors.teal.shade50 : EthioColors.sand,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        isCommunity ? context.l10n.exVisitorPhoto(authorName) : dateLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: isCommunity ? Colors.teal.shade800 : EthioColors.earth,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (isCommunity && dateLabel.isNotEmpty)
                                      Text(
                                        dateLabel,
                                        style: const TextStyle(fontSize: 11, color: EthioColors.muted),
                                      ),
                                    const Spacer(),
                                    if (isCommunity && uid != null && uid == authorId && photoId.isNotEmpty)
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                        tooltip: context.l10n.exDeletePhoto,
                                        onPressed: () async {
                                          final cid = item['clientPhotoId'] as String?;
                                          await _firestoreService.deleteLandmarkGalleryPhoto(
                                            landmarkKey: _galleryKey,
                                            photoId: photoId,
                                            userId: uid,
                                            clientPhotoId: cid,
                                          );
                                          if (mounted) {
                                            setState(() {
                                              _optimisticGalleryPhotos.removeWhere(
                                                (p) =>
                                                    p['id'] == photoId ||
                                                    (cid != null && p['clientPhotoId'] == cid),
                                              );
                                            });
                                          }
                                        },
                                      ),
                                  ],
                                ),
                                if (caption.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    caption,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: EthioColors.charcoal),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildGalleryImageWidget(
    String imageUrl, {
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    final decodedBytes = StorageService.tryDecodeDataUri(imageUrl);
    final placeholder = Container(
      height: height ?? 200,
      color: EthioColors.sand,
      child: const Center(
        child: Icon(Icons.account_balance_rounded, size: 48, color: EthioColors.stone),
      ),
    );
    if (decodedBytes != null) {
      return Image.memory(
        decodedBytes,
        height: height,
        width: double.infinity,
        fit: fit,
        errorBuilder: (_, _, _) => placeholder,
      );
    }
    return Image.network(
      imageUrl,
      height: height,
      width: double.infinity,
      fit: fit,
      errorBuilder: (_, _, _) => placeholder,
    );
  }

  // 5. Nearby Services Tab with AR Route Guidance
  Widget _buildNearbyServicesTab() {
    final filtered = _serviceFilter == 'all'
        ? _nearbyServices
        : _nearbyServices
            .where((item) =>
                item.provider.businessType.toLowerCase() == _serviceFilter)
            .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _serviceFilterChip(context.l10n.exFilterAllNearby, 'all'),
                const SizedBox(width: 8),
                _serviceFilterChip(context.l10n.catHotels, 'hotel'),
                const SizedBox(width: 8),
                _serviceFilterChip(context.l10n.exFilterDining, 'restaurant'),
                const SizedBox(width: 8),
                _serviceFilterChip(context.l10n.exFilterTransport, 'transport'),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              const Icon(Icons.radar_rounded, size: 16, color: EthioColors.forest),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.l10n.exServicesWithin(filtered.length, _nearbyRadiusKm.toInt(), _info.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: EthioColors.muted, fontWeight: FontWeight.w600),
                ),
              ),
              for (final r in const [15.0, 30.0, 50.0]) ...[
                const SizedBox(width: 4),
                ChoiceChip(
                  label: Text('${r.toInt()}km', style: const TextStyle(fontSize: 11)),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  selected: _nearbyRadiusKm == r,
                  onSelected: (_) {
                    _nearbyRadiusKm = r;
                    _recomputeNearbyServices();
                  },
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: _loadingServices
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.location_off_outlined, size: 42, color: Colors.grey.shade400),
                            const SizedBox(height: 10),
                            Text(
                              _serviceFilter == 'all'
                                  ? context.l10n.exNoServices(_nearbyRadiusKm.toInt(), _info.name)
                                  : context.l10n.exNoFilterServices(_serviceFilterLabel(context.l10n, _serviceFilter), _nearbyRadiusKm.toInt(), _info.name),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: EthioColors.muted, fontSize: 13.5),
                            ),
                            if (_nearbyRadiusKm < 50.0) ...[
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () {
                                  _nearbyRadiusKm = 50.0;
                                  _recomputeNearbyServices();
                                },
                                icon: const Icon(Icons.zoom_out_map_rounded, size: 17),
                                label: Text(context.l10n.exExpand50),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) {
                        final item = filtered[idx];
                        final p = item.provider;
                        final distKm = item.distanceKm;
                        final distText = distKm < 1.0
                            ? context.l10n.exMetersFrom((distKm * 1000).round())
                            : context.l10n.exKmFrom(distKm.toStringAsFixed(1));

                        return Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 22,
                                      backgroundColor: Colors.teal.shade50,
                                      child: Text(p.typeIcon, style: const TextStyle(fontSize: 22)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.businessName,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                          ),
                                          Text(
                                            '${p.typeDisplayName} • ${p.city}',
                                            style: const TextStyle(fontSize: 12, color: EthioColors.muted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${p.rating.toStringAsFixed(1)} ★',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.amber.shade900),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Icon(Icons.near_me_outlined, size: 15, color: EthioColors.forest),
                                    const SizedBox(width: 4),
                                    Text(
                                      distText,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: EthioColors.forest,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      '• ${p.openingHours}',
                                      style: const TextStyle(fontSize: 12, color: EthioColors.muted),
                                    ),
                                  ],
                                ),
                                if (p.description.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    p.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5, color: EthioColors.charcoal),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: EthioColors.forest,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        onPressed: () => _openGuideToService(p),
                                        icon: const Icon(Icons.directions_walk_rounded, size: 18),
                                        label: Text(context.l10n.exGuideMeThere, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.teal.shade800,
                                        side: BorderSide(color: Colors.teal.shade400),
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => ProviderDetailsPage(provider: p),
                                          ),
                                        );
                                      },
                                      child: Text(context.l10n.exViewBook, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  String _serviceFilterLabel(AppLocalizations l10n, String filter) {
    switch (filter) {
      case 'hotel':
        return l10n.catHotels;
      case 'restaurant':
        return l10n.exFilterDining;
      case 'transport':
        return l10n.exFilterTransport;
      default:
        return filter;
    }
  }

  Widget _serviceFilterChip(String label, String key) {
    final selected = _serviceFilter == key;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) => setState(() => _serviceFilter = key),
    );
  }
}
