// RhythmPolicy.split — an over-long note is notated as tied notes across the
// barline instead of the default short-fill (spill). The largest of the
// notation features; the packing logic lives in reflow + notate().

import 'package:comet_beat/features/workshop/model/multi_part_document.dart';
import 'package:comet_beat/features/workshop/model/score_document.dart';
import 'package:comet_beat/features/workshop/workshop_playback.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter_test/flutter_test.dart';

Pitch _p(Step s, {int octave = 4}) => Pitch(s, octave: octave);
const _quarter = NoteDuration(DurationBase.quarter);
const _half = NoteDuration(DurationBase.half);
const _dottedHalf = NoteDuration(DurationBase.half, dots: 1);
const _whole = NoteDuration(DurationBase.whole);

/// Bar shape: (base.name + dots) per element, one list per bar.
List<List<String>> _shape(ScoreDocument d) => [
      for (final m in d.buildScore().measures)
        [
          for (final e in m.elements)
            '${e.duration.base.name}${'.' * e.duration.dots}',
        ],
    ];

NoteElement _n(Measure m, int i) => m.elements[i] as NoteElement;

void main() {
  group('notate()', () {
    Fraction f(int n, int den) => Fraction(n, den);

    test('a single value stays whole', () {
      expect(notate(_quarter.toFraction()), [_quarter]);
    });

    test('5/8 → half + eighth (largest first)', () {
      final r = notate(f(5, 8));
      expect(r.map((d) => '${d.base.name}${'.' * d.dots}'), [
        'half',
        'eighth',
      ]);
    });

    test('3/8 → a single dotted quarter', () {
      final r = notate(f(3, 8));
      expect(r, hasLength(1));
      expect(r.single.base, DurationBase.quarter);
      expect(r.single.dots, 1);
    });

    test('every writable length through a dotted whole is exact', () {
      for (var ticks = 2; ticks <= 48; ticks++) {
        final total = f(ticks, 32);
        expect(
          notate(total).fold<Fraction>(
            Fraction.zero,
            (sum, nd) => sum + nd.toFraction(),
          ),
          total,
        );
      }
      expect(notate(f(1, 32)), isEmpty);
      expect(notate(f(1, 12)), isEmpty);
    });

    test('non-positive → empty', () {
      expect(notate(f(0, 1)), isEmpty);
    });
  });

  group('reflow split', () {
    ScoreDocument studio() =>
        ScoreDocument()..rhythmPolicy = RhythmPolicy.split;

    test('an unwritable tail leaves the original note intact', () {
      final doc = ScoreDocument(timeSignature: const TimeSignature(3, 32))
        ..rhythmPolicy = RhythmPolicy.split
        ..insertNote(_p(Step.c), const NoteDuration(DurationBase.eighth));
      expect(_shape(doc), [
        ['eighth'],
      ]);
      expect(_n(doc.buildScore().measures.single, 0).tieToNext, isFalse);
      expect(doc.selectedScoreIds, doc.selectedIds);
    });

    test('a bar smaller than the shortest note cannot stall reflow', () {
      final doc = ScoreDocument(timeSignature: const TimeSignature(1, 32))
        ..rhythmPolicy = RhythmPolicy.split
        ..insertRest(_quarter)
        ..insertNote(_p(Step.c), _half);
      expect(_shape(doc), [
        ['quarter'],
        ['half'],
      ]);
    });

    for (final voice in [0, 1]) {
      test('a triplet stays together across a short gap in voice $voice', () {
        const eighth = NoteDuration(DurationBase.eighth);
        final doc = studio()
          ..setActiveVoice(voice)
          ..insertRest(_dottedHalf)
          ..insertRest(eighth);
        final ids = [
          doc.insertNote(_p(Step.c), eighth),
          doc.insertRest(eighth),
          doc.insertNote(_p(Step.d), eighth),
        ];
        doc.addTuplet(ids);
        final bars = doc.buildScore().measures;
        expect(bars, hasLength(2));
        final bar = bars.last;
        final members = voice == 0 ? bar.elements : bar.voice2;
        expect(members.map((e) => e.id), ids);
        expect(bar.tuplets.single.voice, voice);
        for (var i = 0; i < members.length; i++) {
          expect(bar.effectiveDurationAt(i, voice: voice), Fraction(1, 12));
        }
      });
    }

    test('a longer second voice carries tempo and clef after a split', () {
      final doc = studio()
        ..insertRest(_whole)
        ..setActiveVoice(1)
        ..insertRest(_dottedHalf)
        ..insertNote(_p(Step.c), _half);
      final next = doc.insertNote(_p(Step.d), _quarter);
      doc.setTempoChangeAt(next, const Tempo(84));
      doc.setInlineClefAt(next, Clef.bass);
      final last = doc.buildScore().measures.last;
      expect(last.tempoChange, const Tempo(84));
      expect(last.inlineClefs.single.onset, Fraction(1, 4));
      expect(last.inlineClefs.single.clef, Clef.bass);
    });

    test('bar reordering counts just the onsets in the edited voice', () {
      final doc = studio()
        ..insertRest(_whole)
        ..setActiveVoice(1);
      final first = doc.insertNote(_p(Step.c), _dottedHalf);
      final second = doc.insertNote(_p(Step.d), _half);
      final third = doc.insertNote(_p(Step.e), _dottedHalf);
      final fourth = doc.insertNote(_p(Step.f), _quarter);
      final tail = doc.buildScore().measures[1].voice2.first.id!;
      expect(doc.measureIndexOf(tail), 1);
      expect(doc.moveByIdToMeasure(tail, 2), isTrue);
      expect(doc.elements.map((e) => e.id), [first, third, second, fourth]);
      doc.undo();
      expect(doc.elements.map((e) => e.id), [first, second, third, fourth]);
    });

    test('a continuation selects one source through edits and undo', () {
      final doc = studio()..insertRest(_dottedHalf);
      final source = doc.insertNote(_p(Step.c), _half);
      final tail = doc.buildScore().measures.last.elements.single.id!;
      doc.clearSelection();
      doc.toggleSelected(tail);
      expect(doc.selectedIds, {source});
      expect(doc.selectedScoreIds, {source, tail});
      doc.toggleInSelection(tail);
      expect(doc.hasSelection, isFalse);
      doc.selectByIds([source, tail]);
      expect(doc.selectedElements, hasLength(1));
      doc.setDurationOfSelected(_quarter);
      expect(doc.voiceOfId(tail), isNull);
      doc.undo();
      expect(doc.voiceOfId(tail), 0);
      doc.selectByIds([tail]);
      doc.deleteSelected();
      expect(doc.length, 1);
      expect(doc.elements.single.isRest, isTrue);
    });

    test('loop all pieces of a split note or rest, stopping at a manual tie',
        () {
      for (final rest in [false, true]) {
        final doc = ScoreDocument(tempo: const Tempo(60))
          ..rhythmPolicy = RhythmPolicy.split
          ..insertRest(_dottedHalf);
        final source =
            rest ? doc.insertRest(_half) : doc.insertNote(_p(Step.c), _half);
        if (!rest) doc.toggleTieOfSelected();
        doc.insertNote(_p(Step.c), _quarter);
        doc.selectByIds([source]);
        final loop = workshopPlayback(
          [doc.buildScore()],
          loopIds: doc.selectedScoreIds,
        );
        expect(loop.looping, isTrue);
        expect(loop.endSeconds, 2);
        if (rest) {
          expect(loop.schedule, isEmpty);
        } else {
          expect(loop.schedule.map((e) => e.id), doc.selectedScoreIds.toList());
          expect(loop.stems.single.single.ms, 2000);
        }
      }
    });

    test('a lower voice continuation selects and loops only its own part', () {
      final doc = MultiPartDocument();
      doc.activePart.setInitialTempo(const Tempo(60));
      for (var i = 0; i < 2; i++) {
        if (i == 1) doc.addPart();
        doc.activePart
          ..rhythmPolicy = RhythmPolicy.split
          ..setActiveVoice(1)
          ..insertRest(_dottedHalf)
          ..insertNote(_p(Step.c), _half)
          ..setActiveVoice(0);
      }
      doc.setActive(0);
      final parts = doc.buildMultiPart().parts;
      final bars = parts.last.measures;
      final head = bars.first.voice2.last.id!;
      final tail = bars.last.voice2.single.id!;
      expect(doc.selectByGlobalId(tail), 1);
      expect(doc.activePart.activeVoice, 1);
      expect(doc.activePart.selectedElements, hasLength(1));
      expect(doc.selectedGlobalIds, {head, tail});
      final loop = workshopPlayback(parts, loopIds: doc.selectedGlobalIds);
      expect(loop.endSeconds, 2);
    });

    test('spill is the default and short-fills (unchanged)', () {
      final d = ScoreDocument() // spill
        ..insertNote(_p(Step.c), _half)
        ..insertNote(_p(Step.d), _dottedHalf); // 2 + 3 beats
      // Known-wrong spill: bar0 short-fills to 2/4, bar1 holds the dotted half.
      expect(_shape(d), [
        ['half'],
        ['half.'],
      ]);
    });

    test('split ties the overflow across the barline', () {
      final d = studio()
        ..insertNote(_p(Step.c), _half)
        ..insertNote(_p(Step.d), _dottedHalf); // 3 beats: 2 fit, 1 spills
      // bar0: half (c) + half (d, first tied piece); bar1: quarter (d cont).
      expect(_shape(d), [
        ['half', 'half'],
        ['quarter'],
      ]);
      final bars = d.buildScore().measures;
      expect(_n(bars[0], 1).tieToNext, isTrue, reason: 'first piece ties on');
      expect(_n(bars[1], 0).tieToNext, isFalse, reason: 'last piece does not');
      // Same pitch on both pieces of the split D.
      expect(_n(bars[0], 1).pitches.single.step, Step.d);
      expect(_n(bars[1], 0).pitches.single.step, Step.d);
    });

    test('an over-long note (whole in 3/4) splits + ties, no over-full bar',
        () {
      final d = ScoreDocument(timeSignature: const TimeSignature(3, 4))
        ..rhythmPolicy = RhythmPolicy.split
        ..insertNote(_p(Step.c), _whole); // 4 beats into 3/4
      expect(_shape(d), [
        ['half.'],
        ['quarter'],
      ]);
      expect(_n(d.buildScore().measures[0], 0).tieToNext, isTrue);
    });

    test('the split note keeps its bar total exact (fills, never over-fills)',
        () {
      final d = studio()
        ..insertNote(_p(Step.c), _quarter)
        ..insertNote(_p(Step.d), _whole); // 1 + 4 beats in 4/4
      // bar0: quarter + (dotted half tied); bar1: quarter (cont).
      final bars = d.buildScore().measures;
      Fraction barTotal(Measure m) => m.elements.fold(
            Fraction(0, 1),
            (a, e) => a + e.duration.toFraction(),
          );
      expect(barTotal(bars[0]), Fraction(1, 1), reason: 'bar0 is a full 4/4');
      expect(bars, hasLength(2));
    });

    test('the first split piece keeps articulations; continuation does not',
        () {
      final d = studio()..insertNote(_p(Step.c), _dottedHalf);
      d.selectIndex(0);
      d.toggleArticulationOfSelected(Articulation.accent);
      // Fill so the dotted-half-plus overflows... actually one dotted half fits
      // in 4/4. Force overflow with a preceding half:
      final d2 = studio()
        ..insertNote(_p(Step.c), _half)
        ..insertNote(_p(Step.d), _dottedHalf);
      d2.selectIndex(1);
      d2.toggleArticulationOfSelected(Articulation.accent);
      final bars = d2.buildScore().measures;
      expect(_n(bars[0], 1).articulations, contains(Articulation.accent));
      expect(_n(bars[1], 0).articulations, isEmpty);
    });

    test('toggling the policy back to spill restores short-fill', () {
      final d = studio()
        ..insertNote(_p(Step.c), _half)
        ..insertNote(_p(Step.d), _dottedHalf);
      expect(d.buildScore().measures[0].elements, hasLength(2)); // split
      d.rhythmPolicy = RhythmPolicy.spill;
      expect(d.buildScore().measures[0].elements, hasLength(1)); // short-fill
    });

    // Regression: _splitPiece rebuilt each tied piece with only pitches/
    // duration/id/articulations/tie, DROPPING ornament, grace notes, accidental,
    // fingerings, etc. — from EVERY piece including piece 0. So an ornament or
    // grace flourish on a note that happened to overflow the bar vanished from
    // the render, every export, and the reopened file. The articulation test
    // above passed because articulations WERE (partially) preserved.
    test('a split note keeps its ornament and grace on the first piece only',
        () {
      final d = studio()
        ..insertNote(_p(Step.c), _half)
        ..insertNote(_p(Step.d), _dottedHalf); // overflows → splits
      d.selectIndex(1);
      d.setOrnamentOfSelected(Ornament.trill);
      d.setGraceNotesOfSelected([_p(Step.e)]);

      final bars = d.buildScore().measures;
      expect(bars[0].elements, hasLength(2)); // it did split
      final first = _n(bars[0], 1); // the D, first tied piece
      final cont = _n(bars[1], 0); // the continuation

      expect(first.ornament, Ornament.trill, reason: 'ornament dropped');
      expect(
        first.graceNotes.map((p) => p.step),
        [Step.e],
        reason: 'grace notes dropped',
      );
      // Continuations must NOT repeat the onset ornament/grace.
      expect(cont.ornament, isNull);
      expect(cont.graceNotes, isEmpty);
    });
  });
}
