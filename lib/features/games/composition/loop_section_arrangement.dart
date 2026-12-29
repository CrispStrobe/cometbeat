import 'package:comet_beat/core/audio/daw_sources.dart';
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/features/games/composition/daw_marked_range.dart';

/// One snapshot for both finding a sent performance and placing a fresh one.
/// Capture the full play order because adjacent sections can sound identical.
class LoopSectionArrangement {
  LoopSectionArrangement._(this.parts, this._start, this._end);

  final List<({GrooveSource source, double durationMs})> parts;
  final double _start;
  final double _end;

  static LoopSectionArrangement capture(
    LoopEngine engine,
    List<({GrooveScene scene, int repeats})> sections,
    int position,
  ) {
    RangeError.checkValidIndex(position, sections);
    final parts = <({GrooveSource source, double durationMs})>[];
    final saved = engine.captureScene();
    late double start;
    late double end;
    var at = 0.0;
    try {
      for (var i = 0; i < sections.length; i++) {
        final section = sections[i];
        if (i == position) start = at;
        engine.applyScene(section.scene);
        final source =
            GrooveSource(engine.spec, masterFxChain: engine.masterFxChain);
        final durationMs = engine.timing.totalMs.toDouble();
        for (var pass = 0; pass < section.repeats; pass++) {
          parts.add((source: source, durationMs: durationMs));
          at += durationMs;
        }
        if (i == position) end = at;
      }
    } finally {
      engine.applyScene(saved);
    }
    return LoopSectionArrangement._(parts, start, end);
  }

  DawSectionRange range(int track, {double offsetMs = 0}) => (
        track: track,
        startMs: offsetMs + _start,
        endMs: offsetMs + _end,
      );

  /// Prefer the last matching lane. Moving the entire lane is fine, but a
  /// cut, a tempo warp or a different take can invalidate a section boundary.
  DawSectionRange? findIn(DawTimeline timeline) {
    for (var i = timeline.tracks.length - 1; i >= 0; i--) {
      final clips = timeline.tracks[i].clips;
      if (clips.isEmpty || clips.length != parts.length) continue;
      final ordered = [...clips]
        ..sort((a, b) => a.startMs.compareTo(b.startMs));
      final offset = ordered.first.startMs;
      var at = offset;
      var j = 0;
      for (; j < parts.length; j++) {
        final clip = ordered[j];
        final part = parts[j];
        if (clip.trimStartMs != 0 ||
            clip.trimEndMs != 0 ||
            clip.warp ||
            (clip.startMs - at).abs() > 0.001 ||
            clip.source is! GrooveSource ||
            clip.source.cacheKey != part.source.cacheKey) {
          break;
        }
        at += part.durationMs;
      }
      if (j == parts.length) return range(i, offsetMs: offset);
    }
    return null;
  }
}
