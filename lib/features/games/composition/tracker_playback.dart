/// Tracker transport state. Seeking resets elapsed time relative to the new
/// pattern offset. Pausing preserves that offset for a subsequent resume.
class TrackerPlayback {
  final _clock = Stopwatch();
  int _offsetMs = 0;
  bool _paused = false;
  bool _song = false;

  bool get paused => _paused;
  bool get song => _song;
  bool get running => _clock.isRunning;
  int get elapsedMs => _clock.elapsedMilliseconds + _offsetMs;

  void play({required bool song, int fromMs = 0}) {
    _song = song;
    _paused = false;
    _offsetMs = fromMs;
    _clock
      ..reset()
      ..start();
  }

  void seek(int ms) {
    _offsetMs = ms;
    _clock.reset();
  }

  void pause() {
    _clock.stop();
    _paused = true;
  }

  void resume() {
    _clock.start();
    _paused = false;
  }

  void stop() {
    _clock
      ..stop()
      ..reset();
    _paused = false;
    _song = false;
    _offsetMs = 0;
  }
}
