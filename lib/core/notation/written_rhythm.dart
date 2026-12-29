import 'package:comet_beat/core/notation/musicxml_import.dart'
    show pickupDuration;
import 'package:crisp_notation_core/crisp_notation_core.dart';

/// An unselectable bar rest follows the current meter in the scheduler.
const paddingBar = Measure([RestElement(NoteDuration.whole)]);

/// Align staves that end at different bars without changing the source.
Score padScoreToBars(Score score, int count) {
  if (score.measures.length >= count) return score;
  return score.copyWith(
    measures: [
      ...score.measures,
      for (var i = score.measures.length; i < count; i++) paddingBar,
    ],
  );
}

/// Distance to the next bar in the notation scheduler. A voice with a
/// visible whole rest fills the measure. A shorter written passage can
/// advance early, and a compressed rest spans multiple complete measures.
Fraction writtenBarSpan(
  Measure bar,
  TimeSignature? meter, {
  void Function(int voice, Fraction onset, Fraction duration)? onNote,
}) {
  if (meter != null && bar.multiRest != null) {
    return Fraction(meter.beats * bar.multiRest!, meter.beatUnit);
  }
  final capacity = bar.capacityGiven(meter);
  var longest = Fraction.zero;
  for (var voice = 0; voice < 4; voice++) {
    final elements = bar.voiceAt(voice);
    var onset = Fraction.zero;
    for (final (index, element) in elements.indexed) {
      if (capacity != null &&
          elements.length == 1 &&
          element is RestElement &&
          !element.hidden &&
          element.duration == NoteDuration.whole) {
        onset = capacity;
        break;
      }
      final duration = bar.effectiveDurationAt(index, voice: voice);
      if (element is NoteElement) onNote?.call(voice, onset, duration);
      onset = onset + duration;
    }
    if (onset > longest) longest = onset;
  }
  return longest == Fraction.zero ? capacity ?? Fraction.zero : longest;
}

typedef _NoteTime = (int voice, Fraction onset, Fraction duration);
typedef _Bar = ({
  int beats,
  int unit,
  Fraction length,
  Fraction span,
  List<_NoteTime> notes,
});

/// Written timing, independent of file-specific IDs, pitches, tempo and repeats.
/// A chord occupies one slot. Rests advance the next onset, so splitting a
/// rest is harmless when the next onset and the end of the bar stay put.
class WrittenRhythm {
  /// [gridOnly] compares the meter and bar boundaries of an ensemble's
  /// leading staff without flagging edits inside an unchanged bar.
  WrittenRhythm(Score source, {int? barLimit, bool gridOnly = false})
      : _limit = barLimit,
        _gridOnly = gridOnly,
        _original = _bars(source, barLimit, gridOnly).toList(growable: false);

  final int? _limit;
  final bool _gridOnly;
  final List<_Bar> _original;

  static Iterable<_Bar> _bars(Score score, int? limit, bool gridOnly) sync* {
    var meter = score.timeSignature ?? TimeSignature.fourFour;
    for (final bar in score.measures.take(limit ?? score.measures.length)) {
      meter = bar.timeChange ?? meter;
      final notes = <_NoteTime>[];
      // Some formats mark a pickup without declaring its length. Give the
      // other voices' whole rests the same capacity as an explicit pickup.
      final pickup = bar.actualDuration == null ? pickupDuration(bar) : null;
      final length = bar.actualDuration ?? pickup ?? meter.toFraction();
      final span = writtenBarSpan(
        pickup == null ? bar : bar.copyWith(actualDuration: pickup),
        meter,
        onNote: gridOnly
            ? null
            : (v, start, duration) => notes.add((v, start, duration)),
      );
      yield (
        beats: meter.beats,
        unit: meter.beatUnit,
        length: length,
        span: span,
        notes: notes,
      );
    }
  }

  /// One-based bar number, including a missing or extra bar. A limit lets
  /// Workshop ignore additions beyond the last bar with read-only voices.
  int? firstChangedBar(Score other) {
    var index = 0;
    for (final bar in _bars(other, _limit, _gridOnly)) {
      if (index >= _original.length) return index + 1;
      final original = _original[index];
      if (original.beats != bar.beats ||
          original.unit != bar.unit ||
          original.length != bar.length ||
          original.span != bar.span ||
          original.notes.length != bar.notes.length) {
        return index + 1;
      }
      for (var i = 0; i < original.notes.length; i++) {
        if (original.notes[i] != bar.notes[i]) return index + 1;
      }
      index++;
    }
    return index == _original.length ? null : index + 1;
  }
}
