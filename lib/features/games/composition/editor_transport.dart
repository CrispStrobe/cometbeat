import 'dart:math' as math;

import 'package:comet_beat/core/audio/daw_tempo_map.dart';
import 'package:comet_beat/core/audio/loop_timing.dart';
import 'package:comet_beat/core/services/transport_service.dart';
import 'package:flutter/scheduler.dart';

/// Bridges one mounted editor to the shared controls. A pushed editor takes
/// over until it is disposed. The covered editor keeps its own paused cursor.
class EditorTransport {
  EditorTransport({
    required this.running,
    required this.position,
    required this.setRunning,
    required this.seek,
    required this.setTempo,
    required this.publishGrid,
    required this.click,
    this.arm,
    this.stop,
  });

  final bool Function() running;
  final double Function() position;
  final void Function(bool) setRunning;
  final void Function(double) seek;
  final void Function(TempoMap) setTempo;
  final void Function() publishGrid;
  final void Function(bool accent) click;
  final void Function(bool)? arm;
  final void Function()? stop;

  static final _editors = Expando<List<EditorTransport>>();
  TransportService? _service;
  bool _publishing = false;
  bool _applying = false;
  int _revision = 0;
  TempoMap? _tempo;
  bool? _armed;
  late final _count = Ticker(_tick);
  Duration _last = Duration.zero;
  int _pulsesPerBar = 4;

  bool get active {
    final t = _service;
    return t != null && _editors[t]?.lastOrNull == this;
  }

  void bind(TransportService? transport) {
    if (identical(transport, _service)) return;
    _detach();
    if (transport == null) return;
    _service = transport;
    final stack = _editors[transport] ??= [];
    final previous = stack.lastOrNull;
    previous?._count.stop();
    stack.add(this);
    transport.addListener(_listen);
    _activate(previous);
  }

  void _activate(EditorTransport? previous) {
    // Route insertion/removal happens during build. Publish only once the
    // widget tree can accept updates, including a pause on the covered route.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!active) return;
      if (previous?._service != null && previous!.running()) {
        previous.setRunning(false);
      }
      final t = _service!;
      _revision = t.lastSeek.revision;
      _armed = t.isRecordArmed;
      _publish(() {
        t.pause();
        t.syncTo(position());
        if (running()) t.reportPlaying();
      });
      publishGrid();
      arm?.call(t.isRecordArmed);
    });
  }

  void _detach() {
    final t = _service;
    if (t == null) return;
    final wasActive = active;
    _count.stop();
    t.removeListener(_listen);
    final stack = _editors[t]!..remove(this);
    _service = null;
    if (!wasActive) return;
    if (stack.isNotEmpty) {
      stack.last._activate(null);
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (stack.isEmpty) t.pause();
      });
    }
  }

  void dispose() {
    _detach();
    _count.dispose();
  }

  void _publish(void Function() update) {
    if (!active || _applying || _publishing) return;
    _publishing = true;
    try {
      update();
    } finally {
      _publishing = false;
    }
  }

  void grid(TempoMap map, {int beats = 4}) {
    _publish(() {
      _tempo = map;
      _service!
        ..tempo = map
        ..beatsPerBar = beats;
    });
  }

  void constantGrid(int bpm, LoopMeter meter) {
    _pulsesPerBar = meter.pulsesPerBar;
    final beats = meter.stepsPerBar ~/ 2;
    if (_tempo?.isConstant == true &&
        _tempo?.bpmAt(0) == bpm &&
        _service?.beatsPerBar == beats &&
        identical(_tempo, _service?.tempo)) {
      return;
    }
    grid(TempoMap.constant(bpm.toDouble()), beats: beats);
  }

  void publish({bool? playing, double? ms, bool stop = false}) {
    _publish(() {
      final t = _service!;
      if (playing != null || stop) _count.stop();
      if (stop) {
        t.stop();
        _revision = t.lastSeek.revision;
        if (position() != t.positionMs) seek(t.positionMs);
        return;
      }
      if (playing == true) t.reportPlaying();
      if (playing == false) t.pause();
      if (ms != null && !t.isCountingIn) t.syncTo(ms);
    });
  }

  /// Called before publishing an absolute editor clock reading. The same
  /// seek repositions both the clock and its rendered audio.
  bool wrap(double ms) {
    if (!active || !_service!.hasUsableLoop) return false;
    final target = _service!.loopPosition(ms);
    if (target == ms) return false;
    seek(target);
    publish(ms: target);
    return true;
  }

  void _listen() {
    if (!active || _publishing || _applying) return;
    final t = _service!;
    final tempoChanged = !identical(t.tempo, _tempo);
    _applying = true;
    try {
      if (tempoChanged) {
        _tempo = t.tempo;
        setTempo(t.tempo);
      }
      if (t.isRecordArmed != _armed) {
        _armed = t.isRecordArmed;
        arm?.call(t.isRecordArmed);
      }
      final play = t.isPlaying && !t.isCountingIn;
      final reposition = t.lastSeek.revision != _revision;
      if (reposition && t.lastSeek.stop && stop != null) {
        stop!();
      } else if (!play && running()) {
        setRunning(false);
      }
      if (reposition) {
        _revision = t.lastSeek.revision;
        seek(t.positionMs);
      }
      if (t.isCountingIn) {
        if (!_count.isActive) {
          _last = Duration.zero;
          _count.start();
          click(true);
        }
      } else {
        _count.stop();
        if (play && !running()) {
          setRunning(true);
          if (!running()) t.pause(); // Empty arrangement or groove.
        }
      }
    } finally {
      _applying = false;
    }
    // A native grid can round BPM to an integer or cap the supported range.
    // Reflect the effective value once the editor has applied the command.
    if (tempoChanged && t.tempo.isConstant) publishGrid();
  }

  void _tick(Duration elapsed) {
    final t = _service!;
    final delta = (elapsed - _last).inMicroseconds / 1000;
    _last = elapsed;
    // The local audio clock takes over at zero. Never count a late frame
    // twice or move the cursor ahead of the audio that just started.
    // Tempo counts quarters. In 6/8 a bar spans three quarters but clicks
    // twice, on the dotted quarters. Coalesce missed pulses on a late frame.
    final pulseMs = 60000 * t.beatsPerBar / t.bpm / _pulsesPerBar;
    final before = (t.countInRemainingMs / pulseMs).ceil();
    t.advance(math.min(delta, t.countInRemainingMs));
    final left = (t.countInRemainingMs / pulseMs).ceil();
    if (left > 0 && left < before) click(left % _pulsesPerBar == 0);
  }
}
