// lib/core/audio/play_along.dart
//
// The scoring engine behind play-along and sing-along. Pure Dart, no Flutter —
// it takes a target melody (a [PlayAlongChart]) and a stream of [PitchReading]s
// over time, and decides, per note, whether you played/sang it: the right pitch
// (optionally octave-agnostic, for voices) within a cents window for enough of
// the note's duration. The moving-score UI is just a view over this state.
//
// Unit-tested in test/play_along_test.dart with fabricated readings.

import 'dart:math';

import 'package:comet_beat/core/audio/pitch_analysis.dart';

/// One target note, positioned in musical time (beats from the chart start).
class TargetNote {
  const TargetNote({
    required this.midi,
    required this.startBeat,
    required this.beats,
  });

  final int midi;
  final double startBeat;
  final double beats;

  double get endBeat => startBeat + beats;
}

/// A target melody at a fixed tempo.
class PlayAlongChart {
  const PlayAlongChart({
    required this.name,
    required this.bpm,
    required this.notes,
    this.octaveAgnostic = false,
  });

  final String name;
  final int bpm;
  final List<TargetNote> notes;

  /// When true, a pitch matches if its pitch *class* matches (any octave) — the
  /// right default for singing, where the octave is voice-dependent.
  final bool octaveAgnostic;

  double get beatMs => 60000.0 / bpm;
  double get totalBeats =>
      notes.isEmpty ? 0 : notes.map((n) => n.endBeat).reduce(max);
  double get totalMs => totalBeats * beatMs;

  /// Same chart at a different tempo (used by the slow-down control).
  PlayAlongChart copyWith({int? bpm}) => PlayAlongChart(
        name: name,
        bpm: bpm ?? this.bpm,
        notes: notes,
        octaveAgnostic: octaveAgnostic,
      );
}

/// A star-score to hand `scoreToStars` / `GameResultView.starScore` so stars
/// reflect the **fraction** of a variable-length chart hit, not a raw count:
/// ≥90% → 3★ (`thresholds[2]`), ≥70% → 2★ (`thresholds[1]`), any hit → 1★, none
/// → 0. Lets one game score charts of any length fairly against its fixed
/// `[1★,2★,3★]` [thresholds] (e.g. singing a Song Book song of arbitrary length).
int scaledStarScore(int hits, int total, List<int> thresholds) {
  if (hits <= 0 || total <= 0) return 0;
  final pct = hits / total;
  if (pct >= 0.9) return thresholds[2];
  if (pct >= 0.7) return thresholds[1];
  return 1;
}

enum NoteResult { pending, hit, missed }

typedef NoteMeasurement = ({
  int midi,
  double beat,
  double duration,
  bool hit,
  double coverage,
  double? signedCents,
  double? absoluteCents,
});

/// A frozen loop result. The next scoring frame belongs to the new pass.
typedef LoopPass = ({int number, int hits, List<NoteMeasurement> notes});

/// Mutable per-note scoring state.
class NoteState {
  NoteState(this.note);

  final TargetNote note;
  NoteResult result = NoteResult.pending;

  int _good = 0;
  int _total = 0;
  double _sumCents = 0;
  double _sumAbsoluteCents = 0;
  int _centsCount = 0;

  /// Fraction of sampled frames (while this note was active) that were on pitch.
  double get coverage => _total == 0 ? 0 : _good / _total;

  /// Mean signed deviation of readings close enough to identify this target.
  /// Include out-of-tune attempts. Silence and other notes give no evidence.
  double? get avgCents => _centsCount == 0 ? null : _sumCents / _centsCount;

  /// Opposite errors cancel in the signed mean but both matter for accuracy.
  double? get meanAbsoluteCents =>
      _centsCount == 0 ? null : _sumAbsoluteCents / _centsCount;

  /// Share of frames close enough to identify this pitch, including misses.
  double get measuredCoverage => _total == 0 ? 0 : _centsCount / _total;

  NoteMeasurement get measurement => (
        midi: note.midi,
        beat: note.startBeat,
        duration: note.beats,
        hit: result == NoteResult.hit,
        coverage: measuredCoverage,
        signedCents: avgCents,
        absoluteCents: meanAbsoluteCents,
      );

  void _reset() {
    result = NoteResult.pending;
    _good = _total = _centsCount = 0;
    _sumCents = _sumAbsoluteCents = 0;
  }

  /// A short correct attack followed by silence is a coverage miss. Only
  /// diagnose flat or sharp when there is a sustained directional error.
  double? intonationMiss({
    required double tolerance,
    required double coverage,
  }) {
    final cents = avgCents;
    if (result != NoteResult.missed ||
        cents == null ||
        _centsCount < _total * coverage ||
        cents.abs() <= tolerance) {
      return null;
    }
    return cents;
  }
}

/// Feed [update] wall-clock elapsed time plus the latest pitch reading each
/// frame; read [notes], [activeNote], [hits], [accuracy], [finished] for the UI.
class PlayAlongEngine {
  PlayAlongEngine(
    this.chart, {
    this.centsTolerance = 45,
    this.hitCoverage = 0.4,
    this.leadInBeats = 4,
    this.collectLoopPasses = false,
  }) : notes = chart.notes.map(NoteState.new).toList();

  final PlayAlongChart chart;

  /// How far off a note may be and still count (in cents).
  final double centsTolerance;

  /// Fraction of a note's active frames that must be on pitch to count as a hit.
  final double hitCoverage;

  /// A count-in before the first note, so the player can get ready.
  final double leadInBeats;

  final List<NoteState> notes;

  /// Only the practice screen needs snapshots. Other players can loop
  /// without allocating a new report on every repetition.
  final bool collectLoopPasses;
  LoopPass? _lastPass;
  LoopPass? _previousPass;
  LoopPass? get lastPass => _lastPass;
  LoopPass? get previousPass => _previousPass;
  bool _completeFromStart = false;

  double _elapsedMs = 0;

  // Practice loop: while set, musical time wraps back to [_loopStartBeat] each
  // time it reaches [_loopEndBeat]. [_rewoundBeats] is the musical time subtracted
  // so far, keeping the external (ever-growing) clock and musical time in sync.
  double _rewoundBeats = 0;
  // A beat can be a repeating fraction of a millisecond. Treat round-off at
  // a boundary consistently when finalizing notes, sampling and rewinding.
  static const _beatEpsilon = 1e-9;
  double? _loopStartBeat;
  double? _loopEndBeat;

  /// Musical position now, in beats. Negative during the count-in.
  double get currentBeat {
    final beat = _elapsedMs / chart.beatMs - leadInBeats - _rewoundBeats;
    final start = _loopStartBeat ?? 0;
    return (beat - start).abs() <= _beatEpsilon ? start : beat;
  }

  /// Whether a practice loop is active.
  bool get isLooping => _loopStartBeat != null && _loopEndBeat != null;

  /// Changes on every rewind, including a one-note loop sampled at exactly
  /// the same beat on successive ticks.
  double get rewoundBeats => _rewoundBeats;
  double? get loopStartBeat => _loopStartBeat;
  double? get loopEndBeat => _loopEndBeat;

  /// Set (or clear, with nulls / an empty span) a practice loop over the
  /// half-open beat range [startBeat, endBeat). While active, playback wraps
  /// back to [startBeat] on reaching [endBeat], re-arming the notes inside so
  /// they can be practiced again.
  void setLoop(double? startBeat, double? endBeat) {
    _lastPass = _previousPass = null;
    _completeFromStart = false;
    if (startBeat == null ||
        endBeat == null ||
        !startBeat.isFinite ||
        !endBeat.isFinite ||
        endBeat - startBeat <= _beatEpsilon) {
      _loopStartBeat = _loopEndBeat = null;
      return;
    }
    // A selection made halfway through a passage first needs a rewind.
    _completeFromStart = currentBeat <= startBeat + _beatEpsilon;
    _loopStartBeat = startBeat;
    _loopEndBeat = endBeat;
  }

  bool get inCountIn => currentBeat < 0;
  bool get finished => currentBeat + _beatEpsilon >= chart.totalBeats;

  int get hits => notes.where((n) => n.result == NoteResult.hit).length;
  int get judged => notes.where((n) => n.result != NoteResult.pending).length;
  double get accuracy => notes.isEmpty ? 0 : hits / notes.length;

  /// The note whose time window contains [currentBeat], or null (count-in/gap).
  NoteState? get activeNote {
    final i = activeIndex;
    return i < 0 ? null : notes[i];
  }

  /// Shared by scoring and the live coach. In easy mode the nearest note
  /// can change before the player leaves the 70-cent target window.
  double? targetCents(PitchReading reading, TargetNote target) {
    if (!reading.hasPitch) return null;
    var error = reading.midi - target.midi;
    if (!error.isFinite) return null;
    if (chart.octaveAgnostic) error -= 12 * (error / 12).round();
    final cents = error * 100;
    return cents.abs() <= max(50.0, centsTolerance) ? cents : null;
  }

  /// Index into [notes] of the active note, or -1 (count-in / between notes).
  int get activeIndex {
    final b = currentBeat + _beatEpsilon;
    for (var i = 0; i < notes.length; i++) {
      if (b >= notes[i].note.startBeat && b < notes[i].note.endBeat) return i;
    }
    return -1;
  }

  /// Index of the next upcoming note (the first that starts at/after now), or
  /// -1 when none remain — used by the coach view.
  int get nextIndex {
    final b = currentBeat - _beatEpsilon;
    for (var i = 0; i < notes.length; i++) {
      if (notes[i].note.startBeat >= b) return i;
    }
    return -1;
  }

  /// Advance to [elapsedMs] and sample [reading] against the active note.
  void update({required double elapsedMs, required PitchReading reading}) {
    // A loop picked behind the playhead can first land midway through a
    // note. That partial repetition has no usable start, even for one note.
    final pastSelection = isLooping && currentBeat >= _loopEndBeat!;
    _elapsedMs = elapsedMs;

    // Practice loop: rewind musical time to the loop start whenever it passes
    // the loop end, re-arming the loop's notes for another pass.
    if (isLooping) {
      final end = _loopEndBeat!;
      final length = end - _loopStartBeat!;
      final overshoot = currentBeat + _beatEpsilon - end;
      if (overshoot >= 0) {
        // Skip missed repetitions in one step after a long scheduling gap.
        // Never invent a pass when the clock jumped over an entire loop.
        final wraps = 1 + (overshoot / length).floor();
        if (collectLoopPasses && _completeFromStart && wraps == 1) {
          _capturePass(end);
        }
        _rewoundBeats += wraps * length;
        _rearmLoopNotes(includeLater: pastSelection);
        _completeFromStart =
            (!pastSelection && wraps == 1) || currentBeat == _loopStartBeat;
      }
    }

    _finalizeThrough(currentBeat);
    final active = activeNote;
    if (active != null && active.result == NoteResult.pending) {
      active._total++;
      final cents = targetCents(reading, active.note);
      if (cents != null) {
        if (cents.abs() <= centsTolerance) active._good++;
        active._sumCents += cents;
        active._sumAbsoluteCents += cents.abs();
        active._centsCount++;
      }
    }
  }

  void _finalizeThrough(double beat) {
    for (final n in notes) {
      if (n.result == NoteResult.pending &&
          beat + _beatEpsilon >= n.note.endBeat) {
        n.result =
            n.coverage >= hitCoverage ? NoteResult.hit : NoteResult.missed;
      }
    }
  }

  bool _startsInLoop(NoteState note) {
    final start = note.note.startBeat + _beatEpsilon;
    return start >= _loopStartBeat! && start < _loopEndBeat!;
  }

  void _capturePass(double end) {
    // The sample at the boundary belongs to the next pass. Grade the
    // outgoing final note before clearing any of its counters.
    _finalizeThrough(end);
    final measurements = <NoteMeasurement>[];
    var hits = 0;
    for (final n in notes) {
      if (!_startsInLoop(n)) continue;
      // Silent samples count as an attempt. A skipped note or a note cut
      // short at the boundary cannot be compared to a complete repetition.
      if (n._total == 0 || n.result == NoteResult.pending) return;
      if (n.result == NoteResult.hit) hits++;
      measurements.add(n.measurement);
    }
    if (measurements.isEmpty) return;
    _previousPass = _lastPass;
    _lastPass = (
      number: (_previousPass?.number ?? 0) + 1,
      hits: hits,
      notes: List<NoteMeasurement>.unmodifiable(measurements),
    );
  }

  void reset() {
    _elapsedMs = 0;
    _rewoundBeats = 0;
    setLoop(null, null);
    for (final n in notes) {
      n._reset();
    }
  }

  /// If the player went back to an earlier passage, also discard any
  /// readings after it. Those notes will replay when the loop is cleared.
  void _rearmLoopNotes({required bool includeLater}) {
    for (final n in notes) {
      if (_startsInLoop(n) ||
          (includeLater && n.note.startBeat + _beatEpsilon >= _loopEndBeat!)) {
        n._reset();
      }
    }
  }
}

/// A few built-in charts so the modes have real content out of the box.
class PlayAlongCharts {
  /// Cello first-position intonation walk (D major-ish steps), slow.
  static const celloFirstPosition = PlayAlongChart(
    name: 'Cello: first position walk',
    bpm: 60,
    notes: [
      TargetNote(midi: 50, startBeat: 0, beats: 2), // D3
      TargetNote(midi: 52, startBeat: 2, beats: 2), // E3
      TargetNote(midi: 54, startBeat: 4, beats: 2), // F#3
      TargetNote(midi: 55, startBeat: 6, beats: 2), // G3
      TargetNote(midi: 57, startBeat: 8, beats: 4), // A3 (hold)
      TargetNote(midi: 55, startBeat: 12, beats: 2), // G3
      TargetNote(midi: 54, startBeat: 14, beats: 2), // F#3
      TargetNote(midi: 52, startBeat: 16, beats: 2), // E3
      TargetNote(midi: 50, startBeat: 18, beats: 4), // D3 (hold)
    ],
  );

  /// Guitar riff in first position (E-minor pentatonic shape), medium tempo.
  static const guitarRiff = PlayAlongChart(
    name: 'Guitar: pentatonic riff',
    bpm: 80,
    notes: [
      TargetNote(midi: 52, startBeat: 0, beats: 1), // E3
      TargetNote(midi: 55, startBeat: 1, beats: 1), // G3
      TargetNote(midi: 57, startBeat: 2, beats: 1), // A3
      TargetNote(midi: 59, startBeat: 3, beats: 1), // B3
      TargetNote(midi: 62, startBeat: 4, beats: 2), // D4 (hold)
      TargetNote(midi: 59, startBeat: 6, beats: 1), // B3
      TargetNote(midi: 57, startBeat: 7, beats: 1), // A3
      TargetNote(midi: 55, startBeat: 8, beats: 2), // G3
      TargetNote(midi: 52, startBeat: 10, beats: 2), // E3 (hold)
    ],
  );

  /// C-major scale up and down — one note per beat, for keyboard practice.
  static const keyboardScale = PlayAlongChart(
    name: 'Keyboard: C major scale',
    bpm: 100,
    notes: [
      TargetNote(midi: 60, startBeat: 0, beats: 1), // C4
      TargetNote(midi: 62, startBeat: 1, beats: 1), // D4
      TargetNote(midi: 64, startBeat: 2, beats: 1), // E4
      TargetNote(midi: 65, startBeat: 3, beats: 1), // F4
      TargetNote(midi: 67, startBeat: 4, beats: 1), // G4
      TargetNote(midi: 69, startBeat: 5, beats: 1), // A4
      TargetNote(midi: 71, startBeat: 6, beats: 1), // B4
      TargetNote(midi: 72, startBeat: 7, beats: 1), // C5
      TargetNote(midi: 71, startBeat: 8, beats: 1), // B4
      TargetNote(midi: 69, startBeat: 9, beats: 1), // A4
      TargetNote(midi: 67, startBeat: 10, beats: 1), // G4
      TargetNote(midi: 65, startBeat: 11, beats: 1), // F4
      TargetNote(midi: 64, startBeat: 12, beats: 1), // E4
      TargetNote(midi: 62, startBeat: 13, beats: 1), // D4
      TargetNote(midi: 60, startBeat: 14, beats: 2), // C4 (hold)
    ],
  );

  /// "Ode to Joy" (Beethoven, public domain) in C — a keyboard/cello tune.
  static const odeToJoy = PlayAlongChart(
    name: 'Ode to Joy',
    bpm: 100,
    notes: [
      TargetNote(midi: 64, startBeat: 0, beats: 1), // E
      TargetNote(midi: 64, startBeat: 1, beats: 1),
      TargetNote(midi: 65, startBeat: 2, beats: 1), // F
      TargetNote(midi: 67, startBeat: 3, beats: 1), // G
      TargetNote(midi: 67, startBeat: 4, beats: 1),
      TargetNote(midi: 65, startBeat: 5, beats: 1),
      TargetNote(midi: 64, startBeat: 6, beats: 1),
      TargetNote(midi: 62, startBeat: 7, beats: 1), // D
      TargetNote(midi: 60, startBeat: 8, beats: 1), // C
      TargetNote(midi: 60, startBeat: 9, beats: 1),
      TargetNote(midi: 62, startBeat: 10, beats: 1),
      TargetNote(midi: 64, startBeat: 11, beats: 1),
      TargetNote(midi: 64, startBeat: 12, beats: 1.5),
      TargetNote(midi: 62, startBeat: 13.5, beats: 0.5),
      TargetNote(midi: 62, startBeat: 14, beats: 2), // D (hold)
    ],
  );

  /// "Mary Had a Little Lamb" for singing — octave-agnostic, easy range.
  static const marySing = PlayAlongChart(
    name: 'Sing: Mary Had a Little Lamb',
    bpm: 100,
    octaveAgnostic: true,
    notes: [
      TargetNote(midi: 64, startBeat: 0, beats: 1), // E
      TargetNote(midi: 62, startBeat: 1, beats: 1), // D
      TargetNote(midi: 60, startBeat: 2, beats: 1), // C
      TargetNote(midi: 62, startBeat: 3, beats: 1), // D
      TargetNote(midi: 64, startBeat: 4, beats: 1), // E
      TargetNote(midi: 64, startBeat: 5, beats: 1),
      TargetNote(midi: 64, startBeat: 6, beats: 2),
      TargetNote(midi: 62, startBeat: 8, beats: 1), // D
      TargetNote(midi: 62, startBeat: 9, beats: 1),
      TargetNote(midi: 62, startBeat: 10, beats: 2),
      TargetNote(midi: 64, startBeat: 12, beats: 1), // E
      TargetNote(midi: 67, startBeat: 13, beats: 1), // G
      TargetNote(midi: 67, startBeat: 14, beats: 2),
    ],
  );

  /// "Twinkle, Twinkle" for singing — octave-agnostic, comfortable range.
  static const twinkleSing = PlayAlongChart(
    name: 'Sing: Twinkle, Twinkle',
    bpm: 96,
    octaveAgnostic: true,
    notes: [
      TargetNote(midi: 60, startBeat: 0, beats: 1), // C
      TargetNote(midi: 60, startBeat: 1, beats: 1),
      TargetNote(midi: 67, startBeat: 2, beats: 1), // G
      TargetNote(midi: 67, startBeat: 3, beats: 1),
      TargetNote(midi: 69, startBeat: 4, beats: 1), // A
      TargetNote(midi: 69, startBeat: 5, beats: 1),
      TargetNote(midi: 67, startBeat: 6, beats: 2), // G
      TargetNote(midi: 65, startBeat: 8, beats: 1), // F
      TargetNote(midi: 65, startBeat: 9, beats: 1),
      TargetNote(midi: 64, startBeat: 10, beats: 1), // E
      TargetNote(midi: 64, startBeat: 11, beats: 1),
      TargetNote(midi: 62, startBeat: 12, beats: 1), // D
      TargetNote(midi: 62, startBeat: 13, beats: 1),
      TargetNote(midi: 60, startBeat: 14, beats: 2), // C
    ],
  );
}
