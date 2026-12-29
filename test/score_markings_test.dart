import 'package:comet_beat/core/audio/score_voice.dart';
import 'package:comet_beat/core/notation/bowed_arranger.dart';
import 'package:comet_beat/core/notation/playing_state.dart';
import 'package:comet_beat/features/workshop/model/multi_part_document.dart';
import 'package:comet_beat/features/workshop/model/score_document.dart';
import 'package:comet_beat/features/workshop/workshop_playback.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bow changes in two voices survive undo, redo and MusicXML reload', () {
    final part = ScoreDocument()
      ..loadScore(Score.simple(notes: 'e4:q e4:q e4:q ; c3:q c3:q c3:q'))
      ..selectIndex(1)
      ..setPlayingStateOfSelected(PlayingState.pizzicato)
      ..setActiveVoice(1)
      ..selectIndex(0)
      ..setPlayingStateOfSelected(PlayingState.pizzicato)
      ..selectIndex(2)
      ..setPlayingStateOfSelected(PlayingState.arco);
    List<List<CelloStroke>> strokes(ScoreDocument doc) => [
          for (final stem in workshopPlayback([doc.buildScore()]).stems)
            [
              for (final s in stem)
                if (s.midis.isNotEmpty) s.stroke,
            ],
        ];
    const bow = CelloStroke.bowed;
    const pluck = CelloStroke.pizzicato;
    const expected = [
      [bow, pluck, pluck],
      [pluck, pluck, bow],
    ];
    expect(strokes(part), expected);
    part.undo();
    expect(strokes(part).last, [pluck, pluck, pluck]);
    part.redo();
    expect(strokes(part), expected);
    final xml = scoreToMusicXml(part.buildScore());
    final reopened = ScoreDocument()..loadScore(scoreFromMusicXml(xml));
    expect(strokes(reopened), expected);
  });

  test('review is read only and accepts just the checked notes as one edit',
      () {
    final part = ScoreDocument()
      ..loadScore(Score.simple(notes: 'e3:q f3:q g3:q'));
    final ids = part.elements.map((e) => e.id).toList();
    part.applyFingerings({
      ids.first: [4],
    });
    part.selectIndex(1);
    part.setBowOfSelected(Articulation.downBow);
    final before = part.buildScore();
    final plan = part.suggestBowedFingerings(
      BowedSkill.neckPositions,
      instrument: BowedInstrument.cello,
    );
    expect(part.buildScore(), same(before));
    expect(plan.bows[ids[1]], Articulation.downBow);
    expect(
      part.applyFingerings(
        {
          ids[1]: [kFingeringThumb],
          ids[2]: plan.digits[ids[2]]!,
        },
        suggestions: plan,
      ),
      isTrue,
    );
    expect(part.elements.first.fingerings, [4]);
    expect(part.selectedId, ids[1]);
    expect(part.selected!.fingerings, [kFingeringThumb]);
    expect(part.selected!.bowLock, Articulation.downBow);
    expect(part.bowedSkill, BowedSkill.neckPositions);
    expect(
      scoreToMusicXml(part.buildScore()),
      contains('<fingering>T</fingering>'),
    );
    part.undo();
    expect(part.bowedSkill, isNull);
    expect(part.elements.first.fingerings, [4]);
    expect(part.elements.skip(1).every((e) => e.fingerings.isEmpty), isTrue);
    part.redo();
    expect(part.selected!.fingerings, [kFingeringThumb]);
  });

  test('optional bow and string marks stay out of a digits-only edit', () {
    final part = ScoreDocument()..loadScore(Score.simple(notes: 'e3:q f3:q'));
    final plan = part.suggestBowedFingerings(
      BowedSkill.firstPosition,
      instrument: BowedInstrument.cello,
    );
    expect(plan.bows, isNotEmpty);
    expect(plan.strings, isNotEmpty);
    part.applyFingerings(
      plan.digits,
      suggestions: plan,
      addBows: false,
      addStrings: false,
    );
    expect(part.elements.every((e) => e.fingerings.isNotEmpty), isTrue);
    expect(part.elements.every((e) => e.articulations.isEmpty), isTrue);
    expect(part.buildScore().annotations, isEmpty);
  });

  test('stale suggestions cannot apply after a pitch or voice change', () {
    final part = ScoreDocument()..loadScore(Score.simple(notes: 'e3:q'));
    final plan = part.suggestGuitarFingerings();
    expect(plan.digits, isNotEmpty);
    part.setActiveVoice(1);
    expect(part.applyFingerings(plan.digits, suggestions: plan), isFalse);
    part.setActiveVoice(0);
    part.selectIndex(0);
    part.transposeSelected(1);
    expect(part.applyFingerings(plan.digits, suggestions: plan), isFalse);
    expect(part.selected!.fingerings, isEmpty);
    part.undo();
    expect(part.selected!.pitch!.step, Step.e);
  });

  test('chords require a complete digit list and edits validate as a unit', () {
    final part = ScoreDocument();
    final first = part.insertNote(const Pitch(Step.c), NoteDuration.quarter);
    final chord = part.insertNote(const Pitch(Step.d), NoteDuration.quarter);
    part.addPitchToSelected(const Pitch(Step.f));
    for (final invalid in [
      [2],
      [1, 10],
      [-2, 1],
    ]) {
      expect(
        part.applyFingerings({
          first: [3],
          chord: invalid,
        }),
        isFalse,
      );
      expect(part.elements.first.fingerings, isEmpty);
    }
    final digits = [1, 3];
    expect(part.applyFingerings({chord: digits}), isTrue);
    digits[0] = 4;
    expect(part.selected!.fingerings, [1, 3]);
    expect(
      part.applyFingerings({
        chord: [1, 3],
      }),
      isFalse,
    );
    final imported = scoreFromMusicXml(scoreToMusicXml(part.buildScore()));
    expect(
      (imported.measures.first.elements.last as NoteElement).fingerings,
      [1, 3],
    );
    part.applyFingerings({chord: []});
    expect(part.selected!.fingerings, isEmpty);
    part.undo();
    expect(part.selected!.fingerings, [1, 3]);
    part.undo();
    expect(part.selected!.fingerings, isEmpty);
  });

  test('fingerings stay on their chord tones through insertion and MusicXML',
      () {
    final part = ScoreDocument();
    final id = part.insertNote(const Pitch(Step.e), NoteDuration.quarter);
    part.applyFingerings({
      id: [3],
    });
    part.addPitchToSelected(const Pitch(Step.c));
    expect(part.selected!.fingersByPitch, [null, 3]);
    part.addPitchToSelected(const Pitch(Step.g));
    part.applyFingerings({
      id: [1, null, 4],
    });
    final xml = scoreToMusicXml(part.buildScore());
    final imported = ScoreDocument()..loadScore(scoreFromMusicXml(xml));
    expect(imported.elements.single.fingersByPitch, [1, null, 4]);
    part.undo();
    expect(part.selected!.fingersByPitch, [null, 3, null]);
  });

  test('multipart export and transfer keep attachments on their new IDs', () {
    final doc = MultiPartDocument();
    final part = doc.activePart;
    final seed = Score.simple(notes: 'e3:q f3:q');
    final from = seed.measures.first.elements.first.id!;
    final to = seed.measures.first.elements.last.id!;
    part.loadScore(
      seed.copyWith(
        tempo: const Tempo(84),
        annotations: [
          Annotation(from, 'dolce', italic: true),
          Annotation(from, 'pizz.'),
        ],
        chordSymbols: [
          ChordSymbol(from, const Pitch(Step.c), ChordSymbolKind.major),
          ChordSymbol(
            from,
            const Pitch(Step.g),
            ChordSymbolKind.major,
            bass: const Pitch(Step.b),
            offset: Fraction(1, 8),
          ),
        ],
        tabVoicings: [
          TabVoicing(from, const [2]),
        ],
        tabBarres: [TabBarre(from, 3, lowestString: 1)],
        slurs: [Slur(from, to, placement: SlurPlacement.above)],
        hairpins: [Hairpin(from, to, HairpinType.crescendo, above: true)],
      ),
    );
    doc.addPart();
    doc.activePart.insertNote(const Pitch(Step.a), NoteDuration.quarter);
    doc.setActive(0);
    part.selectIndex(0);
    part.extendRight();
    expect(part.isSlurred, isTrue);
    part.slurSelected();
    expect(part.slurs, isEmpty);
    doc.undo();
    expect(doc.buildMultiPart().parts.first.tempo, const Tempo(84));
    expect(doc.transferSelection(1, 0), ScoreTransferResult.moved);
    final full = doc.buildMultiPart();
    final target = full.parts.last;
    final id = target.measures.first.elements[1].id!;
    expect(id, startsWith('p1:'));
    expect(target.annotations.map((a) => a.elementId), [id, id]);
    expect(target.annotations.first.italic, isTrue);
    expect(target.chordSymbols.map((c) => c.elementId), [id, id]);
    expect(target.chordSymbols.last.offset, Fraction(1, 8));
    expect(target.chordSymbols.last.text, 'G/B');
    expect(target.tabVoicings.single.noteId, id);
    expect(target.tabBarres.single.noteId, id);
    expect(target.tabBarres.single.lowestString, 1);
    expect(target.slurs.single.placement, SlurPlacement.above);
    expect(target.hairpins.single.above, isTrue);
    final xml = multiPartToMusicXml(full);
    expect(xml, contains('dolce'));
    expect(xml, contains('pizz.'));
    expect(xml, contains('<harmony'));
    doc.undo();
    expect(doc.buildMultiPart().parts.first.chordSymbols, hasLength(2));
    expect(doc.buildMultiPart().parts.last.chordSymbols, isEmpty);
  });

  test('bow locks follow inserted notes, reflow, undo and part transfer', () {
    final doc = MultiPartDocument();
    final part = doc.activePart;
    part.loadScore(Score.simple(notes: 'c4:q d4:q e4:q'));
    part.selectIndex(1);
    final id = part.selectedId!;
    part.setBowOfSelected(Articulation.downBow);
    part.selectIndex(0);
    part.insertNote(const Pitch(Step.g), NoteDuration.quarter);
    part.selectIndex(3);
    part.setBowOfSelected(Articulation.upBow);
    expect(part.elements[1].bowLock, isNull);
    expect(part.elements[2].id, id);
    expect(part.elements[2].bowLock, Articulation.downBow);
    doc.undo();
    expect(part.elements[3].bowLock, isNull);
    doc.addPart();
    doc.setActive(0);
    part.selectByIds([id]);
    expect(doc.transferSelection(1, 1), ScoreTransferResult.moved);
    expect(doc.activePart.selected!.bowLock, Articulation.downBow);
    doc.undo();
    expect(part.selectedId, id);
    expect(part.selected!.bowLock, Articulation.downBow);
    part.setBowOfSelected(null);
    expect(part.selected!.bowLock, isNull);
  });

  test('voice two markings leave the first voice and note identities intact',
      () {
    final part = ScoreDocument()
      ..loadScore(Score.simple(notes: 'f4:q g4:q ; e3:q f3:q'))
      ..setActiveVoice(1)
      ..selectIndex(0);
    final first = part.selectedId!;
    part.setPlayingStateOfSelected(PlayingState.pizzicato);
    part.setBowOfSelected(Articulation.upBow);
    final plan = part.suggestBowedFingerings(
      BowedSkill.firstPosition,
      instrument: BowedInstrument.cello,
    );
    expect(plan.digits.keys, part.elements.map((e) => e.id));
    expect(part.applyFingerings(plan.digits, suggestions: plan), isTrue);
    expect(part.activeVoice, 1);
    expect(part.selectedId, first);
    expect(part.selected!.articulations, {Articulation.upBow});
    expect(part.voicePlayingStates.values.toSet(), {PlayingState.pizzicato});
    expect(part.bowedSkill, BowedSkill.firstPosition);
    expect(part.activeVoiceScore.measures.first.elements.first.id, first);
    part.setActiveVoice(0);
    expect(part.bowedSkill, isNull);
    expect(part.voicePlayingStates.values.toSet(), {PlayingState.arco});
    expect(
      part.elements
          .every((e) => e.fingerings.isEmpty && e.articulations.isEmpty),
      isTrue,
    );
  });

  test(
      'string numbers coexist with styled text and playing state through transfer',
      () {
    final doc = MultiPartDocument();
    final part = doc.activePart;
    final seed = Score.simple(notes: 'e3:q f3:q');
    final anchor = seed.measures.first.elements.first.id!;
    part.loadScore(
      seed.copyWith(
        annotations: [
          Annotation(
            anchor,
            'dolce',
            placement: AnnotationPlacement.below,
            italic: true,
          ),
          Annotation(anchor, 'A', bold: true, rehearsal: true),
        ],
      ),
    );
    part.selectIndex(0);
    part.setPlayingStateOfSelected(PlayingState.pizzicato);
    final plan = part.suggestBowedFingerings(
      BowedSkill.neckPositions,
      instrument: BowedInstrument.cello,
    );
    expect(plan.strings[part.selectedId], isNotNull);
    part.applyFingerings(plan.digits, suggestions: plan);
    final xml = scoreToMusicXml(part.buildScore());
    expect(xml, contains('dolce'));
    expect(xml, contains('pizz.'));
    expect(xml, contains('font-style="italic"'));
    doc.addPart();
    doc.setActive(0);
    expect(doc.transferSelection(1, 0), ScoreTransferResult.moved);
    final moved = doc.activePart;
    final texts = moved.buildScore().annotations;
    expect(texts, hasLength(4));
    expect(texts.every((a) => a.elementId == moved.selectedId), isTrue);
    expect(texts.first.italic, isTrue);
    expect(texts.first.placement, AnnotationPlacement.below);
    expect(texts[1].rehearsal, isTrue);
    expect(texts[1].bold, isTrue);
    doc.undo();
    expect(scoreToMusicXml(part.buildScore()), xml);
  });
}
