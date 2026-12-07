import 'package:shared_preferences/shared_preferences.dart';

enum JourneyMode { unset, guided, ar }

/// Tracks and persists the tourist's chosen exploration mode across app restarts
/// (standalone / cable-unplugged mobile sessions) until explicit logout.
class JourneyPreferenceService {
  JourneyPreferenceService._();
  static final JourneyPreferenceService instance = JourneyPreferenceService._();

  static const String _keyJourneyMode = 'ethio_journey_mode';

  JourneyMode _mode = JourneyMode.unset;
  bool _initialized = false;

  JourneyMode get mode => _mode;
  bool get hasChosen => _mode != JourneyMode.unset;
  bool get isArMode => _mode == JourneyMode.ar;
  bool get isGuidedMode => _mode == JourneyMode.guided;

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
    } catch (_) {}
    _initialized = true;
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
