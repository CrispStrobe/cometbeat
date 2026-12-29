import 'package:comet_beat/core/notation/musicxml_import.dart';
import 'package:comet_beat/features/workshop/model/score_document.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter_test/flutter_test.dart';

const _q = NoteDuration.quarter;
const _e = NoteDuration.eighth;
const _high = Pitch(Step.c, octave: 5);
const _low = Pitch(Step.c, octave: 3);

void main() {
  test('a change at the first event becomes the opening MusicXML meter', () {
    final doc = ScoreDocument()..setPickup(_e);
    final first = doc.insertNote(_high, _e);
    for (var i = 0; i < 5; i++) {
      doc.insertNote(_high, _q);
    }
    doc.setTimeChangeAt(first, TimeSignature.threeFour);
    doc.setTimeChangeAt(doc.elements[4].id, TimeSignature.twoFour);
    final before = doc.buildScore();
    expect(before.measures.first.timeChange, TimeSignature.threeFour);

    final parsed = readMusicXmlScore(scoreToMusicXml(before));
    expect(parsed.timeSignature, TimeSignature.threeFour);
    expect(parsed.measures.first.actualDuration, Fraction(1, 8));
    final reopened = ScoreDocument()..loadScore(parsed);
    expect(reopened.pickup, _e);
    for (final score in [
      reopened.buildScore(),
      reopened.buildGrandStaff().upper,
      reopened.buildGrandStaff().lower,
    ]) {
      expect(score.timeSignature, TimeSignature.threeFour);
      expect(score.measures.map((m) => m.elements.length), [1, 3, 2]);
      expect(score.measures.first.actualDuration, Fraction(1, 8));
      expect(score.measures.last.timeChange, TimeSignature.twoFour);
    }
  });

  test('a pickup uses the sounding length of its triplet', () {
    final doc = ScoreDocument()..setPickup(_q);
    final ids = [for (var i = 0; i < 3; i++) doc.insertNote(_high, _e)];
    doc.addTuplet(ids);
    doc.insertNote(_high, NoteDuration.whole);
    final score = doc.buildScore();
    final parsed = readMusicXmlScore(scoreToMusicXml(score));
    expect(parsed.measures.first.actualDuration, Fraction(1, 4));
    final reopened = ScoreDocument()..loadScore(parsed);
    expect(reopened.pickup, _q);
    expect(reopened.buildScore().measures.first.elements, hasLength(3));
    final grand = reopened.buildGrandStaff();
    for (final staff in [grand.upper, grand.lower]) {
      expect(staff.measures.first.totalDuration, Fraction(1, 4));
      expect(staff.measures.first.tuplets.single.actual, 3);
    }
  });

  test('a short whole-bar rest respects the declared pickup length', () {
    final score = Score(
      clef: Clef.treble,
      timeSignature: TimeSignature.fourFour,
      measures: [
        Measure(
          const [RestElement(NoteDuration.whole)],
          pickup: true,
          actualDuration: Fraction(1, 4),
        ),
        Measure([NoteElement.note(_high, NoteDuration.whole)]),
      ],
    );
    final parsed = readMusicXmlScore(scoreToMusicXml(score));
    final reopened = ScoreDocument()..loadScore(parsed);
    final first = reopened.buildScore().measures.first;
    expect(first.elements.single, isA<RestElement>());
    expect(first.totalDuration, Fraction(1, 4));
    expect(first.actualDuration, Fraction(1, 4));
    expect(reopened.buildScore().measures, hasLength(2));
  });

  test('parallel voices share the longest pickup without summing them', () {
    final bar = Measure(
      [NoteElement.note(_high, _e)],
      pickup: true,
      voice2: [NoteElement.note(_low, _q)],
    );
    expect(pickupDuration(bar), Fraction(1, 4));
    expect(pickupDuration(bar.copyWith(pickup: false)), isNull);
    final resting =
        bar.copyWith(elements: const [RestElement(NoteDuration.whole)]);
    expect(pickupDuration(resting), Fraction(1, 4));
  });

  test('the lower hand alone can set the pickup and opening meter', () {
    final doc = ScoreDocument()
      ..setPickup(_q)
      ..setActiveVoice(1);
    final first = doc.insertNote(_low, _q);
    doc.setTimeChangeAt(first, TimeSignature.threeFour);
    doc.insertNote(_low, _q);
    final grand = doc.buildGrandStaff();
    for (final staff in [grand.upper, grand.lower]) {
      expect(staff.measures, hasLength(2));
      expect(staff.measures.first.timeChange, TimeSignature.threeFour);
      expect(staff.measures.first.pickup, isTrue);
      expect(staff.measures.first.actualDuration, Fraction(1, 4));
    }
  });

  test('the longer hand determines an unfinished pickup', () {
    final doc = ScoreDocument()..setPickup(NoteDuration.half);
    doc.insertNote(_high, _e);
    doc.setActiveVoice(1);
    doc.insertNote(_low, _q);
    expect(doc.buildScore().measures.first.actualDuration, Fraction(1, 4));
  });

  test('the grand staff keeps both hands on the same changing grid', () {
    final doc = ScoreDocument()..setPickup(_q);
    doc.insertNote(_high, _q);
    final change = doc.insertNote(_high, _q);
    doc.setDynamicOfSelected(DynamicLevel.f);
    doc.setLyricFor(change, 'hi');
    for (var i = 0; i < 3; i++) {
      doc.insertNote(_high, _q);
    }
    doc.setTimeChangeAt(change, TimeSignature.twoFour);
    doc.setActiveVoice(1);
    doc.insertNote(_low, _q);
    final triplet = [for (var i = 0; i < 3; i++) doc.insertNote(_low, _e)];
    doc.addTuplet(triplet);
    doc.setLyricFor(triplet.first, 'lo');
    doc.insertNote(_low, _q);
    doc.selectByIds(triplet);
    doc.slurSelected();

    final grand = doc.buildGrandStaff();
    for (final staff in [grand.upper, grand.lower]) {
      expect(staff.measures, hasLength(3));
      expect(staff.measures.first.actualDuration, Fraction(1, 4));
      expect(staff.measures[1].timeChange, TimeSignature.twoFour);
      expect(staff.measures[1].totalDuration, Fraction(1, 2));
      expect(staff.measures.every((m) => m.voice2.isEmpty), isTrue);
    }
    expect(grand.lower.measures.last.elements.single, isA<RestElement>());
    expect(grand.lower.measures[1].tuplets.single.voice, 0);
    expect(grand.upper.measures[1].tuplets, isEmpty);
    expect(grand.upper.dynamics.single.elementId, change);
    expect(grand.upper.lyrics.single.text, 'hi');
    expect(grand.lower.lyrics.single.text, 'lo');
    expect(grand.lower.slurs.single.startId, triplet.first);
    expect(grand.upper.slurs, isEmpty);
  });

  test('a tie that crosses a bar line survives the switch to grand staff', () {
    final doc = ScoreDocument()..rhythmPolicy = RhythmPolicy.split;
    doc.insertNote(_low, _q);
    doc.insertNote(_high, NoteDuration.whole);
    final grand = doc.buildGrandStaff();
    expect(grand.upper.measures.first.elements, hasLength(2));
    final tied = grand.upper.measures.first.elements.last as NoteElement;
    expect(tied.tieToNext, isTrue);
    expect(grand.upper.measures.last.totalDuration, Fraction(1, 4));
    expect(grand.lower.measures.last.totalDuration, Fraction(1, 4));
  });
}
