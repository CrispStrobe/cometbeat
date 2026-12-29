import 'package:comet_beat/features/workshop/model/multi_part_document.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter_test/flutter_test.dart';

Score _staff(String id) => Score(
      clef: Clef.treble,
      timeSignature: TimeSignature.fourFour,
      measures: [
        Measure([
          const RestElement(NoteDuration.half),
          NoteElement(
            id: id,
            pitches: const [Pitch(Step.c)],
            duration: NoteDuration.half,
          ),
        ]),
        const Measure([RestElement(NoteDuration.whole)]),
        const Measure([RestElement(NoteDuration.whole)]),
      ],
    );

final _pair = MultiPartScore(
  [_staff('high'), _staff('low')],
  brackets: const [StaffBracket(0, 1, kind: StaffBracketKind.brace)],
  crossStaffChords: const [CrossStaffChord('high', 'low', stemsDown: false)],
  systemBreaks: const {1},
  pageBreaks: const {2},
  spacers: const {1: 2.5},
  textFrames: const {0: TextFrame('Introduction')},
);

void _expectLink(MultiPartScore score, int first) {
  String note(int i) => score.parts[i].measures.first.elements[1].id!;
  expect(
    score.crossStaffChords.single,
    CrossStaffChord(note(first), note(first + 1), stemsDown: false),
  );
  expect(note(first), startsWith(MultiPartDocument.prefixFor(first)));
}

void main() {
  test('a repitch preserves the layout and MusicXML break and chord links', () {
    final doc = MultiPartDocument.fromMultiPartScore(_pair);
    addTearDown(doc.dispose);
    doc.activePart.selectIndex(1);
    doc.activePart.repitchSelected(const Pitch(Step.d));
    final score = doc.buildMultiPart();
    expect(doc.buildMultiPart(), same(score));
    expect(score.spacers, _pair.spacers);
    expect(score.textFrames, _pair.textFrames);
    _expectLink(score, 0);
    final reopened = multiPartScoreFromMusicXml(multiPartToMusicXml(score));
    expect(reopened.pageBreaks, {2});
    expect(reopened.systemBreaks, contains(1));
    expect(reopened.crossStaffChords, hasLength(1));
  });

  test('visibility follows the original staves and links require adjacency',
      () {
    final doc = MultiPartDocument()
      ..loadMultiPart(
        MultiPartScore(
          [_staff('solo'), ..._pair.parts],
          partialParts: const {0},
          cutawayParts: const {1},
          cueParts: const {2},
          crossStaffChords: _pair.crossStaffChords,
        ),
      );
    addTearDown(doc.dispose);
    _expectLink(doc.buildMultiPart(), 1);
    doc.removePart(0);
    final pair = doc.buildMultiPart();
    expect(pair.partialParts, isEmpty);
    expect(pair.cutawayParts, {0});
    expect(pair.cueParts, {1});
    _expectLink(pair, 0);
    final inserted = doc.addPart();
    doc.activePart.loadScore(_staff('low'));
    doc.movePart(inserted, 1);
    final separated = doc.buildMultiPart();
    expect(separated.crossStaffChords, isEmpty);
    expect(separated.cueParts, {2});
    doc.undo();
    _expectLink(doc.buildMultiPart(), 0);
    doc.movePart(0, 1);
    expect(doc.buildMultiPart().crossStaffChords, isEmpty);
    doc.removePart(0);
    expect(doc.buildMultiPart().cueParts, isEmpty);
    doc.undo();
    expect(doc.buildMultiPart().cueParts, {0});
  });

  test('ambiguous and missing source IDs never bind to a different staff', () {
    final doc = MultiPartDocument.fromMultiPartScore(
      MultiPartScore(
        [..._pair.parts, ..._pair.parts],
        crossStaffChords: const [
          CrossStaffChord('high', 'low'),
          CrossStaffChord('missing', 'low'),
        ],
      ),
    );
    addTearDown(doc.dispose);
    expect(doc.buildMultiPart().crossStaffChords, isEmpty);
    doc.removePart(0);
    expect(doc.buildMultiPart().crossStaffChords, isEmpty);
  });

  test('onset and length changes or a lost endpoint suppress the shared stem',
      () {
    final doc = MultiPartDocument.fromMultiPartScore(_pair);
    addTearDown(doc.dispose);
    final upper = doc.activePart;
    for (final index in [0, 1]) {
      upper.selectIndex(index);
      upper.setDurationOfSelected(NoteDuration.quarter);
      expect(doc.buildMultiPart().crossStaffChords, isEmpty);
      doc.undo();
      _expectLink(doc.buildMultiPart(), 0);
    }
    upper.selectIndex(1);
    upper.deleteSelected();
    expect(doc.buildMultiPart().crossStaffChords, isEmpty);
    doc.undo();
    _expectLink(doc.buildMultiPart(), 0);
    upper.loadScore(_staff('high'));
    expect(doc.buildMultiPart().crossStaffChords, isEmpty);
  });

  test('breaks stay in range and clear or replacement is undoable', () {
    final doc = MultiPartDocument.fromMultiPartScore(_pair);
    addTearDown(doc.dispose);
    doc.editTogether(() {
      for (final part in doc.parts) {
        part.clearAll();
      }
    });
    final short = doc.buildMultiPart();
    expect(short.systemBreaks, isEmpty);
    expect(short.pageBreaks, isEmpty);
    expect(short.spacers, isEmpty);
    expect(short.textFrames, _pair.textFrames);
    doc.undo();
    expect(doc.buildMultiPart().pageBreaks, {2});
    doc.clearAll();
    expect(doc.buildMultiPart().textFrames, isEmpty);
    doc.undo();
    _expectLink(doc.buildMultiPart(), 0);
    doc.loadMultiPart(MultiPartScore(_pair.parts));
    expect(doc.buildMultiPart().pageBreaks, isEmpty);
    doc.undo();
    expect(doc.buildMultiPart().textFrames, _pair.textFrames);
    _expectLink(doc.buildMultiPart(), 0);
    doc.redo();
    expect(doc.buildMultiPart().crossStaffChords, isEmpty);
  });
}
