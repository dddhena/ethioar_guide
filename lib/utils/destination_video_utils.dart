import 'dart:convert';

enum DestinationVideoSourceType {
  none,
  youtube,
  vimeo,
  directVideo,
  webEmbed,
  invalid,
}

/// Pure utilities for parsing, validating, and building embed/HTML5 video
/// players for destination preview videos (MP4, WebM, YouTube, Vimeo, or embed URLs).
class DestinationVideoUtils {
  /// Extracts a clean URL from either a direct link or pasted `<iframe>` HTML.
  static String extractUrlFromInput(String rawInput) {
    var trimmed = rawInput.trim();
    if (trimmed.isEmpty) return '';

    final iframeMatch = RegExp(
      r'''src\s*=\s*["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (iframeMatch != null && iframeMatch.group(1) != null) {
      trimmed = iframeMatch.group(1)!.trim();
    }

    if (!trimmed.contains('://') &&
        RegExp(r'^[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}(/|$)').hasMatch(trimmed)) {
      trimmed = 'https://$trimmed';
    }
    return trimmed;
  }

  static bool isValidVideoUrl(String rawInput) {
    final extracted = extractUrlFromInput(rawInput);
    if (extracted.isEmpty) return false;
    final uri = Uri.tryParse(extracted);
    if (uri == null || !uri.hasScheme || uri.host.trim().isEmpty) {
      return false;
    }
    return uri.scheme == 'http' || uri.scheme == 'https';
  }

  static String? extractYouTubeId(String rawInput) {
    final extracted = extractUrlFromInput(rawInput);
    final uri = Uri.tryParse(extracted);
    if (uri == null) return null;

    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be')) {
      final seg = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      return seg.isNotEmpty ? seg.first : null;
    }

    if (host.contains('youtube.com') || host.contains('youtube-nocookie.com')) {
      final v = uri.queryParameters['v'];
      if (v != null && v.trim().isNotEmpty) return v.trim();
      final seg = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (seg.length >= 2 &&
          (seg.first == 'embed' || seg.first == 'shorts' || seg.first == 'live')) {
        return seg[1];
      }
    }
    return null;
  }

  static String? extractVimeoId(String rawInput) {
    final extracted = extractUrlFromInput(rawInput);
    final uri = Uri.tryParse(extracted);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (!host.contains('vimeo.com')) return null;

    final seg = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    for (final s in seg.reversed) {
      if (RegExp(r'^\d+$').hasMatch(s)) return s;
    }
    return null;
  }

  static DestinationVideoSourceType classifySource(String rawInput) {
    final extracted = extractUrlFromInput(rawInput);
    if (extracted.isEmpty) return DestinationVideoSourceType.none;
    if (!isValidVideoUrl(extracted)) return DestinationVideoSourceType.invalid;

    if (extractYouTubeId(extracted) != null) {
      return DestinationVideoSourceType.youtube;
    }
    if (extractVimeoId(extracted) != null) {
      return DestinationVideoSourceType.vimeo;
    }

    final uri = Uri.parse(extracted);
    final lowerPath = Uri.decodeFull(uri.path).toLowerCase();
    final lowerFull = extracted.toLowerCase();
    if (lowerPath.endsWith('.mp4') ||
        lowerPath.endsWith('.webm') ||
        lowerPath.endsWith('.mov') ||
        lowerPath.endsWith('.m4v') ||
        lowerPath.endsWith('.m3u8') ||
        lowerFull.contains('.mp4?') ||
        lowerFull.contains('.webm?') ||
        lowerFull.contains('.mov?') ||
        (lowerFull.contains('firebasestorage.googleapis.com') &&
            (lowerFull.contains('video') ||
                lowerFull.contains('.mp4') ||
                lowerFull.contains('.mov') ||
                lowerFull.contains('.webm')))) {
      return DestinationVideoSourceType.directVideo;
    }

    return DestinationVideoSourceType.webEmbed;
  }

  /// Resolves an embed-safe URL for YouTube / Vimeo / web embeds.
  static String resolveEmbedUrl(String rawInput) {
    final extracted = extractUrlFromInput(rawInput);
    final ytId = extractYouTubeId(extracted);
    if (ytId != null) {
      return 'https://www.youtube.com/embed/$ytId?rel=0&playsinline=1';
    }
    final vimeoId = extractVimeoId(extracted);
    if (vimeoId != null) {
      return 'https://player.vimeo.com/video/$vimeoId';
    }
    return extracted;
  }

  /// Wraps a YouTube/Vimeo embed URL in a minimal HTML page so mobile WebViews
  /// send a valid referrer. Loading the embed URL directly triggers YouTube's
  /// "video player configuration error" (error 153) because the WebView has no
  /// HTTP Referer; a same-origin iframe wrapper fixes it.
  static String buildEmbedIframeHtml({
    required String embedUrl,
    required String title,
  }) {
    const esc = HtmlEscape();
    final safeUrl = esc.convert(embedUrl);
    final safeTitle = esc.convert(title);
    return '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>$safeTitle</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    html, body { width: 100%; height: 100%; background: #000; overflow: hidden; }
    iframe {
      width: 100%;
      height: 100%;
      border: 0;
      display: block;
    }
  </style>
</head>
<body>
  <iframe
    src="$safeUrl"
    allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; fullscreen"
    allowfullscreen>
  </iframe>
</body>
</html>
''';
  }

  /// Base URL that must accompany [buildEmbedIframeHtml] so the WebView issues
  /// subresource requests with a valid referrer for the provider.
  static String embedIframeBaseUrl(DestinationVideoSourceType sourceType) {
    switch (sourceType) {
      case DestinationVideoSourceType.youtube:
        return 'https://www.youtube.com';
      case DestinationVideoSourceType.vimeo:
        return 'https://player.vimeo.com';
      default:
        return 'https://ethioar.local';
    }
  }

  static String? validateAdminInput(String? value) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return null;
    if (!isValidVideoUrl(raw)) {
      return 'Enter a valid https:// YouTube, Vimeo, or direct .mp4/.webm video URL.';
    }
    return null;
  }

  static String buildDirectVideoHtml({
    required String videoUrl,
    required String title,
    String posterUrl = '',
  }) {
    const esc = HtmlEscape();
    final safeUrl = esc.convert(extractUrlFromInput(videoUrl));
    final safeTitle = esc.convert(title);
    final safePoster = esc.convert(posterUrl.trim());
    final posterAttr = safePoster.isNotEmpty ? 'poster="$safePoster"' : '';

    return '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>$safeTitle - Video Preview</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    html, body {
      width: 100%;
      height: 100%;
      background: #0B0F14;
      display: flex;
      align-items: center;
      justify-content: center;
      overflow: hidden;
    }
    video {
      width: 100%;
      height: 100%;
      object-fit: cover;
      background: #0B0F14;
    }
  </style>
</head>
<body>
  <video controls playsinline preload="metadata" $posterAttr>
    <source src="$safeUrl" />
  </video>
</body>
</html>
''';
  }
}
