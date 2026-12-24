import 'package:shared_preferences/shared_preferences.dart';

enum JourneyMode { unset, guided, ar }

/// Tracks and persists the tourist's chosen exploration mode across app restarts
/// (standalone / cable-unplugged mobile sessions) until explicit logout.
class JourneyPreferenceService {
  JourneyPreferenceService._();
  static final JourneyPreferenceService instance = JourneyPreferenceService._();

  static const String _keyJourneyMode = 'ethio_journey_mode';
  static const String _keyDiscoveryPrompts = 'ethio_discovery_prompts_enabled';

  JourneyMode _mode = JourneyMode.unset;
  bool _initialized = false;
  bool _offerNearbyAttractions = true;

  JourneyMode get mode => _mode;
  bool get hasChosen => _mode != JourneyMode.unset;
  bool get isArMode => _mode == JourneyMode.ar;
  bool get isGuidedMode => _mode == JourneyMode.guided;

  /// Whether the navigator may proactively offer attractions the user is
  /// passing or that are nearest to them while en route to a destination.
  bool get offerNearbyAttractions => _offerNearbyAttractions;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_keyJourneyMode);
      if (saved == JourneyMode.guided.name) {
        _mode = JourneyMode.guided;
      } else if (saved == JourneyMode.ar.name) {
        _mode = JourneyMode.ar;
      }
      _offerNearbyAttractions = prefs.getBool(_keyDiscoveryPrompts) ?? true;
    } catch (_) {}
    _initialized = true;
  }

  Future<void> setOfferNearbyAttractions(bool enabled) async {
    _offerNearbyAttractions = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyDiscoveryPrompts, enabled);
    } catch (_) {}
  }

  Future<void> setMode(JourneyMode mode) async {
    _mode = mode;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyJourneyMode, mode.name);
    } catch (_) {}
  }

  Future<void> clear() async {
    _mode = JourneyMode.unset;
    _initialized = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyJourneyMode);
    } catch (_) {}
  }
}
