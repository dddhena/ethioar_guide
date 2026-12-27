import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized API and Payment Gateway Configuration.
/// All sensitive keys are configured at runtime via the In-App Settings UI,
/// synced across devices via Cloud Firestore (`app_config/runtime_settings`) and
/// cached locally in SharedPreferences so configuring a key on one phone makes
/// it work on every other phone automatically.
class ApiConfig {
  static const String cloudCollection = 'app_config';
  static const String cloudDocId = 'runtime_settings';

  static StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _cloudConfigSub;
  static StreamSubscription<User?>? _authSyncSub;
  static Future<bool>? _pendingCloudSync;
  static bool _hasSyncedFromCloud = false;
  static bool _listenersStarted = false;
  static const String _prefGeminiKey = 'api_cfg_gemini_key';
  static const String _prefGeminiModel = 'api_cfg_gemini_model';
  static const String _prefChapaSecretKey = 'api_cfg_chapa_secret_key';
  static const String _prefChapaPublicKey = 'api_cfg_chapa_public_key';
  static const String _prefChapaSandbox = 'api_cfg_chapa_sandbox';
  static const String _prefOsmTileUrl = 'api_cfg_osm_tile_url';
  static const String _prefOsmApiKey = 'api_cfg_osm_api_key';
  static const String _prefOsrmRoutingUrl = 'api_cfg_osrm_routing_url';
  static const String _prefOsmUserAgent = 'api_cfg_osm_user_agent';

  /// Loads persisted runtime gateway/API settings from SharedPreferences.
  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _customGeminiKey = prefs.getString(_prefGeminiKey);
      _selectedGeminiModel = prefs.getString(_prefGeminiModel);

      _chapaSecretKey = prefs.getString(_prefChapaSecretKey);
      _chapaPublicKey = prefs.getString(_prefChapaPublicKey);
      if (prefs.containsKey(_prefChapaSandbox)) {
        _chapaSandbox = prefs.getBool(_prefChapaSandbox) ?? true;
      }

      _osmTileUrl = prefs.getString(_prefOsmTileUrl);
      _osmApiKey = prefs.getString(_prefOsmApiKey);
      _osrmRoutingUrl = prefs.getString(_prefOsrmRoutingUrl);
      _osmUserAgent = prefs.getString(_prefOsmUserAgent);
    } catch (_) {}
  }

  static Future<void> _saveString(String key, String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null || value.trim().isEmpty) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, value.trim());
      }
    } catch (_) {}
  }

  static Future<void> _saveBool(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }

  // ===========================================================================
  // 1. GEMINI AI CONFIGURATION
  // ===========================================================================
  static String? _customGeminiKey;
  static set customApiKey(String? key) {
    _customGeminiKey = key;
    unawaited(_saveString(_prefGeminiKey, key));
  }

  static String? _selectedGeminiModel;
  static String get selectedGeminiModel => _selectedGeminiModel ?? 'gemini-2.5-flash';
  static set selectedGeminiModel(String? model) {
    _selectedGeminiModel = model;
    unawaited(_saveString(_prefGeminiModel, model));
  }

  static String get geminiApiKey {
    if (_customGeminiKey != null && _customGeminiKey!.trim().isNotEmpty) {
      return _customGeminiKey!.trim();
    }
    const envKey = String.fromEnvironment(
      'GEMINI_API_KEY',
      defaultValue: '',
    );
    return envKey;
  }

  static bool get hasGeminiKey =>
      geminiApiKey.isNotEmpty && geminiApiKey != 'YOUR_GEMINI_API_KEY';
  // ===========================================================================
  // 2. CHAPA PAYMENT GATEWAY CONFIGURATION (chapa.co)
  // ===========================================================================
  // Chapa API v2 (accounts created at chapa.co / dashboard.chapa.global).
  // Legacy v1 keys (CHASECK_/CHAPUB_) use https://api.chapa.co/v1 instead.
  static const String chapaBaseUrl = 'https://api.chapa.global/v2';
  static const String chapaPortalUrl = 'https://dashboard.chapa.global';
  static const String chapaDefaultReturnUrl =
      'https://ethioar-guide.firebaseapp.com/chapa/return';
  static const String chapaDefaultCallbackUrl =
      'https://ethioar-guide.firebaseapp.com/chapa/callback';

  static String? _chapaSecretKey;
  static String? _chapaPublicKey;
  static bool _chapaSandbox = true;

  static String get chapaSecretKey {
    if (_chapaSecretKey != null && _chapaSecretKey!.trim().isNotEmpty) {
      return _chapaSecretKey!.trim();
    }
    return const String.fromEnvironment('CHAPA_SECRET_KEY', defaultValue: '');
  }

  static String get chapaPublicKey {
    if (_chapaPublicKey != null && _chapaPublicKey!.trim().isNotEmpty) {
      return _chapaPublicKey!.trim();
    }
    return const String.fromEnvironment('CHAPA_PUBLIC_KEY', defaultValue: '');
  }

  static bool get isChapaSandbox => _chapaSandbox;

  static bool get hasChapaKeys => chapaSecretKey.isNotEmpty;

  static void setChapaConfig({
    String? secretKey,
    String? publicKey,
    bool isSandbox = true,
  }) {
    if (secretKey != null) {
      _chapaSecretKey = secretKey;
      unawaited(_saveString(_prefChapaSecretKey, secretKey));
    }
    if (publicKey != null) {
      _chapaPublicKey = publicKey;
      unawaited(_saveString(_prefChapaPublicKey, publicKey));
    }
    _chapaSandbox = isSandbox;
    unawaited(_saveBool(_prefChapaSandbox, isSandbox));
  }

  static void clearChapaConfig() {
    _chapaSecretKey = null;
    _chapaPublicKey = null;
    _chapaSandbox = true;
    unawaited(_saveString(_prefChapaSecretKey, null));
    unawaited(_saveString(_prefChapaPublicKey, null));
    unawaited(_saveBool(_prefChapaSandbox, true));
  }

  // ===========================================================================
  // 3. OPENSTREETMAP & MAPPING CONFIGURATION
  // ===========================================================================
  static String? _osmTileUrl;
  static String? _osmApiKey;
  static String? _osrmRoutingUrl;
  static String? _osmUserAgent;

  static String get osmTileUrl {
    if (_osmTileUrl != null && _osmTileUrl!.trim().isNotEmpty) {
      return _osmTileUrl!.trim();
    }
    return const String.fromEnvironment(
      'OSM_TILE_URL',
      defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    );
  }

  /// Resolved tile URL (automatically injecting apiKey if {apiKey} placeholder is present)
  static String get resolvedTileUrl {
    var url = osmTileUrl;
    final key = osmApiKey;
    if (key.isNotEmpty) {
      if (url.contains('{apiKey}')) {
        url = url.replaceAll('{apiKey}', key);
      } else if (url.contains('{key}')) {
        url = url.replaceAll('{key}', key);
      } else if (url.contains('api_key=')) {
        // already has param
      } else {
        url = url.contains('?') ? '$url&api_key=$key' : '$url?api_key=$key';
      }
    }
    return url;
  }

  static String get osmApiKey {
    if (_osmApiKey != null && _osmApiKey!.trim().isNotEmpty) {
      return _osmApiKey!.trim();
    }
    return const String.fromEnvironment('OSM_API_KEY', defaultValue: '');
  }

  static String get osrmRoutingUrl {
    if (_osrmRoutingUrl != null && _osrmRoutingUrl!.trim().isNotEmpty) {
      var url = _osrmRoutingUrl!.trim();
      if (url.endsWith('/')) url = url.substring(0, url.length - 1);
      return url;
    }
    return const String.fromEnvironment(
      'OSRM_ROUTING_URL',
      defaultValue: 'https://router.project-osrm.org',
    );
  }

  static String get osmUserAgent {
    if (_osmUserAgent != null && _osmUserAgent!.trim().isNotEmpty) {
      return _osmUserAgent!.trim();
    }
    return const String.fromEnvironment(
      'OSM_USER_AGENT',
      defaultValue: 'com.example.ethioar_guide',
    );
  }

  static void setOsmConfig({
    String? tileUrl,
    String? apiKey,
    String? routingUrl,
    String? userAgent,
  }) {
    if (tileUrl != null) {
      _osmTileUrl = tileUrl;
      unawaited(_saveString(_prefOsmTileUrl, tileUrl));
    }
    if (apiKey != null) {
      _osmApiKey = apiKey;
      unawaited(_saveString(_prefOsmApiKey, apiKey));
    }
    if (routingUrl != null) {
      _osrmRoutingUrl = routingUrl;
      unawaited(_saveString(_prefOsrmRoutingUrl, routingUrl));
    }
    if (userAgent != null) {
      _osmUserAgent = userAgent;
      unawaited(_saveString(_prefOsmUserAgent, userAgent));
    }
  }

  static void clearOsmConfig() {
    _osmTileUrl = null;
    _osmApiKey = null;
    _osrmRoutingUrl = null;
    _osmUserAgent = null;
    unawaited(_saveString(_prefOsmTileUrl, null));
    unawaited(_saveString(_prefOsmApiKey, null));
    unawaited(_saveString(_prefOsrmRoutingUrl, null));
    unawaited(_saveString(_prefOsmUserAgent, null));
  }

  // ===========================================================================
  // 4. PRESET LOADER FOR FREE SANDBOX / TEST ENVIRONMENTS
  // ===========================================================================
  /// Pre-loads standard sandbox development presets so developers & tourists can test right away
  static void loadSandboxPresets() {
    setOsmConfig(
      tileUrl: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      routingUrl: 'https://router.project-osrm.org',
      userAgent: 'com.example.ethioar_guide',
    );
  }

  // ===========================================================================
  // 5. CROSS-DEVICE CLOUD FIRESTORE SYNC (`app_config/runtime_settings`)
  // ===========================================================================

  /// Serializes current runtime API & gateway config for Cloud Firestore sync.
  static Map<String, dynamic> toCloudMap() {
    return {
      'geminiApiKey': geminiApiKey,
      'selectedGeminiModel': selectedGeminiModel,
      'chapaSecretKey': chapaSecretKey,
      'chapaPublicKey': chapaPublicKey,
      'chapaSandbox': _chapaSandbox,
      'osmTileUrl': osmTileUrl,
      'osmApiKey': osmApiKey,
      'osrmRoutingUrl': osrmRoutingUrl,
      'osmUserAgent': osmUserAgent,
    };
  }

  /// Applies remote config values from Cloud Firestore into memory (and caches in
  /// `SharedPreferences` when [persistLocally] is true).
  static void applyRemoteMap(
    Map<String, dynamic> data, {
    bool persistLocally = true,
  }) {
    String? nonEmptyStr(String key) {
      final raw = data[key];
      if (raw is String && raw.trim().isNotEmpty) return raw.trim();
      return null;
    }

    final gKey = nonEmptyStr('geminiApiKey');
    if (gKey != null) {
      _customGeminiKey = gKey;
      if (persistLocally) unawaited(_saveString(_prefGeminiKey, gKey));
    }

    final gModel = nonEmptyStr('selectedGeminiModel');
    if (gModel != null) {
      _selectedGeminiModel = gModel;
      if (persistLocally) unawaited(_saveString(_prefGeminiModel, gModel));
    }

    final cSecret = nonEmptyStr('chapaSecretKey');
    final cPublic = nonEmptyStr('chapaPublicKey');
    final cSandbox = data['chapaSandbox'];
    if (cSecret != null) {
      _chapaSecretKey = cSecret;
      if (persistLocally) unawaited(_saveString(_prefChapaSecretKey, cSecret));
    }
    if (cPublic != null) {
      _chapaPublicKey = cPublic;
      if (persistLocally) unawaited(_saveString(_prefChapaPublicKey, cPublic));
    }
    if (cSandbox is bool) {
      _chapaSandbox = cSandbox;
      if (persistLocally) unawaited(_saveBool(_prefChapaSandbox, cSandbox));
    }

    final oTile = nonEmptyStr('osmTileUrl');
    final oKey = nonEmptyStr('osmApiKey');
    final oRoute = nonEmptyStr('osrmRoutingUrl');
    final oAgent = nonEmptyStr('osmUserAgent');
    if (oTile != null) {
      _osmTileUrl = oTile;
      if (persistLocally) unawaited(_saveString(_prefOsmTileUrl, oTile));
    }
    if (oKey != null) {
      _osmApiKey = oKey;
      if (persistLocally) unawaited(_saveString(_prefOsmApiKey, oKey));
    }
    if (oRoute != null) {
      _osrmRoutingUrl = oRoute;
      if (persistLocally) unawaited(_saveString(_prefOsrmRoutingUrl, oRoute));
    }
    if (oAgent != null) {
      _osmUserAgent = oAgent;
      if (persistLocally) unawaited(_saveString(_prefOsmUserAgent, oAgent));
    }
  }

  /// Publishes current runtime settings to Cloud Firestore so every phone receives them.
  static Future<({bool saved, String? error})> saveToCloud() async {
    try {
      if (Firebase.apps.isEmpty) {
        return (saved: false, error: 'Firebase not initialized');
      }
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      await FirebaseFirestore.instance
          .collection(cloudCollection)
          .doc(cloudDocId)
          .set({
        ...toCloudMap(),
        if (uid.isNotEmpty) 'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 8));
      _hasSyncedFromCloud = true;
      return (saved: true, error: null);
    } catch (e) {
      return (saved: false, error: e.toString());
    }
  }

  /// Pulls shared runtime settings from Cloud Firestore into memory & `SharedPreferences`.
  static Future<bool> syncFromCloud() async {
    try {
      if (Firebase.apps.isEmpty) return false;
      final snap = await FirebaseFirestore.instance
          .collection(cloudCollection)
          .doc(cloudDocId)
          .get()
          .timeout(const Duration(seconds: 5));
      if (snap.exists && snap.data() != null) {
        applyRemoteMap(snap.data()!);
        _hasSyncedFromCloud = true;
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Ensures Cloud settings are fetched if not yet cached locally on this phone.
  static Future<void> ensureCloudConfigSynced() async {
    if (hasGeminiKey && _hasSyncedFromCloud) return;
    if (_pendingCloudSync != null) {
      await _pendingCloudSync;
      return;
    }
    final fut = syncFromCloud();
    _pendingCloudSync = fut;
    try {
      await fut;
    } finally {
      _pendingCloudSync = null;
    }
  }

  static void _attachFirestoreConfigStream() {
    if (Firebase.apps.isEmpty) return;
    _cloudConfigSub?.cancel();
    _cloudConfigSub = FirebaseFirestore.instance
        .collection(cloudCollection)
        .doc(cloudDocId)
        .snapshots()
        .listen(
      (snap) {
        if (snap.exists && snap.data() != null) {
          applyRemoteMap(snap.data()!);
          _hasSyncedFromCloud = true;
        }
      },
      onError: (_) {},
    );
  }

  /// Starts initial cloud sync + real-time listeners (including post-login refresh
  /// if Firestore rules require `request.auth != null` to read `app_config`).
  static Future<void> syncFromCloudAndListen() async {
    if (Firebase.apps.isEmpty) return;
    if (!_listenersStarted) {
      _listenersStarted = true;
      _authSyncSub?.cancel();
      _authSyncSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user != null) {
          unawaited(syncFromCloud());
          _attachFirestoreConfigStream();
        }
      });
    }
    _attachFirestoreConfigStream();
    await syncFromCloud();
  }

  /// Resets in-memory state cleanly for isolated unit tests.
  static void resetForTest() {
    _customGeminiKey = null;
    _selectedGeminiModel = null;
    _chapaSecretKey = null;
    _chapaPublicKey = null;
    _chapaSandbox = true;
    _osmTileUrl = null;
    _osmApiKey = null;
    _osrmRoutingUrl = null;
    _osmUserAgent = null;
    _hasSyncedFromCloud = false;
  }
}
