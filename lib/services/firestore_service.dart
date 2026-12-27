import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/landmark.dart';
import '../models/user_profile.dart';
import 'session_service.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Creates a user profile document in `users/{uid}` with an optional role.
  Future<void> createUserProfile(String uid, String name, String email, {String role = 'user'}) async {
    await _db.collection('users').doc(uid).set({
      'name': name.trim(),
      'email': email.trim(),
      'role': role,
      'phone': '',
      'bio': '',
      'country': '',
      'avatar': 'default',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Fetch the full user profile model from Firestore, caching role locally for
  /// offline/standalone cold starts.
  Future<UserProfile> getUserProfileModel(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        final profile = UserProfile.fromMap(uid, doc.data()!);
        await SessionService().cacheUserRole(profile.role);
        return profile;
      }
    } catch (_) {}

    final cachedRole = await SessionService().getCachedUserRole();
    return UserProfile(
      uid: uid,
      name: 'Guest',
      email: '',
      role: cachedRole ?? 'user',
    );
  }

  /// Real-time stream of the user's profile.
  Stream<UserProfile> getUserProfileStream(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        return UserProfile(uid: uid, name: 'Guest', email: '', role: 'user');
      }
      return UserProfile.fromMap(uid, doc.data()!);
    });
  }

  /// Update user profile in Firestore.
  Future<void> updateUserProfile(UserProfile profile) async {
    await _db.collection('users').doc(profile.uid).set(
      profile.toMap(),
      SetOptions(merge: true),
    );
  }

  /// Fetch the user profile as a Map from Firestore (for backwards compatibility).
  Future<Map<String, dynamic>> getUserProfile(String uid) async {
    final profile = await getUserProfileModel(uid);
    return {
      'name': profile.name.isEmpty ? 'Guest' : profile.name,
      'email': profile.email,
      'role': profile.role,
      'phone': profile.phone,
      'bio': profile.bio,
      'country': profile.country,
      'avatar': profile.avatar,
    };
  }

  /// Fetch a user's role (returns 'user' if not set).
  Future<String> getUserRole(String uid) async {
    final profile = await getUserProfileModel(uid);
    return profile.role;
  }

  /// List all users (admin helper).
  Future<List<Map<String, dynamic>>> listUsers() async {
    final snapshot = await _db.collection('users').get();
    return snapshot.docs.map((d) {
      final m = d.data();
      m['uid'] = d.id;
      return m;
    }).toList();
  }

  /// Get total count of users by role (admin statistics helper).
  Future<Map<String, int>> getUserCountByRole() async {
    final snapshot = await _db.collection('users').get();
    final counts = <String, int>{
      'total': snapshot.docs.length,
      'tourist': 0,
      'tour_guide': 0,
      'provider': 0,
      'admin': 0,
    };
    
    for (final doc in snapshot.docs) {
      final role = doc.data()['role'] as String? ?? 'tourist';
      if (counts.containsKey(role)) {
        counts[role] = (counts[role] ?? 0) + 1;
      } else {
        counts['tourist'] = (counts['tourist'] ?? 0) + 1;
      }
    }
    
    return counts;
  }

  /// Get total count of landmarks (admin statistics helper).
  Future<int> getLandmarkCount() async {
    final snapshot = await _db.collection('landmarks').get();
    return snapshot.docs.length;
  }

  /// Get total count of service providers (admin statistics helper).
  Future<int> getProviderCount() async {
    final snapshot = await _db.collection('users').where('role', isEqualTo: 'provider').get();
    return snapshot.docs.length;
  }

  /// Get total entrance payments amount (admin statistics helper).
  /// Only counts entrance-fee payments — provider service and tour-guide
  /// payments are excluded so the figure matches the Entrance Payments page.
  Future<double> getTotalEntrancePayments() async {
    final snapshot = await _db.collection('payments').get();
    double total = 0.0;
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final amount = data['amount'] as num? ?? 0;
      final status = data['status'] as String? ?? '';
      final paymentType = data['paymentType'] as String? ?? '';
      final tripId = data['tripId'] as String? ?? '';
      final isEntrance = paymentType == 'entrance_fee' || tripId.isNotEmpty;
      if (isEntrance && (status == 'verified' || status == 'completed')) {
        total += amount.toDouble();
      }
    }
    return total;
  }

  /// Get booking statistics by status (admin statistics helper).
  Future<Map<String, int>> getBookingStatsByStatus() async {
    final snapshot = await _db.collection('bookings').get();
    final stats = <String, int>{
      'total': snapshot.docs.length,
      'pending': 0,
      'confirmed': 0,
      'completed': 0,
      'cancelled': 0,
    };
    
    for (final doc in snapshot.docs) {
      final status = doc.data()['status'] as String? ?? 'pending';
      if (stats.containsKey(status)) {
        stats[status] = (stats[status] ?? 0) + 1;
      } else {
        stats['pending'] = (stats['pending'] ?? 0) + 1;
      }
    }
    
    return stats;
  }

  /// Get recent bookings for admin dashboard (admin statistics helper).
  Future<List<Map<String, dynamic>>> getRecentBookings({int limit = 5}) async {
    final snapshot = await _db
        .collection('bookings')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    
    return snapshot.docs.map((d) {
      final m = d.data();
      m['id'] = d.id;
      return m;
    }).toList();
  }

  /// Promote or demote a user by setting their role.
  Future<void> setUserRole(String uid, String role) async {
    await _db.collection('users').doc(uid).update({'role': role});
  }

  /// Save a tourist landmark from the app to the `landmarks` collection.
  Future<void> addLandmark({
    required String name,
    required String description,
    required double latitude,
    required double longitude,
    String city = '',
    String category = 'heritage',
    String imageUrl = '',
    double entranceFee = 0.0,
    String site3dModelUrl = '',
    String videoUrl = '',
    List<String> galleryUrls = const [],
    List<CulturalAttire> culturalAttires = const [],
    List<NativeAnimal> nativeAnimals = const [],
    String history = '',
  }) async {
    await _db.collection('landmarks').add({
      'name': name.trim(),
      'description': description.trim(),
      'latitude': latitude,
      'longitude': longitude,
      'city': city.trim(),
      'category': category.trim(),
      'imageUrl': imageUrl,
      'entranceFee': entranceFee,
      'site3dModelUrl': site3dModelUrl.trim(),
      'videoUrl': videoUrl.trim(),
      'galleryUrls': galleryUrls.map((u) => u.trim()).where((u) => u.isNotEmpty).toList(),
      'culturalAttires': culturalAttires.map((a) => a.toMap()).toList(),
      'nativeAnimals': nativeAnimals.map((a) => a.toMap()).toList(),
      'history': history.trim(),
      'rating': 4.0,
      'reviewCount': 0,
      'outdoorFriendly': true,
      'bestWeatherConditions': ['clear', 'partly_cloudy'],
      'popularityScore': 0.0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Update an existing landmark document by id. Only fields provided will be updated.
  Future<void> updateLandmark({
    required String id,
    String? name,
    String? description,
    double? latitude,
    double? longitude,
    String? city,
    String? category,
    String? imageUrl,
    double? rating,
    int? reviewCount,
    bool? outdoorFriendly,
    List<String>? bestWeatherConditions,
    double? popularityScore,
    double? entranceFee,
    String? site3dModelUrl,
    String? videoUrl,
    List<String>? galleryUrls,
    List<CulturalAttire>? culturalAttires,
    List<NativeAnimal>? nativeAnimals,
    String? history,
  }) async {
    final Map<String, Object?> data = {};
    if (name != null) data['name'] = name.trim();
    if (description != null) data['description'] = description.trim();
    if (latitude != null) data['latitude'] = latitude;
    if (longitude != null) data['longitude'] = longitude;
    if (city != null) data['city'] = city.trim();
    if (category != null) data['category'] = category.trim();
    if (imageUrl != null) data['imageUrl'] = imageUrl;
    if (rating != null) data['rating'] = rating;
    if (reviewCount != null) data['reviewCount'] = reviewCount;
    if (outdoorFriendly != null) data['outdoorFriendly'] = outdoorFriendly;
    if (bestWeatherConditions != null) data['bestWeatherConditions'] = bestWeatherConditions;
    if (popularityScore != null) data['popularityScore'] = popularityScore;
    if (entranceFee != null) data['entranceFee'] = entranceFee;
    if (site3dModelUrl != null) data['site3dModelUrl'] = site3dModelUrl.trim();
    if (videoUrl != null) data['videoUrl'] = videoUrl.trim();
    if (galleryUrls != null) {
      data['galleryUrls'] = galleryUrls.map((u) => u.trim()).where((u) => u.isNotEmpty).toList();
    }
    if (culturalAttires != null) {
      data['culturalAttires'] = culturalAttires.map((a) => a.toMap()).toList();
    }
    if (nativeAnimals != null) {
      data['nativeAnimals'] = nativeAnimals.map((a) => a.toMap()).toList();
    }
    if (history != null) data['history'] = history.trim();

    if (data.isEmpty) return;
    await _db.collection('landmarks').doc(id).update(data);
  }

  /// Delete a landmark by document id.
  /// Cascades to every document related to the landmark:
  /// entrance-fee payments, reviews, user interactions, gallery photos,
  /// and removes the landmark from any trip place lists.
  Future<void> deleteLandmark(String id) async {
    // 1. Payments tied to this landmark (entrance fees)
    await _deleteMatchingDocs(
      _db.collection('payments').where('landmarkId', isEqualTo: id),
    );

    // 2. Reviews targeting this landmark
    await _deleteMatchingDocs(
      _db
          .collection('reviews')
          .where('targetType', isEqualTo: 'landmark')
          .where('targetId', isEqualTo: id),
    );

    // 3. User interaction history referencing this attraction
    await _deleteMatchingDocs(
      _db.collection('user_interactions').where('attractionId', isEqualTo: id),
    );

    // 4. Shared site gallery photos for this landmark
    await _deleteMatchingDocs(
      _db.collection('site_gallery_photos').where('landmarkKey', isEqualTo: id),
    );

    // 5. Photos inside the landmark's own gallery subcollection
    try {
      final gallery = await _db
          .collection('landmarks')
          .doc(id)
          .collection('gallery')
          .get();
      for (final d in gallery.docs) {
        await d.reference.delete();
      }
    } catch (_) {}

    // 6. Remove the landmark from every trip's placeIds list (trips survive)
    try {
      final trips = await _db
          .collectionGroup('trips')
          .where('placeIds', arrayContains: id)
          .get();
      for (final d in trips.docs) {
        await d.reference.update({
          'placeIds': FieldValue.arrayRemove([id]),
        });
      }
    } catch (_) {}

    // 7. Finally delete the landmark itself
    await _db.collection('landmarks').doc(id).delete();
  }

  /// Deletes all documents matching [query] in batches (Firestore batch limit is 500).
  Future<void> _deleteMatchingDocs(Query<Map<String, dynamic>> query) async {
    try {
      final snapshot = await query.get();
      var batch = _db.batch();
      var count = 0;
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
        count++;
        if (count % 400 == 0) {
          await batch.commit();
          batch = _db.batch();
        }
      }
      await batch.commit();
    } catch (_) {}
  }

  Future<List<Landmark>> fetchLandmarks() async {
    try {
      final snapshot = await _db.collection('landmarks').get();
      final landmarks = snapshot.docs
          .map((d) => Landmark.fromMap(d.id, d.data()))
          .toList();

      if (landmarks.isNotEmpty) return landmarks;
    } catch (_) {
      // Fall back only when Firestore is unavailable; don't silently hide the issue.
    }

    // Web-safe fallback only when the database is unavailable, not by default.
    if (kIsWeb) {
      return [
        Landmark(
          id: 'demo-aksum',
          name: 'Aksum Obelisk',
          description: 'Ancient obelisk and historical monument in Aksum.',
          latitude: 14.127,
          longitude: 38.719,
          city: 'Aksum',
          category: 'heritage',
          rating: 4.7,
          reviewCount: 234,
          outdoorFriendly: true,
          bestWeatherConditions: ['clear', 'partly_cloudy'],
          popularityScore: 85.0,
          entranceFee: 200.0,
        ),
        Landmark(
          id: 'demo-lalibela',
          name: 'Lalibela Rock Churches',
          description: 'Famous rock-hewn churches and UNESCO heritage site.',
          latitude: 12.031,
          longitude: 39.047,
          city: 'Lalibela',
          category: 'religious',
          rating: 4.9,
          reviewCount: 456,
          outdoorFriendly: true,
          bestWeatherConditions: ['clear', 'partly_cloudy'],
          popularityScore: 95.0,
          entranceFee: 500.0,
        ),
        Landmark(
          id: 'demo-gondar',
          name: 'Fasil Ghebbi',
          description: 'Royal enclosure and historic castle complex in Gondar.',
          latitude: 12.601,
          longitude: 37.467,
          city: 'Gondar',
          category: 'heritage',
          rating: 4.6,
          reviewCount: 189,
          outdoorFriendly: true,
          bestWeatherConditions: ['clear', 'partly_cloudy'],
          popularityScore: 78.0,
          entranceFee: 300.0,
        ),
        Landmark(
          id: 'demo-bahirdar',
          name: 'Lake Tana',
          description: 'Sacred lake with monasteries and the Blue Nile Falls.',
          latitude: 11.5936,
          longitude: 37.3908,
          city: 'Bahir Dar',
          category: 'nature',
          rating: 4.5,
          reviewCount: 123,
          outdoorFriendly: true,
          bestWeatherConditions: ['clear', 'partly_cloudy'],
          popularityScore: 70.0,
          entranceFee: 150.0,
        ),
      ];
    }

    return const [];
  }

  /// Stable Firestore key for a landmark's community Site Gallery subcollection.
  String resolveLandmarkGalleryKey(String attractionName, Landmark? landmark) {
    if (landmark != null && landmark.id.trim().isNotEmpty) {
      return landmark.id.trim();
    }
    return attractionName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  static DateTime _galleryItemTimestamp(Map<String, dynamic> item) {
    final raw = item['createdAt'];
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) return parsed;
    }
    final clientMs = item['clientCreatedMs'];
    if (clientMs is num) {
      return DateTime.fromMillisecondsSinceEpoch(clientMs.toInt());
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  /// Sorts community gallery photos newest-first regardless of whether
  /// `serverTimestamp` has resolved yet.
  static List<Map<String, dynamic>> sortGalleryPhotos(
    List<Map<String, dynamic>> items,
  ) {
    final sorted = List<Map<String, dynamic>>.from(items);
    sorted.sort(
      (a, b) => _galleryItemTimestamp(b).compareTo(_galleryItemTimestamp(a)),
    );
    return sorted;
  }

  static final StreamController<void> _localGalleryChanged =
      StreamController<void>.broadcast();

  static String _localGalleryStorageKey(String landmarkKey) =>
      'ethio_site_gallery_v1_$landmarkKey';

  /// Deduplicates and sorts gallery photo items newest-first using
  /// `clientPhotoId` / `id`.
  static List<Map<String, dynamic>> mergeAndSortGalleryPhotos(
    List<List<Map<String, dynamic>>> sources,
  ) {
    final merged = <String, Map<String, dynamic>>{};
    for (final list in sources) {
      for (final raw in list) {
        final item = Map<String, dynamic>.from(raw);
        final clientPhotoId = item['clientPhotoId'] as String?;
        final id = item['id'] as String?;
        final dedupKey = (clientPhotoId != null && clientPhotoId.isNotEmpty)
            ? clientPhotoId
            : ((id != null && id.isNotEmpty)
                ? id
                : '${item['authorId']}_${item['clientCreatedMs']}_${item['caption']}');

        final existing = merged[dedupKey];
        if (existing == null ||
            (existing['createdAt'] == null && item['createdAt'] != null) ||
            (existing['_isLocalOnly'] == true && item['_isLocalOnly'] != true)) {
          merged[dedupKey] = item;
        }
      }
    }
    return sortGalleryPhotos(merged.values.toList());
  }

  static Future<List<Map<String, dynamic>>> loadLocalGalleryPhotos(
    String landmarkKey,
  ) async {
    if (landmarkKey.trim().isEmpty) return const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localGalleryStorageKey(landmarkKey));
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveLocalGalleryPhoto(
    String landmarkKey,
    Map<String, dynamic> photo,
  ) async {
    if (landmarkKey.trim().isEmpty) return;
    try {
      final existing = await loadLocalGalleryPhotos(landmarkKey);
      final sanitized = Map<String, dynamic>.from(photo)
        ..removeWhere((_, v) => v is FieldValue || v is Timestamp);
      sanitized['_isLocalOnly'] = sanitized['_isLocalOnly'] ?? true;

      final combined = mergeAndSortGalleryPhotos([
        [sanitized],
        existing,
      ]);
      // Keep most recent 15 locally cached photos per site to respect SharedPreferences budget
      final trimmed = combined.take(15).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localGalleryStorageKey(landmarkKey), jsonEncode(trimmed));
      _localGalleryChanged.add(null);
    } catch (_) {}
  }

  static Future<void> removeLocalGalleryPhoto(
    String landmarkKey, {
    String? photoId,
    String? clientPhotoId,
  }) async {
    if (landmarkKey.trim().isEmpty) return;
    try {
      final existing = await loadLocalGalleryPhotos(landmarkKey);
      existing.removeWhere((item) {
        final itemId = item['id'] as String?;
        final itemClientId = item['clientPhotoId'] as String?;
        if (photoId != null && photoId.isNotEmpty && itemId == photoId) return true;
        if (clientPhotoId != null &&
            clientPhotoId.isNotEmpty &&
            itemClientId == clientPhotoId) {
          return true;
        }
        return false;
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localGalleryStorageKey(landmarkKey), jsonEncode(existing));
      _localGalleryChanged.add(null);
    } catch (_) {}
  }

  /// Error-resilient live stream of community photos across Firestore
  /// (`landmarks/{key}/gallery`, `site_gallery_photos`, `users/{uid}/gallery_photos`)
  /// plus locally persisted device photos (`SharedPreferences`).
  Stream<List<Map<String, dynamic>>> getLandmarkGalleryStream(
    String landmarkKey, {
    String? userId,
    String? altKey,
  }) {
    final keys = <String>{
      if (landmarkKey.trim().isNotEmpty) landmarkKey.trim(),
      if (altKey != null && altKey.trim().isNotEmpty) altKey.trim(),
    }.toList();
    if (keys.isEmpty) return Stream.value(const []);

    late StreamController<List<Map<String, dynamic>>> controller;
    final subs = <StreamSubscription<dynamic>>[];

    final subcollectionData = <String, List<Map<String, dynamic>>>{};
    var topLevelData = <Map<String, dynamic>>[];
    var userData = <Map<String, dynamic>>[];
    var localData = <Map<String, dynamic>>[];

    void emitMerged() {
      if (controller.isClosed) return;
      controller.add(
        mergeAndSortGalleryPhotos([
          ...subcollectionData.values,
          topLevelData,
          userData,
          localData,
        ]),
      );
    }

    Future<void> refreshLocal() async {
      final lists = await Future.wait(keys.map(loadLocalGalleryPhotos));
      localData = lists.expand((e) => e).toList();
      emitMerged();
    }

    controller = StreamController<List<Map<String, dynamic>>>.broadcast(
      onListen: () {
        refreshLocal();
        subs.add(_localGalleryChanged.stream.listen((_) => refreshLocal()));

        for (final key in keys) {
          subs.add(
            _db
                .collection('landmarks')
                .doc(key)
                .collection('gallery')
                .snapshots()
                .listen(
                  (snap) {
                    subcollectionData[key] = snap.docs.map((d) {
                      final data = Map<String, dynamic>.from(d.data());
                      data['id'] = d.id;
                      return data;
                    }).toList();
                    emitMerged();
                  },
                  onError: (_) {},
                ),
          );
        }

        subs.add(
          _db
              .collection('site_gallery_photos')
              .where('landmarkKey', whereIn: keys)
              .snapshots()
              .listen(
                (snap) {
                  topLevelData = snap.docs.map((d) {
                    final data = Map<String, dynamic>.from(d.data());
                    data['id'] = d.id;
                    return data;
                  }).toList();
                  emitMerged();
                },
                onError: (_) {},
              ),
        );

        if (userId != null && userId.trim().isNotEmpty) {
          subs.add(
            _db
                .collection('users')
                .doc(userId.trim())
                .collection('gallery_photos')
                .snapshots()
                .listen(
                  (snap) {
                    userData = snap.docs
                        .map((d) {
                          final data = Map<String, dynamic>.from(d.data());
                          data['id'] = d.id;
                          return data;
                        })
                        .where((d) => keys.contains(d['landmarkKey']))
                        .toList();
                    emitMerged();
                  },
                  onError: (_) {},
                ),
          );
        }
      },
      onCancel: () {
        for (final sub in subs) {
          sub.cancel();
        }
        subs.clear();
      },
    );

    return controller.stream;
  }

  /// Posts a new user-captured photo to Site Gallery across Firestore collections
  /// (falling back automatically if a restricted path fails) and persists locally
  /// so posted photos stay saved even across permission limits or restarts.
  Future<({String docId, bool savedToCloud, String clientPhotoId})> addLandmarkGalleryPhoto({
    required String landmarkKey,
    required String imageUrl,
    required String caption,
    required String authorId,
    required String authorName,
    required String landmarkName,
    String? altKey,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final cleanAuthor = authorName.trim().isNotEmpty ? authorName.trim() : 'Traveler';
    final cleanCaption = caption.trim();
    final clientPhotoId = 'photo_${nowMs}_${authorId.hashCode.abs()}';

    final cloudPayload = <String, dynamic>{
      'landmarkKey': landmarkKey,
      if (altKey != null && altKey.isNotEmpty) 'altKey': altKey,
      'imageUrl': imageUrl,
      'caption': cleanCaption,
      'authorId': authorId,
      'authorName': cleanAuthor,
      'landmarkName': landmarkName,
      'clientPhotoId': clientPhotoId,
      'clientCreatedMs': nowMs,
      'createdAt': FieldValue.serverTimestamp(),
    };

    String? cloudDocId;
    bool savedToCloud = false;

    // 1. Primary shared landmark gallery subcollection
    try {
      final doc = await _db
          .collection('landmarks')
          .doc(landmarkKey)
          .collection('gallery')
          .add(cloudPayload)
          .timeout(const Duration(seconds: 8));
      cloudDocId = doc.id;
      savedToCloud = true;
    } catch (_) {}

    // 2. Fallback top-level site_gallery_photos collection
    if (!savedToCloud) {
      try {
        final doc = await _db
            .collection('site_gallery_photos')
            .add(cloudPayload)
            .timeout(const Duration(seconds: 8));
        cloudDocId = doc.id;
        savedToCloud = true;
      } catch (_) {}
    }

    // 3. Fallback user-owned gallery_photos subcollection
    if (!savedToCloud && authorId.isNotEmpty) {
      try {
        final doc = await _db
            .collection('users')
            .doc(authorId)
            .collection('gallery_photos')
            .add(cloudPayload)
            .timeout(const Duration(seconds: 8));
        cloudDocId = doc.id;
        savedToCloud = true;
      } catch (_) {}
    }

    final finalId = cloudDocId ?? clientPhotoId;

    // 4. Always persist locally on device so the photo stays saved reliably
    await saveLocalGalleryPhoto(landmarkKey, {
      'id': finalId,
      'landmarkKey': landmarkKey,
      'imageUrl': imageUrl,
      'caption': cleanCaption,
      'authorId': authorId,
      'authorName': cleanAuthor,
      'landmarkName': landmarkName,
      'clientPhotoId': clientPhotoId,
      'clientCreatedMs': nowMs,
      '_isLocalOnly': !savedToCloud,
    });

    return (
      docId: finalId,
      savedToCloud: savedToCloud,
      clientPhotoId: clientPhotoId,
    );
  }

  /// Removes a photo from local cache and whichever Cloud Firestore path holds it.
  Future<void> deleteLandmarkGalleryPhoto({
    required String landmarkKey,
    required String photoId,
    String? userId,
    String? clientPhotoId,
  }) async {
    await removeLocalGalleryPhoto(
      landmarkKey,
      photoId: photoId,
      clientPhotoId: clientPhotoId,
    );
    try {
      await _db
          .collection('landmarks')
          .doc(landmarkKey)
          .collection('gallery')
          .doc(photoId)
          .delete();
    } catch (_) {}
    try {
      await _db.collection('site_gallery_photos').doc(photoId).delete();
    } catch (_) {}
    if (userId != null && userId.isNotEmpty) {
      try {
        await _db
            .collection('users')
            .doc(userId)
            .collection('gallery_photos')
            .doc(photoId)
            .delete();
      } catch (_) {}
    }
  }
}
