import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../utils/destination_video_utils.dart';
import '../../utils/web_helpers.dart';
import '../ar/kiri_3d_web_frame.dart';
import '../smart_image.dart';

/// Cross-platform inline destination preview video player.
/// Supports YouTube, Vimeo, and direct MP4/WebM/Firebase Storage video URLs
/// across Web (`HtmlElementView` iframe) and Android/iOS (`WebViewWidget`).
class DestinationVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final String title;
  final String posterImageUrl;
  final bool isMoodful;
  final bool showFullscreenButton;

  const DestinationVideoPlayer({
    super.key,
    required this.videoUrl,
    required this.title,
    this.posterImageUrl = '',
    this.isMoodful = true,
    this.showFullscreenButton = true,
  });

  @override
  State<DestinationVideoPlayer> createState() => _DestinationVideoPlayerState();
}

class _DestinationVideoPlayerState extends State<DestinationVideoPlayer> {
  WebViewController? _controller;
  bool _isLoading = true;
  String? _loadError;
  String _loadedKey = '';

  bool get _supportsMobileWebView {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  void initState() {
    super.initState();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant DestinationVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl ||
        oldWidget.title != widget.title ||
        oldWidget.posterImageUrl != widget.posterImageUrl) {
      _syncController();
    }
  }

  void _syncController() {
    final extracted = DestinationVideoUtils.extractUrlFromInput(widget.videoUrl);
    final sourceType = DestinationVideoUtils.classifySource(extracted);
    if (sourceType == DestinationVideoSourceType.none ||
        sourceType == DestinationVideoSourceType.invalid) {
      _controller = null;
      _isLoading = false;
      _loadError = null;
      _loadedKey = '';
      return;
    }

    final key = '${sourceType.name}|$extracted|${widget.title}';
    if (!_supportsMobileWebView) {
      _isLoading = false;
      _loadError = null;
      _loadedKey = key;
      return;
    }

    if (_controller != null && _loadedKey == key) return;
    _loadedKey = key;
    _loadError = null;
    _isLoading = true;

    try {
      if (WebViewPlatform.instance == null) {
        _controller = null;
        _isLoading = false;
        return;
      }

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF0B0F14))
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (_) {
              if (mounted) {
                setState(() {
                  _isLoading = true;
                  _loadError = null;
                });
              }
            },
            onPageFinished: (_) {
              if (mounted) {
                setState(() => _isLoading = false);
              }
            },
            onWebResourceError: (error) {
              if (error.isForMainFrame == true && mounted) {
                setState(() {
                  _isLoading = false;
                  _loadError = error.description.isNotEmpty
                      ? error.description
                      : 'Unable to load destination video.';
                });
              }
            },
          ),
        );

      if (sourceType == DestinationVideoSourceType.directVideo) {
        controller.loadHtmlString(
          DestinationVideoUtils.buildDirectVideoHtml(
            videoUrl: extracted,
            title: widget.title,
            posterUrl: widget.posterImageUrl,
          ),
        );
      } else if (sourceType == DestinationVideoSourceType.youtube ||
          sourceType == DestinationVideoSourceType.vimeo) {
        // Load embeds through a same-origin iframe wrapper so YouTube/Vimeo
        // receive a valid referrer — direct loadRequest triggers the
        // "video player configuration error" (error 153) in Android WebView.
        final embedUrl = DestinationVideoUtils.resolveEmbedUrl(extracted);
        controller.loadHtmlString(
          DestinationVideoUtils.buildEmbedIframeHtml(
            embedUrl: embedUrl,
            title: widget.title,
          ),
          baseUrl: DestinationVideoUtils.embedIframeBaseUrl(sourceType),
        );
      } else {
        final embedUrl = DestinationVideoUtils.resolveEmbedUrl(extracted);
        controller.loadRequest(Uri.parse(embedUrl));
      }

      _controller = controller;
    } catch (e) {
      _controller = null;
      _isLoading = false;
      _loadError = e.toString();
    }
  }

  /// Opens the video in a dedicated fullscreen route so the tourist can watch
  /// it without the surrounding preview chrome.
  void _openFullscreen() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              Positioned.fill(
                child: DestinationVideoPlayer(
                  videoUrl: widget.videoUrl,
                  title: widget.title,
                  posterImageUrl: widget.posterImageUrl,
                  isMoodful: widget.isMoodful,
                  showFullscreenButton: false,
                ),
              ),
              Positioned(
                top: MediaQuery.of(ctx).padding.top + 8,
                right: 12,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: const CircleBorder(),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white, size: 22),
                    tooltip: 'Close fullscreen video',
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fullscreenButton() {
    return Material(
      color: Colors.black.withValues(alpha: 0.6),
      shape: const CircleBorder(),
      child: IconButton(
        icon: const Icon(Icons.fullscreen_rounded,
            color: Colors.white, size: 20),
        tooltip: 'Watch fullscreen',
        onPressed: _openFullscreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final extracted = DestinationVideoUtils.extractUrlFromInput(widget.videoUrl);
    final sourceType = DestinationVideoUtils.classifySource(extracted);

    if (sourceType == DestinationVideoSourceType.none ||
        sourceType == DestinationVideoSourceType.invalid) {
      return const SizedBox.shrink();
    }

    if (kIsWeb) {
      final html = sourceType == DestinationVideoSourceType.directVideo
          ? DestinationVideoUtils.buildDirectVideoHtml(
              videoUrl: extracted,
              title: widget.title,
              posterUrl: widget.posterImageUrl,
            )
          : null;
      final embedUrl = html == null
          ? DestinationVideoUtils.resolveEmbedUrl(extracted)
          : null;
      final frame = buildKiri3dWebFrame(
        viewKey: 'video_${extracted}_${widget.title}',
        url: embedUrl,
        htmlContent: html,
      );
      if (!widget.showFullscreenButton) return frame;
      return Stack(
        children: [
          frame,
          Positioned(top: 6, right: 6, child: _fullscreenButton()),
        ],
      );
    }

    if (_loadError != null || _controller == null) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0E141B),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (widget.posterImageUrl.trim().isNotEmpty)
              Opacity(
                opacity: 0.35,
                child: SmartImage(
                  url: widget.posterImageUrl.trim(),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.play_circle_fill_rounded,
                      color: Colors.white,
                      size: 46,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _loadError ?? 'Tap below to watch destination video',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E8A6E),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => openWebUrl(extracted),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('Watch Video'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        WebViewWidget(controller: _controller!),
        if (_isLoading)
          Container(
            color: const Color(0xFF0B0F14).withValues(alpha: 0.72),
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.greenAccent),
                  SizedBox(height: 10),
                  Text(
                    'Loading place video preview...',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        if (widget.showFullscreenButton)
          Positioned(top: 6, right: 6, child: _fullscreenButton()),
      ],
    );
  }
}
