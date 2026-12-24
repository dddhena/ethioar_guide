import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  FirebaseStorage? _altStorage;
  bool _preferAltBucket = false;

  /// The configured `*.firebasestorage.app` bucket 404s on projects that only
  /// have the legacy `*.appspot.com` bucket — build a fallback instance.
  FirebaseStorage get _altBucket {
    return _altStorage ??= FirebaseStorage.instanceFor(
      app: Firebase.app(),
      bucket: '${Firebase.app().options.projectId}.appspot.com',
    );
  }

  /// Uploads [bytes] to [path], trying the configured bucket first and
  /// automatically falling back to the legacy `.appspot.com` bucket when the
  /// server reports the bucket/object location as missing (HTTP 404).
  /// Remembers which bucket worked so later uploads skip the dead one.
  Future<String> _uploadBytes({
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final hasAltBucket = Firebase.app().options.projectId.isNotEmpty;
    final candidates = _preferAltBucket
        ? <FirebaseStorage>[_altBucket]
        : <FirebaseStorage>[
            _storage,
            if (hasAltBucket) _altBucket,
          ];

    Object? lastError;
    for (final st in candidates) {
      try {
        final ref = st.ref().child(path);
        await ref
            .putData(bytes, SettableMetadata(contentType: contentType))
            .timeout(const Duration(seconds: 30));

        // getDownloadURL can race object visibility right after putData —
        // retry briefly before giving up on this bucket.
        Object? urlError;
        for (var attempt = 0; attempt < 5; attempt++) {
          try {
            final url =
                await ref.getDownloadURL().timeout(const Duration(seconds: 10));
            _preferAltBucket = !identical(st, _storage);
            return url;
          } catch (e) {
            urlError = e;
            await Future.delayed(const Duration(milliseconds: 800));
          }
        }
        lastError = urlError;
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? StateError('Storage upload failed for $path.');
  }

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
    final ext = file.name.split('.').last.toLowerCase();
    final safeExt = (ext == 'png' || ext == 'webp' || ext == 'jpeg') ? ext : 'jpg';
    final path =
        'landmarks/${DateTime.now().millisecondsSinceEpoch}.$safeExt';
    try {
      return await _uploadBytes(
        path: path,
        bytes: Uint8List.fromList(bytes),
        contentType: 'image/$safeExt',
      );
    } catch (_) {
      // Storage unavailable (not provisioned / rules deny) — embed a compact
      // data URI in the Firestore document instead, like community photos.
      final compact = await ensureCompactImageBytes(
        Uint8List.fromList(bytes),
        ext: safeExt,
      );
      return encodeImageDataUri(compact.bytes, ext: compact.ext);
    }
  }

  /// Uploads a tour guide profile photo to `guide_profiles/{userId}/profile.jpg`.
  Future<String> uploadGuideProfilePhoto(String userId, XFile file) async {
    final bytes = await file.readAsBytes();
    final ext = file.name.split('.').last.toLowerCase();
    final safeExt = (ext == 'png' || ext == 'webp' || ext == 'jpeg') ? ext : 'jpg';
    final path = 'guide_profiles/$userId/profile.$safeExt';
    return _uploadBytes(
      path: path,
      bytes: Uint8List.fromList(bytes),
      contentType: 'image/$safeExt',
    );
  }

  /// Uploads a service provider photo (business gallery or service option) to
  /// `provider_profiles/{providerId}/{timestamp}.{ext}`.
  Future<String> uploadProviderPhoto(String providerId, XFile file) async {
    final bytes = await file.readAsBytes();
    final ext = file.name.split('.').last.toLowerCase();
    final safeExt = (ext == 'png' || ext == 'webp' || ext == 'jpeg') ? ext : 'jpg';
    final path = 'provider_profiles/$providerId/${DateTime.now().millisecondsSinceEpoch}.$safeExt';
    return _uploadBytes(
      path: path,
      bytes: Uint8List.fromList(bytes),
      contentType: 'image/$safeExt',
    );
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
      return await _uploadBytes(
        path: path,
        bytes: Uint8List.fromList(bytes),
        contentType: 'image/$safeExt',
      ).timeout(const Duration(seconds: 20));
    } catch (_) {
      final compact = await ensureCompactImageBytes(
        Uint8List.fromList(bytes),
        ext: safeExt,
      );
      return encodeImageDataUri(compact.bytes, ext: compact.ext);
    }
  }
}
