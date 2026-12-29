import 'package:comet_beat/core/audio/score_voice.dart';
import 'package:comet_beat/core/notation/written_rhythm.dart'
    show padScoreToBars, writtenBarSpan;
import 'package:crisp_notation_core/crisp_notation_core.dart';

typedef ScoreStem = List<ScoreStrike>;
typedef ScoreSchedule = ({
  List<List<ScoreStem>> stemsByPart,
  List<({String id, double start, double end})> schedule,
  double endSeconds,
  bool looping,
  double quarterBpm,
  TimeSignature meter,
});

/// The notation scheduler counts anonymous notes but emits events only for
/// identified ones. Give generated notes temporary ids on a playback copy.
/// Reserve existing ids first so an imported id can never be shadowed.
Score _identifyNotes(Score score, int part) {
  final used = <String>{};
  var anonymous = false;
  for (final bar in score.measures) {
    for (final voice in bar.voices) {
      for (final e in voice) {
        final id = e.id;
        if (id != null) {
          used.add(id);
        } else if (e is NoteElement) {
          anonymous = true;
        }
      }
    }
  }
  if (!anonymous) return score;
  var next = 0;
  String newId() {
    String id;
    do {
      id = 'playback:$part:${next++}';
    } while (used.contains(id));
    return id;
  }

  List<MusicElement> identify(List<MusicElement> voice) => [
        for (final e in voice)
          if (e is NoteElement && e.id == null) e.copyWith(id: newId()) else e,
      ];
  return score.copyWith(
    measures: [
      for (final m in score.measures)
        m.copyWith(
          elements: identify(m.elements),
          voice2: identify(m.voice2),
          voice3: identify(m.voice3),
          voice4: identify(m.voice4),
        ),
    ],
  );
}

/// The schedule exposes bar starts, but no event for a rest without an
/// id. Resolve the last visited bar's end from its actual written duration.
/// Earlier bars already have a boundary at the next visit.
Fraction _barLength(Score part, int index, TimeSignature? meter) {
  var bar = part.measures[index];
  while (bar.measureRepeat != null) {
    final distance = bar.measureRepeat!;
    if (distance <= 0 || distance > index) break;
    index -= distance;
    bar = part.measures[index];
  }
  return writtenBarSpan(bar, meter);
}

/// Integrate tempo changes once. Voices can ask about overlapping notes
/// in any order, so locate each distinct beat by binary search.
class _ScoreClock {
  _ScoreClock(this.map, this.speed) {
    for (var i = 1; i < map.spans.length; i++) {
      final previous = map.spans[i - 1];
      final length = (map.spans[i].at - previous.at).toDouble();
      _starts.add(_starts.last + length * (240 / previous.quarterBpm));
    }
  }

  final TempoMap map;
  final double speed;
  final _starts = <double>[0];
  final _times = <Fraction, ({double seconds, double bpm})>{};

  ({double seconds, double bpm}) at(Fraction beat) =>
      _times.putIfAbsent(beat, () {
        var lo = 0;
        var hi = map.spans.length;
        while (lo + 1 < hi) {
          final mid = (lo + hi) ~/ 2;
          if (map.spans[mid].at <= beat) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        final span = map.spans[lo];
        final elapsed = (beat - span.at).toDouble() * (240 / span.quarterBpm);
        return (seconds: (_starts[lo] + elapsed) / speed, bpm: span.quarterBpm);
      });
}

/// Schedule aligned parts on the first staff's bar grid and repeat order.
/// The editor follows written tempos. An external clock supplies [quarterMs]
/// to keep every beat at a fixed duration, including after a tempo mark.
/// [cursorId] can address notes by staff and written position for both
/// selection and highlights. Markings still use the original element ids.
ScoreSchedule scheduleScore(
  List<Score> scores, {
  int? quarterMs,
  double speed = 1,
  Set<int> mutedParts = const {},
  Set<String> loopIds = const {},
  String Function(int part, PlaybackNote note)? cursorId,
}) {
  if (quarterMs != null && quarterMs <= 0) {
    throw ArgumentError.value(quarterMs, 'quarterMs', 'must be positive');
  }
  // The Workshop canvas already pads shorter parts. Files read directly
  // by the CLI and Audio Editor may still have unequal staff lengths.
  final bars = scores.fold<int>(
    0,
    (n, score) => score.measures.length > n ? score.measures.length : n,
  );
  final parts = [
    for (final (index, score) in scores.indexed)
      _identifyNotes(padScoreToBars(score, bars), index),
  ];
  final meters = <(Fraction, TimeSignature)>[];
  (int, Fraction, TimeSignature?)? lastBar;
  final performance = ensemblePlaybackSchedule(
    parts,
    onMeasure: (index, at, meter) {
      lastBar = (index, at, meter);
      final current = meter ?? const TimeSignature(4, 4);
      if (meters.isEmpty || meters.last.$2 != current) {
        meters.add((at, current));
      }
    },
  );
  late final clock = _ScoreClock(performance.tempoMap, speed);
  double seconds(Fraction at) => quarterMs == null
      ? clock.at(at).seconds
      : at.toDouble() * 4 * quarterMs / 1000;

  // The selected part can be muted while practising with accompaniment.
  Fraction? from, to;
  if (loopIds.isNotEmpty) {
    // Loop the first occurrence of each selected note. A later repeat of
    // the same bar must not pull the intervening bars into the selection.
    final pending = {...loopIds};
    for (final (part, track) in performance.tracks.indexed) {
      for (final event in track) {
        if (event.isRest && cursorId != null) continue;
        final id = cursorId?.call(part, event) ?? event.elementId;
        if (!pending.remove(id)) continue;
        if (from == null || event.start < from) from = event.start;
        if (to == null || event.end > to) to = event.end;
      }
    }
  }
  final origin = from ?? Fraction.zero;
  final offset = seconds(origin);
  final stemsByPart = [for (final _ in parts) <ScoreStem>[]];
  final schedule = <({String id, double start, double end})>[];
  final fromMs = (offset * 1000).round();
  final untilMs = to == null ? null : (seconds(to) * 1000).round();
  var endSeconds = to == null ? 0.0 : seconds(to) - offset;
  final last = lastBar;
  if (to == null && last != null) {
    final (index, at, meter) = last;
    for (final (part, score) in parts.indexed) {
      if (part != 0 && mutedParts.contains(part)) continue;
      final end = seconds(at + _barLength(score, index, meter));
      if (end > endSeconds) endSeconds = end;
    }
  }
  for (final (index, track) in performance.tracks.indexed) {
    if (mutedParts.contains(index)) continue;
    final part = parts[index];
    final transpose = part.transposition;
    final shift = transpose == null
        ? 0
        : (transpose.down ? -1 : 1) *
            (transpose.interval.semitones + transpose.octaves * 12);
    final phrasing = ScorePhrasing(part);
    final voices = <int, ScoreVoice>{};
    final tieEnds = <int, Fraction>{};
    for (final event in track) {
      // Events arrive in onset order. Beyond the loop, only an unbroken
      // tie can affect a note already sounding inside the selection.
      if (to != null && event.start >= to) {
        tieEnds.removeWhere((_, end) => end < event.start);
        if (tieEnds.isEmpty) break;
        if (tieEnds.remove(event.voice) != event.start) continue;
      }
      if (to == null && seconds(event.end) > endSeconds) {
        endSeconds = seconds(event.end);
      }
      final note = phrasing.notes[event.elementId];
      if (event.isRest || note == null) continue;
      // Preserve tie chains across either boundary. Only the cursor is
      // clipped here. ScoreVoice slices the fully articulated attacks.
      if (event.end <= origin && !note.hasOutgoingTie) continue;
      if (to != null && event.end >= to && note.hasOutgoingTie) {
        tieEnds[event.voice] = event.end;
      }
      if (quarterMs == null &&
          event.end > origin &&
          (to == null || event.start < to)) {
        schedule.add(
          (
            id: cursorId?.call(index, event) ?? event.elementId,
            start:
                seconds(event.start < origin ? origin : event.start) - offset,
            end:
                seconds(to != null && event.end > to ? to : event.end) - offset,
          ),
        );
      }
      final voice = voices.putIfAbsent(
        event.voice,
        () => ScoreVoice(
          phrasing,
          shift: shift,
          fromMs: fromMs,
          untilMs: untilMs,
        ),
      );
      final beatMs =
          quarterMs ?? (60000 / (clock.at(event.start).bpm * speed)).round();
      voice.add(
        note,
        onset: (seconds(event.start) * 1000).round(),
        stop: (seconds(event.end) * 1000).round(),
        quarterMs: beatMs,
      );
    }
    for (final voice in voices.values) {
      stemsByPart[index].addAll(voice.finish());
    }
  }
  return (
    stemsByPart: stemsByPart,
    schedule: schedule,
    endSeconds: endSeconds,
    looping: from != null,
    quarterBpm: quarterMs == null ? clock.at(origin).bpm : 60000 / quarterMs,
    meter: meters.isEmpty
        ? const TimeSignature(4, 4)
        : meters.lastWhere((entry) => entry.$1 <= origin).$2,
  );
}
