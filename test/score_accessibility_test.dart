import 'package:comet_beat/features/workshop/model/score_accessibility.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('German labels speak written pitches, accidentals and dotted values',
      () async {
    final de = await AppLocalizations.delegate.load(const Locale('de'));
    const chord = NoteElement(
      pitches: [Pitch(Step.b), Pitch(Step.e, alter: -1)],
      duration: NoteDuration(DurationBase.quarter, dots: 1),
    );
    expect(
      describeScoreElement(de, chord),
      'Akkord H, Oktave 4, E mit Be, Oktave 4, punktierte Viertelnote',
    );
    expect(
      describeScoreElement(
        de,
        const NoteElement(
          pitches: [Pitch(Step.b, alter: -1, octave: 3)],
          duration: NoteDuration.half,
        ),
      ),
      'B, Oktave 3, halbe Note',
    );
    expect(
      describeScoreElement(
        de,
        const RestElement(NoteDuration(DurationBase.eighth, dots: 2)),
      ),
      'doppelt punktierte Achtelpause',
    );
  });

  test('English labels include short values and microtonal accidentals',
      () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    expect(
      describeScoreElement(
        en,
        const NoteElement(
          pitches: [Pitch(Step.c, microtone: MicrotonalAccidental.halfSharp)],
          duration: NoteDuration(DurationBase.oneHundredTwentyEighth),
        ),
      ),
      'C half sharp 4 one hundred twenty-eighth note',
    );
    for (final base in DurationBase.values) {
      final label = describeScoreElement(en, RestElement(NoteDuration(base)));
      expect(label, isNot('rest'), reason: base.name);
      expect(label, isNot(contains('null')), reason: base.name);
    }
  });
}
