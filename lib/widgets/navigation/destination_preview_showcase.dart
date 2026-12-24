import 'dart:async';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../models/heritage_3d_landmark.dart';
import '../../models/landmark.dart';
import '../../pages/ar/ar_destination_preview_page.dart';
import '../../pages/ar/cultural_ar_camera_page.dart';
import '../../pages/ar/heritage_3d_explorer_page.dart';
import '../../pages/landmark_detail_page.dart';
import '../../services/audio_narration_service.dart';
import '../../services/firestore_service.dart';
import '../../services/landmark_narration_builder.dart';
import '../../theme/ethio_theme.dart';
import '../../utils/destination_video_utils.dart';
import '../../utils/kiri_3d_model_utils.dart';
import '../ar/kiri_3d_viewer.dart';
import '../explore_categories.dart';
import '../smart_image.dart';
import 'destination_video_player.dart';
import 'history_video_player.dart';
import 'history_slideshow_player.dart';
import '../../services/history_slideshow_service.dart';
import '../../services/history_video_service.dart';

enum DestinationMediaTab {
  photos,
  video,
  view3d,
  arPreview,
  historyVideo,
}

class _GalleryPhotoItem {
  final String url;
  final String caption;
  final bool isCommunity;

  const _GalleryPhotoItem({
    required this.url,
    required this.caption,
    this.isCommunity = false,
  });
}

/// Google-Maps-style rich media & AR destination preview panel.
/// Shows swipeable Photos (curated + community Site Gallery), Video player,
/// inline KIRI Engine 3D viewer, and Pre-Arrival AR Hologram experience.
class DestinationPreviewShowcase extends StatefulWidget {
  final Landmark? landmark;
  final String destinationTitle;
  final String routeSummary;
  final bool isMoodful;
  final bool showArActions;

  const DestinationPreviewShowcase({
    super.key,
    required this.landmark,
    required this.destinationTitle,
    this.routeSummary = '',
    this.isMoodful = true,
    this.showArActions = true,
  });

  @override
  State<DestinationPreviewShowcase> createState() =>
      _DestinationPreviewShowcaseState();
}

class _DestinationPreviewShowcaseState
    extends State<DestinationPreviewShowcase> {
  final AudioNarrationService _audioService = AudioNarrationService();
  final PageController _photoPageController = PageController();

  DestinationMediaTab _activeTab = DestinationMediaTab.photos;
  int _currentPhotoIdx = 0;
  bool _isSpeaking = false;
  StreamSubscription<NarrationVoiceState>? _audioSub;
  Stream<List<Map<String, dynamic>>>? _communityGalleryStream;

  late LandmarkNarrationInfo _info;
  late String _resolved3dUrl;
  late String _resolvedVideoUrl;
  Heritage3DLandmark? _matched3dProfile;

  File? _historyVideoFile;
  bool _generatingHistoryVideo = false;
  String? _historyVideoError;

  List<HistorySlide>? _historySlides;
  bool _generatingSlides = false;
  String? _slidesError;
  int _slidesDone = 0;
  int _slidesTotal = 0;

  @override
  void initState() {
    super.initState();
    _syncDestinationData();
    _audioSub = _audioService.stateStream.listen((state) {
      if (mounted) {
        setState(() => _isSpeaking = state == NarrationVoiceState.playing);
      }
    });
  }

  @override
  void didUpdateWidget(covariant DestinationPreviewShowcase oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.landmark?.id != widget.landmark?.id ||
        oldWidget.destinationTitle != widget.destinationTitle) {
      _syncDestinationData();
    }
  }

  void _syncDestinationData() {
    final lm = widget.landmark;
    final name = lm?.name ?? widget.destinationTitle;
    _info = LandmarkNarrationBuilder.build(name, lm);
    _matched3dProfile = LandmarkNarrationBuilder.matchHeritageProfile(name, lm);

    final direct3d = Kiri3DModelUtils.resolveRealModelUrl(lm?.site3dModelUrl ?? '');
    _resolved3dUrl = direct3d.isNotEmpty
        ? direct3d
        : Kiri3DModelUtils.resolveRealModelUrl(_matched3dProfile?.glbModelUrl ?? '');

    _resolvedVideoUrl = DestinationVideoUtils.extractUrlFromInput(lm?.videoUrl ?? '');

    if (Firebase.apps.isNotEmpty) {
      final fs = FirestoreService();
      final galleryKey = fs.resolveLandmarkGalleryKey(name, lm);
      _communityGalleryStream = fs.getLandmarkGalleryStream(galleryKey);
    } else {
      _communityGalleryStream = Stream<List<Map<String, dynamic>>>.value(const []);
    }
    _currentPhotoIdx = 0;
    _historyVideoFile = null;
    _historyVideoError = null;
    _historySlides = null;
    _slidesError = null;
    _checkCachedHistoryVideo();
    _checkCachedSlides();
  }

  Future<void> _checkCachedSlides() async {
    if (kIsWeb) return;
    try {
      final slides = await HistorySlideshowService.peekCachedSlides(
        landmarkKey: _historyVideoCacheKey,
        landmark: widget.landmark,
        info: _info,
      );
      if (mounted && slides != null) {
        setState(() => _historySlides = slides);
      }
    } catch (_) {}
  }

  Future<void> _generateOrPlaySlides() async {
    if (kIsWeb) {
      setState(() => _slidesError =
          'AI history slideshows require the Android/iOS app (not supported on web).');
      return;
    }
    if (_generatingSlides) return;
    if (_historySlides != null) {
      _openSlideshow();
      return;
    }

    setState(() {
      _generatingSlides = true;
      _slidesError = null;
      _slidesDone = 0;
      _slidesTotal = 0;
    });

    try {
      final slides = await HistorySlideshowService.ensureSlides(
        landmarkKey: _historyVideoCacheKey,
        landmark: widget.landmark,
        info: _info,
        onProgress: (done, total) {
          if (mounted) {
            setState(() {
              _slidesDone = done;
              _slidesTotal = total;
            });
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _generatingSlides = false;
        _historySlides = slides;
      });
      _openSlideshow();
    } catch (e) {
      if (mounted) {
        setState(() {
          _generatingSlides = false;
          _slidesError = 'Could not build the history slideshow: $e';
        });
      }
    }
  }

  void _openSlideshow() {
    final slides = _historySlides;
    if (slides == null || slides.isEmpty) return;
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => HistorySlideshowPlayerPage(
          slides: slides,
          title: _info.name,
        ),
      ),
    );
  }

  String get _historyVideoCacheKey =>
      widget.landmark != null && widget.landmark!.id.isNotEmpty
          ? widget.landmark!.id
          : _info.name;

  Future<void> _checkCachedHistoryVideo() async {
    if (kIsWeb) return;
    try {
      final file = await HistoryVideoService.peekCachedVideo(
        landmarkKey: _historyVideoCacheKey,
      );
      if (mounted && file != null) {
        setState(() => _historyVideoFile = file);
      }
    } catch (_) {}
  }

  Future<void> _generateOrPlayHistoryVideo() async {
    if (kIsWeb) {
      setState(() => _historyVideoError =
          'AI history videos require the Android/iOS app (not supported on web).');
      return;
    }
    if (_generatingHistoryVideo) return;
    if (_historyVideoFile != null) {
      _openHistoryVideo();
      return;
    }

    setState(() {
      _generatingHistoryVideo = true;
      _historyVideoError = null;
    });

    final result = await HistoryVideoService.generateHistoryVideo(
      attractionName: _info.name,
      landmark: widget.landmark,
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

  @override
  void dispose() {
    _audioSub?.cancel();
    _audioService.stop();
    _photoPageController.dispose();
    super.dispose();
  }

  Landmark _effectiveLandmark() {
    if (widget.landmark != null) return widget.landmark!;
    return Landmark(
      id: _info.name.toLowerCase().replaceAll(' ', '_'),
      name: _info.name,
      description: _info.description,
      latitude: 0,
      longitude: 0,
      city: _info.locationLabel,
      category: _info.categoryLabel.toLowerCase(),
      imageUrl: _info.heroImageUrl ?? '',
      site3dModelUrl: _resolved3dUrl,
      videoUrl: _resolvedVideoUrl,
    );
  }

  List<_GalleryPhotoItem> _mergePhotos(List<Map<String, dynamic>> communityDocs) {
    final seen = <String>{};
    final items = <_GalleryPhotoItem>[];
    final lm = widget.landmark;

    void addIfNew(String url, String caption, {bool isCommunity = false}) {
      final clean = url.trim();
      if (clean.isEmpty || seen.contains(clean)) return;
      seen.add(clean);
      items.add(_GalleryPhotoItem(
        url: clean,
        caption: caption,
        isCommunity: isCommunity,
      ));
    }

    if (lm != null && lm.imageUrl.trim().isNotEmpty) {
      addIfNew(lm.imageUrl, lm.name);
    }
    if (lm != null) {
      for (int i = 0; i < lm.galleryUrls.length; i++) {
        addIfNew(lm.galleryUrls[i], '${lm.name} • View ${i + 2}');
      }
    }
    for (final g in _info.gallery) {
      addIfNew(g['url'] ?? '', g['caption'] ?? _info.name);
    }
    for (final doc in communityDocs) {
      final url = (doc['imageUrl'] ?? doc['url'] ?? '').toString();
      final caption = (doc['caption'] ?? doc['authorName'] ?? 'Community Photo')
          .toString();
      addIfNew(url, caption, isCommunity: true);
    }
    return items;
  }

  void _openLightbox(List<_GalleryPhotoItem> photos, int initialIndex) {
    if (photos.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        int active = initialIndex;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Dialog.fullscreen(
              backgroundColor: Colors.black,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: PageController(initialPage: initialIndex),
                    itemCount: photos.length,
                    onPageChanged: (i) => setModalState(() => active = i),
                    itemBuilder: (_, idx) => InteractiveViewer(
                      child: Center(
                        child: SmartImage(
                          url: photos[idx].url,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.broken_image_outlined,
                            color: Colors.white54,
                            size: 56,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 12,
                    left: 16,
                    right: 16,
                    child: Row(
                      children: [
                        IconButton(
                          style: IconButton.styleFrom(backgroundColor: Colors.black54),
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            photos[active].caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '${active + 1}/${photos.length}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleNarration() async {
    if (_isSpeaking) {
      await _audioService.stop();
    } else {
      await _audioService.speakStory(_info.fullAudioScript);
    }
  }

  void _openArDestinationPreview({
    ArHologramLayer initialLayer = ArHologramLayer.photoPortal,
  }) {
    final lm = _effectiveLandmark();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ArDestinationPreviewPage(
          landmark: lm,
          initialLayer: initialLayer,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mood = widget.isMoodful;
    final lm = widget.landmark;
    final has3d = _resolved3dUrl.isNotEmpty;
    final videoType = DestinationVideoUtils.classifySource(_resolvedVideoUrl);
    final hasVideo = videoType != DestinationVideoSourceType.none &&
        videoType != DestinationVideoSourceType.invalid;

    final titleColor = mood ? Colors.white : EthioColors.charcoal;
    final subColor = mood ? Colors.white70 : EthioColors.muted;
    final cardBg = mood
        ? const Color(0xFF121B25).withValues(alpha: 0.9)
        : const Color(0xFFFBF8F2);
    final borderColor = mood
        ? Colors.white.withValues(alpha: 0.12)
        : EthioColors.divider;

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _communityGalleryStream,
      builder: (context, snapshot) {
        final photos = _mergePhotos(snapshot.data ?? const []);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Google Maps-style Place Header Card
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: mood
                          ? [EthioColors.forestLight, EthioColors.slate]
                          : [EthioColors.forest, EthioColors.forestLight],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: EthioColors.forest.withValues(alpha: 0.28),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      ExploreCategories.emojiForCategory(
                        lm?.category ?? _info.categoryLabel,
                      ),
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _info.name,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (lm != null) ...[
                            Icon(Icons.star_rounded,
                                size: 15,
                                color: mood ? Colors.amberAccent : Colors.amber.shade700),
                            Text(
                              '${lm.rating.toStringAsFixed(1)} (${lm.reviewCount})',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: titleColor,
                              ),
                            ),
                            Text('•', style: TextStyle(color: subColor)),
                          ],
                          Text(
                            _info.categoryLabel,
                            style: TextStyle(fontSize: 12, color: subColor),
                          ),
                          if (_info.locationLabel.isNotEmpty) ...[
                            Text('•', style: TextStyle(color: subColor)),
                            Text(
                              _info.locationLabel,
                              style: TextStyle(
                                fontSize: 12,
                                color: mood ? Colors.cyanAccent : EthioColors.forest,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (widget.routeSummary.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.directions_rounded,
                              size: 14,
                              color: mood ? Colors.greenAccent : EthioColors.forest,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                widget.routeSummary,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: mood ? Colors.greenAccent : EthioColors.forest,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 2. Quick Info Pills (Entrance Fee, Setting, Audio, AR Portal)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _infoBadge(
                    icon: Icons.confirmation_number_outlined,
                    label: _info.entranceFeeLabel,
                    color: mood ? Colors.amberAccent : EthioColors.earth,
                    mood: mood,
                  ),
                  const SizedBox(width: 8),
                  if (widget.showArActions) ...[
                    _actionPill(
                      icon: _isSpeaking
                          ? Icons.stop_circle_rounded
                          : Icons.headphones_rounded,
                      label: _isSpeaking ? 'Stop Story' : 'Audio Story',
                      accent: mood ? Colors.greenAccent : EthioColors.forest,
                      mood: mood,
                      onTap: _toggleNarration,
                    ),
                    const SizedBox(width: 8),
                    _actionPill(
                      icon: Icons.view_in_ar_rounded,
                      label: 'AR Preview',
                      accent: mood ? Colors.cyanAccent : EthioColors.slate,
                      mood: mood,
                      onTap: () => _openArDestinationPreview(),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (lm != null)
                    _actionPill(
                      icon: Icons.info_outline_rounded,
                      label: 'Full Info',
                      accent: mood ? Colors.white70 : EthioColors.charcoal,
                      mood: mood,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LandmarkDetailPage(landmark: lm),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 3. Google Maps-style Media Mode Switcher (Photos, Video, 3D, AR)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: mood
                    ? Colors.white.withValues(alpha: 0.06)
                    : EthioColors.sand,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  _mediaTab(
                    tab: DestinationMediaTab.photos,
                    icon: Icons.photo_library_rounded,
                    label: 'Photos (${photos.length})',
                    mood: mood,
                  ),
                  _mediaTab(
                    tab: DestinationMediaTab.video,
                    icon: Icons.play_circle_fill_rounded,
                    label: hasVideo ? 'Video' : 'Video',
                    hasDot: hasVideo,
                    mood: mood,
                  ),
                  _mediaTab(
                    tab: DestinationMediaTab.view3d,
                    icon: Icons.threed_rotation_rounded,
                    label: '3D View',
                    hasDot: has3d,
                    mood: mood,
                  ),
                  if (widget.showArActions)
                    _mediaTab(
                      tab: DestinationMediaTab.arPreview,
                      icon: Icons.view_in_ar_rounded,
                      label: 'AR Mode',
                      hasDot: true,
                      mood: mood,
                    ),
                  if (!kIsWeb)
                    _mediaTab(
                      tab: DestinationMediaTab.historyVideo,
                      icon: Icons.movie_creation_rounded,
                      label: 'AI History',
                      hasDot: _historyVideoFile != null,
                      mood: mood,
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 4. Interactive Media Stage
            Container(
              height: 215,
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(
                    color: mood
                        ? Colors.black.withValues(alpha: 0.35)
                        : EthioColors.cardShadow,
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: _buildMediaStage(
                photos: photos,
                hasVideo: hasVideo,
                has3d: has3d,
                mood: mood,
              ),
            ),

            const SizedBox(height: 12),

            // 5. Short Atmospheric Description
            Text(
              _info.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: mood ? Colors.white.withValues(alpha: 0.82) : EthioColors.charcoal,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMediaStage({
    required List<_GalleryPhotoItem> photos,
    required bool hasVideo,
    required bool has3d,
    required bool mood,
  }) {
    switch (_activeTab) {
      case DestinationMediaTab.photos:
        return _buildPhotosStage(photos, mood: mood);
      case DestinationMediaTab.video:
        return _buildVideoStage(hasVideo: hasVideo, mood: mood);
      case DestinationMediaTab.view3d:
        return _build3dStage(has3d: has3d, mood: mood);
      case DestinationMediaTab.arPreview:
        return _buildArStage(photos: photos, has3d: has3d, hasVideo: hasVideo, mood: mood);
      case DestinationMediaTab.historyVideo:
        return _buildHistoryVideoStage(mood: mood);
    }
  }

  Widget _buildHistoryVideoStage({required bool mood}) {
    final hasSlides = _historySlides != null;
    final hasVideo = _historyVideoFile != null;
    final busy = _generatingSlides || _generatingHistoryVideo;
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B2A3A), Color(0xFF101820)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                hasSlides || hasVideo
                    ? Icons.play_circle_fill_rounded
                    : Icons.auto_awesome_rounded,
                color: Colors.amberAccent,
                size: 30,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  hasSlides || hasVideo
                      ? 'AI History Ready'
                      : 'Watch This Place\'s History',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'A free AI-illustrated history of ${_info.name} — generated images '
            'narrated chapter by chapter. Watch it before you go.',
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.35),
          ),
          if (_slidesError != null || _historyVideoError != null) ...[
            const SizedBox(height: 8),
            Text(
              _slidesError ?? _historyVideoError!,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.orangeAccent, fontSize: 11),
            ),
          ],
          const SizedBox(height: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: hasSlides || hasVideo
                  ? EthioColors.forest
                  : Colors.amberAccent,
              foregroundColor: hasSlides || hasVideo ? Colors.white : Colors.black,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: busy ? null : _generateOrPlaySlides,
            icon: _generatingSlides
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black54,
                    ),
                  )
                : Icon(
                    hasSlides || hasVideo
                        ? Icons.play_arrow_rounded
                        : Icons.auto_awesome_rounded,
                    size: 18,
                  ),
            label: Text(
              _generatingSlides
                  ? 'Generating slides… ${_slidesTotal > 0 ? '$_slidesDone/$_slidesTotal' : ''}'
                  : hasSlides || hasVideo
                      ? 'Watch AI History'
                      : 'Generate AI History (Free)',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          if (!busy && !hasSlides) ...[
            const SizedBox(height: 6),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Colors.white54,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: _generateOrPlayHistoryVideo,
              child: const Text(
                'Or try cinematic AI video (Gemini, paid API)',
                style: TextStyle(fontSize: 11),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhotosStage(List<_GalleryPhotoItem> photos, {required bool mood}) {
    if (photos.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: mood
                ? [const Color(0xFF123029), const Color(0xFF0E1B28)]
                : [EthioColors.forest, EthioColors.slate],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ExploreCategories.emojiForCategory(
                  widget.landmark?.category ?? _info.categoryLabel,
                ),
                style: const TextStyle(fontSize: 42),
              ),
              const SizedBox(height: 8),
              Text(
                _info.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'No photos uploaded yet — preview in AR or 3D',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    final safeIdx = _currentPhotoIdx.clamp(0, photos.length - 1);
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _photoPageController,
          itemCount: photos.length,
          onPageChanged: (i) => setState(() => _currentPhotoIdx = i),
          itemBuilder: (context, idx) {
            final item = photos[idx];
            return GestureDetector(
              onTap: () => _openLightbox(photos, idx),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SmartImage(
                    url: item.url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: const Color(0xFF16202B),
                      child: const Icon(
                        Icons.image_not_supported_outlined,
                        color: Colors.white54,
                        size: 40,
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.10),
                          Colors.black.withValues(alpha: 0.68),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Row(
                      children: [
                        if (item.isCommunity)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: EthioColors.forestLight.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Tourist Photo',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        Expanded(
                          child: Text(
                            item.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${safeIdx + 1}/${photos.length}',
                            style: const TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        if (photos.length > 1)
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swipe_rounded, color: Colors.white70, size: 13),
                  SizedBox(width: 4),
                  Text(
                    'Swipe • Tap to zoom',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVideoStage({required bool hasVideo, required bool mood}) {
    if (hasVideo) {
      return Stack(
        fit: StackFit.expand,
        children: [
          DestinationVideoPlayer(
            videoUrl: _resolvedVideoUrl,
            title: _info.name,
            posterImageUrl: widget.landmark?.imageUrl ?? '',
            isMoodful: mood,
          ),
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white24),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.videocam_rounded, color: Colors.greenAccent, size: 14),
                  SizedBox(width: 5),
                  Text(
                    'Place Video Preview',
                    style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: mood
              ? [const Color(0xFF171E2C), const Color(0xFF102421)]
              : [const Color(0xFF1F2B38), const Color(0xFF144D3B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.ondemand_video_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'No Walkthrough Video Attached Yet',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Admins can add a YouTube or MP4 video URL. Meanwhile, experience this place in AR or listen to the audio story.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 11.5),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: EthioColors.forestLight,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: _toggleNarration,
                icon: Icon(_isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded, size: 16),
                label: Text(_isSpeaking ? 'Stop Story' : 'Audio Story', style: const TextStyle(fontSize: 12)),
              ),
              if (widget.showArActions) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.cyanAccent,
                    side: const BorderSide(color: Colors.cyanAccent),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => _openArDestinationPreview(),
                  icon: const Icon(Icons.view_in_ar_rounded, size: 16),
                  label: const Text('AR Portal', style: TextStyle(fontSize: 12)),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _build3dStage({required bool has3d, required bool mood}) {
    if (has3d) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Kiri3dViewer(
            modelUrl: _resolved3dUrl,
            title: _info.name,
            subtitle: _info.locationLabel,
          ),
          Positioned(
            bottom: 10,
            right: 10,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.78),
                foregroundColor: Colors.amberAccent,
                side: BorderSide(color: Colors.amberAccent.withValues(alpha: 0.5)),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Heritage3DExplorerPage(
                      landmark: _effectiveLandmark(),
                      initialLandmark: _matched3dProfile,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.open_in_full_rounded, size: 15),
              label: const Text('Full 3D View', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: mood
              ? [const Color(0xFF141B29), const Color(0xFF1F2A3A)]
              : [const Color(0xFF233042), const Color(0xFF144D3B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.view_in_ar_rounded, color: Colors.amberAccent, size: 38),
          const SizedBox(height: 10),
          const Text(
            'KIRI Engine 3D Scan Not Configured',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 4),
          const Text(
            'Attach a KIRI Engine 3D link or .glb model to inspect this destination in 3D before arriving.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 11.5),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: EthioColors.terracotta,
              foregroundColor: Colors.white,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => Heritage3DExplorerPage(
                    landmark: _effectiveLandmark(),
                    initialLandmark: _matched3dProfile,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.threed_rotation_rounded, size: 16),
            label: const Text('Open 3D Explorer', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildArStage({
    required List<_GalleryPhotoItem> photos,
    required bool has3d,
    required bool hasVideo,
    required bool mood,
  }) {
    final bgPhoto = photos.isNotEmpty ? photos.first.url : '';
    final lm = _effectiveLandmark();

    return Stack(
      fit: StackFit.expand,
      children: [
        if (bgPhoto.isNotEmpty)
          Opacity(
            opacity: 0.42,
            child: SmartImage(
              url: bgPhoto,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF0A141C).withValues(alpha: 0.85),
                EthioColors.forest.withValues(alpha: 0.78),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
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
                      color: Colors.greenAccent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.5)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome, color: Colors.greenAccent, size: 13),
                        SizedBox(width: 4),
                        Text(
                          'PRE-ARRIVAL AR EXPERIENCE',
                          style: TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Step inside ${_info.name} with AR before you arrive',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Project a live AR portal over your camera with ${photos.length} photos'
                '${hasVideo ? ', video tour' : ''}'
                '${has3d ? ', 3D hologram' : ''}'
                ', AR lenses, stickers & captions.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.35),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.greenAccent,
                        foregroundColor: const Color(0xFF0A141C),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _openArDestinationPreview(
                        initialLayer: has3d
                            ? ArHologramLayer.model3d
                            : ArHologramLayer.photoPortal,
                      ),
                      icon: const Icon(Icons.view_in_ar_rounded, size: 18),
                      label: const Text(
                        'Experience in AR Camera',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CulturalArCameraPage(initialLandmark: lm),
                        ),
                      );
                    },
                    child: const Text('AR Studio', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mediaTab({
    required DestinationMediaTab tab,
    required IconData icon,
    required String label,
    required bool mood,
    bool hasDot = false,
  }) {
    final selected = _activeTab == tab;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => _activeTab = tab),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: selected
                ? (mood ? EthioColors.forestLight : EthioColors.forest)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected
                    ? Colors.white
                    : (mood ? Colors.white70 : EthioColors.charcoal),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : (mood ? Colors.white70 : EthioColors.charcoal),
                  ),
                ),
              ),
              if (hasDot && !selected) ...[
                const SizedBox(width: 3),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: mood ? Colors.greenAccent : EthioColors.terracotta,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoBadge({
    required IconData icon,
    required String label,
    required Color color,
    required bool mood,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: mood ? 0.14 : 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionPill({
    required IconData icon,
    required String label,
    required Color accent,
    required bool mood,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: mood
              ? accent.withValues(alpha: 0.15)
              : accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
