import 'dart:convert';

/// Supported 3D model URL types, led by real KIRI Engine 3D captures.
enum Kiri3dSourceType {
  none,
  kiriShareOrWebViewer,
  directGlbModel,
  invalid,
}

/// Pure utilities for parsing, validating, and rendering KIRI Engine 3D links
/// and exported `.glb`/`.gltf` 3D assets without relying on hardcoded demos.
class Kiri3DModelUtils {
  static const List<String> _placeholderDemoUrls = [
    'modelviewer.dev/shared-assets/models/astronaut.glb',
    'modelviewer.dev/shared-assets/models/shishkebab.glb',
    'modelviewer.dev/shared-assets/models/reflective-sphere.glb',
  ];

  /// Extracts a clean URL from either a direct link or a pasted `<iframe>` embed snippet.
  static String extractUrlFromInput(String rawInput) {
    var trimmed = rawInput.trim();
    if (trimmed.isEmpty) return '';

    // Support copying full <iframe> embed code directly from KIRI Engine's share dialog.
    final iframeMatch = RegExp(
      r'''src\s*=\s*["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (iframeMatch != null && iframeMatch.group(1) != null) {
      trimmed = iframeMatch.group(1)!.trim();
    }

    // Add https:// when users copy bare KIRI domains like "www.kiriengine.app/share/..."
    if (!trimmed.contains('://') &&
        RegExp(r'^[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}(/|$)').hasMatch(trimmed)) {
      trimmed = 'https://$trimmed';
    }

    return trimmed;
  }

  /// Returns true if the URL points to one of the legacy hardcoded demo Astronaut/sample models.
  static bool isPlaceholderDemoUrl(String rawInput) {
    final normalized = extractUrlFromInput(rawInput).toLowerCase();
    if (normalized.isEmpty) return false;
    return _placeholderDemoUrls.any(normalized.contains);
  }

  /// Returns cleaned non-placeholder URL or empty string if unconfigured/legacy placeholder.
  static String resolveRealModelUrl(String rawInput) {
    final extracted = extractUrlFromInput(rawInput);
    if (extracted.isEmpty || isPlaceholderDemoUrl(extracted)) {
      return '';
    }
    return extracted;
  }

  static bool isValid3dUrl(String rawInput) {
    final extracted = extractUrlFromInput(rawInput);
    if (extracted.isEmpty) return false;
    final uri = Uri.tryParse(extracted);
    if (uri == null || !uri.hasScheme || uri.host.trim().isEmpty) {
      return false;
    }
    return uri.scheme == 'http' || uri.scheme == 'https';
  }

  static bool isKiriEngineUrl(String rawInput) {
    final extracted = extractUrlFromInput(rawInput);
    final uri = Uri.tryParse(extracted);
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    return host.contains('kiriengine') || host.contains('kiri-engine');
  }

  static Kiri3dSourceType classifySource(String rawInput) {
    final extracted = extractUrlFromInput(rawInput);
    if (extracted.isEmpty) return Kiri3dSourceType.none;
    if (!isValid3dUrl(extracted)) return Kiri3dSourceType.invalid;

    final uri = Uri.parse(extracted);
    final decodedPath = Uri.decodeFull(uri.path).toLowerCase();
    final lowerFull = extracted.toLowerCase();
    if (decodedPath.endsWith('.glb') ||
        decodedPath.endsWith('.gltf') ||
        lowerFull.contains('.glb?') ||
        lowerFull.contains('.gltf?')) {
      return Kiri3dSourceType.directGlbModel;
    }
    return Kiri3dSourceType.kiriShareOrWebViewer;
  }

  /// Validates optional form input in Admin Landmark Setup.
  static String? validateAdminInput(String? value) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return null; // Optional if no 3D capture attached yet
    if (isPlaceholderDemoUrl(raw)) {
      return 'Replace sample demo link with a real KIRI Engine 3D share link or .glb URL.';
    }
    if (!isValid3dUrl(raw)) {
      return 'Enter a valid KIRI Engine URL (https://www.kiriengine.app/...) or .glb/.gltf link.';
    }
    return null;
  }

  /// Generates an interactive HTML5 Google `<model-viewer>` page for direct `.glb`/`.gltf` exports
  /// (for example exported from KIRI Engine and hosted on Firebase Storage or a CDN).
  static String buildGlbHtmlViewer({
    required String modelUrl,
    required String title,
    String subtitle = '',
  }) {
    const esc = HtmlEscape();
    final safeUrl = esc.convert(extractUrlFromInput(modelUrl));
    final safeTitle = esc.convert(title);
    final safeSubtitle = esc.convert(subtitle);

    return '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>$safeTitle - 3D View</title>
  <script type="module" src="https://unpkg.com/@google/model-viewer/dist/model-viewer.min.js"></script>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    html, body {
      width: 100%;
      height: 100%;
      overflow: hidden;
      background: radial-gradient(circle at 50% 35%, #232834 0%, #0f1115 100%);
      color: #ffffff;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    }
    model-viewer {
      width: 100%;
      height: 100%;
      --poster-color: transparent;
    }
    .badge {
      position: fixed;
      top: 12px;
      left: 12px;
      background: rgba(15, 17, 21, 0.78);
      border: 1px solid rgba(255, 255, 255, 0.16);
      border-radius: 12px;
      padding: 8px 12px;
      pointer-events: none;
      max-width: calc(100% - 24px);
    }
    .badge-title { font-size: 13px; font-weight: 700; color: #ffd54f; }
    .badge-sub { font-size: 11px; color: rgba(255,255,255,0.75); margin-top: 2px; }
  </style>
</head>
<body>
  <model-viewer
    src="$safeUrl"
    alt="$safeTitle 3D scan"
    camera-controls
    touch-action="pan-y"
    auto-rotate
    auto-rotate-delay="1200"
    rotation-per-second="14deg"
    shadow-intensity="1"
    exposure="1.05"
    ar
    ar-modes="webxr scene-viewer quick-look">
  </model-viewer>
  <div class="badge">
    <div class="badge-title">$safeTitle</div>
    ${safeSubtitle.isNotEmpty ? '<div class="badge-sub">$safeSubtitle</div>' : ''}
  </div>
</body>
</html>
''';
  }
}
