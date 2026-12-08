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
  static const String _prefDarajaKey = 'api_cfg_daraja_key';
  static const String _prefDarajaSecret = 'api_cfg_daraja_secret';
  static const String _prefDarajaPasskey = 'api_cfg_daraja_passkey';
  static const String _prefDarajaShortCode = 'api_cfg_daraja_shortcode';
  static const String _prefDarajaSandbox = 'api_cfg_daraja_sandbox';
  static const String _prefDarajaCallback = 'api_cfg_daraja_callback';
  static const String _prefTelebirrAppId = 'api_cfg_telebirr_app_id';
  static const String _prefTelebirrAppKey = 'api_cfg_telebirr_app_key';
  static const String _prefTelebirrPublicKey = 'api_cfg_telebirr_public_key';
  static const String _prefTelebirrShortCode = 'api_cfg_telebirr_shortcode';
  static const String _prefTelebirrSandbox = 'api_cfg_telebirr_sandbox';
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

      _darajaConsumerKey = prefs.getString(_prefDarajaKey);
      _darajaConsumerSecret = prefs.getString(_prefDarajaSecret);
      _darajaPasskey = prefs.getString(_prefDarajaPasskey);
      _darajaShortCode = prefs.getString(_prefDarajaShortCode);
      if (prefs.containsKey(_prefDarajaSandbox)) {
        _darajaSandbox = prefs.getBool(_prefDarajaSandbox) ?? true;
      }
      _darajaCallbackUrl = prefs.getString(_prefDarajaCallback);

      _telebirrAppId = prefs.getString(_prefTelebirrAppId);
      _telebirrAppKey = prefs.getString(_prefTelebirrAppKey);
      _telebirrPublicKey = prefs.getString(_prefTelebirrPublicKey);
      _telebirrShortCode = prefs.getString(_prefTelebirrShortCode);
      if (prefs.containsKey(_prefTelebirrSandbox)) {
        _telebirrSandbox = prefs.getBool(_prefTelebirrSandbox) ?? true;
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
  // 2. SAFARICOM ETHIOPIA M-PESA CONFIGURATION (developer.safaricom.et)
  // ===========================================================================
  static const String safaricomEtPortalUrl = 'https://developer.safaricom.et/apps';
  static const String safaricomEtSandboxBaseUrl = 'https://apisandbox.safaricom.et';
  static const String safaricomEtLiveBaseUrl = 'https://api.safaricom.et';

  static String? _darajaConsumerKey;
  static String? _darajaConsumerSecret;
  static String? _darajaPasskey;
  static String? _darajaShortCode;
  static bool _darajaSandbox = true;
  static String? _darajaCallbackUrl;

  static String get safaricomPortalUrl => safaricomEtPortalUrl;

  static String get safaricomBaseUrl =>
      _darajaSandbox ? safaricomEtSandboxBaseUrl : safaricomEtLiveBaseUrl;

  static String get darajaConsumerKey {
    if (_darajaConsumerKey != null && _darajaConsumerKey!.trim().isNotEmpty) {
      return _darajaConsumerKey!.trim();
    }
    const etKey = String.fromEnvironment('SAFARICOM_CONSUMER_KEY', defaultValue: '');
    if (etKey.isNotEmpty) return etKey;
    return const String.fromEnvironment('DARAJA_CONSUMER_KEY', defaultValue: '');
  }

  static String get darajaConsumerSecret {
    if (_darajaConsumerSecret != null && _darajaConsumerSecret!.trim().isNotEmpty) {
      return _darajaConsumerSecret!.trim();
    }
    const etSecret = String.fromEnvironment('SAFARICOM_CONSUMER_SECRET', defaultValue: '');
    if (etSecret.isNotEmpty) return etSecret;
    return const String.fromEnvironment('DARAJA_CONSUMER_SECRET', defaultValue: '');
  }

  static String get darajaPasskey {
    if (_darajaPasskey != null && _darajaPasskey!.trim().isNotEmpty) {
      return _darajaPasskey!.trim();
    }
    const etPasskey = String.fromEnvironment('SAFARICOM_PASSKEY', defaultValue: '');
    if (etPasskey.isNotEmpty) return etPasskey;
    return const String.fromEnvironment('DARAJA_PASSKEY', defaultValue: '');
  }

  static String get darajaShortCode {
    if (_darajaShortCode != null && _darajaShortCode!.trim().isNotEmpty) {
      return _darajaShortCode!.trim();
    }
    const etCode = String.fromEnvironment('SAFARICOM_SHORTCODE', defaultValue: '');
    if (etCode.isNotEmpty) return etCode;
    return const String.fromEnvironment('DARAJA_SHORTCODE', defaultValue: '174379');
  }

  static bool get isDarajaSandbox => _darajaSandbox;

  static String get darajaCallbackUrl =>
      _darajaCallbackUrl?.trim().isNotEmpty == true
          ? _darajaCallbackUrl!.trim()
          : 'https://ethioar-guide.firebaseapp.com/api/daraja/callback';

  static bool get hasDarajaKeys =>
      darajaConsumerKey.isNotEmpty && darajaConsumerSecret.isNotEmpty;

  static void setDarajaConfig({
    String? consumerKey,
    String? consumerSecret,
    String? passkey,
    String? shortCode,
    bool isSandbox = true,
    String? callbackUrl,
  }) {
    if (consumerKey != null) {
      _darajaConsumerKey = consumerKey;
      unawaited(_saveString(_prefDarajaKey, consumerKey));
    }
    if (consumerSecret != null) {
      _darajaConsumerSecret = consumerSecret;
      unawaited(_saveString(_prefDarajaSecret, consumerSecret));
    }
    if (passkey != null) {
      _darajaPasskey = passkey;
      unawaited(_saveString(_prefDarajaPasskey, passkey));
    }
    if (shortCode != null) {
      _darajaShortCode = shortCode;
      unawaited(_saveString(_prefDarajaShortCode, shortCode));
    }
    _darajaSandbox = isSandbox;
    unawaited(_saveBool(_prefDarajaSandbox, isSandbox));
    if (callbackUrl != null) {
      _darajaCallbackUrl = callbackUrl;
      unawaited(_saveString(_prefDarajaCallback, callbackUrl));
    }
  }

  static void clearDarajaConfig() {
    _darajaConsumerKey = null;
    _darajaConsumerSecret = null;
    _darajaPasskey = null;
    _darajaShortCode = null;
    _darajaSandbox = true;
    _darajaCallbackUrl = null;
    unawaited(_saveString(_prefDarajaKey, null));
    unawaited(_saveString(_prefDarajaSecret, null));
    unawaited(_saveString(_prefDarajaPasskey, null));
    unawaited(_saveString(_prefDarajaShortCode, null));
    unawaited(_saveBool(_prefDarajaSandbox, true));
    unawaited(_saveString(_prefDarajaCallback, null));
  }

  // ===========================================================================
  // 3. TELEBIRR DEVELOPER GATEWAY CONFIGURATION
  // ===========================================================================
  static String? _telebirrAppId;
  static String? _telebirrAppKey;
  static String? _telebirrPublicKey;
  static String? _telebirrShortCode;
  static bool _telebirrSandbox = true;

  static String get telebirrAppId =>
      _telebirrAppId?.trim() ??
      const String.fromEnvironment('TELEBIRR_APP_ID', defaultValue: '');

  static String get telebirrAppKey =>
      _telebirrAppKey?.trim() ??
      const String.fromEnvironment('TELEBIRR_APP_KEY', defaultValue: '');

  static String get telebirrPublicKey =>
      _telebirrPublicKey?.trim() ??
      const String.fromEnvironment('TELEBIRR_PUBLIC_KEY', defaultValue: '');

  static String get telebirrShortCode =>
      (_telebirrShortCode != null && _telebirrShortCode!.trim().isNotEmpty)
          ? _telebirrShortCode!.trim()
          : const String.fromEnvironment('TELEBIRR_SHORTCODE', defaultValue: '10011');

  static bool get isTelebirrSandbox => _telebirrSandbox;

  static bool get hasTelebirrKeys =>
      telebirrAppId.isNotEmpty && telebirrAppKey.isNotEmpty;

  static void setTelebirrConfig({
    String? appId,
    String? appKey,
    String? publicKey,
    String? shortCode,
    bool isSandbox = true,
  }) {
    if (appId != null) {
      _telebirrAppId = appId;
      unawaited(_saveString(_prefTelebirrAppId, appId));
    }
    if (appKey != null) {
      _telebirrAppKey = appKey;
      unawaited(_saveString(_prefTelebirrAppKey, appKey));
    }
    if (publicKey != null) {
      _telebirrPublicKey = publicKey;
      unawaited(_saveString(_prefTelebirrPublicKey, publicKey));
    }
    if (shortCode != null) {
      _telebirrShortCode = shortCode;
      unawaited(_saveString(_prefTelebirrShortCode, shortCode));
    }
    _telebirrSandbox = isSandbox;
    unawaited(_saveBool(_prefTelebirrSandbox, isSandbox));
  }

  static void clearTelebirrConfig() {
    _telebirrAppId = null;
    _telebirrAppKey = null;
    _telebirrPublicKey = null;
    _telebirrShortCode = null;
    _telebirrSandbox = true;
    unawaited(_saveString(_prefTelebirrAppId, null));
    unawaited(_saveString(_prefTelebirrAppKey, null));
    unawaited(_saveString(_prefTelebirrPublicKey, null));
    unawaited(_saveString(_prefTelebirrShortCode, null));
    unawaited(_saveBool(_prefTelebirrSandbox, true));
  }

  // ===========================================================================
  // 4. OPENSTREETMAP & MAPPING CONFIGURATION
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
  // 5. PRESET LOADER FOR FREE SANDBOX / TEST ENVIRONMENTS
  // ===========================================================================
  /// Pre-loads standard sandbox development presets so developers & tourists can test right away
  static void loadSandboxPresets() {
    setDarajaConfig(
      shortCode: '174379',
      passkey: 'bfb279f9aa9bdbcf158e97dd71a467cd2e0c893059b10f78e6b72ada1ed2c919',
      isSandbox: true,
    );
    setTelebirrConfig(
      shortCode: '10011',
      isSandbox: true,
    );
    setOsmConfig(
      tileUrl: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      routingUrl: 'https://router.project-osrm.org',
      userAgent: 'com.example.ethioar_guide',
    );
  }

  // ===========================================================================
  // 6. CROSS-DEVICE CLOUD FIRESTORE SYNC (`app_config/runtime_settings`)
  // ===========================================================================

  /// Serializes current runtime API & gateway config for Cloud Firestore sync.
  static Map<String, dynamic> toCloudMap() {
    return {
      'geminiApiKey': geminiApiKey,
      'selectedGeminiModel': selectedGeminiModel,
      'darajaConsumerKey': darajaConsumerKey,
      'darajaConsumerSecret': darajaConsumerSecret,
      'darajaPasskey': darajaPasskey,
      'darajaShortCode': darajaShortCode,
      'darajaSandbox': _darajaSandbox,
      'darajaCallbackUrl': darajaCallbackUrl,
      'telebirrAppId': telebirrAppId,
      'telebirrAppKey': telebirrAppKey,
      'telebirrPublicKey': telebirrPublicKey,
      'telebirrShortCode': telebirrShortCode,
      'telebirrSandbox': _telebirrSandbox,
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

    final dKey = nonEmptyStr('darajaConsumerKey');
    final dSecret = nonEmptyStr('darajaConsumerSecret');
    final dPasskey = nonEmptyStr('darajaPasskey');
    final dShort = nonEmptyStr('darajaShortCode');
    final dCallback = nonEmptyStr('darajaCallbackUrl');
    final dSandbox = data['darajaSandbox'];
    if (dKey != null || dSecret != null || dPasskey != null || dShort != null || dCallback != null || dSandbox is bool) {
      if (dKey != null) {
        _darajaConsumerKey = dKey;
        if (persistLocally) unawaited(_saveString(_prefDarajaKey, dKey));
      }
      if (dSecret != null) {
        _darajaConsumerSecret = dSecret;
        if (persistLocally) unawaited(_saveString(_prefDarajaSecret, dSecret));
      }
      if (dPasskey != null) {
        _darajaPasskey = dPasskey;
        if (persistLocally) unawaited(_saveString(_prefDarajaPasskey, dPasskey));
      }
      if (dShort != null) {
        _darajaShortCode = dShort;
        if (persistLocally) unawaited(_saveString(_prefDarajaShortCode, dShort));
      }
      if (dSandbox is bool) {
        _darajaSandbox = dSandbox;
        if (persistLocally) unawaited(_saveBool(_prefDarajaSandbox, dSandbox));
      }
      if (dCallback != null) {
        _darajaCallbackUrl = dCallback;
        if (persistLocally) unawaited(_saveString(_prefDarajaCallback, dCallback));
      }
    }

    final tId = nonEmptyStr('telebirrAppId');
    final tKey = nonEmptyStr('telebirrAppKey');
    final tPub = nonEmptyStr('telebirrPublicKey');
    final tShort = nonEmptyStr('telebirrShortCode');
    final tSandbox = data['telebirrSandbox'];
    if (tId != null) {
      _telebirrAppId = tId;
      if (persistLocally) unawaited(_saveString(_prefTelebirrAppId, tId));
    }
    if (tKey != null) {
      _telebirrAppKey = tKey;
      if (persistLocally) unawaited(_saveString(_prefTelebirrAppKey, tKey));
    }
    if (tPub != null) {
      _telebirrPublicKey = tPub;
      if (persistLocally) unawaited(_saveString(_prefTelebirrPublicKey, tPub));
    }
    if (tShort != null) {
      _telebirrShortCode = tShort;
      if (persistLocally) unawaited(_saveString(_prefTelebirrShortCode, tShort));
    }
    if (tSandbox is bool) {
      _telebirrSandbox = tSandbox;
      if (persistLocally) unawaited(_saveBool(_prefTelebirrSandbox, tSandbox));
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
    _darajaConsumerKey = null;
    _darajaConsumerSecret = null;
    _darajaPasskey = null;
    _darajaShortCode = null;
    _darajaSandbox = true;
    _darajaCallbackUrl = null;
    _telebirrAppId = null;
    _telebirrAppKey = null;
    _telebirrPublicKey = null;
    _telebirrShortCode = null;
    _telebirrSandbox = true;
    _osmTileUrl = null;
    _osmApiKey = null;
    _osrmRoutingUrl = null;
    _osmUserAgent = null;
    _hasSyncedFromCloud = false;
  }
}
