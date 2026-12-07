import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  Future<XFile?> pickImage({
    ImageSource source = ImageSource.gallery,
    double maxWidth = 1920,
    double maxHeight = 1080,
    int imageQuality = 85,
  }) async {
    return _picker.pickImage(
      source: source,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
    );
  }

  Future<String> uploadLandmarkImage(XFile file) async {
    final bytes = await file.readAsBytes();
    final ext = file.name.split('.').last;
    final path = 'landmarks/${DateTime.now().millisecondsSinceEpoch}.$ext';
    final ref = _storage.ref().child(path);
    await ref.putData(
      Uint8List.fromList(bytes),
      SettableMetadata(contentType: 'image/$ext'),
    );
    return ref.getDownloadURL();
  }

  /// Uploads a tour guide profile photo to `guide_profiles/{userId}/profile.jpg`.
  Future<String> uploadGuideProfilePhoto(String userId, XFile file) async {
    final bytes = await file.readAsBytes();
    final ext = file.name.split('.').last.toLowerCase();
    final safeExt = (ext == 'png' || ext == 'webp' || ext == 'jpeg') ? ext : 'jpg';
    final path = 'guide_profiles/$userId/profile.$safeExt';
    final ref = _storage.ref().child(path);
    await ref.putData(
      Uint8List.fromList(bytes),
      SettableMetadata(contentType: 'image/$safeExt'),
    );
    return ref.getDownloadURL();
  }

  /// Uploads a service provider photo (business gallery or service option) to
  /// `provider_profiles/{providerId}/{timestamp}.{ext}`.
  Future<String> uploadProviderPhoto(String providerId, XFile file) async {
    final bytes = await file.readAsBytes();
    final ext = file.name.split('.').last.toLowerCase();
    final safeExt = (ext == 'png' || ext == 'webp' || ext == 'jpeg') ? ext : 'jpg';
    final path = 'provider_profiles/$providerId/${DateTime.now().millisecondsSinceEpoch}.$safeExt';
    final ref = _storage.ref().child(path);
    await ref.putData(
      Uint8List.fromList(bytes),
      SettableMetadata(contentType: 'image/$safeExt'),
    );
    return ref.getDownloadURL();
  }

  /// Encodes image bytes as a data URI fallback (`data:image/<ext>;base64,...`)
  /// when Firebase Storage is unavailable or blocked.
  static String encodeImageDataUri(Uint8List bytes, {String ext = 'jpeg'}) {
    final normalized = (ext == 'png' || ext == 'webp') ? ext : 'jpeg';
    return 'data:image/$normalized;base64,${base64Encode(bytes)}';
  }

  /// Decodes a `data:image/...;base64,...` URI into raw bytes, or returns null
  /// if [value] is a regular HTTP URL or malformed.
  static Uint8List? tryDecodeDataUri(String value) {
    if (!value.startsWith('data:image')) return null;
    final commaIdx = value.indexOf(',');
    if (commaIdx == -1 || commaIdx + 1 >= value.length) return null;
    try {
      return base64Decode(value.substring(commaIdx + 1));
    } catch (_) {
      return null;
    }
  }

  /// Ensures [bytes] fits comfortably inside [maxBytes] (safe for Firestore
  /// document fallback) by downscaling large images via `dart:ui` if needed.
  static Future<({Uint8List bytes, String ext})> ensureCompactImageBytes(
    Uint8List bytes, {
    String ext = 'jpeg',
    int maxBytes = 420 * 1024,
  }) async {
    if (bytes.length <= maxBytes) {
      return (bytes: bytes, ext: ext);
    }

    for (final width in const [480, 360, 280]) {
      try {
        final codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: width,
        );
        final frame = await codec.getNextFrame();
        final byteData = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        frame.image.dispose();
        codec.dispose();
        if (byteData != null) {
          final shrunk = byteData.buffer.asUint8List();
          if (shrunk.length <= maxBytes || width == 280) {
            return (bytes: shrunk, ext: 'png');
          }
        }
      } catch (_) {
        break;
      }
    }
    return (bytes: bytes, ext: ext);
  }

  /// Uploads a tourist-captured photo to Firebase Storage at
  /// `landmark_gallery/{landmarkKey}/{timestamp}.{ext}`, automatically falling back
  /// to a compressed Firestore-safe data URI if Storage is unreachable or denied.
  Future<String> uploadLandmarkCommunityPhoto(
    String landmarkKey,
    XFile file, {
    Uint8List? preloadedBytes,
  }) async {
    final bytes = preloadedBytes ?? await file.readAsBytes();
    final ext = file.name.split('.').last.toLowerCase();
    final safeExt = (ext == 'png' || ext == 'webp' || ext == 'jpeg') ? ext : 'jpg';
    final safeKey = landmarkKey.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final path = 'landmark_gallery/$safeKey/${DateTime.now().millisecondsSinceEpoch}.$safeExt';

    try {
      final ref = _storage.ref().child(path);
      await ref
          .putData(
            Uint8List.fromList(bytes),
            SettableMetadata(contentType: 'image/$safeExt'),
          )
          .timeout(const Duration(seconds: 8));
      return await ref.getDownloadURL().timeout(const Duration(seconds: 5));
    } catch (_) {
      final compact = await ensureCompactImageBytes(
        Uint8List.fromList(bytes),
        ext: safeExt,
      );
      return encodeImageDataUri(compact.bytes, ext: compact.ext);
    }
  }
}
