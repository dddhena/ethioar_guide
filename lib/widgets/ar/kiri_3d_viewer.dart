import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../utils/kiri_3d_model_utils.dart';
import '../../utils/web_helpers.dart';
import 'kiri_3d_web_frame.dart';

/// Renders an interactive 3D scene from a real KIRI Engine share/viewer URL
/// or an exported `.glb`/`.gltf` model URL. Never displays hardcoded placeholder art.
class Kiri3dViewer extends StatefulWidget {
  final String modelUrl;
  final String title;
  final String subtitle;
  final VoidCallback? onConfigureLink;

  const Kiri3dViewer({
    super.key,
    required this.modelUrl,
    required this.title,
    this.subtitle = '',
    this.onConfigureLink,
  });

  @override
  State<Kiri3dViewer> createState() => _Kiri3dViewerState();
}

class _Kiri3dViewerState extends State<Kiri3dViewer> {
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
  void didUpdateWidget(covariant Kiri3dViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.modelUrl != widget.modelUrl || oldWidget.title != widget.title) {
      _syncController();
    }
  }

  void _syncController() {
    final resolvedUrl = Kiri3DModelUtils.resolveRealModelUrl(widget.modelUrl);
    final sourceType = Kiri3DModelUtils.classifySource(resolvedUrl);
    if (sourceType != Kiri3dSourceType.kiriShareOrWebViewer &&
        sourceType != Kiri3dSourceType.directGlbModel) {
      _controller = null;
      _isLoading = false;
      _loadError = null;
      _loadedKey = '';
      return;
    }

    final key = '${sourceType.name}|$resolvedUrl|${widget.title}';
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
        ..setBackgroundColor(const Color(0xFF0F1115))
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
                      : 'Unable to load 3D scene from KIRI Engine link.';
                });
              }
            },
          ),
        );

      if (sourceType == Kiri3dSourceType.directGlbModel) {
        controller.loadHtmlString(
          Kiri3DModelUtils.buildGlbHtmlViewer(
            modelUrl: resolvedUrl,
            title: widget.title,
            subtitle: widget.subtitle,
          ),
          baseUrl: 'https://modelviewer.dev/',
        );
      } else {
        controller.loadRequest(Uri.parse(resolvedUrl));
      }

      _controller = controller;
    } catch (e) {
      _controller = null;
      _isLoading = false;
      _loadError = e.toString();
    }
  }

  void _reload() {
    _loadedKey = '';
    setState(() {
      _loadError = null;
      _isLoading = true;
    });
    _syncController();
  }

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = Kiri3DModelUtils.resolveRealModelUrl(widget.modelUrl);
    final sourceType = Kiri3DModelUtils.classifySource(resolvedUrl);

    if (sourceType == Kiri3dSourceType.none || sourceType == Kiri3dSourceType.invalid) {
      return _buildUnconfiguredState(resolvedUrl, isInvalid: sourceType == Kiri3dSourceType.invalid);
    }

    if (kIsWeb) {
      final html = sourceType == Kiri3dSourceType.directGlbModel
          ? Kiri3DModelUtils.buildGlbHtmlViewer(
              modelUrl: resolvedUrl,
              title: widget.title,
              subtitle: widget.subtitle,
            )
          : null;
      return buildKiri3dWebFrame(
        viewKey: '${resolvedUrl}_${widget.title}',
        url: html == null ? resolvedUrl : null,
        htmlContent: html,
      );
    }

    if (_loadError != null) {
      return _buildErrorState(resolvedUrl, _loadError!);
    }

    if (_controller == null) {
      return _buildInteractiveReadyPlaceholder(resolvedUrl, sourceType);
    }

    return Stack(
      children: [
        WebViewWidget(controller: _controller!),
        if (_isLoading)
          Container(
            color: const Color(0xFF0F1115).withValues(alpha: 0.75),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: Colors.amberAccent),
                  const SizedBox(height: 12),
                  Text(
                    Kiri3DModelUtils.isKiriEngineUrl(resolvedUrl)
                        ? 'Loading real 3D scan from KIRI Engine...'
                        : 'Loading 3D model...',
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildUnconfiguredState(String rawUrl, {required bool isInvalid}) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          colors: [Color(0xFF212633), Color(0xFF0F1115)],
          center: Alignment.center,
          radius: 0.9,
        ),
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF171A21),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amberAccent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isInvalid ? Icons.link_off_rounded : Icons.view_in_ar_rounded,
                  color: Colors.amberAccent,
                  size: 34,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isInvalid
                    ? 'Invalid KIRI Engine 3D Link'
                    : 'No KIRI Engine 3D Scan Linked Yet',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isInvalid
                    ? 'The attached link ("$rawUrl") is not a valid web or .glb URL. Paste your KIRI Engine share link or .glb export URL.'
                    : 'Capture this landmark with KIRI Engine, copy its 3D share link (or export .glb URL), and attach it to view the real 3D model here.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.45),
              ),
              if (widget.onConfigureLink != null) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amberAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: widget.onConfigureLink,
                  icon: const Icon(Icons.add_link_rounded, size: 18),
                  label: const Text(
                    'Attach KIRI Engine 3D Link',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(String url, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF171A21),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, color: Colors.redAccent, size: 36),
              const SizedBox(height: 12),
              const Text(
                'Could Not Load KIRI Engine 3D View',
                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Retry'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.amberAccent),
                    onPressed: () => openWebUrl(url),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Open in Browser'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInteractiveReadyPlaceholder(String url, Kiri3dSourceType sourceType) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF171A21),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.view_in_ar_rounded, color: Colors.amberAccent, size: 36),
              const SizedBox(height: 10),
              Text(
                widget.title,
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                sourceType == Kiri3dSourceType.directGlbModel
                    ? 'Direct .GLB/.GLTF 3D model linked'
                    : 'KIRI Engine 3D view linked',
                style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Text(
                url,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
