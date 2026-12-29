part of 'score_document.dart';

Lyric reanchorLyric(Lyric lyric, String id) => Lyric(
      id,
      lyric.text,
      verse: lyric.verse,
      hyphenToNext: lyric.hyphenToNext,
      extender: lyric.extender,
      elidesToNext: lyric.elidesToNext,
    );

DynamicMarking reanchorDynamic(DynamicMarking mark, String id) =>
    DynamicMarking(
      id,
      mark.level,
      above: mark.above,
      text: mark.text,
    );

Annotation reanchorAnnotation(Annotation a, String id) => Annotation(
      id,
      a.text,
      placement: a.placement,
      bold: a.bold,
      italic: a.italic,
      rehearsal: a.rehearsal,
    );

/// Keep a score's attachments on the same events when IDs change during
/// ensemble assembly or comparison with a reopened project.
Score reanchorScore(
  Score s,
  List<Measure> measures,
  String Function(String) anchor, {
  Transposition? transposition,
}) {
  return s.copyWith(
    measures: measures,
    annotations: [
      for (final a in s.annotations) reanchorAnnotation(a, anchor(a.elementId)),
    ],
    chordSymbols: [
      for (final c in s.chordSymbols)
        c.copyWith(elementId: anchor(c.elementId)),
    ],
    tabVoicings: [
      for (final v in s.tabVoicings) TabVoicing(anchor(v.noteId), v.strings),
    ],
    tabBarres: [
      for (final b in s.tabBarres)
        TabBarre(anchor(b.noteId), b.fret, lowestString: b.lowestString),
    ],
    dynamics: [
      for (final d in s.dynamics) reanchorDynamic(d, anchor(d.elementId)),
    ],
    slurs: [
      for (final sl in s.slurs)
        Slur(
          anchor(sl.startId),
          anchor(sl.endId),
          placement: sl.placement,
        ),
    ],
    hairpins: [
      for (final h in s.hairpins)
        Hairpin(
          anchor(h.startId),
          anchor(h.endId),
          h.type,
          above: h.above,
        ),
    ],
    lyrics: [
      for (final ly in s.lyrics) reanchorLyric(ly, anchor(ly.elementId)),
    ],
    transposition: transposition,
  );
}

/// Proposed marks for one voice. The dialog edits a private copy of the
/// digits. The document changes only when the player accepts the review.
class FingeringSuggestions {
  FingeringSuggestions._(
    this._score,
    this.voice,
    this.digits, {
    this.skill,
    this.strings = const {},
    this.bows = const {},
    this.barres = const {},
  });

  final Score _score;
  final int voice;
  final Map<String, List<int>> digits;
  final BowedSkill? skill;
  final Map<String, String> strings;
  final Map<String, Articulation> bows;
  final Map<String, TabBarre> barres;

  bool matches(ScoreDocument part) =>
      voice == part.activeVoice && identical(_score, part.buildScore());
}

extension ScoreMarkings on ScoreDocument {
  BowedSkill? get bowedSkill => _bowedSkills[activeVoice];

  /// Single-line arrangers read measure.elements. Give them the voice the
  /// user is editing, with its bar boundaries and original element IDs.
  Score get activeVoiceScore {
    final score = buildScore();
    if (activeVoice == 0) return score;
    return score.copyWith(
      measures: [for (final bar in score.measures) Measure(bar.voice2)],
    );
  }

  Map<String, Articulation> get _locks => {
        for (final note in _elements)
          if (note.bowLock case final direction?) note.id: direction,
      };

  FingeringSuggestions suggestBowedFingerings(
    BowedSkill skill, {
    required BowedInstrument instrument,
  }) {
    final line = activeVoiceScore;
    final marks = fingerBowedScore(line, skill: skill, instrument: instrument);
    // Keep imported strokes in the alternation even on unchecked notes.
    final previous = {
      for (final e in _elements)
        for (final art in e.articulations.where(_isBow)) e.id: art,
    };
    final strings = Map.of(stringMarksForFingerings(line, marks));
    for (final a in _annotations) {
      if (!a.rehearsal && const {'I', 'II', 'III', 'IV'}.contains(a.text)) {
        strings.remove(a.elementId);
      }
    }
    return FingeringSuggestions._(
      buildScore(),
      activeVoice,
      {
        for (final entry in marks.entries)
          entry.key: [for (final f in entry.value) f.finger],
      },
      skill: skill,
      strings: strings,
      bows: bowingFor(line, locked: {...previous, ..._locks}),
    );
  }

  FingeringSuggestions suggestGuitarFingerings() {
    final (:digits, :barres) =
        guitarMarkings(activeVoiceScore, Tuning.standardGuitar);
    return FingeringSuggestions._(
      buildScore(),
      activeVoice,
      digits,
      barres: {
        for (final entry in barres.entries)
          if (!_tabBarres.containsKey(entry.key))
            entry.key: TabBarre(entry.key, entry.value),
      },
    );
  }

  /// Replace only the accepted digits and optional accompanying marks. Reject
  /// stale or malformed edits as a unit. A null digit skips that chord tone.
  /// An empty list clears the entire fingering.
  bool applyFingerings(
    Map<String, List<int?>> digits, {
    FingeringSuggestions? suggestions,
    bool addBows = true,
    bool addStrings = true,
  }) {
    if (digits.isEmpty || suggestions?.matches(this) == false) return false;
    final updates = <int, EditorElement>{};
    final strings = <Annotation>[];
    final barres = <TabBarre>[];
    var seen = 0;
    for (var i = 0; i < _elements.length; i++) {
      final note = _elements[i];
      final id = note.id;
      final values = digits[id];
      if (values == null) continue;
      if (note.isRest ||
          values.isNotEmpty && values.length != note.pitches.length ||
          values
              .whereType<int>()
              .any((v) => v != kFingeringThumb && (v < 0 || v > 9))) {
        return false;
      }
      seen++;
      final bow = addBows ? suggestions?.bows[id] : null;
      final needsBow = bow != null && !note.articulations.any(_isBow);
      final changed = values.isEmpty
          ? note.fingerings.isNotEmpty
          : !listEquals(note.fingersByPitch, values);
      if (changed || needsBow) {
        updates[i] = note._copyWith(
          fingerings:
              changed ? List.unmodifiable(values.whereType<int>()) : null,
          fingeringPitchIndices: !changed
              ? null
              : [
                  if (note.isChord)
                    for (final (index, digit) in values.indexed)
                      if (digit != null) index,
                ],
          articulations: needsBow ? {...note.articulations, bow} : null,
        );
      }
      // A manual correction may use a different string or hand position.
      if (suggestions == null || !listEquals(values, suggestions.digits[id])) {
        continue;
      }
      final numeral = suggestions.strings[id];
      if (addStrings && numeral != null) {
        strings.add(Annotation(id, numeral));
      }
      final barre = suggestions.barres[id];
      if (barre != null && !_tabBarres.containsKey(id)) barres.add(barre);
    }
    if (seen != digits.length) return false;
    final skill = suggestions?.skill ?? bowedSkill;
    if (updates.isEmpty &&
        strings.isEmpty &&
        barres.isEmpty &&
        skill == bowedSkill) {
      return false;
    }
    _snapshot();
    if (skill != null && skill != bowedSkill) {
      _bowedSkills = {..._bowedSkills, activeVoice: skill};
    }
    for (final entry in updates.entries) {
      _elements[entry.key] = entry.value;
    }
    _annotations.addAll(strings);
    for (final barre in barres) {
      _tabBarres[barre.noteId] = barre;
    }
    return true;
  }

  /// A lock belongs to a note. Recompute the other strokes in this voice
  /// without re-importing the engraved score or splitting tied notes.
  void setBowOfSelected(Articulation? direction) {
    if (direction != null && !_isBow(direction)) return;
    final selected = _selectedNoteIndices;
    if (selected.every((i) => _elements[i].bowLock == direction)) return;
    final locks = _locks;
    for (final i in selected) {
      final id = _elements[i].id;
      if (direction == null) {
        locks.remove(id);
      } else {
        locks[id] = direction;
      }
    }
    final bows = bowingFor(activeVoiceScore, locked: locks);
    _snapshot();
    for (var i = 0; i < _elements.length; i++) {
      final note = _elements[i];
      if (note.isRest) continue;
      final lock = locks[note.id];
      _elements[i] = note._copyWith(
        bowLock: lock,
        clearBowLock: lock == null,
        articulations: {
          for (final art in note.articulations)
            if (!_isBow(art)) art,
          if (bows[note.id] case final bow?) bow,
        },
      );
    }
  }

  Map<String, PlayingState> get voicePlayingStates =>
      playingStates(activeVoiceScore);

  void setPlayingStateOfSelected(PlayingState state) {
    final notes = _selectedNoteIndices;
    if (notes.isEmpty) return;
    final line = activeVoiceScore;
    final marked = scoreWithPlayingState(
      line,
      fromElementId: _elements[notes.first].id,
      state: state,
    );
    if (identical(line, marked)) return;
    _snapshot();
    _annotations
      ..clear()
      ..addAll(marked.annotations);
  }
}

bool _isBow(Articulation art) =>
    art == Articulation.downBow || art == Articulation.upBow;
