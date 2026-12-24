import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/landmark.dart';
import 'landmark_narration_builder.dart';
import 'storage_service.dart';

/// One chapter of the AI-illustrated history slideshow: an image (admin
/// upload preferred, AI-generated fallback) plus the narration script
/// spoken while it is on screen.
class HistorySlide {
  final String title;
  final String badge;
  final String script;
  final File imageFile;

  const HistorySlide({
    required this.title,
    required this.badge,
    required this.script,
    required this.imageFile,
  });
}

/// A slide definition before its image is resolved to a local file.
class _SlideSpec {
  final String title;
  final String badge;
  final String script;
  final String? adminImageUrl;
  final String? aiImagePrompt;

  const _SlideSpec({
    required this.title,
    required this.badge,
    required this.script,
    this.adminImageUrl,
    this.aiImagePrompt,
  });
}

/// Builds a "video-like" history experience: admin-uploaded photos are shown
/// as motion slides while the admin-written history (or generated narration)
/// is spoken chapter by chapter. When a landmark has no admin photos, slides
/// fall back to free AI-illustrated images from Pollinations.ai.
class HistorySlideshowService {
  HistorySlideshowService._();

  static const int _maxChapters = 8;

  static String _safeName(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  static Future<Directory> _slideDirFor(String landmarkKey) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(
        '${docs.path}${Platform.pathSeparator}history_slides${Platform.pathSeparator}${_safeName(landmarkKey)}');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Admin-uploaded photos in display order: hero image first, then gallery.
  static List<String> _adminImageUrls(Landmark? landmark) {
    if (landmark == null) return const [];
    final urls = <String>[];
    void add(String u) {
      final t = u.trim();
      final isHttp = t.startsWith('http');
      final isDataUri = t.startsWith('data:image');
      if (t.isNotEmpty && (isHttp || isDataUri) && !urls.contains(t)) {
        urls.add(t);
      }
    }

    add(landmark.imageUrl);
    for (final g in landmark.galleryUrls) {
      add(g);
    }
    return urls;
  }

  /// Splits the admin-written history into narration segments — one slide
  /// per ~2–3 sentences, capped at [_maxChapters].
  static List<String> _splitHistory(String history) {
    final cleaned = history
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'\s+([,.;:!?])'), r'$1')
        .trim();
    if (cleaned.isEmpty) return const [];

    // Prefer paragraph breaks, then sentence boundaries.
    var parts = cleaned
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.length <= 1) {
      parts = cleaned
          .split(RegExp(r'(?<=[.!?])\s+|\n+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    if (parts.isEmpty) parts = [cleaned];

    final segments = <String>[];
    final buffer = StringBuffer();
    for (final p in parts) {
      if (buffer.isNotEmpty) buffer.write(' ');
      buffer.write(p);
      // Flush roughly every ~45 words so each slide narrates ~20 seconds.
      if (buffer.toString().split(' ').length >= 45) {
        segments.add(buffer.toString().trim());
        buffer.clear();
      }
    }
    if (buffer.isNotEmpty) segments.add(buffer.toString().trim());

    if (segments.length > _maxChapters) {
      final kept = segments.take(_maxChapters - 1).toList();
      kept.add(segments.skip(_maxChapters - 1).join(' '));
      return kept;
    }
    return segments;
  }

  /// Builds the slide specs. Admin history (when present) becomes the
  /// narration; otherwise falls back to generated chapter narration.
  /// Admin photos are assigned cyclically; slides without an admin photo get
  /// an AI image prompt for the Pollinations fallback.
  static List<_SlideSpec> _buildSlideSpecs({
    required Landmark? landmark,
    required LandmarkNarrationInfo info,
  }) {
    final adminUrls = _adminImageUrls(landmark);
    String? urlAt(int i) =>
        adminUrls.isEmpty ? null : adminUrls[i % adminUrls.length];

    String aiPrompt(String scene) =>
        'Cinematic documentary photograph of ${info.name} in ${info.locationLabel}, Ethiopia. '
        'Historical period: ${info.eraLabel}. Architectural style: ${info.styleLabel}. '
        '$scene ${info.significanceLabel}. '
        'Photorealistic, golden-hour lighting, sweeping composition, '
        'no text, no watermark, no people in foreground.';

    final history = landmark?.history.trim() ?? '';
    if (history.isNotEmpty) {
      final segments = _splitHistory(history);
      return [
        for (var i = 0; i < segments.length; i++)
          _SlideSpec(
            title: i == 0
                ? 'The History of ${info.name}'
                : 'History · Part ${i + 1}',
            badge: 'Verified by site admin',
            script: segments[i],
            adminImageUrl: urlAt(i),
            aiImagePrompt: adminUrls.isEmpty
                ? aiPrompt('Historical scene illustrating: ${segments[i]}')
                : null,
          ),
      ];
    }

    // Fallback: generated chapter narration (same structure as guided tour).
    final specs = <_SlideSpec>[];
    specs.add(_SlideSpec(
      title: 'Welcome & Overview',
      badge: '${info.eraLabel} • ${info.locationLabel}',
      script:
          'Welcome to ${info.name}${info.amharicName.isNotEmpty ? ', known locally as ${info.amharicName},' : ','} '
          'located in ${info.locationLabel}. ${info.description} '
          'This is a ${info.categoryLabel} destination, ${info.eraLabel}, '
          'known for ${info.significanceLabel}.',
      adminImageUrl: urlAt(0),
      aiImagePrompt:
          adminUrls.isEmpty ? aiPrompt('Majestic establishing wide shot of the landmark and its surroundings.') : null,
    ));

    final highlights = info.highlights.take(5).toList();
    for (var i = 0; i < highlights.length; i++) {
      final h = highlights[i];
      specs.add(_SlideSpec(
        title: h.title,
        badge: h.badge,
        script:
            'Now observing ${h.title}. ${h.detail} '
            'This is ${h.badge}.${h.distanceHint.isNotEmpty ? ' Located ${h.distanceHint}.' : ''}',
        adminImageUrl: urlAt(i + 1),
        aiImagePrompt: adminUrls.isEmpty
            ? aiPrompt('Detailed view illustrating: ${h.title}. ${h.detail}')
            : null,
      ));
    }

    specs.add(_SlideSpec(
      title: 'Plan Your Visit',
      badge: 'Practical Info',
      script:
          'Before you leave, here is what you need to know. '
          'Entry is ${info.entranceFeeLabel}. ${info.weatherSettingLabel}. '
          'Visitor rating is ${info.ratingLabel}. '
          'Coordinates: ${info.coordinatesLabel}. ${info.preservationNote}',
      adminImageUrl: urlAt(highlights.length + 1),
      aiImagePrompt: adminUrls.isEmpty
          ? aiPrompt('Warm inviting scene of visitors experiencing the site at sunset.')
          : null,
    ));

    return specs.take(_maxChapters).toList();
  }

  /// Fingerprint of the slide specs — invalidates the cache when the admin
  /// edits the history text or photo URLs.
  static String _manifestFor(List<_SlideSpec> specs) {
    final buffer = StringBuffer();
    for (final s in specs) {
      buffer
        ..write(s.title)
        ..write('|')
        ..write(s.script)
        ..write('|')
        ..write(s.adminImageUrl ?? '')
        ..write('\n');
    }
    return buffer.toString();
  }

  /// Cache-only peek: returns slides only when every image is already
  /// downloaded locally AND the specs still match the cached manifest.
  /// Never triggers generation.
  static Future<List<HistorySlide>?> peekCachedSlides({
    required String landmarkKey,
    Landmark? landmark,
    required LandmarkNarrationInfo info,
  }) async {
    try {
      final specs = _buildSlideSpecs(landmark: landmark, info: info);
      if (specs.isEmpty) return null;
      final dir = await _slideDirFor(landmarkKey);
      final manifestFile = File('${dir.path}${Platform.pathSeparator}manifest.txt');
      if (!await manifestFile.exists() ||
          await manifestFile.readAsString() != _manifestFor(specs)) {
        return null;
      }
      final slides = <HistorySlide>[];
      for (var i = 0; i < specs.length; i++) {
        final f = File('${dir.path}${Platform.pathSeparator}slide_$i.jpg');
        if (!await f.exists() || await f.length() < 5000) return null;
        final s = specs[i];
        slides.add(HistorySlide(
          title: s.title,
          badge: s.badge,
          script: s.script,
          imageFile: f,
        ));
      }
      return slides;
    } catch (_) {
      return null;
    }
  }

  /// Ensures every slide has a local image — downloads the admin-uploaded
  /// photo when available, otherwise generates one via Pollinations.ai.
  /// Cached files are reused. [onProgress] reports (completed, total).
  static Future<List<HistorySlide>> ensureSlides({
    required String landmarkKey,
    Landmark? landmark,
    required LandmarkNarrationInfo info,
    void Function(int completed, int total)? onProgress,
  }) async {
    final specs = _buildSlideSpecs(landmark: landmark, info: info);
    final dir = await _slideDirFor(landmarkKey);
    final slides = <HistorySlide>[];

    for (var i = 0; i < specs.length; i++) {
      final spec = specs[i];
      final file = File('${dir.path}${Platform.pathSeparator}slide_$i.jpg');
      var ok = await file.exists() && await file.length() > 5000;

      if (!ok) {
        if (spec.adminImageUrl != null) {
          ok = await _downloadImage(spec.adminImageUrl!, file);
        }
        if (!ok && spec.aiImagePrompt != null) {
          ok = await _downloadSlide(spec.aiImagePrompt!, file, seed: i + 1);
        }
      }

      onProgress?.call(i + 1, specs.length);
      slides.add(HistorySlide(
        title: spec.title,
        badge: spec.badge,
        script: spec.script,
        imageFile: file,
      ));
    }

    try {
      await File('${dir.path}${Platform.pathSeparator}manifest.txt')
          .writeAsString(_manifestFor(specs));
    } catch (_) {}

    return slides;
  }

  /// Downloads an admin-uploaded photo URL into the slide cache.
  /// Handles both http(s) URLs and embedded `data:image/...;base64` URIs.
  static Future<bool> _downloadImage(String url, File outFile) async {
    try {
      final dataUriBytes = StorageService.tryDecodeDataUri(url);
      if (dataUriBytes != null) {
        if (dataUriBytes.length < 3000) return false;
        await outFile.writeAsBytes(dataUriBytes, flush: true);
        return true;
      }
      final res = await http.get(Uri.parse(url)).timeout(
            const Duration(seconds: 60),
          );
      if (res.statusCode != 200 || res.bodyBytes.length < 3000) return false;
      await outFile.writeAsBytes(res.bodyBytes, flush: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Downloads one AI-illustrated slide image from Pollinations.ai.
  static Future<bool> _downloadSlide(
      String prompt, File outFile, {required int seed}) async {
    try {
      final uri = Uri.parse(
        'https://image.pollinations.ai/prompt/${Uri.encodeComponent(prompt)}'
        '?width=1280&height=720&nologo=true&seed=$seed&model=flux',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 90));
      if (res.statusCode != 200 || res.bodyBytes.length < 5000) return false;
      await outFile.writeAsBytes(res.bodyBytes, flush: true);
      return true;
    } catch (_) {
      return false;
    }
  }
}
