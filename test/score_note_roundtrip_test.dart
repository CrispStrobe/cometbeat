import 'package:comet_beat/features/workshop/model/multi_part_document.dart';
import 'package:comet_beat/features/workshop/model/score_document.dart';
import 'package:comet_beat/features/workshop/workshop_playback.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter_test/flutter_test.dart';

const _low = Pitch(Step.c);
const _high = Pitch(Step.g);
final _chord = NoteElement(
  pitches: const [_low, _high],
  duration: NoteDuration.quarter,
  tiedPitches: {_high},
  noteheadsByPitch: const {1: NoteheadShape.diamond},
  arpeggio: Arpeggio.down,
  tremolo: 2,
  stemsDown: true,
  fingerings: const [4],
  fingeringPitchIndices: const [1],
);
const _target = NoteElement(
  pitches: [_low, _high],
  duration: NoteDuration.quarter,
);

Score _score(List<MusicElement> elements, {int voice = 0}) => Score(
      clef: Clef.treble,
      tempo: const Tempo(120),
      timeSignature: TimeSignature.fourFour,
      measures: [
        Measure(
          voice == 0 ? elements : const [RestElement(NoteDuration.whole)],
          voice2: voice == 0 ? const [] : elements,
        ),
      ],
    );

void main() {
  for (final voice in [0, 1]) {
    test('MusicXML keeps individual chord markings in voice $voice', () {
      Score roundTrip(Score score) => scoreFromMusicXml(scoreToMusicXml(score));
      final imported = roundTrip(_score([_chord, _target], voice: voice));
      final doc = ScoreDocument()
        ..loadScore(imported)
        ..setActiveVoice(voice)
        ..selectIndex(0)
        ..toggleArticulationOfSelected(Articulation.accent);
      final saved = roundTrip(doc.buildScore());
      final first = saved.measures.first.voiceAt(voice).first as NoteElement;
      expect(first.articulations, contains(Articulation.accent));
      expect(first.tremolo, 2);
      expect(first.arpeggio, Arpeggio.down);
      expect(first.stemsDown, isTrue);
      expect(first.noteheadForPitch(0), NoteheadShape.normal);
      expect(first.noteheadForPitch(1), NoteheadShape.diamond);
      expect(first.tiesPitchToNext(_low), isFalse);
      expect(first.tiesPitchToNext(_high), isTrue);
    });
  }

  test('an imported tremolo produces repeated attacks after editing', () {
    final doc = ScoreDocument()
      ..loadScore(_score([_chord.copyWith(tiedPitches: const {})]))
      ..selectIndex(0)
      ..setDurationOfSelected(NoteDuration.half);
    final plan = workshopPlayback([doc.buildScore()]);
    final strikes = plan.stems.single;
    expect(strikes, hasLength(8));
    expect(strikes.fold<int>(0, (total, s) => total + s.ms), 1000);
  });

  test('inserted pitches, transposition and undo retain chord attachments', () {
    final doc = ScoreDocument()
      ..loadScore(_score([_chord, _target]))
      ..selectIndex(0)
      ..addPitchToSelected(const Pitch(Step.e));
    NoteElement first() =>
        doc.buildScore().measures.first.elements.first as NoteElement;
    expect(first().noteheadForPitch(1), NoteheadShape.normal);
    expect(first().noteheadForPitch(2), NoteheadShape.diamond);
    expect(first().fingeringPitchIndices, [2]);
    doc.transposeSelected(2);
    expect(first().tiedPitches, {const Pitch(Step.a)});
    doc.toggleTieOfSelected();
    expect(first().hasOutgoingTie, isFalse);
    doc.undo();
    expect(first().tiedPitches, {const Pitch(Step.a)});
    doc.undo();
    expect(first().tiedPitches, {_high});
  });

  test(
      'split chord sustains all pitches internally and only marked ones across notes',
      () {
    final doc = ScoreDocument()
      ..rhythmPolicy = RhythmPolicy.split
      ..loadScore(
        _score([
          const RestElement(NoteDuration(DurationBase.half, dots: 1)),
          _chord.copyWith(duration: NoteDuration.half),
          _target,
        ]),
      );
    final bars = doc.buildScore().measures;
    final start = bars.first.elements.last as NoteElement;
    final tail = bars.last.elements.first as NoteElement;
    expect(start.tieToNext, isTrue);
    expect(start.tiedPitches, isEmpty);
    expect(start.tremolo, 2);
    expect(tail.tieToNext, isFalse);
    expect(tail.tiedPitches, {_high});
    expect(tail.tremolo, isNull);
    expect(tail.stemsDown, isTrue);
    expect(tail.noteheadForPitch(1), NoteheadShape.diamond);
  });

  test('moving a partial tie requires both ends and preserves the markings',
      () {
    final doc = MultiPartDocument();
    final source = doc.activePart..loadScore(_score([_chord, _target]));
    doc.addPart();
    doc.setActive(0);
    source.selectIndex(0);
    expect(doc.transferSelection(1, 1), ScoreTransferResult.linkedNotes);
    source.extendRight();
    expect(doc.transferSelection(1, 1), ScoreTransferResult.moved);
    final bar = doc.buildMultiPart().parts.last.measures.first;
    final first = bar.voice2.first as NoteElement;
    expect(first.tiedPitches, {_high});
    expect(first.tremolo, 2);
    expect(first.noteheadForPitch(1), NoteheadShape.diamond);
    doc.undo();
    expect(source.elements.first.tiedPitches, {_high});
  });

  test('clipboard keeps attack details and replacing graces clears their ties',
      () {
    final note = _target.copyWith(
      graceNotes: [_low],
      graceTiesToMain: {0},
      velocity: 37,
      showAccidental: true,
      flutterTongue: true,
    );
    final doc = ScoreDocument()
      ..loadScore(_score([note]))
      ..selectIndex(0)
      ..copySelection()
      ..paste();
    final copy = doc.buildScore().measures.single.elements.last as NoteElement;
    expect(copy.id, isNot(doc.elements.first.id));
    expect(copy.velocity, 37);
    expect(copy.showAccidental, isTrue);
    expect(copy.flutterTongue, isTrue);
    expect(copy.graceTiesToMain, {0});
    doc.setGraceNotesOfSelected([_high]);
    expect(doc.selected!.graceTiesToMain, isEmpty);
  });

  test('spacer rests remain invisible through splitting and part assembly', () {
    final doc = MultiPartDocument();
    doc.activePart
      ..rhythmPolicy = RhythmPolicy.split
      ..loadScore(
        _score(const [
          RestElement(NoteDuration(DurationBase.half, dots: 1)),
          RestElement(NoteDuration.half, hidden: true),
        ]),
      );
    final bars = doc.buildMultiPart().parts.first.measures;
    expect((bars.first.elements.first as RestElement).hidden, isFalse);
    expect((bars.first.elements.last as RestElement).hidden, isTrue);
    expect((bars.last.elements.single as RestElement).hidden, isTrue);
  });
}
