// lib/features/games/composition/groove_notation.dart
//
// Groove → crisp_notation Score: the Loop Mixer's live-engraving bridge (the
// app's signature "you're quietly writing notation" trick, scaled up from
// Colour Melody). Pattern cells are data (loop_engine.dart), so engraving is
// a pure mapping: eighth-note steps → note/rest durations, 8 steps per 4/4
// bar, cells split at barlines.

import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/synth.dart' show Drum;
import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/shared/midi_pitch.dart';
import 'package:crisp_notation/crisp_notation.dart';

// B1 — `pitchFromMidi` used to be copy-pasted into five files (two spelled via a
// pitch-class table, two via natural-below-plus-sharp; all four agreed with the
// canonical one). It now lives once in `lib/shared/midi_pitch.dart` and is
// re-exported here, so this file's existing consumers are unaffected.
export 'package:comet_beat/shared/midi_pitch.dart' show pitchFromMidi;

// Greedy decomposition of an eighth-step run into engravable durations.
const _durations = [
  (8, NoteDuration.whole),
  (6, NoteDuration(DurationBase.half, dots: 1)),
  (4, NoteDuration.half),
  (3, NoteDuration(DurationBase.quarter, dots: 1)),
  (2, NoteDuration.quarter),
  (1, NoteDuration.eighth),
];

/// Engrave the eighth-step grid, splitting cells at the meter's barlines.
Score grooveScore(
  List<PatternCell> cells, {
  Clef clef = Clef.treble,
  LoopMeter meter = LoopMeter.fourFour,
}) {
  final measures = <Measure>[];
  var bar = <MusicElement>[];
  var posInBar = 0;
  var idc = 0; // LM-UX3: stable note ids for playback highlight

  void emit(List<int>? midis, int steps) {
    var remaining = steps;
    while (remaining > 0) {
      final roomInBar = meter.stepsPerBar - posInBar;
      final fit = remaining > roomInBar ? roomInBar : remaining;
      final (chunk, duration) = _durations.firstWhere((d) => d.$1 <= fit);
      if (midis == null || midis.isEmpty) {
        bar.add(RestElement(duration));
      } else {
        bar.add(
          NoteElement(
            pitches: [for (final m in midis) pitchFromMidi(m)],
            duration: duration,
            id: 'g${idc++}',
          ),
        );
      }
      posInBar += chunk;
      remaining -= chunk;
      if (posInBar == meter.stepsPerBar) {
        measures.add(Measure(bar));
        bar = <MusicElement>[];
        posInBar = 0;
      }
    }
  }

  for (final cell in cells) {
    emit(cell.midis, cell.steps);
  }
  if (bar.isNotEmpty) measures.add(Measure(bar));

  return Score(
    clef: clef,
    // Keep the compact, unmarked staff of existing 4/4 grooves.
    timeSignature: meter == LoopMeter.fourFour
        ? null
        : TimeSignature(meter.numerator, meter.denominator),
    measures: measures,
  );
}

/// Selects a practical single staff for a pitched groove voice. A low median
/// with a clear majority below middle C belongs on bass; mixed or upper-range
/// material stays on treble so isolated low notes do not force a whole voice
/// into ledger lines.
Clef clefForGrooveCells(List<PatternCell> cells) {
  final midis = _sortedMidis(cells);
  if (midis.isEmpty) return Clef.treble;
  final median = midis[midis.length ~/ 2];
  final low = midis.where((m) => m <= 60).length;
  return low * 100 >= midis.length * 60 && median <= 60
      ? Clef.bass
      : Clef.treble;
}

/// How a groove track should be engraved: on one staff, or on a grand staff.
enum GrooveStaff {
  /// One treble staff.
  treble,

  /// One bass staff.
  bass,

  /// A treble+bass grand staff — the track genuinely uses both ranges, so no
  /// single clef can hold it without stacks of ledger lines.
  grand,
}

/// Middle C. The split point between the two staves of a grand staff, and the
/// boundary [clefForGrooveCells] already reasons about.
const int _kMiddleC = 60;

/// How far outside middle C a note has to sit before it counts as genuinely
/// belonging to the other staff.
///
/// A third either way. Without a margin, a track hovering around middle C would
/// flip to a grand staff on a single incidental B3, which is more staff than the
/// music needs.
const int _kStaffMargin = 4;

/// The staff a groove track wants, based on the range it actually uses.
///
/// [Clef]-per-track was the old answer and it is wrong for anything wide: a
/// bassline with a high fill, or a two-handed keyboard part, gets forced onto
/// one staff and renders with piles of ledger lines. This returns
/// [GrooveStaff.grand] when the track has real content on BOTH sides of middle C
/// — which is exactly when a pianist would reach for two staves — and otherwise
/// defers to [clefForGrooveCells] so the single-staff cases are unchanged.
GrooveStaff grooveStaffForCells(List<PatternCell> cells) {
  final midis = _sortedMidis(cells);
  if (midis.isEmpty) return GrooveStaff.treble;

  // "Real content", not "one stray note": require at least two notes clearly on
  // each side, so a single low pickup or high grace note does not split the
  // staff. A two-note track cannot be a grand staff by this rule, which is the
  // right call — two notes are not a two-handed part.
  var clearlyLow = 0;
  var clearlyHigh = 0;
  for (final midi in midis) {
    if (midi < _kMiddleC - _kStaffMargin) clearlyLow++;
    if (midi > _kMiddleC + _kStaffMargin) clearlyHigh++;
  }
  if (clearlyLow >= 2 && clearlyHigh >= 2) return GrooveStaff.grand;

  // Deliberately NO separate "the span is wide" rule. One was tried and had to
  // go: a >2-octave span fires on a treble line with a single low pickup, which
  // is exactly the incidental note the count above is there to ignore — the span
  // rule silently overrode it. And it was redundant anyway, because notes that
  // bunch at two extremes (a low ostinato under a high line) already give two
  // clear notes on each side. The count IS the rule.
  return clefForGrooveCells(cells) == Clef.bass
      ? GrooveStaff.bass
      : GrooveStaff.treble;
}

/// Every sounding pitch in [cells], ascending.
List<int> _sortedMidis(List<PatternCell> cells) => [
      for (final cell in cells)
        if (cell.midis case final values?) ...values,
    ]..sort();

/// Steps a [grooveScore] element occupies (reverse of the [_durations] grid).
int _durationSteps(NoteDuration d) {
  for (final (s, dur) in _durations) {
    if (dur == d) return s;
  }
  return 1;
}

/// The id of the note sounding at eighth [step] in a [grooveScore],
/// or null during a rest or past the end. This is the position the
/// Loop Mixer's live sheet-music highlight (LM-UX3) reads from its loop clock.
String? grooveNoteIdAtStep(Score score, int step) {
  if (step < 0) return null;
  var pos = 0;
  for (final m in score.measures) {
    for (final el in m.elements) {
      final s = _durationSteps(el.duration);
      if (el is NoteElement && el.id != null && step >= pos && step < pos + s) {
        return el.id;
      }
      pos += s;
    }
  }
  return null;
}

/// A drum pattern as ONE rhythm-reduction staff for the live panel: every
/// eighth-step that has any hit becomes a notehead chord on the drums' distinct
/// lines (kick low, snare middle, hat high — see [_drumMidi]); silent steps
/// merge into one rest. A compact "your beat, as notes" view — a reduction, not
/// real percussion notation (the kid theme has no drum staff yet). Treble clef
/// keeps it consistent with [drumParts]'s shipped export.
Score drumGrooveScore(
  DrumRowsPattern pattern, {
  Clef clef = Clef.treble,
  LoopMeter meter = LoopMeter.fourFour,
}) {
  final steps = pattern.rows.values.fold<int>(
    0,
    (m, row) => row.length > m ? row.length : m,
  );
  bool hit(Drum d, int step) {
    final row = pattern.rows[d];
    return row != null && step < row.length && row[step];
  }

  bool anyHit(int step) => Drum.values.any((d) => hit(d, step));
  final cells = <PatternCell>[];
  var i = 0;
  while (i < steps) {
    if (anyHit(i)) {
      final hits = [
        for (final d in Drum.values)
          if (hit(d, i)) _drumMidi(d),
      ]..sort();
      cells.add(PatternCell(midis: hits, steps: 1));
      i++;
    } else {
      var j = i;
      while (j < steps && !anyHit(j)) {
        j++;
      }
      cells.add(PatternCell(steps: j - i));
      i = j;
    }
  }
  return grooveScore(cells, clef: clef, meter: meter);
}

/// The pitched Loop Mixer tracks, in the engraving priority the live score
/// panel already uses (voice · melody · chords · sparkle · bass). Drums/beat
/// are unpitched and deliberately absent.
const grooveTrackOrder = ['voice', 'melody', 'chords', 'sparkle', 'bass'];

/// Keep the built-in lead first, then include every added pitched track.
Iterable<String> pitchedGrooveTrackIds(LoopEngine engine) sync* {
  final ids = {
    for (final track in engine.tracks)
      if (engine.enabled.contains(track.id) && track.isPitched) track.id,
  };
  for (final id in grooveTrackOrder) {
    if (ids.remove(id)) yield id;
  }
  yield* ids;
}

/// The [engine]'s enabled pitched tracks engraved as one multi-part score —
/// the Loop Mixer's "your groove IS a score" export ("Save to Song Book").
/// One [Score] per track in [pitchedGrooveTrackIds]. Custom names take
/// precedence over the localized defaults supplied by [nameOf].
///
/// Drums/beat are skipped: the kid theme has no percussion staff yet, so
/// there is nothing honest to engrave for them (v1).
///
/// Returns null when no pitched track is enabled — nothing to save.
({
  MultiPartScore score,
  List<String> partNames,
  List<String> trackIds,
  ScoreCredits credits,
})? grooveParts(
  LoopEngine engine, {
  required String Function(String id) nameOf,
}) {
  final parts = <Score>[];
  final partNames = <String>[];
  final trackIds = <String>[];
  for (final id in pitchedGrooveTrackIds(engine)) {
    // Transposed to the current key/scale, so the saved score matches the sound.
    final cells = engine.engravedCellsFor(id);
    if (cells == null) continue; // defensive: an unpitched id in the order
    parts.add(
      grooveScore(
        cells,
        clef: clefForGrooveCells(cells),
        meter: engine.timing.meter,
      ),
    );
    partNames.add(engine.trackName(id) ?? nameOf(id));
    // The track each part CAME FROM, so a caller can recover what notation
    // cannot carry — the synth voice above all. Returned rather than
    // re-derived: the enabled/pitched filter above is the thing that decides
    // which parts exist, and a caller repeating it would silently desync the
    // moment this loop changes.
    trackIds.add(id);
  }
  if (parts.isEmpty) return null;
  return (
    score: MultiPartScore(parts),
    partNames: partNames,
    trackIds: trackIds,
    credits: engine.creditsForParts(trackIds),
  );
}

/// The pitch each drum is engraved on for a rhythm-line reduction — kick low,
/// snare in the middle, hat high, so the three lines read (and play back)
/// distinctly. Naturals, so they spell cleanly (F2 / C4 / G5).
int _drumMidi(Drum drum) => switch (drum) {
      Drum.kick => 41, // F2
      Drum.snare => 60, // C4
      Drum.hat => 79, // G5
      // Extended kit voices spread across the staff so lines stay distinct.
      Drum.tom => 48, // C3
      Drum.clap => 64, // E4
      Drum.rim => 72, // C5
      Drum.cowbell => 76, // E5
      Drum.openHat => 81, // A5
      // Cymbals sit above the hat; the tom family spreads around the mid tom.
      Drum.crash => 83, // B5
      Drum.ride => 84, // C6
      Drum.lowTom => 43, // G2
      Drum.highTom => 52, // E3
    };

/// One drum row (eighth-grid booleans) as [PatternCell]s: each hit is a single
/// eighth note; consecutive silent steps merge into one rest. So a beat reads as
/// eighth-note hits with tidy rests between, not a sustained line.
List<PatternCell> _drumRowCells(List<bool> row, int midi) {
  final cells = <PatternCell>[];
  var i = 0;
  while (i < row.length) {
    if (row[i]) {
      cells.add(PatternCell(midis: [midi], steps: 1));
      i++;
    } else {
      var j = i;
      while (j < row.length && !row[j]) {
        j++;
      }
      cells.add(PatternCell(steps: j - i));
      i = j;
    }
  }
  return cells;
}

/// A drum [pattern] (fixed eighth grid) engraved as a multi-part score — one
/// rhythm-line part per drum that has any hit (kick low, snare middle, hat
/// high), so a tapped or beatboxed beat exports to MusicXML/MIDI and saves to
/// the Song Book. [nameOf] resolves each drum to a display part name (keeps this
/// module Flutter-free). Null when the pattern is silent.
///
/// NB a rhythm REDUCTION — pitched lines that preserve the timing — not real
/// percussion notation (the kid theme has no drum staff yet).
({MultiPartScore score, List<String> partNames})? drumParts(
  DrumRowsPattern pattern, {
  required String Function(Drum drum) nameOf,
  LoopMeter meter = LoopMeter.fourFour,
}) {
  final parts = <Score>[];
  final partNames = <String>[];
  for (final drum in Drum.values) {
    final row = pattern.rows[drum];
    if (row == null || !row.contains(true)) continue;
    parts.add(
      grooveScore(_drumRowCells(row, _drumMidi(drum)), meter: meter),
    );
    partNames.add(nameOf(drum));
  }
  if (parts.isEmpty) return null;
  return (score: MultiPartScore(parts), partNames: partNames);
}
