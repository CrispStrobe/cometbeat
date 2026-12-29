// lib/features/workshop/workshop_playhead.dart
//
// The Score Workshop's moving playback cursor, out of the widget.
//
// Playback renders the score to one WAV and, alongside, a SCHEDULE: each
// element id with its start/end in music seconds. A wall-clock timer then asks
// this class "what sounds at elapsed time t?" — the count-in runs before music
// zero (nothing highlights yet), and reaching the end either restarts a loop
// (straight back to the music, no count-in) or finishes.
//
// No audio, timer or widget here: the screen owns those and acts on [step].

/// One scheduled element: its id and when it sounds, in music seconds.
typedef ScheduledElement = ({String id, double start, double end});

/// What the screen should do after a clock tick.
enum PlayheadAction { play, restartLoop, stop }

/// The schedule plus the count-in and loop state of one playback run.
class WorkshopPlayhead {
  List<ScheduledElement> _schedule = const [];
  final _active = <ScheduledElement>[];
  int _next = 0;
  double _lastTime = double.negativeInfinity;
  double _endSeconds = 0;
  double _countInSeconds = 0;
  bool _looping = false;
  Set<String> _sounding = const {};

  /// The element ids sounding at the last [step]. Empty when idle.
  Set<String> get sounding => _sounding;

  /// Whether reaching the end restarts instead of stopping.
  bool get looping => _looping;

  /// Starts a run over [schedule] (music-relative), ending at [endSeconds].
  /// [countInSeconds] of lead-in run before music zero on the first pass only.
  void start(
    List<ScheduledElement> schedule, {
    required double endSeconds,
    double countInSeconds = 0,
    bool loop = false,
  }) {
    // A multipart schedule arrives in staff order. Sort a private copy
    // once, then each forward tick only visits active and newly due notes.
    _schedule = [...schedule]..sort((a, b) => a.start.compareTo(b.start));
    _rewind();
    _endSeconds = endSeconds;
    _countInSeconds = countInSeconds;
    _looping = loop;
    _sounding = const {};
  }

  /// Advances to [elapsedSeconds] of wall clock since the run (or the current
  /// loop cycle) began. Returns whether to keep playing, restart the loop, or
  /// stop; [changed] reports whether [sounding] moved (the screen repaints).
  ({PlayheadAction action, bool changed}) step(double elapsedSeconds) {
    final t = elapsedSeconds - _countInSeconds;
    if (t >= _endSeconds) {
      if (_looping) {
        _countInSeconds = 0; // the count-in leads in the first pass only
        _rewind();
        return (action: PlayheadAction.restartLoop, changed: _advance(0));
      }
      return (action: PlayheadAction.stop, changed: false);
    }
    return (action: PlayheadAction.play, changed: _advance(t));
  }

  void _rewind() {
    _active.clear();
    _next = 0;
    _lastTime = double.negativeInfinity;
  }

  bool _advance(double t) {
    final backward = t < _lastTime;
    if (backward) _rewind();
    _lastTime = t;
    final before = _active.length;
    _active.removeWhere((note) => note.end <= t);
    var crossed = backward || _active.length != before;
    while (t >= 0 && _next < _schedule.length && _schedule[_next].start <= t) {
      final note = _schedule[_next++];
      if (note.end <= t) continue; // a delayed tick skipped this entire note
      _active.add(note);
      crossed = true;
    }
    if (!crossed) return false;
    final now = {for (final note in _active) note.id};
    if (now.length == _sounding.length && now.every(_sounding.contains)) {
      return false;
    }
    _sounding = now;
    return true;
  }

  /// Ends the run and releases the previous score's timeline.
  void stop() {
    _rewind();
    _schedule = const [];
    _endSeconds = 0;
    _countInSeconds = 0;
    _looping = false;
    _sounding = const {};
  }

  /// One bar of clicks: [beats] of the meter's own unit ([beatUnit]; 6/8
  /// counts eighths) at [quarterBpm], stretched by the practice [speed].
  /// Count-ins are 2–8 beats; a non-positive tempo falls back to 100.
  static double countInLength({
    required double? quarterBpm,
    required int beats,
    required int beatUnit,
    double speed = 1,
  }) {
    final bpm = quarterBpm == null || quarterBpm <= 0 ? 100.0 : quarterBpm;
    final beatSec = 60 / bpm * (4 / beatUnit) / speed;
    return beatSec * beats.clamp(2, 8);
  }
}
