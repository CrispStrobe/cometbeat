import 'package:comet_beat/core/notation/written_rhythm.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter_test/flutter_test.dart';

const _note = NoteElement(
  pitches: [Pitch(Step.c)],
  duration: NoteDuration.quarter,
);
const _rest = RestElement(NoteDuration.quarter);
const _bar = Measure([_rest, _note, RestElement(NoteDuration.half)]);

Score _score(List<Measure> measures) => Score(
      clef: Clef.treble,
      timeSignature: TimeSignature.fourFour,
      measures: measures,
    );

void main() {
  test('a shorter trailing rest moves the next bar despite unchanged notes',
      () {
    final full = _score([_bar, _bar]);
    final grid = WrittenRhythm(full, gridOnly: true);
    final shorter = _score([
      const Measure([_rest, _note, _rest]),
      _bar,
    ]);
    expect(grid.firstChangedBar(shorter), 1);
    expect(WrittenRhythm(full).firstChangedBar(shorter), 1);
    final moved = _score([
      const Measure([_note, _rest, _rest, _rest]),
      _bar,
    ]);
    expect(grid.firstChangedBar(moved), isNull);
    expect(WrittenRhythm(full).firstChangedBar(moved), 1);
  });

  test('compressed rests and full-measure rests use the prevailing meter', () {
    const meter = TimeSignature(3, 4);
    expect(writtenBarSpan(paddingBar, meter), Fraction(3, 4));
    final silence = paddingBar.copyWith(multiRest: 3);
    expect(writtenBarSpan(silence, meter), Fraction(9, 4));
    final rhythm = WrittenRhythm(_score([silence]));
    expect(rhythm.firstChangedBar(_score([paddingBar])), 1);
  });

  test('ignores IDs, pitch, chord size and how rests are divided', () {
    final rhythm = WrittenRhythm(_score([_bar]));
    final other = _score([
      const Measure(
        [
          _rest,
          NoteElement(
            id: 'changed',
            pitches: [Pitch(Step.d), Pitch(Step.f)],
            duration: NoteDuration.quarter,
          ),
          _rest,
          _rest,
        ],
        voice2: [RestElement(NoteDuration.whole)],
      ),
    ]);
    expect(rhythm.firstChangedBar(other), isNull);
  });

  test('detects changed onsets, voices, tuplets, bar lengths and meters', () {
    final rhythm = WrittenRhythm(_score([_bar, _bar]));
    for (final changed in [
      const Measure([_note, _rest, _rest, _rest]),
      const Measure([], voice4: [_rest, _note]),
      const Measure(
        [_rest, _note, _rest],
        tuplets: [TupletSpan(0, 2, actual: 3, normal: 2)],
      ),
      _bar.copyWith(actualDuration: Fraction(1, 2)),
      _bar.copyWith(timeChange: const TimeSignature(2, 2)),
    ]) {
      expect(rhythm.firstChangedBar(_score([_bar, changed])), 2);
    }
    expect(rhythm.firstChangedBar(_score([_bar])), 2);
    expect(rhythm.firstChangedBar(_score([_bar, _bar, _bar])), 3);
    final limited = WrittenRhythm(_score([_bar]), barLimit: 1);
    expect(limited.firstChangedBar(_score([_bar, _bar])), isNull);
  });

  test('implicit and explicit pickup lengths agree', () {
    const pickup = Measure(
      [_note],
      pickup: true,
      voice2: [RestElement(NoteDuration.whole)],
    );
    final rhythm = WrittenRhythm(_score([pickup]));
    final explicit = pickup.copyWith(actualDuration: Fraction(1, 4));
    expect(rhythm.firstChangedBar(_score([explicit])), isNull);
    final ordinary = _score(const [
      Measure([_note]),
    ]);
    expect(rhythm.firstChangedBar(ordinary), 1);
  });
}
