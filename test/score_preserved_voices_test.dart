import 'package:comet_beat/core/interop/app_mode.dart';
import 'package:comet_beat/core/notation/written_rhythm.dart';
import 'package:comet_beat/core/project/project_codec.dart';
import 'package:comet_beat/features/workshop/model/multi_part_document.dart';
import 'package:comet_beat/features/workshop/model/score_document.dart';
import 'package:comet_beat/features/workshop/model/score_project_guard.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter_test/flutter_test.dart';

const _triplet = TupletSpan(0, 2, actual: 3, normal: 2, voice: 2);
const _source = Score(
  clef: Clef.treble,
  timeSignature: TimeSignature.fourFour,
  measures: [
    Measure(
      [
        NoteElement(
          pitches: [Pitch(Step.c)],
          duration: NoteDuration.whole,
          id: 'upper',
        ),
      ],
      voice2: [RestElement(NoteDuration.whole)],
      voice3: [
        NoteElement(
          pitches: [Pitch(Step.e)],
          duration: NoteDuration.quarter,
          id: 'middle',
        ),
        RestElement(NoteDuration.quarter),
        NoteElement(
          pitches: [Pitch(Step.e)],
          duration: NoteDuration.quarter,
        ),
        RestElement(NoteDuration.half),
      ],
      voice4: [
        NoteElement(
          pitches: [Pitch(Step.c, octave: 3)],
          duration: NoteDuration.whole,
          id: 'low',
          tieToNext: true,
        ),
      ],
      tuplets: [_triplet],
    ),
    Measure(
      [RestElement(NoteDuration.whole)],
      voice4: [
        NoteElement(
          pitches: [Pitch(Step.c, octave: 3)],
          duration: NoteDuration.whole,
        ),
      ],
    ),
  ],
  dynamics: [
    DynamicMarking('middle', DynamicLevel.p, above: true, text: 'poco p'),
  ],
  annotations: [Annotation('low', 'pizz.')],
  lyrics: [Lyric('middle', 'ah')],
);

void _expectVoices(Score score) {
  expect(score.measures, hasLength(2));
  final bar = score.measures.first;
  expect(bar.voice3, hasLength(4));
  expect(bar.voice3[1], isA<RestElement>());
  expect(bar.voice3.last.duration, NoteDuration.half);
  expect(bar.tupletsForVoice(2), [_triplet]);
  expect(bar.tupletsForVoice(0), isEmpty);
  expect(bar.effectiveDurationAt(0, voice: 2), Fraction(1, 6));
  final low = bar.voice4.single as NoteElement;
  expect(low.tieToNext, isTrue);
  final end = score.measures.last.voice4.single as NoteElement;
  expect(end.pitches, low.pitches);
}

MultiPartScore _projectCopy(MultiPartDocument doc) {
  final codec = projectDocumentCodecFor(AppMode.score)!;
  final payload = codec.encode(doc.buildMultiPart())!;
  return codec.decode(payload)! as MultiPartScore;
}

void main() {
  test('live updates keep fixed voices and validate the saved payload', () {
    final original = MultiPartScore([_source]);
    final doc = MultiPartDocument.fromMultiPartScore(original);
    addTearDown(doc.dispose);
    doc.activePart.selectIndex(0);
    doc.activePart.repitchSelected(const Pitch(Step.d));
    final edited = doc.buildMultiPart();
    expect(canUpdateScoreTrack(original, edited), isTrue);
    expect(canUpdateScoreTrack(original, edited, allowRepitch: false), isFalse);
    doc.activePart.setDurationOfSelected(NoteDuration.half);
    expect(canUpdateScoreTrack(original, doc.buildMultiPart()), isFalse);
    doc.undo();
    expect(canUpdateScoreTrack(original, doc.buildMultiPart()), isTrue);
    final part = edited.parts.single;
    final first = part.measures.first;
    final low = first.voice4.single as NoteElement;
    final high = first.elements.single as NoteElement;
    Score replaceLow(NoteElement note) => part.copyWith(
          measures: [
            first.copyWith(voice4: [note]),
            part.measures.last,
          ],
        );
    for (final changed in [
      replaceLow(low.copyWith(tieToNext: false)),
      replaceLow(low.copyWith(pitches: const [Pitch(Step.d)])),
      part.copyWith(
        measures: [
          first.copyWith(elements: [high.copyWith(tieToNext: true)]),
          part.measures.last,
        ],
      ),
      part.copyWith(dynamics: const []),
      part.copyWith(lyrics: [Lyric(low.id!, 'ah')]),
      part.copyWith(annotations: const []),
    ]) {
      expect(canUpdateScoreTrack(original, MultiPartScore([changed])), isFalse);
    }

    addTearDown(resetProjectDocumentCodecs);
    for (final bad in [
      null,
      MultiPartScore([part.copyWith(lyrics: const [])]),
    ]) {
      registerProjectDocumentCodec(
        ProjectDocumentCodec(
          kind: AppMode.score,
          encode: (_) => {},
          decode: (_) => bad,
        ),
      );
      expect(canUpdateScoreTrack(original, edited), isFalse);
    }
    registerProjectDocumentCodec(
      ProjectDocumentCodec(
        kind: AppMode.score,
        encode: (_) => throw const FormatException('bad input'),
        decode: (_) => null,
      ),
    );
    expect(canUpdateScoreTrack(original, edited), isFalse);
  });

  test('protected ensembles keep the other staff and score metadata', () {
    final lead = Score.simple(notes: 'c4:w | r:w');
    final original = MultiPartScore([lead, _source]);
    final doc = MultiPartDocument.fromMultiPartScore(original);
    addTearDown(doc.dispose);
    doc.activePart.selectIndex(0);
    doc.activePart.repitchSelected(const Pitch(Step.d));
    expect(canUpdateScoreTrack(original, doc.buildMultiPart()), isTrue);
    doc.setBarlineGroups(const [BarlineGroup(0, 0), BarlineGroup(1, 1)]);
    expect(canUpdateScoreTrack(original, doc.buildMultiPart()), isFalse);
    doc.undo();
    expect(canUpdateScoreTrack(original, doc.buildMultiPart()), isTrue);
    doc.activePart.setTimeSignature(const TimeSignature(2, 2));
    expect(canUpdateScoreTrack(original, doc.buildMultiPart()), isFalse);

    final marked = MultiPartScore([
      _source.copyWith(
        metadata: const ScoreMetadata(
          copyright: 'Fixture credit',
          instrument: 'Strings',
          midiProgram: 48,
        ),
      ),
    ]);
    expect(canUpdateScoreTrack(marked, marked), isTrue);
    addTearDown(resetProjectDocumentCodecs);
    for (final metadata in const [
      ScoreMetadata(instrument: 'Strings', midiProgram: 48),
      ScoreMetadata(copyright: 'Fixture credit', instrument: 'Strings'),
      ScoreMetadata(
        copyright: 'Fixture credit',
        instrument: 'Strings',
        midiProgram: 48,
        words: ['extra'],
      ),
    ]) {
      registerProjectDocumentCodec(
        ProjectDocumentCodec(
          kind: AppMode.score,
          encode: (_) => {},
          decode: (_) => MultiPartScore([_source.copyWith(metadata: metadata)]),
        ),
      );
      expect(canUpdateScoreTrack(marked, marked), isFalse);
    }
  });

  test('elided syllables, verse flags and copied anchors survive editing', () {
    final doc = MultiPartDocument.fromMultiPartScore(
      MultiPartScore([
        _source.copyWith(
          lyrics: const [
            Lyric('upper', 'au', elidesToNext: true),
            Lyric('upper', 'e', hyphenToNext: true),
            Lyric('upper', 'ü', verse: 2, extender: true),
            Lyric('middle', '声', extender: true),
          ],
        ),
      ]),
    );
    addTearDown(doc.dispose);
    final part = doc.activePart;
    final id = part.elements.first.id;
    expect(part.lyricOf(id), 'au‿e');
    part.setLyricFor(id, 'a‿b');
    part.selectIndex(0);
    part.copySelection();
    part.setLyricFor(id, 'x‿y');
    part.paste();
    final score = doc.buildMultiPart().parts.single;
    for (final (index, bar) in score.measures.take(2).indexed) {
      final anchor = bar.elements.first.id;
      final lyrics = score.lyrics.where((l) => l.elementId == anchor);
      expect(lyrics, [
        Lyric(anchor!, index == 0 ? 'x' : 'a', elidesToNext: true),
        Lyric(anchor, index == 0 ? 'y' : 'b', hyphenToNext: true),
        Lyric(anchor, 'ü', verse: 2, extender: true),
      ]);
    }
    expect(score.lyrics.last.extender, isTrue);
    expect(score.lyrics.last.elementId, score.measures.first.voice3.first.id);
    doc.undo();
    doc.undo();
    doc.undo();
    expect(part.lyricOf(id), 'au‿e');
  });

  test('the project codec retains read-only timing, ties and marking anchors',
      () {
    final doc = MultiPartDocument.fromMultiPartScore(
      MultiPartScore([Score.simple(notes: 'c4:w | r:w'), _source]),
    );
    addTearDown(doc.dispose);
    final upper = doc.parts.last;
    upper.selectIndex(0);
    upper.repitchSelected(const Pitch(Step.d));
    final reopened = _projectCopy(doc);
    final saved = reopened.parts.last;
    _expectVoices(saved);
    expect(WrittenRhythm(_source).firstChangedBar(saved), isNull);
    final third = saved.measures.first.voice3.first.id;
    final fourth = saved.measures.first.voice4.first.id;
    expect(saved.lyrics.single.elementId, third);
    expect(saved.lyrics.single.text, 'ah');
    expect(saved.dynamics.single.elementId, third);
    expect(saved.dynamics.single.text, 'poco p');
    expect(saved.annotations.single.elementId, fourth);
    expect(saved.annotations.single.text, 'pizz.');
  });

  test('a change to the leading meter warns the other affected staves', () {
    final doc = MultiPartDocument.fromMultiPartScore(
      MultiPartScore([Score.simple(notes: 'c4:w'), _source]),
    );
    addTearDown(doc.dispose);
    expect(doc.voiceTimingChanges, isEmpty);
    doc.activePart.selectIndex(0);
    doc.activePart.repitchSelected(const Pitch(Step.d));
    expect(doc.voiceTimingChanges, isEmpty);
    doc.activePart.setTimeSignature(const TimeSignature(2, 2));
    expect(doc.parts.last.firstVoiceTimingChange, isNull);
    expect(doc.voiceTimingChanges, {1: 1});
    // Both meters fill a whole note. The other part's notes alone cannot
    // show that the ensemble's beat grid changed.
    final copy = _projectCopy(doc);
    final original = WrittenRhythm(_source, gridOnly: true);
    expect(original.firstChangedBar(copy.parts.first), 1);
    _expectVoices(copy.parts.last);
    expect(WrittenRhythm(_source).firstChangedBar(copy.parts.last), isNull);
    doc.movePart(1, 0);
    expect(doc.voiceTimingChanges, isEmpty);
    doc.undo();
    expect(doc.voiceTimingChanges, {1: 1});
    doc.undo();
    expect(doc.voiceTimingChanges, isEmpty);
    doc.redo();
    expect(doc.voiceTimingChanges, {1: 1});
  });

  test('preserved voices keep their import timing across edits and undo', () {
    final doc = ScoreDocument()..loadScore(_source);
    expect(doc.firstVoiceTimingChange, isNull);
    doc.setActiveVoice(1);
    doc.selectIndex(0);
    doc.setDurationOfSelected(NoteDuration.half);
    // A lone rest changing length does not displace any sounding note.
    expect(doc.firstVoiceTimingChange, isNull);
    doc.setActiveVoice(0);
    doc.selectIndex(0);
    doc.setDurationOfSelected(NoteDuration.half);
    expect(doc.firstVoiceTimingChange, 1);
    doc.undo();
    expect(doc.firstVoiceTimingChange, isNull);
    doc.setTimeSignature(const TimeSignature(2, 2));
    expect(doc.firstVoiceTimingChange, 1);
    doc.clearAll();
    expect(doc.firstVoiceTimingChange, isNull);
    doc.undo();
    expect(doc.firstVoiceTimingChange, 1);
    doc.loadScore(Score.simple(notes: 'c4:w'));
    expect(doc.firstVoiceTimingChange, isNull);
  });

  test('upper voice edits, undo and MusicXML keep the two read-only voices',
      () {
    final doc = ScoreDocument()..loadScore(_source);
    final first = doc.buildScore().measures.first;
    expect(doc.voiceOfId(first.voice3.first.id!), isNull);
    doc.selectIndex(0);
    doc.repitchSelected(const Pitch(Step.d));
    expect(doc.firstVoiceTimingChange, isNull);
    final changed = doc.buildScore();
    expect(
      (changed.measures.first.elements.first as NoteElement).pitches,
      [const Pitch(Step.d)],
    );
    _expectVoices(changed);
    doc.undo();
    _expectVoices(doc.buildScore());
    doc.redo();
    final roundTrip = scoreFromMusicXml(scoreToMusicXml(doc.buildScore()));
    _expectVoices(roundTrip);
    expect(WrittenRhythm(_source).firstChangedBar(roundTrip), isNull);
    final reopened = ScoreDocument()..loadScore(roundTrip);
    _expectVoices(reopened.buildScore());
  });

  test('removing upper notes retains markings and multipart ids stay unique',
      () {
    final doc = MultiPartDocument.fromMultiPartScore(
      MultiPartScore([_source, _source]),
    );
    addTearDown(doc.dispose);
    final first = doc.activePart;
    first.selectIndex(0);
    first.deleteSelected();
    final exported = doc.buildMultiPart();
    final seen = <String>{};
    for (final (i, part) in exported.parts.indexed) {
      _expectVoices(part);
      final bar = part.measures.first;
      expect(part.dynamics.single.elementId, bar.voice3.first.id);
      expect(part.dynamics.single.above, isTrue);
      expect(part.dynamics.single.text, 'poco p');
      expect(part.lyrics.single.elementId, bar.voice3.first.id);
      expect(part.annotations.single.elementId, bar.voice4.first.id);
      for (final m in part.measures) {
        for (final element in [...m.voice3, ...m.voice4]) {
          expect(element.id, startsWith(MultiPartDocument.prefixFor(i)));
          expect(seen.add(element.id!), isTrue);
        }
      }
    }
    doc.undo();
    _expectVoices(doc.activePart.buildScore());
    final xml = multiPartToMusicXml(doc.buildMultiPart());
    for (final part in multiPartScoreFromMusicXml(xml).parts) {
      _expectVoices(part);
    }
  });

  test('clear, undo and replacement preserve late bars and hidden rests', () {
    const source = Score(
      clef: Clef.treble,
      measures: [
        Measure([RestElement(NoteDuration.whole)]),
        Measure(
          [],
          voice4: [RestElement(NoteDuration.half, hidden: true)],
        ),
      ],
    );
    final doc = ScoreDocument()..loadScore(source);
    doc.selectIndex(0);
    doc.deleteSelected();
    expect(doc.isEmpty, isFalse);
    void checkRest() {
      final bars = doc.buildScore().measures;
      expect(bars, hasLength(2));
      expect((bars.last.voice4.single as RestElement).hidden, isTrue);
      expect(bars.last.voice4.single.duration, NoteDuration.half);
    }

    checkRest();
    doc.clearAll();
    expect(doc.isEmpty, isTrue);
    doc.undo();
    checkRest();
    doc.loadScore(Score.simple(notes: 'c4:w'));
    expect(doc.buildScore().measures.single.voice4, isEmpty);
    doc.undo();
    checkRest();
  });
}
