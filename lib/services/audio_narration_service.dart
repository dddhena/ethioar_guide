import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum NarrationVoiceState {
  stopped,
  playing,
  paused,
}

/// Unified, crash-proof Audio Narration & Text-to-Speech (TTS) Service.
///
/// Powers both:
/// 1. Real-time AR Pedestrian Navigation (turn maneuvers, door detection, obstacle warnings).
/// 2. Immersive Cultural Attraction Storytelling & Audio Guides (historical scripts).
class AudioNarrationService {
  static final AudioNarrationService _instance = AudioNarrationService._internal();
  factory AudioNarrationService() => _instance;
  AudioNarrationService._internal() {
    _initTts();
  }

  final FlutterTts _tts = FlutterTts();

  bool _isInitialized = false;
  Future<void>? _initFuture;
  bool _isMuted = false;
  NarrationVoiceState _state = NarrationVoiceState.stopped;
  String? _lastError;

  String _lastSpokenKey = '';
  DateTime? _lastSpokenTime;
  Timer? _completionWatchdog;
  String _activeFullScript = '';
  int _segmentStartOffset = 0;
  int _lastWordEndOffset = 0;

  // Streams for UI synchronization
  final StreamController<NarrationVoiceState> _stateController =
      StreamController<NarrationVoiceState>.broadcast();
  final StreamController<double> _progressController =
      StreamController<double>.broadcast();

  Stream<NarrationVoiceState> get stateStream => _stateController.stream;
  Stream<double> get progressStream => _progressController.stream;

  bool get isSpeaking => _state == NarrationVoiceState.playing;
  bool get isPaused => _state == NarrationVoiceState.paused;
  bool get isMuted => _isMuted;
  NarrationVoiceState get state => _state;
  String? get lastError => _lastError;

  /// Estimates natural TTS duration from script word count and speech rate.
  static Duration estimateDuration(String text, {double speechRate = 0.48}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return Duration.zero;
    final words = trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    if (words == 0) return Duration.zero;
    final wordsPerSecond = (speechRate / 0.48) * 2.25;
    final seconds = (words / wordsPerSecond).ceil().clamp(3, 3600);
    return Duration(seconds: seconds);
  }

  /// Formats a duration as real clock `MM:SS` (or `H:MM:SS` when >= 1 hour).
  static String formatClock(Duration d) {
    final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final secStr = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final minStr = minutes.toString().padLeft(2, '0');
      return '$hours:$minStr:$secStr';
    }
    return '$minutes:$secStr';
  }

  Future<void> _ensureInitialized() {
    if (_isInitialized) return Future.value();
    _initFuture ??= _initTts();
    return _initFuture!;
  }

  Future<void> _initTts() async {
    if (_isInitialized) return;
    try {
      await _tts.awaitSpeakCompletion(false);
      try {
        final langRes = await _tts.setLanguage('en-US');
        if (langRes == 0) {
          await _tts.setLanguage('en');
        }
      } catch (_) {}
      await _tts.setSpeechRate(0.48); // Natural, clear walking pace
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);

      _tts.setStartHandler(() {
        _lastError = null;
        _state = NarrationVoiceState.playing;
        if (!_stateController.isClosed) _stateController.add(_state);
      });

      _tts.setCompletionHandler(() {
        _completionWatchdog?.cancel();
        _state = NarrationVoiceState.stopped;
        if (_activeFullScript.isNotEmpty) {
          _lastWordEndOffset = _activeFullScript.length;
        }
        if (!_stateController.isClosed) _stateController.add(_state);
        if (!_progressController.isClosed) _progressController.add(1.0);
      });

      _tts.setCancelHandler(() {
        _completionWatchdog?.cancel();
        if (_state != NarrationVoiceState.paused) {
          _state = NarrationVoiceState.stopped;
          if (!_stateController.isClosed) _stateController.add(_state);
        }
      });

      _tts.setErrorHandler((msg) {
        _completionWatchdog?.cancel();
        _lastError = msg?.toString();
        _state = NarrationVoiceState.stopped;
        if (!_stateController.isClosed) _stateController.add(_state);
      });

      _tts.setProgressHandler((String text, int startOffset, int endOffset, String word) {
        if (_activeFullScript.isNotEmpty) {
          _lastWordEndOffset = (_segmentStartOffset + endOffset).clamp(0, _activeFullScript.length);
          final progress = (_lastWordEndOffset / _activeFullScript.length).clamp(0.0, 1.0);
          if (!_progressController.isClosed) _progressController.add(progress);
        } else if (text.isNotEmpty) {
          final progress = (endOffset / text.length).clamp(0.0, 1.0);
          if (!_progressController.isClosed) _progressController.add(progress);
        }
      });

      _isInitialized = true;
    } catch (e) {
      _lastError = e.toString();
      _initFuture = null;
      debugPrint('[AudioNarrationService] TTS init notice: $e');
    }
  }

  /// Sets voice language (e.g. 'en-US' or 'am-ET' for Amharic if supported)
  Future<void> setLanguage(String langCode) async {
    await _ensureInitialized();
    try {
      await _tts.setLanguage(langCode);
    } catch (_) {}
  }

  /// Toggles voice navigation mute
  void toggleMute() {
    _isMuted = !_isMuted;
    if (_isMuted && isSpeaking) {
      stop();
    }
  }

  void setMuted(bool mute) {
    _isMuted = mute;
    if (_isMuted && isSpeaking) {
      stop();
    }
  }

  /// Determines whether a navigation prompt should be spoken right now:
  /// - Blocks when muted or when another prompt is currently speaking unless [interrupt]/[force].
  /// - Applies a semantic [promptKey] cooldown so ticking meter distances (e.g. 38m -> 37m)
  ///   do not cancel and restart TTS mid-sentence.
  static bool shouldSpeakNavigationPrompt({
    required bool isMuted,
    required bool isCurrentlyPlaying,
    required String effectiveKey,
    required String lastSpokenKey,
    required DateTime? lastSpokenTime,
    required DateTime now,
    bool force = false,
    bool interrupt = false,
    int cooldownSeconds = 12,
  }) {
    if (isMuted || effectiveKey.isEmpty) return false;
    if (!force && !interrupt && isCurrentlyPlaying) return false;
    if (!force &&
        lastSpokenKey == effectiveKey &&
        lastSpokenTime != null &&
        now.difference(lastSpokenTime).inSeconds < cooldownSeconds) {
      return false;
    }
    return true;
  }

  void _armCompletionWatchdog(String spokenText) {
    _completionWatchdog?.cancel();
    final wait = estimateDuration(spokenText) + const Duration(seconds: 3);
    _completionWatchdog = Timer(wait, () {
      if (_state == NarrationVoiceState.playing) {
        _state = NarrationVoiceState.stopped;
        if (!_stateController.isClosed) _stateController.add(_state);
      }
    });
  }

  /// Speaks a real-time turn-by-turn navigation, road-entry, or door prompt.
  /// Uses semantic [promptKey] deduplication and non-interrupting queueing so
  /// meter-by-meter GPS updates do not cut off or delay active speech.
  Future<void> speakNavigationPrompt(
    String rawPrompt, {
    String? promptKey,
    bool force = false,
    bool interrupt = false,
    int cooldownSeconds = 12,
  }) async {
    final prompt = _cleanPromptForSpeech(rawPrompt);
    if (prompt.isEmpty) return;

    final effectiveKey = (promptKey != null && promptKey.isNotEmpty)
        ? promptKey
        : prompt;
    final now = DateTime.now();

    if (!shouldSpeakNavigationPrompt(
      isMuted: _isMuted,
      isCurrentlyPlaying: _state == NarrationVoiceState.playing,
      effectiveKey: effectiveKey,
      lastSpokenKey: _lastSpokenKey,
      lastSpokenTime: _lastSpokenTime,
      now: now,
      force: force,
      interrupt: interrupt,
      cooldownSeconds: cooldownSeconds,
    )) {
      return;
    }

    await _ensureInitialized();
    _lastSpokenKey = effectiveKey;
    _lastSpokenTime = now;

    try {
      if (_state == NarrationVoiceState.playing && (force || interrupt)) {
        await _tts.stop();
        // Give Android TextToSpeech a short settle window before speaking immediately
        await Future.delayed(const Duration(milliseconds: 45));
      }
      _state = NarrationVoiceState.playing;
      if (!_stateController.isClosed) _stateController.add(_state);
      _armCompletionWatchdog(prompt);

      final res = await _tts.speak(prompt);
      if (res == 0) {
        _completionWatchdog?.cancel();
        _state = NarrationVoiceState.stopped;
        if (!_stateController.isClosed) _stateController.add(_state);
      }
    } catch (e) {
      _completionWatchdog?.cancel();
      _state = NarrationVoiceState.stopped;
      if (!_stateController.isClosed) _stateController.add(_state);
      _lastError = e.toString();
      debugPrint('[AudioNarrationService] Navigation prompt error: $e');
    }
  }

  /// Speaks a full historical storytelling narration script (Audio Guide mode)
  Future<void> speakStory(String storyText) async {
    await speakStoryFromProgress(storyText, 0.0);
  }

  /// Speaks [fullScript] starting from normalized character progress [fraction] (0.0..1.0).
  Future<void> speakStoryFromProgress(String fullScript, double fraction) async {
    final text = fullScript.trim();
    if (text.isEmpty) return;

    await _ensureInitialized();
    // Unmute automatically when tourist explicitly triggers Audio Guide story playback
    if (_isMuted) _isMuted = false;

    final clamped = fraction.clamp(0.0, 0.99);
    int startIdx = (clamped * text.length).floor().clamp(0, text.length - 1);
    if (startIdx > 0 && startIdx < text.length) {
      // Snap forward cleanly to a word boundary so TTS doesn't cut mid-word.
      while (startIdx < text.length && text[startIdx] != ' ') {
        startIdx++;
      }
      if (startIdx < text.length && text[startIdx] == ' ') {
        startIdx++;
      }
      if (startIdx >= text.length) startIdx = 0;
    }

    _activeFullScript = text;
    _segmentStartOffset = startIdx;
    _lastWordEndOffset = startIdx;
    var segment = text.substring(startIdx);
    // Guard Android TextToSpeech max utterance limit (~4000 chars)
    if (segment.length > 3600) {
      final cut = segment.lastIndexOf('.', 3600);
      segment = segment.substring(0, cut > 200 ? cut + 1 : 3600);
    }

    try {
      _lastError = null;
      if (_state != NarrationVoiceState.stopped) {
        await _tts.stop();
        await Future.delayed(const Duration(milliseconds: 45));
      }
      _state = NarrationVoiceState.playing;
      if (!_stateController.isClosed) _stateController.add(_state);
      _armCompletionWatchdog(segment);
      if (!_progressController.isClosed) {
        _progressController.add((startIdx / text.length).clamp(0.0, 1.0));
      }
      final res = await _tts.speak(segment);
      if (res == 0) {
        _completionWatchdog?.cancel();
        _lastError = 'TTS engine did not start speaking. Check device Text-to-Speech settings.';
        _state = NarrationVoiceState.stopped;
        if (!_stateController.isClosed) _stateController.add(_state);
      }
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[AudioNarrationService] Story speech error: $e');
      _state = NarrationVoiceState.stopped;
      if (!_stateController.isClosed) _stateController.add(_state);
    }
  }

  /// Resumes a paused narration from the last spoken word boundary when possible.
  Future<void> resumeOrPlayStory(String fullScript) async {
    final text = fullScript.trim();
    if (text.isEmpty) return;

    if (_state == NarrationVoiceState.paused &&
        _activeFullScript == text &&
        _lastWordEndOffset > 0 &&
        _lastWordEndOffset < text.length - 4) {
      final frac = (_lastWordEndOffset / text.length).clamp(0.0, 0.98);
      await speakStoryFromProgress(text, frac);
      return;
    }
    await speakStory(text);
  }

  /// Pauses active narration cleanly while preserving the current character offset.
  Future<void> pause() async {
    _completionWatchdog?.cancel();
    _state = NarrationVoiceState.paused;
    if (!_stateController.isClosed) _stateController.add(_state);
    try {
      await _tts.pause();
    } catch (_) {
      try {
        await _tts.stop();
      } catch (_) {}
    }
  }

  /// Stops active narration and resets active script progress.
  Future<void> stop() async {
    _completionWatchdog?.cancel();
    _state = NarrationVoiceState.stopped;
    _segmentStartOffset = 0;
    _lastWordEndOffset = 0;
    if (!_stateController.isClosed) _stateController.add(_state);
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// Cleans instructions of raw arrows, distance abbreviations, and emoji symbols
  /// for natural pronunciation.
  String _cleanPromptForSpeech(String input) {
    var s = input
        .replaceAll(RegExp(r'[➜⬅↑↷⚠️⇈📍🚪🪜🚶]'), '')
        .replaceAll('NOW:', 'Now,')
        .replaceAll(RegExp(r'\b(\d+)\s*m\b'), r'$1 meters')
        .replaceAll(RegExp(r'\b(\d+(\.\d+)?)\s*km\b'), r'$1 kilometers')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return s;
  }

  void dispose() {
    _completionWatchdog?.cancel();
    _stateController.close();
    _progressController.close();
    _tts.stop();
  }
}

