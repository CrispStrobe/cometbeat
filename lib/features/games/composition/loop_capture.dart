import 'dart:async';

import 'package:comet_beat/core/audio/aec_engine.dart';
import 'package:comet_beat/core/audio/loop_reference.dart';
import 'package:comet_beat/core/audio/microphone_pitch_service.dart';
import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:flutter/foundation.dart';

/// Owns the microphone, subscription and playback reference for one capture
/// or jam. Closing while permission is pending also closes a late start.
class LoopCapture {
  MicrophonePitchService? _mic;
  StreamSubscription<PitchReading>? _readings;
  LoopReferenceScheduler? _reference;
  Timer? _pump;
  bool _closed = false;
  bool _starting = false;
  Future<void>? _closing;
  bool get busy => _starting || _closing != null;
  bool get usesAec => _reference != null;

  void swap(Uint8List pcm) => _reference?.swap(pcm);

  Future<bool> start(
    void Function(PitchReading) onReading, {
    bool echoCancel = false,
    AecEngine? aec,
    Uint8List? reference,
  }) async {
    if (_closed || busy || _mic != null) return false;
    _starting = true;
    final mic = MicrophonePitchService(aec: aec)..echoCancel = echoCancel;
    final subscription = mic.readings.listen((r) {
      if (!_closed) onReading(r);
    });
    try {
      await mic.start();
      if (_closed) return false;
      if (reference != null) {
        const tick = 44100 * 50 ~/ 1000;
        final scheduler = LoopReferenceScheduler(reference);
        mic.pushReference(scheduler.nextWindow(tick * 2));
        _reference = scheduler;
        _pump = Timer.periodic(const Duration(milliseconds: 50), (_) {
          mic.pushReference(scheduler.nextWindow(tick));
        });
      }
      _mic = mic;
      _readings = subscription;
      return true;
    } finally {
      if (_mic == null) {
        await subscription.cancel();
        try {
          await mic.dispose();
        } catch (error) {
          debugPrint('[capture] releasing unavailable microphone: $error');
        }
      }
      _starting = false;
    }
  }

  Future<void> stop() =>
      _closing ??= _release().whenComplete(() => _closing = null);

  Future<void> _release() async {
    _pump?.cancel();
    _pump = null;
    _reference = null;
    final mic = _mic;
    _mic = null;
    final readings = _readings;
    _readings = null;
    await readings?.cancel();
    await mic?.dispose();
  }

  void dispose() {
    _closed = true;
    unawaited(stop());
  }
}
