import 'dart:async';

import 'package:comet_beat/core/audio/microphone_pitch_service.dart';
import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:comet_beat/core/audio/tuner.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart' show InputDevice;

/// Owns the tuner microphone and a dedicated reference player. Closing the
/// tuner can silence its tone without interrupting the next screen's audio.
class TunerSession extends ChangeNotifier {
  TunerSession({MicrophonePitchService? microphone, AudioService? player})
      : _mic = microphone ?? MicrophonePitchService(),
        _player = player ?? AudioService();

  final MicrophonePitchService _mic;
  final AudioService _player;
  final meter = TunerMeter();
  late final history = TunerHistory(
    sampleRate: _mic.sampleRate,
    hop: _mic.readingHop,
  );
  int _a4 = 440;
  int? _target;
  bool _soundOn = true;
  bool _closed = false;
  bool _micUsed = false;
  bool _listenRequested = false;
  bool _playing = false;
  bool _busy = false;
  bool _stopping = false;
  Timer? _end;
  StreamSubscription<PitchReading>? _sub;
  Future<void>? _pending;

  bool get listening => _listenRequested;
  bool get playing => _playing;
  bool get busy => _busy || _stopping;
  bool canMeasure(int a4, int midi) {
    final hz = referenceHz(a4, target: midi);
    return hz >= _mic.detector.minFrequency && hz <= _mic.detector.maxFrequency;
  }

  PitchCaptureException? error;
  bool playbackFailed = false;

  /// Values supplied by the owning widget before drawing. Never compare
  /// history gathered against different targets or reference frequencies.
  void configure({
    required int a4,
    required int? target,
    required bool soundOn,
  }) {
    if (_a4 != a4 || _target != target) history.clear();
    _a4 = a4;
    _target = target;
    _soundOn = soundOn;
    _player.soundOn = soundOn;
    if (!soundOn && _playing) {
      // The settings provider may be notifying listeners during build.
      scheduleMicrotask(() {
        if (!_closed && !_soundOn && _playing) unawaited(stop());
      });
    }
  }

  Future<List<InputDevice>> listInputs() {
    _micUsed = true;
    return _mic.listInputs();
  }

  Future<void> start({InputDevice? input}) {
    if (busy || _closed || _playing || listening) return Future.value();
    _mic.configurePracticeInput(input);
    history.clear();
    _listenRequested = true;
    return _run(_startCapture);
  }

  Future<void> _startCapture() async {
    if (_closed || !_listenRequested) return;
    _micUsed = true;
    await _mic.start();
    if (_closed || !_listenRequested) {
      await _mic.stop();
      return;
    }
    _sub = _mic.readings.listen(
      (reading) {
        if (_closed || _playing || !_listenRequested) return;
        meter.add(reading);
        history.add(meter.measure(_a4, target: _target));
        notifyListeners();
      },
      onError: (Object e) {
        if (_closed || !_listenRequested) return;
        if (e is PitchCaptureException &&
            e.reason == PitchCaptureError.interrupted) {
          unawaited(_interrupt(e));
          return;
        }
        meter.add(PitchReading.silent());
        history.add(null);
        error = PitchCaptureException(PitchCaptureError.unknown, '$e');
        notifyListeners();
      },
    );
  }

  Future<void> _interrupt(PitchCaptureException interruption) async {
    await stop();
    if (_closed) return;
    error = interruption;
    notifyListeners();
  }

  Future<void> _stopCapture() async {
    meter.add(PitchReading.silent());
    await _sub?.cancel();
    _sub = null;
    if (_mic.isRunning) {
      await _mic.stop();
      await _player.configurePlaybackRoute();
    }
  }

  Future<void> playReference() {
    if (_closed || busy || _playing || !_soundOn) return Future.value();
    _playing = true;
    return _run(() async {
      await _stopCapture();
      if (_closed || !_playing || !_soundOn) return;
      await _player.playWavBytes(tunerReferenceWav(_a4, target: _target));
      if (_closed || !_playing || !_soundOn) {
        await _player.stop();
        return;
      }
      final remaining = _player.playbackRemaining;
      playbackFailed = remaining == Duration.zero;
      // Measure from actual platform start, then allow the speaker to decay.
      _end = Timer(remaining + const Duration(milliseconds: 180), () {
        if (!_closed && _playing) unawaited(_finishTone());
      });
    });
  }

  Future<void> _finishTone() => _run(
        () async {
          await _player.stop();
          _playing = false;
          if (_listenRequested && !_closed) {
            history.clear();
            await _startCapture();
          }
        },
        clearError: false,
      );

  /// Stop also revokes a pending microphone restart, including during
  /// permission prompts or a platform player start.
  Future<void> stop() async {
    if (_closed || _stopping) return;
    _stopping = true;
    _listenRequested = false;
    _playing = false;
    _end?.cancel();
    notifyListeners();
    await _pending;
    if (_closed) return;
    _stopping = false;
    await _run(() async {
      await _player.stop();
      await _stopCapture();
    });
  }

  Future<void> _run(Future<void> Function() body, {bool clearError = true}) {
    _busy = true;
    if (clearError) {
      error = null;
      playbackFailed = false;
    }
    notifyListeners();
    return _pending = _complete(body);
  }

  Future<void> _complete(Future<void> Function() body) async {
    try {
      await body();
    } catch (e) {
      _listenRequested = false;
      _playing = false;
      error = e is PitchCaptureException
          ? e
          : PitchCaptureException(PitchCaptureError.unknown, '$e');
    } finally {
      _busy = false;
      if (!_closed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _closed = true;
    _listenRequested = false;
    _end?.cancel();
    unawaited(_release());
    super.dispose();
  }

  Future<void> _release() async {
    try {
      await _pending;
      await _sub?.cancel();
      if (_playing) await _player.stop();
      if (_micUsed) await _mic.dispose();
    } finally {
      _player.dispose();
    }
  }
}
