import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../config/api_config.dart';
import '../models/landmark.dart';
import 'landmark_narration_builder.dart';

class HistoryVideoResult {
  final File? file;
  final String? error;
  final bool fromCache;

  const HistoryVideoResult._({this.file, this.error, this.fromCache = false});

  factory HistoryVideoResult.success(File file, {bool fromCache = false}) =>
      HistoryVideoResult._(file: file, fromCache: fromCache);

  factory HistoryVideoResult.failure(String error) =>
      HistoryVideoResult._(error: error);

  bool get isSuccess => file != null;
}

/// Generates an AI-cinematic "history video" for a landmark using Google's
/// Gemini Omni Flash video model (`gemini-omni-1.2-flash`) through the same
/// configurable Gemini API key used by [GeminiService].
///
/// Generated clips are cached on-device under
/// `<app docs>/history_videos/<landmark>.mp4` so each landmark is rendered once.
class HistoryVideoService {
  HistoryVideoService._();

  static const String _model = 'gemini-omni-1.2-flash';
  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/interactions';

  static String _safeName(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  static Future<File> _cacheFileFor(String landmarkKey) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}history_videos');
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}${Platform.pathSeparator}${_safeName(landmarkKey)}.mp4');
  }

  /// Cache-only lookup — never triggers generation.
  static Future<File?> peekCachedVideo({required String landmarkKey}) async {
    try {
      final file = await _cacheFileFor(landmarkKey);
      if (await file.exists() && await file.length() > 10000) return file;
    } catch (_) {}
    return null;
  }

  /// Returns a cached clip when present; otherwise generates one.
  static Future<HistoryVideoResult> ensureHistoryVideo({
    required String attractionName,
    Landmark? landmark,
    LandmarkNarrationInfo? info,
  }) async {
    final cacheKey = landmark?.id.isNotEmpty == true
        ? landmark!.id
        : attractionName;
    final file = await _cacheFileFor(cacheKey);
    if (await file.exists() && await file.length() > 10000) {
      return HistoryVideoResult.success(file, fromCache: true);
    }
    return generateHistoryVideo(
      attractionName: attractionName,
      landmark: landmark,
      info: info,
      cacheFile: file,
    );
  }

  /// Builds a cinematic prompt describing the landmark's history for the
  /// video model — era, style, significance and setting.
  static String buildCinematicPrompt({
    required String attractionName,
    Landmark? landmark,
    LandmarkNarrationInfo? info,
  }) {
    final name = info?.name ?? landmark?.name ?? attractionName;
    final city = info?.locationLabel ?? landmark?.city ?? 'Ethiopia';
    final era = info?.eraLabel ?? 'historic era';
    final style = info?.styleLabel ?? 'traditional architecture';
    final significance = info?.significanceLabel ?? '';
    final description =
        (info?.description.isNotEmpty == true ? info!.description : null) ??
            landmark?.description ??
            '';

    final buffer = StringBuffer()
      ..write('Cinematic documentary video of $name in $city, Ethiopia. ')
      ..write('Historical period: $era. Architectural style: $style. ');
    if (significance.isNotEmpty) buffer.write('Significance: $significance. ');
    if (description.isNotEmpty) {
      buffer.write(description.length > 220
          ? '${description.substring(0, 220)}…'
          : description);
      buffer.write(' ');
    }
    buffer.write(
      'Slow sweeping aerial and tracking shots, golden-hour lighting, '
      'dust particles in light, immersive atmosphere with subtle ambient '
      'sound and a soft historical score. Photorealistic, majestic, '
      'educational documentary style.',
    );
    return buffer.toString();
  }

  /// Calls the Gemini Interactions API and decodes the returned base64 MP4.
  static Future<HistoryVideoResult> generateHistoryVideo({
    required String attractionName,
    Landmark? landmark,
    LandmarkNarrationInfo? info,
    File? cacheFile,
  }) async {
    final key = ApiConfig.geminiApiKey;
    if (!ApiConfig.hasGeminiKey) {
      return HistoryVideoResult.failure(
        'Gemini API key is not configured. Add it in Settings to enable AI history videos.',
      );
    }

    final prompt = buildCinematicPrompt(
      attractionName: attractionName,
      landmark: landmark,
      info: info,
    );

    try {
      final response = await http
          .post(
            Uri.parse('$_endpoint?key=$key'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'model': _model,
              'input': prompt,
              'response_format': {
                'type': 'video',
                'aspect_ratio': '16:9',
              },
            }),
          )
          .timeout(const Duration(minutes: 6));

      if (response.statusCode != 200) {
        String detail = 'HTTP ${response.statusCode}';
        try {
          final err = jsonDecode(response.body);
          final msg = err['error']?['message'];
          if (msg is String && msg.isNotEmpty) detail = msg;
        } catch (_) {}
        return HistoryVideoResult.failure(
          'Video generation failed: $detail',
        );
      }

      final videoBase64 = _extractVideoData(response.body);
      if (videoBase64 == null) {
        return HistoryVideoResult.failure(
          'The AI returned no video. The prompt may have been filtered — try again.',
        );
      }

      final bytes = base64Decode(videoBase64);
      final outFile = cacheFile ??
          await _cacheFileFor(landmark?.id.isNotEmpty == true
              ? landmark!.id
              : attractionName);
      await outFile.writeAsBytes(bytes, flush: true);
      return HistoryVideoResult.success(outFile);
    } on TimeoutException {
      return HistoryVideoResult.failure(
        'Video generation timed out. The AI is taking longer than usual — try again.',
      );
    } catch (e) {
      return HistoryVideoResult.failure('Video generation error: $e');
    }
  }

  /// Finds the base64 MP4 payload inside the Interactions API response —
  /// either in `steps[].content[]` (type "video") or a top-level field.
  static String? _extractVideoData(String body) {
    try {
      final json = jsonDecode(body);
      if (json is! Map<String, dynamic>) return null;

      // SDK-style convenience field (defensive).
      for (final key in ['output_video', 'outputVideo']) {
        final v = json[key];
        if (v is Map && v['data'] is String) return v['data'] as String;
      }

      final steps = json['steps'];
      if (steps is List) {
        for (final step in steps) {
          if (step is! Map) continue;
          final content = step['content'];
          if (content is! List) continue;
          for (final item in content) {
            if (item is! Map) continue;
            final type = item['type']?.toString() ?? '';
            final data = item['data'];
            if (data is String && data.isNotEmpty && type.contains('video')) {
              return data;
            }
            // Some responses mark video items by mime type only.
            final mime = item['mime_type']?.toString() ??
                item['mimeType']?.toString() ??
                '';
            if (data is String &&
                data.isNotEmpty &&
                mime.contains('video')) {
              return data;
            }
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
