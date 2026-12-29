import 'dart:math';

import 'package:comet_beat/core/audio/play_along.dart';

/// Absolute song time. Starting replaces the current clip, and [until] is
/// exclusive so a queued buffer cannot spill into the next note.
abstract interface class PlayAlongAudioBacking {
  Future<void> start({required Duration from, Duration? until});
  Future<void> stop();
}

/// Keeps one accompaniment in step with one run of the scoring engine.
/// A slow platform start must finish before the next seek or Stop. Pending
/// seeks collapse into one read of the latest position, even on short loops.
class BackingTransport {
  BackingTransport(this.engine, this.backing, {required this.onError});

  final PlayAlongEngine engine;
  final PlayAlongAudioBacking backing;
  final void Function(Object error) onError;
  double? _rewound;
  double? _end;
  bool _requested = false;
  Future<void>? _starting;
  Future<void>? _stopping;

  void update() {
    if (_stopping != null || engine.inCountIn) return;
    if (_rewound == engine.rewoundBeats && _end == engine.loopEndBeat) return;
    if (engine.finished) return;
    _rewound = engine.rewoundBeats;
    _end = engine.loopEndBeat;
    _requested = true;
    _starting ??= _drain();
  }

  Duration _time(double beat) =>
      Duration(microseconds: (beat * engine.chart.beatMs * 1000).round());

  Future<void> _drain() async {
    while (_requested) {
      _requested = false;
      try {
        await Future<void>.sync(
          () => backing.start(
            from: _time(engine.currentBeat),
            until: _end == null ? null : _time(_end!),
          ),
        );
      } catch (error) {
        onError(error);
      }
    }
    _starting = null;
  }

  Future<void> stop() => _stopping ??= _stop();

  Future<void> _stop() async {
    _requested = false;
    await _starting;
    if (_rewound == null) return;
    try {
      await backing.stop();
    } catch (error) {
      onError(error);
    }
  }
}

/// Monophonic Play Along targets as timed chords. Round absolute boundaries
/// once so the durations of many short notes do not accumulate drift.
List<(List<int>, int)> accompanimentEvents(
  PlayAlongChart chart, {
  Duration from = Duration.zero,
  Duration? until,
}) {
  final events = <(List<int>, int)>[];
  int millis(Duration d) => (d.inMicroseconds / 1000).round();
  var cursor = millis(from);
  final end = until == null ? chart.totalMs.round() : millis(until);
  for (final note in chart.notes) {
    if (cursor >= end) break;
    final start = (note.startBeat * chart.beatMs).round();
    if (start >= end) break;
    final stop = min(end, (note.endBeat * chart.beatMs).round());
    if (stop <= cursor || stop <= start) continue;
    if (start > cursor) events.add((const <int>[], start - cursor));
    events.add(([note.midi], stop - max(cursor, start)));
    cursor = stop;
  }
  if (cursor < end) events.add((const <int>[], end - cursor));
  return events;
}
