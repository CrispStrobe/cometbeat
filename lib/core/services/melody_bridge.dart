// MelodyBridge — the pitched twin of BeatBridge. One in-memory "current tune"
// that modes can PUBLISH to and PULL from, so the Loop Mixer, Live Looper and
// the Trackers can hand the SAME melody around: build it in one, load it in
// another. The unit is a bar-cycle of [PatternCell]s (the melodic pattern the
// engine already renders) plus the instrument it was voiced with and the
// tempo/key it was authored at.
//
// Like BeatBridge: a plain singleton (screens are navigated one at a time, so
// an explicit publish/pull is the right model), listenable via [melody]. Pure
// Dart (only depends on the loop-engine model) → unit-tested.

import 'package:comet_beat/core/audio/loop_engine.dart'
    show LoopMeter, PatternCell, kPatternSteps;
import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:flutter/foundation.dart';

/// An immutable snapshot of a shared tune: the melodic cells plus the
/// instrument name it was voiced with and the tempo/key it was authored at.
class SharedMelody {
  SharedMelody({
    required List<PatternCell> cells,
    required this.tempoBpm,
    this.meter = LoopMeter.fourFour,
    this.instrument,
    this.key = 0,
    this.source = '',
    this.credits = const ScoreCredits.empty(),
  }) : cells = List<PatternCell>.unmodifiable(cells);

  /// One bar-cycle of the melody, as the engine's own [PatternCell]s.
  final List<PatternCell> cells;

  /// The instrument the tune was voiced with (an `Instrument.name`), or null.
  final String? instrument;

  final int tempoBpm;
  final LoopMeter meter;
  int get steps => cells.fold<int>(0, (n, cell) => n + cell.steps);

  /// Semitones the tune's pitches were transposed by (the authoring key).
  final int key;

  /// Which mode published it (e.g. 'loopmixer') — for a friendly note.
  final String source;
  final ScoreCredits credits;

  /// True when there is no sounding note (all rests).
  bool get isEmpty => cells.every((c) => c.midis == null || c.midis!.isEmpty);

  /// When the receiving editor transposes at playback, compensate once
  /// so a round trip through an absolute-pitch editor keeps the same notes.
  List<PatternCell> toCells({int? destinationKey}) {
    final shift = destinationKey == null ? 0 : key - destinationKey;
    if (shift == 0) return [...cells];
    return [
      for (final cell in cells)
        if (cell.midis case final pitches?)
          cell.copyWith(midis: [for (final midi in pitches) midi + shift])
        else
          cell,
    ];
  }
}

/// Converts a per-row melody grid (one absolute MIDI or null per step, as the
/// Tracker/Workshop hold it) into the engine's [PatternCell] run-list.
///
/// A run of empty rows following a note is folded into that note's length (the
/// tracker "let it ring" semantics — an empty cell sustains the previous
/// trigger); a leading run of empties becomes one rest cell. The result always
/// sums to [steps] (default [kPatternSteps] = the 2-bar vamp grid): rows beyond
/// [steps] are windowed off, and a shorter grid is padded with a trailing rest.
/// So a 16-step source maps 1:1; other lengths window/pad rather than resample.
List<PatternCell> patternCellsFromMidiRows(
  List<int?> rows, {
  int steps = kPatternSteps,
  List<double>? velocities,
}) {
  final cells = <PatternCell>[];
  var i = 0;
  while (i < steps) {
    final midi = i < rows.length ? rows[i] : null;
    var len = 1;
    while (i + len < steps) {
      final next = (i + len) < rows.length ? rows[i + len] : null;
      if (next != null) break; // a fresh trigger starts a new cell
      len++;
    }
    // A note carries the dynamics of its ONSET step (rests stay full/ignored).
    final vel = (midi != null && velocities != null && i < velocities.length)
        ? velocities[i]
        : 1.0;
    cells.add(
      PatternCell(
        midis: midi == null ? null : [midi],
        steps: len,
        velocity: vel,
      ),
    );
    i += len;
  }
  return cells;
}

/// The inverse of [patternCellsFromMidiRows]: expands a [PatternCell] run-list
/// back onto a [rows]-long grid, placing each note's MIDI at its ONSET row only
/// (sustained steps stay empty — the tracker rings them). Each pitch is shifted
/// by [transpose] semitones (used to fold a shared tune's authoring key back
/// into absolute pitches). Cells past [rows] are windowed off.
List<int?> midiRowsFromPatternCells(
  List<PatternCell> cells,
  int rows, {
  int transpose = 0,
}) {
  final out = List<int?>.filled(rows, null);
  var step = 0;
  for (final c in cells) {
    if (step >= rows) break;
    final midis = c.midis;
    if (midis != null && midis.isNotEmpty) out[step] = midis.first + transpose;
    step += c.steps;
  }
  return out;
}

class MelodyBridge {
  MelodyBridge._();
  static final MelodyBridge instance = MelodyBridge._();

  /// The current shared tune (null until something publishes). Listenable so a
  /// visible screen can react.
  final ValueNotifier<SharedMelody?> melody =
      ValueNotifier<SharedMelody?>(null);

  SharedMelody? get current => melody.value;
  bool get hasMelody => melody.value != null && !melody.value!.isEmpty;

  /// Incompatible meters can have the same number of eighths.
  SharedMelody? availableFor({
    LoopMeter? meter = LoopMeter.fourFour,
    int? maxSteps,
  }) {
    final tune = current;
    if (tune == null ||
        tune.meter != meter ||
        tune.isEmpty ||
        tune.cells.any((cell) => cell.steps <= 0) ||
        (maxSteps != null && tune.steps > maxSteps)) {
      return null;
    }
    return tune;
  }

  void publish(SharedMelody m) => melody.value = m;

  void clear() => melody.value = null;
}
