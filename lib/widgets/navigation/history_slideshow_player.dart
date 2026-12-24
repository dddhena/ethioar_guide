import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/audio_narration_service.dart';
import '../../services/history_slideshow_service.dart';

/// Fullscreen "AI history" experience: auto-advancing Ken Burns slideshow of
/// AI-illustrated chapter images, narrated chapter-by-chapter via TTS.
/// Free alternative to the Gemini video generation path.
class HistorySlideshowPlayerPage extends StatefulWidget {
  final List<HistorySlide> slides;
  final String title;

  const HistorySlideshowPlayerPage({
    super.key,
    required this.slides,
    required this.title,
  });

  @override
  State<HistorySlideshowPlayerPage> createState() =>
      _HistorySlideshowPlayerPageState();
}

class _HistorySlideshowPlayerPageState
    extends State<HistorySlideshowPlayerPage>
    with SingleTickerProviderStateMixin {
  final AudioNarrationService _audio = AudioNarrationService();
  late final AnimationController _kenBurns;

  int _index = 0;
  bool _playing = true;
  bool _narrating = false;
  bool _slideNarrated = false;
  StreamSubscription<NarrationVoiceState>? _audioSub;
  Timer? _advanceTimer;

  HistorySlide get _slide => widget.slides[_index];

  @override
  void initState() {
    super.initState();
    _kenBurns = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat(reverse: true);
    _audioSub = _audio.stateStream.listen((state) {
      if (!mounted) return;
      setState(() => _narrating = state == NarrationVoiceState.playing);
      // Chapter narration finished naturally → advance to the next slide.
      if (state == NarrationVoiceState.stopped &&
          _playing &&
          _slideNarrated &&
          _index < widget.slides.length - 1) {
        _scheduleAdvance();
      }
    });
    _playSlide(0);
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _audioSub?.cancel();
    _kenBurns.dispose();
    _audio.stop();
    super.dispose();
  }

  void _scheduleAdvance() {
    _advanceTimer?.cancel();
    _advanceTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted || !_playing) return;
      if (_index >= widget.slides.length - 1) {
        setState(() => _playing = false);
        return;
      }
      _playSlide(_index + 1);
    });
  }

  Future<void> _playSlide(int index) async {
    if (index < 0 || index >= widget.slides.length) return;
    _advanceTimer?.cancel();
    setState(() {
      _index = index;
      _slideNarrated = false;
    });
    await _audio.speakStory(_slide.script);
    _slideNarrated = true;
    // Watchdog: if TTS completion never fires, still advance on estimate.
    _advanceTimer?.cancel();
    final estimate = AudioNarrationService.estimateDuration(_slide.script) +
        const Duration(seconds: 6);
    _advanceTimer = Timer(estimate, () {
      if (!mounted || !_playing) return;
      if (_audio.state == NarrationVoiceState.playing ||
          _audio.state == NarrationVoiceState.paused) {
        return;
      }
      _scheduleAdvance();
    });
  }

  Future<void> _togglePlay() async {
    if (_playing) {
      setState(() => _playing = false);
      _advanceTimer?.cancel();
      await _audio.pause();
      return;
    }
    setState(() => _playing = true);
    if (_audio.state == NarrationVoiceState.paused) {
      await _audio.resumeOrPlayStory(_slide.script);
    } else {
      await _playSlide(_index);
    }
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.slides.length) return;
    setState(() => _playing = true);
    _playSlide(index);
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slide;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Ken Burns image
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _kenBurns,
              builder: (context, child) {
                final t = _kenBurns.value;
                return Transform.scale(
                  scale: 1.0 + (0.12 * t),
                  child: Transform.translate(
                    offset: Offset(-8.0 * t, -5.0 * t),
                    child: child,
                  ),
                );
              },
              child: Image.file(
                slide.imageFile,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF1B2A3A), Color(0xFF101820)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Center(
                    child: Icon(Icons.landscape_rounded,
                        color: Colors.white24, size: 64),
                  ),
                ),
              ),
            ),
          ),

          // Top bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 12,
            right: 12,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome,
                            color: Colors.amberAccent, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'AI History: ${widget.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: const CircleBorder(),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white, size: 22),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),

          // Bottom caption + controls
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                  16, 28, 16, MediaQuery.of(context).padding.bottom + 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.88),
                  ],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Chapter caption
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slide.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              slide.badge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_index + 1}/${widget.slides.length}',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Progress dots
                  Row(
                    children: [
                      for (var i = 0; i < widget.slides.length; i++)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _goTo(i),
                            child: Container(
                              height: 3,
                              margin: const EdgeInsets.only(right: 4),
                              decoration: BoxDecoration(
                                color: i <= _index
                                    ? Colors.amberAccent
                                    : Colors.white24,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Controls
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          _index > 0
                              ? Icons.skip_previous_rounded
                              : Icons.skip_previous_rounded,
                          color: _index > 0 ? Colors.white : Colors.white24,
                        ),
                        onPressed:
                            _index > 0 ? () => _goTo(_index - 1) : null,
                      ),
                      const SizedBox(width: 4),
                      FloatingActionButton.small(
                        backgroundColor: Colors.amberAccent,
                        foregroundColor: Colors.black,
                        onPressed: _togglePlay,
                        child: Icon(
                          _playing
                              ? (_narrating
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded)
                              : Icons.play_arrow_rounded,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: Icon(
                          _index < widget.slides.length - 1
                              ? Icons.skip_next_rounded
                              : Icons.stop_rounded,
                          color: _index < widget.slides.length - 1
                              ? Colors.white
                              : Colors.white24,
                        ),
                        onPressed: _index < widget.slides.length - 1
                            ? () => _goTo(_index + 1)
                            : null,
                      ),
                      const Spacer(),
                      if (_narrating)
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.graphic_eq_rounded,
                                color: Colors.greenAccent, size: 16),
                            SizedBox(width: 4),
                            Text('Narrating',
                                style: TextStyle(
                                    color: Colors.greenAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
