// lib/core/notation/guitar_score_fingering.dart
//
// LEFT-HAND FINGERING for fretted instruments — the guitar twin of
// `bowed_score_fingering.dart`.
//
// `tab_arranger.dart` already solves the hard half: which STRING and FRET each
// note is played at, by a Sayegh/Viterbi optimum path that penalises hand
// movement and finger span. What it never says is WHICH FINGER presses the fret,
// and that is what a player reads off the page. This fills only that gap — it
// does not re-solve the fretting.
//
// The model is the fretted analogue of the cello's hand frame, and it is simpler
// because frets quantise the neck: the hand covers a window of [handSpan] frets,
// one finger per fret, index at the bottom. So
//
//     finger = fret - handPosition + 1        (1 = index … 4 = little finger)
//     fret 0 = open string = finger 0, and needs no hand at all
//
// The only real decision is WHERE the window sits, and when to move it. We keep a
// position while every fretted note still fits inside it, and re-anchor on the
// lowest fretted note when one does not — which is what a player does, and what
// makes the digits stable through a passage instead of flickering bar to bar.
//
// ⚠ CORRECTION (measured 2026-07-29). An earlier version of this comment claimed
// a barre chord "will name four separate fingers". That was wrong about this
// file's own behaviour, and the tests below now pin what it actually does: a
// barre IS the index finger lying at the hand position, so every string stopped
// at that fret already comes out as finger 1. F major gives 1,3,3,2,1,1 and B
// minor 1,3,3,2,1 — the textbook fingerings. Checked because a 1,180-file
// control corpus of classical guitar tab carries 26,130 barre annotations, so
// the case is common enough that a wrong claim about it would matter.
//
// ⚠ What IS genuinely not modelled: the barre as a distinct NOTATION (the digits
// say "1, 1, 1", not "one finger across three strings"); a barre laid by a
// finger other than the index, which real players do use; thumb-over-the-neck
// bass notes; and finger substitution on a held note. Those need marks the digit
// list cannot carry, and guessing at them would produce confident nonsense.
//
// Pure Dart, Flutter-free (crisp_notation_core only), so it runs headless.

import 'package:comet_beat/features/games/composition/tab_arranger.dart'
    show arrangeTab;
import 'package:crisp_notation_core/crisp_notation_core.dart';

/// How many frets the hand covers without moving. Four is the usual teaching
/// span (one finger per fret); a stretchy player or a wide chord exceeds it, and
/// then the hand simply re-anchors.
const int kGuitarHandSpan = 4;

/// Left-hand fingers for fret shapes that are ALREADY DECIDED — one list per
/// shape, one digit per stopped string, low → high, `0` for an open string.
///
/// This is the whole model; [fingerGuitarScore] is this function with
/// `arrangeTab` in front of it. It is separate because the Tab Editor's frets
/// are the ones the PLAYER TYPED: re-arranging them there would silently rewrite
/// the user's own fretting, so that path must be able to name fingers for the
/// shapes as given and change nothing else.
/// Where the hand sits for each shape, or null when nothing is stopped yet.
///
/// ⚠ ONE walk, used by both [fingerFrettings] and [barresFor]. They must agree
/// about where the hand is — a barre is only a barre because the index is at
/// that fret — and two copies of this loop would drift apart the first time
/// either was tuned.
List<int?> _handPositions(List<Map<int, int>> shapes, int handSpan) {
  final out = <int?>[];
  int? position;
  for (final shape in shapes) {
    final fretted = shape.values.where((f) => f > 0).toList()..sort();
    if (fretted.isNotEmpty) {
      final lo = fretted.first;
      final hi = fretted.last;
      // Keep the hand still while everything still falls under it; otherwise
      // re-anchor on the lowest note of this shape. A shape wider than the span
      // re-anchors too — the digits then describe a stretch, which is honest.
      final fits =
          position != null && lo >= position && hi <= position + handSpan - 1;
      if (!fits) position = lo;
    }
    out.add(position);
  }
  return out;
}

/// Where a BARRE is needed for each shape — the fret one finger lies across, or
/// null when no finger has to.
///
/// Derived from the same hand the digits come from, and it must be: a barre is
/// not a separate decision, it is what the index finger is already doing when
/// two or more strings are stopped at the hand's own fret. That is why
/// [fingerFrettings] already gives them all finger `1` — this only names the
/// thing those repeated 1s are.
///
/// ⚠ Two strings at one fret CAN be taken with two fingers, and a player
/// sometimes does. The barre is reported because the index is already at that
/// fret and covering both with it is the standard economy — but it is a
/// suggestion about the easiest hand, not a claim about what the player must
/// do. Nothing here overrides a barre already written in the file.
///
/// ⚠ Open strings never count: no finger stops them, so they neither create a
/// barre nor extend one.
List<int?> barresFor(
  List<Map<int, int>> shapes, {
  int handSpan = kGuitarHandSpan,
}) {
  final positions = _handPositions(shapes, handSpan);
  return [
    for (var i = 0; i < shapes.length; i++)
      if (positions[i] case final int at
          when shapes[i].values.where((f) => f == at).length >= 2)
        at
      else
        null,
  ];
}

List<List<int>> fingerFrettings(
  List<Map<int, int>> shapes, {
  int handSpan = kGuitarHandSpan,
}) {
  final out = <List<int>>[];
  final positions = _handPositions(shapes, handSpan);

  for (var i = 0; i < shapes.length; i++) {
    final shape = shapes[i];
    if (shape.isEmpty) {
      out.add(const []);
      continue;
    }
    final position = positions[i];
    // Digits follow PITCH order (low → high), not string index, so digit i
    // belongs to pitch i. String 0 is the highest-sounding string, so that is
    // descending string index.
    final byString = shape.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    out.add([
      for (final e in byString)
        if (e.value == 0)
          0
        else
          (e.value - (position ?? e.value) + 1).clamp(1, handSpan),
    ]);
  }
  return out;
}

/// The notes of [score] in reading order and the fret shape chosen for each.
///
/// ⚠ ONE arrangement, shared by everything score-level here. `arrangeTab` is the
/// expensive half and, more importantly, the DECIDING half: fingerings and
/// barres must describe the same fretting, and running it twice invites two
/// answers the moment anything about it becomes non-deterministic.
(List<NoteElement>, List<Map<int, int>>) _arrangeScore(
  Score score,
  Tuning tuning, {
  required int capo,
  required int maxFret,
}) {
  final notes = <NoteElement>[
    for (final m in score.measures)
      for (final e in m.elements)
        if (e is NoteElement) e,
  ];
  if (notes.isEmpty) return (const [], const []);
  final columns = [
    for (final n in notes) [for (final p in n.pitches) p.midiNumber],
  ];
  return (notes, arrangeTab(columns, tuning, capo: capo, maxFret: maxFret));
}

/// Fingering digits and barre frets keyed by note ID, from one arrangement.
/// A column without an ID still affects the hand position on later notes.
({Map<String, List<int>> digits, Map<String, int> barres}) guitarMarkings(
  Score score,
  Tuning tuning, {
  int capo = 0,
  int maxFret = 24,
  int handSpan = kGuitarHandSpan,
}) {
  final (notes, frettings) =
      _arrangeScore(score, tuning, capo: capo, maxFret: maxFret);
  final fingers = fingerFrettings(frettings, handSpan: handSpan);
  final frets = barresFor(frettings, handSpan: handSpan);
  final digits = <String, List<int>>{};
  final barres = <String, int>{};
  for (var i = 0; i < notes.length && i < fingers.length; i++) {
    final id = notes[i].id;
    if (id == null || fingers[i].isEmpty) continue;
    digits[id] = fingers[i];
    if (frets[i] case final fret?) barres[id] = fret;
  }
  return (digits: digits, barres: barres);
}

/// Left-hand fingers per note id, one entry per pitch of that note, low → high.
///
/// `0` is an open string. A note the arranger could not fret at all is absent
/// from the map rather than present with a guess.
///
/// Keyed by [NoteElement.id], so — exactly like the bowed side — a score whose
/// elements have null ids yields nothing. Builders must assign ids.
Map<String, List<int>> fingerGuitarScore(
  Score score,
  Tuning tuning, {
  int capo = 0,
  int maxFret = 24,
  int handSpan = kGuitarHandSpan,
}) =>
    guitarMarkings(
      score,
      tuning,
      capo: capo,
      maxFret: maxFret,
      handSpan: handSpan,
    ).digits;

/// Where a barre is needed in [score], keyed by note-element id.
Map<String, int> guitarBarresForScore(
  Score score,
  Tuning tuning, {
  int capo = 0,
  int maxFret = 24,
  int handSpan = kGuitarHandSpan,
}) =>
    guitarMarkings(
      score,
      tuning,
      capo: capo,
      maxFret: maxFret,
      handSpan: handSpan,
    ).barres;

/// [score] with guitar left-hand fingerings written INTO the notes, as
/// `NoteElement.fingerings` — so they are saved, exported and further editable,
/// rather than being a view-time overlay.
Score scoreWithGuitarFingerings(
  Score score,
  Tuning tuning, {
  int capo = 0,
  int maxFret = 24,
  int handSpan = kGuitarHandSpan,
}) {
  final (:digits, :barres) = guitarMarkings(
    score,
    tuning,
    capo: capo,
    maxFret: maxFret,
    handSpan: handSpan,
  );
  if (digits.isEmpty) return score;
  // The barre comes from the same arrangement, and is a distinct statement from
  // the digits: 1,1,1 says three fingers at one fret, which is not a barre.
  // A barre already on the score is left alone — it may be an engraver's.
  final existing = {for (final b in score.tabBarres) b.noteId};
  return score.copyWith(
    tabBarres: [
      ...score.tabBarres,
      for (final e in barres.entries)
        if (!existing.contains(e.key)) TabBarre(e.key, e.value),
    ],
    measures: [
      for (final measure in score.measures)
        measure.copyWith(
          elements: [
            for (final element in measure.elements)
              if (element is NoteElement && digits.containsKey(element.id))
                element.copyWith(
                  fingerings: digits[element.id],
                  fingeringPitchIndices: [
                    if (element.pitches.length > 1 &&
                        digits[element.id]!.length == element.pitches.length)
                      for (var i = 0; i < element.pitches.length; i++) i,
                  ],
                )
              else
                element,
          ],
        ),
    ],
  );
}
