// lib/features/workshop/model/score_document.dart
//
// The editable document behind the Composition Workshop. crisp_notation's Score is
// an immutable value tree with no in-place editing, so the editor keeps its own
// flat, mutable list of [EditorElement]s and rebuilds an immutable [Score] on
// demand (packing the flat list into bar-lined measures). All mutations go
// through commands that snapshot first, giving multi-level undo/redo.
//
// Selection is a SET of element ids (so a marquee over two clusters selects
// exactly those, discontiguously) plus a focus id; the editing commands
// (transpose / duration / accidental / delete / copy / cut / paste) operate
// over the whole set, while contiguous-only commands (block move, extend)
// derive an index range from it.

import 'package:comet_beat/core/licensing/license_obligations.dart'
    show LicensedWork;
import 'package:comet_beat/core/notation/bowed_arranger.dart'
    show BowedInstrument, BowedSkill;
import 'package:comet_beat/core/notation/bowed_score_fingering.dart'
    show fingerBowedScore, stringMarksForFingerings;
import 'package:comet_beat/core/notation/bowing.dart' show bowingFor;
import 'package:comet_beat/core/notation/guitar_score_fingering.dart'
    show guitarMarkings;
import 'package:comet_beat/core/notation/musicxml_credits.dart'
    show withoutMusicXmlCredits;
import 'package:comet_beat/core/notation/musicxml_import.dart'
    show pickupDuration;
import 'package:comet_beat/core/notation/playing_state.dart';
import 'package:comet_beat/core/notation/written_rhythm.dart';
import 'package:comet_beat/shared/midi_pitch.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter/foundation.dart' show listEquals;

part 'score_document_markings.dart';
part 'score_document_voices.dart';

/// One editable event in the flat stream: a note, a chord (several simultaneous
/// pitches), or a rest, with a stable [id] so it can be selected and edited.
class EditorElement {
  /// A single note.
  EditorElement.note(
    Pitch pitch,
    NoteDuration duration, {
    required String id,
    Set<Articulation> articulations = const {},
    bool tieToNext = false,
    DynamicLevel? dynamic,
    Ornament? ornament,
    List<Pitch> graceNotes = const [],
    GraceStyle graceStyle = GraceStyle.acciaccatura,
    List<int> fingerings = const [],
    List<int> fingeringPitchIndices = const [],
    Articulation? bowLock,
  }) : this.chord(
          [pitch],
          duration,
          id: id,
          articulations: articulations,
          tieToNext: tieToNext,
          dynamic: dynamic,
          ornament: ornament,
          graceNotes: graceNotes,
          graceStyle: graceStyle,
          fingerings: fingerings,
          fingeringPitchIndices: fingeringPitchIndices,
          bowLock: bowLock,
        );

  const EditorElement.chord(
    this.pitches,
    this.duration, {
    required this.id,
    this.articulations = const {},
    this.tieToNext = false,
    this.tiedPitches = const {},
    this.dynamic,
    this.ornament,
    this.graceNotes = const [],
    this.graceStyle = GraceStyle.acciaccatura,
    this.graceTiesToMain = const {},
    this.fingerings = const [],
    this.fingeringPitchIndices = const [],
    this.bowLock,
    this.showAccidental,
    this.arpeggio,
    this.tremolo,
    this.flutterTongue = false,
    this.notehead = NoteheadShape.normal,
    this.noteheadsByPitch = const {},
    this.velocity,
    this.stemsDown,
    this.hiddenRest = false,
  });

  const EditorElement.rest(
    NoteDuration duration, {
    required String id,
    bool hidden = false,
  }) : this.chord(const [], duration, id: id, hiddenRest: hidden);

  factory EditorElement._fromNote(
    NoteElement note,
    String id,
    DynamicLevel? level,
  ) =>
      EditorElement.chord(
        List.unmodifiable(note.pitches),
        note.duration,
        id: id,
        articulations: Set.unmodifiable(note.articulations),
        tieToNext: note.tieToNext,
        tiedPitches: Set.unmodifiable(note.tiedPitches),
        dynamic: level,
        ornament: note.ornament,
        graceNotes: List.unmodifiable(note.graceNotes),
        graceStyle: note.graceStyle,
        graceTiesToMain: Set.unmodifiable(note.graceTiesToMain),
        fingerings: List.unmodifiable(note.fingerings),
        fingeringPitchIndices: List.unmodifiable(note.fingeringPitchIndices),
        showAccidental: note.showAccidental,
        arpeggio: note.arpeggio,
        tremolo: note.tremolo,
        flutterTongue: note.flutterTongue,
        notehead: note.notehead,
        noteheadsByPitch: Map.unmodifiable(note.noteheadsByPitch),
        velocity: note.velocity,
        stemsDown: note.stemsDown,
      );

  final bool hiddenRest;
  final bool? showAccidental;
  final Arpeggio? arpeggio;
  final int? tremolo;
  final bool flutterTongue;
  final NoteheadShape notehead;
  final Map<int, NoteheadShape> noteheadsByPitch;
  final int? velocity;
  final bool? stemsDown;
  final Set<Pitch> tiedPitches;
  final Set<int> graceTiesToMain;

  bool get hasOutgoingTie => tieToNext || tiedPitches.isNotEmpty;

  /// The simultaneous pitches, low → high; empty for a rest.
  final List<Pitch> pitches;
  final NoteDuration duration;
  final String id;

  /// Keep the exact association between digits and written chord tones.
  /// An unindexed stack belongs to the event as a whole.
  final List<int> fingerings;
  final List<int> fingeringPitchIndices;

  List<int?> get fingersByPitch {
    final result = List<int?>.filled(pitches.length, null);
    for (final (i, digit) in fingerings.indexed) {
      final at = fingeringPitchIndices.isEmpty ? i : fingeringPitchIndices[i];
      if (at >= 0 && at < result.length) result[at] ??= digit;
    }
    return result;
  }

  /// An editor-only stroke choice travels with this note through history,
  /// reordering and part transfers. Only the articulation goes into the file.
  final Articulation? bowLock;

  /// Note-only ornaments (rests ignore these).
  final Set<Articulation> articulations;
  final bool tieToNext;

  /// A dynamic marking anchored on this element (null = none).
  final DynamicLevel? dynamic;

  /// A single ornament above the note — trill / mordent / turn (null = none;
  /// rests carry none).
  final Ornament? ornament;

  /// Grace notes played just before this note, drawn as small notes to its left
  /// (empty = none; rests carry none). A list of pitches — a run of graces is a
  /// mini-sequence, not a single value — with [graceStyle] choosing the look.
  final List<Pitch> graceNotes;

  /// Whether [graceNotes] read as acciaccatura (slashed, crushed) or
  /// appoggiatura (leaning). Irrelevant when [graceNotes] is empty.
  final GraceStyle graceStyle;

  bool get isRest => pitches.isEmpty;

  /// The lowest pitch (for single-note logic), or null for a rest.
  Pitch? get pitch => pitches.isEmpty ? null : pitches.first;

  bool get isChord => pitches.length > 1;

  /// This event as an immutable crisp_notation element.
  MusicElement toElement() => isRest
      ? RestElement(duration, id: id, hidden: hiddenRest)
      : NoteElement(
          pitches: pitches,
          duration: duration,
          id: id,
          articulations: articulations,
          fingerings: fingerings,
          fingeringPitchIndices: fingeringPitchIndices,
          tieToNext: tieToNext,
          ornament: ornament,
          graceNotes: graceNotes,
          graceStyle: graceStyle,
          graceTiesToMain: graceTiesToMain,
          tiedPitches: tiedPitches,
          showAccidental: showAccidental,
          arpeggio: arpeggio,
          tremolo: tremolo,
          flutterTongue: flutterTongue,
          notehead: notehead,
          noteheadsByPitch: noteheadsByPitch,
          velocity: velocity,
          stemsDown: stemsDown,
        );

  EditorElement _copyWith({
    String? id,
    Map<int, NoteheadShape>? noteheadsByPitch,
    Set<Pitch>? tiedPitches,
    List<Pitch>? pitches,
    NoteDuration? duration,
    Set<Articulation>? articulations,
    bool? tieToNext,
    DynamicLevel? dyn,
    bool clearDynamic = false,
    Ornament? orn,
    bool clearOrnament = false,
    List<Pitch>? graceNotes,
    GraceStyle? graceStyle,
    List<int>? fingerings,
    List<int>? fingeringPitchIndices,
    Articulation? bowLock,
    bool clearBowLock = false,
  }) =>
      EditorElement.chord(
        pitches ?? this.pitches,
        duration ?? this.duration,
        id: id ?? this.id,
        hiddenRest: hiddenRest,
        showAccidental: showAccidental,
        arpeggio: arpeggio,
        tremolo: tremolo,
        flutterTongue: flutterTongue,
        notehead: notehead,
        noteheadsByPitch: noteheadsByPitch ?? this.noteheadsByPitch,
        velocity: velocity,
        stemsDown: stemsDown,
        tiedPitches: tiedPitches ?? this.tiedPitches,
        graceTiesToMain: graceNotes == null ? graceTiesToMain : const {},
        articulations: articulations ?? this.articulations,
        tieToNext: tieToNext ?? this.tieToNext,
        dynamic: clearDynamic ? null : (dyn ?? dynamic),
        ornament: clearOrnament ? null : (orn ?? ornament),
        graceNotes: graceNotes ?? this.graceNotes,
        graceStyle: graceStyle ?? this.graceStyle,
        fingerings: fingerings ?? this.fingerings,
        fingeringPitchIndices:
            fingeringPitchIndices ?? this.fingeringPitchIndices,
        bowLock: clearBowLock ? null : bowLock ?? this.bowLock,
      );

  EditorElement withOrnament(Ornament? o) =>
      _copyWith(orn: o, clearOrnament: o == null);

  /// Attach [notes] as grace notes (empty clears them), with [style]
  /// (default acciaccatura). A no-op semantic on rests is enforced by the
  /// caller ([setGraceNotesOfSelected] skips rests).
  EditorElement withGraceNotes(
    List<Pitch> notes, {
    GraceStyle style = GraceStyle.acciaccatura,
  }) =>
      _copyWith(graceNotes: List.of(notes), graceStyle: style);

  /// Replace with a single pitch (collapses a chord).
  EditorElement withPitch(Pitch pitch) => withPitches([pitch]);

  /// Transpose ties by chord position along with the pitches they belong to.
  EditorElement withPitches(List<Pitch> next) => _copyWith(
        pitches: next,
        tiedPitches: tiedPitches.isEmpty
            ? const {}
            : {
                for (final (i, p) in pitches.indexed)
                  if (i < next.length && tiedPitches.contains(p)) next[i],
              },
      );

  EditorElement withDuration(NoteDuration duration) =>
      _copyWith(duration: duration);

  EditorElement withId(String newId) => _copyWith(id: newId);

  EditorElement withArticulations(Set<Articulation> a) =>
      _copyWith(articulations: a);

  EditorElement withTie(bool tie) =>
      _copyWith(tieToNext: tie, tiedPitches: const {});

  EditorElement withDynamic(DynamicLevel? d) =>
      _copyWith(dyn: d, clearDynamic: d == null);

  /// Add [p] to the chord (kept low → high, deduped by pitch).
  EditorElement addPitch(Pitch p) {
    if (pitches.any((e) => e.midiNumber == p.midiNumber)) return this;
    final next = [...pitches, p]
      ..sort((a, b) => a.midiNumber.compareTo(b.midiNumber));
    final inserted = next.indexOf(p);
    final indices = fingeringPitchIndices.isNotEmpty
        ? fingeringPitchIndices
        : [
            for (var i = 0; i < fingerings.length; i++)
              i < pitches.length ? i : 0,
          ];
    return _copyWith(
      pitches: next,
      noteheadsByPitch: {
        for (final entry in noteheadsByPitch.entries)
          (entry.key < inserted ? entry.key : entry.key + 1): entry.value,
      },
      fingeringPitchIndices: [
        for (final i in indices) i < inserted ? i : i + 1,
      ],
    );
  }

  /// Move so the lowest note lands on [target] — a single note re-pitches
  /// exactly; a chord transposes as a block.
  EditorElement moveTo(Pitch target) {
    if (pitches.length <= 1) return withPitch(target);
    final delta = target.midiNumber - pitches.first.midiNumber;
    return withPitches([
      for (final p in pitches) pitchFromMidi(p.midiNumber + delta),
    ]);
  }
}

/// An undo/redo snapshot of the document's mutable state.
class _Snapshot {
  const _Snapshot(
    this.elements,
    this.timeSignature,
    this.keySignature,
    this.clef,
    this.slurs,
    this.hairpins,
    this.lyrics,
    this.pickup,
    this.clefChanges,
    this.keyChanges,
    this.timeChanges,
    this.repeatStarts,
    this.repeatEnds,
    this.voltas,
    this.navigation,
    this.tuplets,
    this.tempo,
    this.tempoChanges,
    this.inlineClefs,
    this.elements2,
    this.preserved,
    this.activeVoice,
    this.annotations,
    this.chordSymbols,
    this.tabVoicings,
    this.tabBarres,
    this.credits,
    this.bowedSkills,
  );
  final Map<int, BowedSkill> bowedSkills;
  final List<LicensedWork> credits;
  final List<EditorElement> elements;

  /// Staff text anchored to an element (string numerals, pizz./arco …),
  /// captured for undo.
  final List<Annotation> annotations;

  /// Chord symbols anchored to an element, captured for undo.
  final List<ChordSymbol> chordSymbols;

  /// Tab facts anchored to an element — the per-pitch string choice and any
  /// barre — captured for undo.
  final Map<String, List<int>> tabVoicings;
  final Map<String, TabBarre> tabBarres;

  /// The voice-2 element stream and which voice was active, captured for undo.
  final List<EditorElement> elements2;
  final _PreservedVoices preserved;
  final int activeVoice;
  final TimeSignature timeSignature;
  final KeySignature keySignature;
  final Clef clef;

  /// The document-start tempo and mid-score tempo changes (id → mark).
  final Tempo? tempo;
  final Map<String, Tempo> tempoChanges;

  /// Mid-score clef / key / time changes (element id → value), captured for undo.
  final Map<String, Clef> clefChanges;
  final Map<String, KeySignature> keyChanges;
  final Map<String, TimeSignature> timeChanges;

  /// Mid-*bar* clef changes (element id → clef): the clef changes right before
  /// the anchored element, at its onset within its bar. Captured for undo.
  final Map<String, Clef> inlineClefs;

  /// Repeat-barline anchors (element ids), captured for undo.
  final Set<String> repeatStarts;
  final Set<String> repeatEnds;

  /// Volta numbers and navigation marks (element id → value), captured for undo.
  final Map<String, int> voltas;
  final Map<String, NavigationMark> navigation;

  /// Tuplet groups, captured for undo.
  final List<Tuplet> tuplets;

  /// Phrase slurs / hairpins (start→end note ids) and per-note lyric syllables
  /// (id → verse → syllable) — spans/attachments that live alongside the
  /// element stream, keyed by id.
  final List<Slur> slurs;
  final List<Hairpin> hairpins;
  final Map<String, Map<int, List<Lyric>>> lyrics;

  /// The anacrusis length (null = the piece starts on beat 1).
  final NoteDuration? pickup;
}

/// History supplied by the score that owns a part.
abstract interface class ScoreDocumentHistory {
  bool get canUndo;
  bool get canRedo;
  void recordEdit();
  void editTogether(void Function() edit);
  void undo();
  void redo();
}

enum ScoreTransferResult {
  moved,
  invalidSelection,
  differentTranspositions,
  destinationFull,
  linkedNotes,
  notationChange,
}

/// The editable Workshop document: an ordered element stream, the document-level
/// clef/time/key, a range selection, a clipboard, and undo/redo.
class ScoreDocument {
  static const maxVoiceElements = 256;

  ScoreDocument({
    this.timeSignature = TimeSignature.fourFour,
    this.keySignature = const KeySignature(0),
    this.clef = Clef.treble,
    this.metadata = const ScoreMetadata(),
    this.tempo,
  });

  /// Attached to this part so replacing music and undoing the replacement
  /// restore its source credits along with the notes.
  List<LicensedWork> _credits = const [];
  List<LicensedWork> get credits => _credits;

  // Two engraved voices share one bar grid. Voice 1 (`_v1`) is the primary
  // stream; voice 2 (`_v2`) is an optional second voice (crisp_notation engraves
  // voices 1 and 2 only). All the editing/selection commands
  // operate on the ACTIVE voice via the [_elements] getter; only the render and
  // persistence paths (buildScore / loadScore / capture / restore) address a
  // voice explicitly. Imported voices 3 and 4 stay in their written bars.
  final List<EditorElement> _v1 = [];
  final List<EditorElement> _v2 = [];
  _PreservedVoices _preserved = _PreservedVoices.empty;

  /// First written bar whose rhythm differs from the imported score while
  /// read-only voices are present. Compare on demand at export, not on taps.
  int? get firstVoiceTimingChange =>
      _preserved.rhythm?.firstChangedBar(buildScore());

  /// Last bar with an imported third or fourth voice, or zero if none.
  int get lastPreservedBar => _preserved.bars.length;

  Iterable<String> get _allIds sync* {
    for (final e in _v1) {
      yield e.id;
    }
    for (final e in _v2) {
      yield e.id;
    }
    yield* _preserved.ids;
  }

  /// The voice the editing commands target: 0 = voice 1, 1 = voice 2.
  int _activeVoice = 0;

  /// The active voice's backing list — what every edit/selection command reads
  /// and mutates. Render/persist code uses [_v1] / [_v2] directly instead.
  List<EditorElement> get _elements => _activeVoice == 0 ? _v1 : _v2;
  TimeSignature timeSignature;
  KeySignature keySignature;

  /// The staff clef — chosen by the user; no automatic mid-score flipping.
  Clef clef;

  /// The initial (document-start) tempo, or null if unspecified. A document-
  /// level default like [clef] / [keySignature]; mid-score tempo changes live in
  /// [_tempoChanges]. Feeds crisp_notation's `Score.tempo` → `TempoMap`, so it
  /// is the anchor real variable-tempo playback reads.
  Tempo? tempo;

  /// Bibliographic metadata carried through notation exports.
  ScoreMetadata metadata;

  /// Update bibliographic metadata and invalidate the rendered score cache.
  void setMetadata(ScoreMetadata value) {
    if (value == metadata) return;
    history?.recordEdit();
    metadata = value;
    _invalidate();
  }

  /// How an over-long note is handled when it doesn't fit the current bar.
  /// [RhythmPolicy.spill] (the default, kid-sandbox behaviour) short-fills the
  /// bar and starts the note fresh in the next; [RhythmPolicy.split] (Studio)
  /// notates it correctly as tied notes across the barline. A view/authoring
  /// mode, not content — set it directly; it just invalidates the render cache.
  RhythmPolicy _rhythmPolicy = RhythmPolicy.spill;
  RhythmPolicy get rhythmPolicy => _rhythmPolicy;
  set rhythmPolicy(RhythmPolicy value) {
    if (value == _rhythmPolicy) return;
    _rhythmPolicy = value;
    _invalidate();
  }

  // Selection: a SET of element ids (so it can be discontiguous — a marquee
  // over two clusters selects exactly those, not the span between), plus the
  // focus id (the "active" element for single-note controls and the insertion
  // caret). Contiguous-only operations (block move, extend) derive indices from
  // the set on demand; stale ids (from a deleted element) are filtered out by
  // the index helpers, so the set never needs eager pruning.
  final Set<String> _selectedIds = {};
  String? _focusId;
  var _nextId = 0;

  final List<EditorElement> _clipboard = [];
  final _clipboardLyrics = <String, Map<int, List<Lyric>>>{};
  List<LicensedWork> _clipboardCredits = const [];
  final List<_Snapshot> _undo = [];
  final List<_Snapshot> _redo = [];

  // Phrase slurs / hairpins (start→end note ids) and per-note verse-1 lyric
  // syllables. All attach to element ids, so structural edits prune danglers.
  final List<Slur> _slurs = [];
  final List<Hairpin> _hairpins = [];

  // Several syllables can share a note and verse (elision). Replace lists
  // on edit so undo snapshots and pasted copies can safely share them.
  final Map<String, Map<int, List<Lyric>>> _lyrics = {};

  // Multiple independent marks (expression text, playing state and string
  // numbers) may share an onset. Preserve their order and formatting.
  final List<Annotation> _annotations = [];
  Map<int, BowedSkill> _bowedSkills = const {};

  // Chord symbols anchored to an element: element id → symbol.
  //
  // ⚠ Same silent data loss the annotations note above describes, found the
  // same way. `Score.chordSymbols` is what every reader fills in from a lead
  // sheet's `<harmony>` / `\chordmode` / `<Harmony>`, and the layout engine
  // engraves it — but this document neither read nor wrote it, so importing a
  // chart-bearing score into the Workshop dropped its harmony on the floor and
  // exporting could never put it back.
  final List<ChordSymbol> _chordSymbols = [];

  // TAB facts that belong to a note but are not properties of it: the string
  // each pitch is played on, and a barre held for the chord.
  //
  // ⚠ The Score Editor imports .gp/.gpx, and without these a Guitar Pro file
  // opened here lost BOTH — silently — and the editor's own .gp export could
  // not put them back. The string choice is a human's fretting decision that an
  // arranger cannot reproduce; the barre is a left-hand instruction the
  // fingering digits cannot state. Same shape as the annotations loss above.
  final Map<String, List<int>> _tabVoicings = {};
  final Map<String, TabBarre> _tabBarres = {};

  // Mid-score clef / key changes, anchored to an element id: the change takes
  // effect at the start of the bar that element lands in. Anchoring to the id
  // (not a bar index) is the whole point — bars are reflowed on every edit, so a
  // bar index would drift, but the id moves with its note. This is the
  // element-id-anchor mechanism the measure-spine work needs; it does NOT
  // require bars to be a first-class store (see docs/WORKSHOP_PARITY.md,
  // Cause 1). Neither affects bar capacity, so they're a pure post-reflow stamp;
  // time changes (which do affect capacity) will need a reflow tweak too.
  final Map<String, Clef> _clefChanges = {};
  final Map<String, KeySignature> _keyChanges = {};

  // Mid-*bar* clef changes, anchored to an element id: unlike [_clefChanges]
  // (which draws the new clef at the *start* of the anchor's bar) this draws it
  // right *before* the anchored element, at that element's onset within its bar
  // — emitted as a [Measure.inlineClefs] entry whose [InlineClefChange.onset] is
  // the summed duration of the earlier elements in the same reflowed bar. Still a
  // pure post-reflow stamp; onset is computed from the reflow output, so it rides
  // re-barring like every other id-anchor.
  final Map<String, Clef> _inlineClefs = {};

  // Mid-score tempo (metronome) changes, same element-id anchor as clef/key: the
  // change takes effect at the start of the bar its anchor note reflows into.
  // A pure post-reflow stamp — tempo does not affect bar capacity — with the
  // running value seeded from the document-level [tempo].
  final Map<String, Tempo> _tempoChanges = {};

  // Mid-score time-signature changes, same element-id anchor — but unlike
  // clef/key these change bar *capacity*, so they're applied inside [reflow]
  // (which re-bars from the anchor), not as a post-reflow stamp.
  final Map<String, TimeSignature> _timeChanges = {};

  // Repeat barlines, anchored to an element id (same rationale): the bar
  // containing the element starts / ends a repeat. Booleans per bar, so a set
  // of anchored ids rather than a value map.
  final Set<String> _repeatStarts = {};
  final Set<String> _repeatEnds = {};

  // Volta (ending) numbers and navigation marks (D.C./D.S./coda/segno/fine),
  // both bar-anchored to an element id and both pure post-reflow stamps.
  final Map<String, int> _voltas = {};
  final Map<String, NavigationMark> _navigation = {};

  // Tuplets: groups of consecutive elements played [actual] in the time of
  // [normal] (a triplet is 3:2). Not a single-id anchor and not a pure stamp:
  // members keep their written duration but *sound* scaled, so [reflow] must
  // pack them at their scaled duration (else the bar mis-fills), and buildScore
  // emits a [TupletSpan] over their index range within the bar they land in.
  final List<Tuplet> _tuplets = [];

  /// The anacrusis: when set, the first bar holds only this much music before
  /// the downbeat (the piece "starts before beat 1"). Null = no pickup.
  NoteDuration? pickup;

  // Memoized renders — invalidated only when the music changes, so hover/select
  // rebuilds don't force crisp_notation to re-lay-out every frame.
  Score? _scoreCache;
  GrandStaff? _grandCache;
  final _continuations = <String, String>{};

  void _recordContinuation(String fragment, String source) {
    _continuations[fragment] = source;
  }

  /// Resolve only fragments generated by the current layout. Explicitly
  /// tied notes remain independent editable elements.
  String sourceId(String renderedId) {
    if (_rhythmPolicy == RhythmPolicy.spill) return renderedId;
    buildScore();
    return _continuations[renderedId] ?? renderedId;
  }

  void _invalidate() {
    _scoreCache = null;
    _continuations.clear();
    _grandCache = null;
  }

  // ---- reads -------------------------------------------------------------

  List<EditorElement> get elements => List.unmodifiable(_elements);
  int get length => _elements.length;

  /// Save and Clear include imported voices even when both editable lines
  /// have been deleted.
  bool get isEmpty => _v1.isEmpty && _v2.isEmpty && _preserved.bars.isEmpty;

  /// The voice the editing commands currently target (0 = voice 1, 1 = voice 2).
  int get activeVoice => _activeVoice;

  /// Whether the document has any voice-2 content (drives showing the voice UI).
  bool get hasVoice2 => _v2.isNotEmpty;

  /// Which voice owns [renderedId] — 0 (voice 1), 1 (voice 2), or null if neither. Lets
  /// the editor follow a cross-voice tap to the tapped note's voice.
  int? voiceOfId(String renderedId) {
    final id = sourceId(renderedId);
    if (_v1.any((e) => e.id == id)) return 0;
    if (_v2.any((e) => e.id == id)) return 1;
    return null;
  }

  /// Switch the voice that entry/selection commands target. Clears the selection
  /// (ids are per-voice) and is a no-op for an out-of-range or unchanged value.
  /// Not itself undoable — it changes the edit target, not the document.
  void setActiveVoice(int voice) {
    if (voice < 0 || voice > 1 || voice == _activeVoice) return;
    _activeVoice = voice;
    clearSelection();
  }

  /// The document indices of the currently-selected elements, ascending, with
  /// any stale ids (from deleted elements) dropped. The single source of truth
  /// the range/note helpers below are derived from.
  List<int> get _selectedIndices {
    if (_selectedIds.isEmpty) return const [];
    final r = <int>[];
    for (var i = 0; i < _elements.length; i++) {
      if (_selectedIds.contains(_elements[i].id)) r.add(i);
    }
    return r;
  }

  bool get hasSelection => _selectedIndices.isNotEmpty;

  /// The selection as POSITIONS, and a way to restore it from them.
  ///
  /// ⚠ Needed because [loadScore] rebuilds the document and re-issues element
  /// ids, so a selection remembered by id does not survive a reload — it comes
  /// back empty and silently. Positions do survive, as long as the reload keeps
  /// the same elements in the same order (a re-marking pass, not an edit).
  List<int> get selectedIndices => _selectedIndices;

  void selectByIndices(Iterable<int> indices) {
    final ids = <String>[
      for (final i in indices)
        if (i >= 0 && i < _elements.length) _elements[i].id,
    ];
    if (ids.isNotEmpty) selectByIds(ids);
  }

  bool get hasRange => _selectedIndices.length > 1;

  /// Lowest / highest selected index (the range the selection spans). For
  /// contiguous-only operations; guard with [hasSelection] first.
  int get _lo => _selectedIndices.first;
  int get _hi => _selectedIndices.last;

  /// Whether the selection is a single unbroken run (no gaps).
  bool get _isContiguous {
    final idx = _selectedIndices;
    return idx.isNotEmpty && idx.last - idx.first == idx.length - 1;
  }

  /// The focus element's id (used for single-note controls + status), or the
  /// last selected id if the focus was deleted.
  String? get selectedId {
    if (_focusId != null && _indexOf(_focusId!) >= 0) return _focusId;
    final idx = _selectedIndices;
    return idx.isEmpty ? null : _elements[idx.last].id;
  }

  /// One id per selected editor element, for edits and clipboard commands.
  Set<String> get selectedIds =>
      {for (final i in _selectedIndices) _elements[i].id};

  /// All written pieces of the selection, for highlighting and practice loops.
  Set<String> get selectedScoreIds {
    final ids = selectedIds;
    if (ids.isEmpty || _rhythmPolicy == RhythmPolicy.spill) return ids;
    buildScore();
    for (final entry in _continuations.entries) {
      if (ids.contains(entry.value)) ids.add(entry.key);
    }
    return ids;
  }

  /// The focus element (or null).
  EditorElement? get selected {
    final id = selectedId;
    if (id == null) return null;
    final i = _indexOf(id);
    return i < 0 ? null : _elements[i];
  }

  List<EditorElement> get selectedElements =>
      [for (final i in _selectedIndices) _elements[i]];

  bool get canUndo => history?.canUndo ?? _undo.isNotEmpty;
  bool get canRedo => history?.canRedo ?? _redo.isNotEmpty;
  bool get canPaste => _clipboard.isNotEmpty;

  /// The phrase slurs currently on the score.
  List<Slur> get slurs => List.unmodifiable(_slurs);

  /// The lyric syllable under element [id] for [verse] (null = none).
  String? lyricOf(String id, {int verse = 1}) =>
      _lyrics[id]?[verse]?.map((l) => l.text).join('‿');

  /// The highest verse number carrying any lyric (0 = none). Lets the UI offer
  /// the next empty verse.
  int get maxVerse {
    var max = 0;
    for (final byVerse in _lyrics.values) {
      for (final v in byVerse.keys) {
        if (v > max) max = v;
      }
    }
    return max;
  }

  /// A slur/hairpin needs at least two selected notes to span.
  bool get canSlur => _selectedNoteIndices.length >= 2;
  bool get canHairpin => canSlur;

  /// Whether the selected range's endpoints already carry a slur (so the UI can
  /// show the toggle as active).
  bool get isSlurred {
    final notes = _selectedNoteIndices;
    if (notes.length < 2) return false;
    return _slurs.any(
      (s) =>
          s.startId == _elements[notes.first].id &&
          s.endId == _elements[notes.last].id,
    );
  }

  /// The crescendo/diminuendo wedges currently on the score.
  List<Hairpin> get hairpins => List.unmodifiable(_hairpins);

  /// The hairpin type on the selected range's endpoints (null = none).
  HairpinType? get hairpinType {
    final notes = _selectedNoteIndices;
    if (notes.length < 2) return null;
    final start = _elements[notes.first].id, end = _elements[notes.last].id;
    for (final h in _hairpins) {
      if (h.startId == start && h.endId == end) return h.type;
    }
    return null;
  }

  String _newId() => 'w${_nextId++}';

  // ---- history -----------------------------------------------------------

  /// The owning score's history. A standalone part keeps its own history.
  ScoreDocumentHistory? history;

  /// Capture content and selection for an undo step in the owning score.
  void Function() captureRestore() {
    final snapshot = _capture();
    final selection = Set.of(_selectedIds);
    final focus = _focusId;
    final scoreMetadata = metadata;
    return () {
      metadata = scoreMetadata;
      _restore(snapshot);
      _selectedIds
        ..clear()
        ..addAll(selection);
      _focusId = focus;
    };
  }

  _Snapshot _capture() => _Snapshot(
        List.of(_v1),
        timeSignature,
        keySignature,
        clef,
        List.of(_slurs),
        List.of(_hairpins),
        {for (final e in _lyrics.entries) e.key: Map.of(e.value)},
        pickup,
        Map.of(_clefChanges),
        Map.of(_keyChanges),
        Map.of(_timeChanges),
        Set.of(_repeatStarts),
        Set.of(_repeatEnds),
        Map.of(_voltas),
        Map.of(_navigation),
        [for (final t in _tuplets) t.copy()],
        tempo,
        Map.of(_tempoChanges),
        Map.of(_inlineClefs),
        List.of(_v2),
        _preserved,
        _activeVoice,
        List.of(_annotations),
        List.of(_chordSymbols),
        {for (final e in _tabVoicings.entries) e.key: List.of(e.value)},
        Map.of(_tabBarres),
        _credits,
        _bowedSkills,
      );

  void _snapshot() {
    final owner = history;
    if (owner == null) {
      _undo.add(_capture());
      _redo.clear();
    } else {
      owner.recordEdit();
    }
    _invalidate();
  }

  void _restore(_Snapshot s) {
    _credits = s.credits;
    _bowedSkills = s.bowedSkills;
    _v1
      ..clear()
      ..addAll(s.elements);
    _v2
      ..clear()
      ..addAll(s.elements2);
    _preserved = s.preserved;
    _activeVoice = s.activeVoice;
    timeSignature = s.timeSignature;
    keySignature = s.keySignature;
    clef = s.clef;
    _slurs
      ..clear()
      ..addAll(s.slurs);
    _hairpins
      ..clear()
      ..addAll(s.hairpins);
    _lyrics.clear();
    for (final e in s.lyrics.entries) {
      _lyrics[e.key] = Map.of(e.value);
    }
    _annotations
      ..clear()
      ..addAll(s.annotations);
    _chordSymbols
      ..clear()
      ..addAll(s.chordSymbols);
    _tabVoicings.clear();
    for (final e in s.tabVoicings.entries) {
      _tabVoicings[e.key] = List.of(e.value);
    }
    _tabBarres
      ..clear()
      ..addAll(s.tabBarres);
    pickup = s.pickup;
    _clefChanges
      ..clear()
      ..addAll(s.clefChanges);
    _keyChanges
      ..clear()
      ..addAll(s.keyChanges);
    _timeChanges
      ..clear()
      ..addAll(s.timeChanges);
    _repeatStarts
      ..clear()
      ..addAll(s.repeatStarts);
    _repeatEnds
      ..clear()
      ..addAll(s.repeatEnds);
    _voltas
      ..clear()
      ..addAll(s.voltas);
    _navigation
      ..clear()
      ..addAll(s.navigation);
    _tuplets
      ..clear()
      ..addAll(s.tuplets);
    tempo = s.tempo;
    _tempoChanges
      ..clear()
      ..addAll(s.tempoChanges);
    _inlineClefs
      ..clear()
      ..addAll(s.inlineClefs);
    _invalidate();
    // Drop selected ids that the restored document no longer contains.
    _selectedIds.removeWhere((id) => _indexOf(id) < 0);
    if (_focusId != null && _indexOf(_focusId!) < 0) _focusId = null;
  }

  void undo() {
    final owner = history;
    if (owner != null) {
      owner.undo();
      return;
    }
    if (_undo.isEmpty) return;
    _redo.add(_capture());
    _restore(_undo.removeLast());
  }

  void redo() {
    final owner = history;
    if (owner != null) {
      owner.redo();
      return;
    }
    if (_redo.isEmpty) return;
    _undo.add(_capture());
    _restore(_redo.removeLast());
  }

  // ---- selection (navigation only — not undoable) ------------------------

  void selectIndex(int i) {
    if (_elements.isEmpty) return;
    _selectSingle(i.clamp(0, _elements.length - 1));
  }

  int _indexOf(String id) => _elements.indexWhere((e) => e.id == id);

  /// Replace the selection with a single element at index [i] (its focus).
  void _selectSingle(int i) {
    final id = _elements[i].id;
    _selectedIds
      ..clear()
      ..add(id);
    _focusId = id;
  }

  /// Tapping an element: collapse to a single selection of [renderedId]; tapping the
  /// sole selected element clears it. (Discontiguous multi-select comes from the
  /// marquee — [selectByIds] — not from plain taps.)
  void toggleSelected(String renderedId) {
    final id = sourceId(renderedId);
    final i = _indexOf(id);
    if (i < 0) return;
    if (!hasRange && _focusId == id) {
      clearSelection();
    } else {
      _selectSingle(i);
    }
  }

  /// Add [renderedId] to the selection (or remove it if already selected) — the
  /// discontiguous multi-select primitive (e.g. a modifier-tap). No-op for an
  /// unknown id.
  void toggleInSelection(String renderedId) {
    final id = sourceId(renderedId);
    if (_indexOf(id) < 0) return;
    if (!_selectedIds.add(id)) {
      _selectedIds.remove(id);
      if (_focusId == id) _focusId = selectedId;
    } else {
      _focusId = id;
    }
  }

  void clearSelection() {
    _selectedIds.clear();
    _focusId = null;
  }

  /// Select **exactly** the ids in [ids] that exist (a marquee result) — a
  /// discontiguous set, no longer widened to the span between them. Clears the
  /// selection if none are found. Selection only — not undoable.
  void selectByIds(Iterable<String> ids) {
    final present = [
      for (final id in ids.map(sourceId))
        if (_indexOf(id) >= 0) id,
    ];
    if (present.isEmpty) {
      clearSelection();
      return;
    }
    _selectedIds
      ..clear()
      ..addAll(present);
    _focusId = present.last;
  }

  /// Collapse to a single selection and step it forward/back.
  void selectNext() {
    if (_elements.isEmpty) return;
    final focus = _focusId == null ? -1 : _indexOf(_focusId!);
    selectIndex(hasSelection ? focus + 1 : 0);
  }

  void selectPrev() {
    if (_elements.isEmpty) return;
    final focus = _focusId == null ? _elements.length : _indexOf(_focusId!);
    selectIndex(hasSelection ? focus - 1 : _elements.length - 1);
  }

  /// Select the next note (after the focus, wrapping around) whose pitch is on
  /// [step] — jump-to-pitch keyboard navigation for Select mode. Ignores rests
  /// and any accidental (a "C" jumps to C, C♯ or C♭). No-op if no such note.
  void selectNextOfStep(Step step) {
    if (_elements.isEmpty) return;
    final start = _focusId == null ? -1 : _indexOf(_focusId!);
    for (var k = 1; k <= _elements.length; k++) {
      final i = (start + k) % _elements.length;
      final e = _elements[i];
      if (!e.isRest && e.pitch!.step == step) {
        selectIndex(i);
        return;
      }
    }
  }

  /// Grow the selected run outward by one element (the contiguous-extend the
  /// toolbar arrows drive). No shrink — the set model has no single focus end.
  void extendRight() {
    if (!hasSelection || _hi + 1 >= _elements.length) return;
    final id = _elements[_hi + 1].id;
    _selectedIds.add(id);
    _focusId = id;
  }

  void extendLeft() {
    if (!hasSelection || _lo == 0) return;
    final id = _elements[_lo - 1].id;
    _selectedIds.add(id);
    _focusId = id;
  }

  // ---- insertion ---------------------------------------------------------

  /// Insert position: just after the selection, or at the end.
  int _caretIndex() => hasSelection ? _hi + 1 : _elements.length;

  /// The id the insertion caret sits *before* (the element that would follow a
  /// newly placed note), or null when the caret is at the very end of the
  /// stream. Drives the visible editor caret.
  String? get caretBeforeId {
    final at = _caretIndex();
    return at < _elements.length ? _elements[at].id : null;
  }

  /// Insert a note at the caret and select it. Returns the new element's id.
  String insertNote(Pitch pitch, NoteDuration duration) {
    _snapshot();
    final id = _newId();
    final at = _caretIndex();
    _elements.insert(at, EditorElement.note(pitch, duration, id: id));
    selectIndex(at);
    return id;
  }

  /// Insert a rest at the caret and select it. Returns the new element's id.
  String insertRest(NoteDuration duration) {
    _snapshot();
    final id = _newId();
    final at = _caretIndex();
    _elements.insert(at, EditorElement.rest(duration, id: id));
    selectIndex(at);
    return id;
  }

  /// Bulk-insert a run of [notes] at the caret as ONE undoable action — each a
  /// `(pitch, duration)` pair whose null pitch means a rest. Used by the shared-
  /// tune load (MelodyBridge), where dropping a whole riff should be a single
  /// undo, not one per note. Selects the last element inserted.
  void insertMelody(
    List<(Pitch?, NoteDuration)> notes, {
    List<LicensedWork> credits = const [],
  }) {
    if (notes.isEmpty) return;
    _snapshot();
    if (credits.isNotEmpty) {
      _credits = List.unmodifiable({..._credits, ...credits});
    }
    var at = _caretIndex();
    for (final (pitch, duration) in notes) {
      final id = _newId();
      _elements.insert(
        at,
        pitch == null
            ? EditorElement.rest(duration, id: id)
            : EditorElement.note(pitch, duration, id: id),
      );
      at++;
    }
    selectIndex(at - 1);
  }

  // ---- edits over the selection range ------------------------------------

  /// Nudge every selected note up/down by [semitones] (rests skipped, notes
  /// clamped to A0..C8 individually). Undoable.
  void transposeSelected(int semitones) {
    if (!hasSelection) return;
    _snapshot();
    for (final i in _selectedIndices) {
      final e = _elements[i];
      if (e.isRest) continue;
      _elements[i] = e.withPitches([
        for (final p in e.pitches)
          (p.midiNumber + semitones >= 21 && p.midiNumber + semitones <= 108)
              ? pitchFromMidi(p.midiNumber + semitones)
              : p,
      ]);
    }
  }

  /// The document index of the focus element, or null (deleted / no selection).
  int? get _focusIndex {
    final id = selectedId;
    if (id == null) return null;
    final i = _indexOf(id);
    return i < 0 ? null : i;
  }

  /// Add [pitch] to the focus element, turning a note into a chord. Undoable.
  void addPitchToSelected(Pitch pitch) {
    final f = _focusIndex;
    if (f == null || _elements[f].isRest) return;
    _snapshot();
    _elements[f] = _elements[f].addPitch(pitch);
  }

  /// Set the accidental of every selected note (rests skipped). Undoable.
  void setAccidentalOfSelected(int alter) {
    if (!hasSelection) return;
    _snapshot();
    for (final i in _selectedIndices) {
      final e = _elements[i];
      if (e.isRest) continue;
      _elements[i] = e.withPitches([
        for (final p in e.pitches)
          Pitch(p.step, alter: alter, octave: p.octave),
      ]);
    }
  }

  /// Set the duration of every selected element. Undoable.
  void setDurationOfSelected(NoteDuration duration) {
    if (!hasSelection) return;
    _snapshot();
    for (final i in _selectedIndices) {
      _elements[i] = _elements[i].withDuration(duration);
    }
  }

  List<int> get _selectedNoteIndices => [
        for (final i in _selectedIndices)
          if (!_elements[i].isRest) i,
      ];

  /// Toggle an articulation across the selected notes: if every selected note
  /// already has it, remove it from all; otherwise add it to all. Undoable.
  void toggleArticulationOfSelected(Articulation a) {
    final notes = _selectedNoteIndices;
    if (notes.isEmpty) return;
    final allHave = notes.every((i) => _elements[i].articulations.contains(a));
    _snapshot();
    for (final i in notes) {
      final set = {..._elements[i].articulations};
      allHave ? set.remove(a) : set.add(a);
      _elements[i] = _elements[i].withArticulations(set);
    }
  }

  /// Set (or clear, with null) the dynamic marking on the first selected note.
  void setDynamicOfSelected(DynamicLevel? level) {
    final notes = _selectedNoteIndices;
    if (notes.isEmpty) return;
    _snapshot();
    _elements[notes.first] = _elements[notes.first].withDynamic(level);
  }

  /// Set (or clear, with null) the ornament on every selected note. Undoable.
  void setOrnamentOfSelected(Ornament? ornament) {
    final notes = _selectedNoteIndices;
    if (notes.isEmpty) return;
    _snapshot();
    for (final i in notes) {
      _elements[i] = _elements[i].withOrnament(ornament);
    }
  }

  /// Attach [notes] as grace notes (an empty list clears them) with [style] on
  /// every selected note. Grace notes have zero bar duration, so this never
  /// changes packing. Rests are skipped. Undoable.
  void setGraceNotesOfSelected(
    List<Pitch> notes, {
    GraceStyle style = GraceStyle.acciaccatura,
  }) {
    final indices = _selectedNoteIndices;
    if (indices.isEmpty) return;
    _snapshot();
    for (final i in indices) {
      _elements[i] = _elements[i].withGraceNotes(notes, style: style);
    }
  }

  /// Tie every selected note to the next (or untie, if all are already tied).
  void toggleTieOfSelected() {
    final notes = _selectedNoteIndices;
    if (notes.isEmpty) return;
    final allTied = notes.every((i) => _elements[i].hasOutgoingTie);
    _snapshot();
    for (final i in notes) {
      _elements[i] = _elements[i].withTie(!allTied);
    }
  }

  /// Toggle a phrase slur over the selected range: draws an arc from the first
  /// selected note to the last (needs ≥2 notes). If that exact slur already
  /// exists, it is removed. Undoable.
  void slurSelected() {
    final notes = _selectedNoteIndices;
    if (notes.length < 2) return;
    final slur = Slur(_elements[notes.first].id, _elements[notes.last].id);
    _snapshot();
    if (isSlurred) {
      _slurs.removeWhere(
        (s) => s.startId == slur.startId && s.endId == slur.endId,
      );
    } else {
      _slurs.add(slur);
    }
  }

  /// Toggle a crescendo/diminuendo wedge over the selected range (needs ≥2
  /// notes). Applying the same type again removes it; a different type replaces
  /// it. Undoable.
  void hairpinSelected(HairpinType type) {
    final notes = _selectedNoteIndices;
    if (notes.length < 2) return;
    final start = _elements[notes.first].id, end = _elements[notes.last].id;
    _snapshot();
    final existing =
        _hairpins.where((h) => h.startId == start && h.endId == end).toList();
    final wasSameType = existing.any((h) => h.type == type);
    _hairpins.removeWhere((h) => h.startId == start && h.endId == end);
    if (!wasSameType) _hairpins.add(Hairpin(start, end, type));
  }

  /// Set (or clear, with empty/null) the lyric syllable under note [id] for
  /// [verse]. No-op on a rest or when unchanged (so it doesn't clutter undo).
  /// Undoable.
  void setLyricFor(String id, String? text, {int verse = 1}) {
    final i = _indexOf(id);
    if (i < 0 || _elements[i].isRest) return;
    final t = (text ?? '').trim();
    if ((lyricOf(id, verse: verse) ?? '') == t) return;
    _snapshot();
    if (t.isEmpty) {
      _lyrics[id]?.remove(verse);
      if (_lyrics[id]?.isEmpty ?? false) _lyrics.remove(id);
    } else {
      final previous = _lyrics[id]?[verse]?.last;
      final syllables = t.split('‿');
      (_lyrics[id] ??= {})[verse] = [
        for (final (index, syllable) in syllables.indexed)
          Lyric(
            id,
            syllable,
            verse: verse,
            elidesToNext: index < syllables.length - 1,
            hyphenToNext: index == syllables.length - 1 &&
                (previous?.hyphenToNext ?? false),
            extender:
                index == syllables.length - 1 && (previous?.extender ?? false),
          ),
      ];
    }
  }

  /// Drop any slur/lyric that references an id no longer in the stream (called
  /// after structural edits so spans never dangle).
  void _pruneOrnaments() {
    final ids = _allIds.toSet();
    _slurs.removeWhere(
      (s) => !ids.contains(s.startId) || !ids.contains(s.endId),
    );
    _hairpins.removeWhere(
      (h) => !ids.contains(h.startId) || !ids.contains(h.endId),
    );
    _lyrics.removeWhere((id, _) => !ids.contains(id));
    _annotations.removeWhere((a) => !ids.contains(a.elementId));
    _chordSymbols.removeWhere((c) => !ids.contains(c.elementId));
    _tabVoicings.removeWhere((id, _) => !ids.contains(id));
    _tabBarres.removeWhere((id, _) => !ids.contains(id));
  }

  /// Set the anacrusis length (null clears it). The first bar then holds only
  /// this much music before the downbeat. Undoable.
  void setPickup(NoteDuration? value) {
    if (value == pickup) return;
    _snapshot();
    pickup = value;
  }

  /// Move the focus element so its lowest note lands on [pitch] (a chord moves
  /// as a block). No-op on a rest. Undoable.
  void repitchSelected(Pitch pitch) {
    final f = _focusIndex;
    if (f == null || _elements[f].isRest) return;
    _snapshot();
    _elements[f] = _elements[f].moveTo(pitch);
  }

  /// The measure (bar) index the element [id] currently lays out in, or -1.
  int measureIndexOf(String id) {
    final measures = buildScore().measures;
    for (var m = 0; m < measures.length; m++) {
      for (final voice in measures[m].voices) {
        if (voice.any((e) => e.id == id)) return m;
      }
    }
    return -1;
  }

  /// Horizontal drag-reorder: move element [id] so it lands at the start of bar
  /// [measureIndex] (clamped). Element order is preserved elsewhere, so this is
  /// a coarse (bar-level) reorder — dragging a note into another bar. Returns
  /// true if it moved. Undoable.
  bool moveByIdToMeasure(String id, int measureIndex) {
    final from = _indexOf(sourceId(id));
    if (from < 0) return false;
    final measures = buildScore().measures;
    var target = 0;
    for (var m = 0; m < measureIndex && m < measures.length; m++) {
      // A continuation takes up time but has no insertion slot of its own.
      for (final e in measures[m].voiceAt(activeVoice)) {
        if (e.id != null && !_continuations.containsKey(e.id)) target++;
      }
    }
    target = target.clamp(0, _elements.length);
    // No-op if it would land in the same slot.
    if (target == from || target == from + 1) return false;
    _snapshot();
    final el = _elements.removeAt(from);
    final insertAt =
        (target > from ? target - 1 : target).clamp(0, _elements.length);
    _elements.insert(insertAt, el);
    selectIndex(insertAt.clamp(0, _elements.length - 1));
    return true;
  }

  /// Fine drag-reorder: move element [id] to [index] in the flat stream (the
  /// index is in the post-removal list — i.e. "how many elements end up before
  /// it"). No-op if it wouldn't move. Undoable.
  bool moveByIdToIndex(String id, int index) {
    final from = _indexOf(sourceId(id));
    if (from < 0) return false;
    final target = index.clamp(0, _elements.length - 1);
    if (target == from) return false;
    _snapshot();
    final el = _elements.removeAt(from);
    final insertAt = index.clamp(0, _elements.length);
    _elements.insert(insertAt, el);
    selectIndex(insertAt.clamp(0, _elements.length - 1));
    return true;
  }

  /// Re-pitch the note [id] to the staff position of a dragged [target]
  /// (keeps its accidental). Used by drag-to-move. Returns the new pitch, or
  /// null if nothing changed. Undoable.
  Pitch? moveById(String id, StaffTarget target, {Clef? clef}) {
    final i = _indexOf(sourceId(id));
    if (i < 0 || _elements[i].isRest) return null;
    final current = _elements[i].pitch!;
    final moved =
        target.pitchFor(clef ?? this.clef, preferredAlter: current.alter);
    if (moved.midiNumber == current.midiNumber) return null;
    _snapshot();
    _elements[i] = _elements[i].moveTo(moved);
    return moved;
  }

  void deleteSelected() {
    if (!hasSelection) return;
    _snapshot();
    final lo = _lo;
    // Delete every selected element (the set may be discontiguous), not a range.
    final doomed = Set.of(selectedIds);
    _elements.removeWhere((e) => doomed.contains(e.id));
    if (isEmpty) _credits = const [];
    _pruneOrnaments();
    clearSelection();
    if (_elements.isNotEmpty) {
      selectIndex(lo.clamp(0, _elements.length - 1));
    }
  }

  /// Move the selected block one slot left / right in the score. Only a
  /// contiguous selection can move as a block; a discontiguous one is a no-op.
  void moveSelectionLeft() {
    if (!hasSelection || !_isContiguous || _lo == 0) return;
    _snapshot();
    final e = _elements.removeAt(_lo - 1);
    _elements.insert(_hi, e);
  }

  void moveSelectionRight() {
    if (!hasSelection || !_isContiguous || _hi == _elements.length - 1) return;
    _snapshot();
    final e = _elements.removeAt(_hi + 1);
    _elements.insert(_lo, e);
  }

  /// Move a contiguous run between two parts in the same score history.
  ///
  /// The score groups both edits into one undo step. Validate before taking
  /// that snapshot so a rejected move leaves the score and redo stack intact.
  ScoreTransferResult transferSelectionTo(ScoreDocument target, int voice) {
    final owner = history;
    if (identical(this, target) ||
        owner == null ||
        !identical(owner, target.history) ||
        voice < 0 ||
        voice > 1 ||
        !hasSelection ||
        !_isContiguous) {
      return ScoreTransferResult.invalidSelection;
    }

    final first = _lo;
    final last = _hi;
    final run = _elements.sublist(first, last + 1);
    final ids = run.map((element) => element.id).toSet();
    final targetVoice = voice == 0 ? target._v1 : target._v2;
    final at =
        target.activeVoice == voice ? target._caretIndex() : targetVoice.length;
    if (targetVoice.length + run.length > maxVoiceElements) {
      return ScoreTransferResult.destinationFull;
    }
    if (ids.any(_carriesStructuralMark)) {
      return ScoreTransferResult.notationChange;
    }

    bool splitSpan(String start, String end) =>
        ids.contains(start) != ids.contains(end);
    final tuplets =
        _tuplets.where((tuplet) => tuplet.memberIds.any(ids.contains)).toList();
    if ((first > 0 && _elements[first - 1].hasOutgoingTie) ||
        run.last.hasOutgoingTie ||
        (at > 0 && targetVoice[at - 1].hasOutgoingTie) ||
        _slurs.any((slur) => splitSpan(slur.startId, slur.endId)) ||
        _hairpins.any((hairpin) => splitSpan(hairpin.startId, hairpin.endId)) ||
        tuplets.any((tuplet) => !tuplet.memberIds.every(ids.contains))) {
      return ScoreTransferResult.linkedNotes;
    }

    // Predict the new IDs without advancing the counter until validation passes.
    final remap = {
      for (final (offset, element) in run.indexed)
        element.id: 'w${target._nextId + offset}',
    };
    final moved = [
      for (final element in run) element.withId(remap[element.id]!),
    ];
    final movedTuplets = [
      for (final tuplet in tuplets)
        Tuplet(
          tuplet.memberIds.map((id) => remap[id]!).toList(),
          actual: tuplet.actual,
          normal: tuplet.normal,
          hidden: tuplet.hidden,
        ),
    ];
    if (!target._transferTupletsFit(voice, at, moved, movedTuplets) ||
        !_transferTupletsFit(
          activeVoice,
          first,
          const [],
          const [],
          removed: run.length,
          removedTuplets: tuplets,
        )) {
      return ScoreTransferResult.linkedNotes;
    }

    owner.editTogether(() {
      target._snapshot();
      target.setActiveVoice(voice);
      target._nextId += moved.length;
      targetVoice.insertAll(at, moved);
      target._credits = List.unmodifiable({...target._credits, ..._credits});
      _copyTransferredMarkings(target, remap);
      target._tuplets.addAll(movedTuplets);
      target.selectByIds(remap.values);
      deleteSelected();
    });
    return ScoreTransferResult.moved;
  }

  bool _carriesStructuralMark(String id) =>
      _clefChanges.containsKey(id) ||
      _inlineClefs.containsKey(id) ||
      _keyChanges.containsKey(id) ||
      _timeChanges.containsKey(id) ||
      _tempoChanges.containsKey(id) ||
      _repeatStarts.contains(id) ||
      _repeatEnds.contains(id) ||
      _voltas.containsKey(id) ||
      _navigation.containsKey(id);

  void _copyTransferredMarkings(
    ScoreDocument target,
    Map<String, String> remap,
  ) {
    for (final a in _annotations) {
      final id = remap[a.elementId];
      if (id != null) target._annotations.add(reanchorAnnotation(a, id));
    }
    for (final symbol in _chordSymbols) {
      final id = remap[symbol.elementId];
      if (id != null) target._chordSymbols.add(symbol.copyWith(elementId: id));
    }
    for (final MapEntry(key: oldId, value: newId) in remap.entries) {
      if (_lyrics[oldId] case final lyrics?) {
        target._lyrics[newId] = Map.of(lyrics);
      }
      if (_tabVoicings[oldId] case final voicing?) {
        target._tabVoicings[newId] = List.of(voicing);
      }
      if (_tabBarres[oldId] case final barre?) {
        target._tabBarres[newId] =
            TabBarre(newId, barre.fret, lowestString: barre.lowestString);
      }
    }
    for (final slur in _slurs) {
      if (remap[slur.startId] case final start?) {
        target._slurs.add(
          Slur(start, remap[slur.endId]!, placement: slur.placement),
        );
      }
    }
    for (final hairpin in _hairpins) {
      if (remap[hairpin.startId] case final start?) {
        target._hairpins.add(
          Hairpin(
            start,
            remap[hairpin.endId]!,
            hairpin.type,
            above: hairpin.above,
          ),
        );
      }
    }
  }

  bool _transferTupletsFit(
    int voice,
    int at,
    List<EditorElement> inserted,
    List<Tuplet> insertedTuplets, {
    int removed = 0,
    List<Tuplet> removedTuplets = const [],
  }) {
    if (_tuplets.isEmpty && insertedTuplets.isEmpty) return true;
    final edited = List.of(voice == 0 ? _v1 : _v2)
      ..replaceRange(at, at + removed, inserted);
    final primary = voice == 0 ? edited : _v1;
    final secondary = voice == 1 ? edited : _v2;
    final groups = [
      for (final tuplet in _tuplets)
        if (!removedTuplets.contains(tuplet)) tuplet,
      ...insertedTuplets,
    ];
    // Keep every visible bracket and require moved tuplets to fit their new bar.
    final previous = buildScore().measures;
    final required = <Tuplet>{
      ...insertedTuplets,
      for (final voice in [0, 1])
        for (final location
            in _tupletLocations(previous, _tuplets, voice: voice))
          if (!removedTuplets.contains(location.group)) location.group,
    };
    if (required.isEmpty) return true;
    final scale = _tupletScale(groups);
    for (final elements in [primary, secondary]) {
      if (elements.isEmpty) continue;
      final bars = reflow(
        [for (final element in elements) element.toElement()],
        timeSignature: timeSignature,
        pickup: pickup,
        timeChanges:
            _timeChangesFor(elements, scale, voices: [primary, secondary]),
        durationScale: scale,
        tuplets: groups,
        split: _rhythmPolicy == RhythmPolicy.split,
      );
      for (final location in _tupletLocations(bars, groups)) {
        required.remove(location.group);
      }
    }
    return required.isEmpty;
  }

  // ---- clipboard ---------------------------------------------------------

  void copySelection() {
    if (!hasSelection) return;
    _clipboardCredits = _credits;
    _clipboard
      ..clear()
      ..addAll(selectedElements);
    _clipboardLyrics.clear();
    for (final element in _clipboard) {
      if (_lyrics[element.id] case final verses?) {
        _clipboardLyrics[element.id] = Map.of(verses);
      }
    }
  }

  void cutSelection() {
    if (!hasSelection) return;
    copySelection();
    deleteSelected();
  }

  /// Paste the clipboard after the selection (or at the end) and select it.
  /// Lyrics ride along with each copied element (onto its fresh id).
  void paste() {
    if (_clipboard.isEmpty) return;
    _snapshot();
    if (_clipboardCredits.isNotEmpty) {
      _credits = List.unmodifiable({..._credits, ..._clipboardCredits});
    }
    final at = _caretIndex();
    final fresh = <EditorElement>[];
    for (final c in _clipboard) {
      final e = c.withId(_newId());
      fresh.add(e);
      final syllables = _clipboardLyrics[c.id];
      if (syllables != null) _lyrics[e.id] = Map.of(syllables);
    }
    _elements.insertAll(at, fresh);
    // Select the pasted run (its ids), focus the last.
    _selectedIds
      ..clear()
      ..addAll(fresh.map((e) => e.id));
    _focusId = fresh.last.id;
  }

  // ---- document settings -------------------------------------------------

  void clearAll() {
    if (isEmpty) return;
    _snapshot();
    _credits = const [];
    _v1.clear();
    _v2.clear();
    _preserved = _PreservedVoices.empty;
    _activeVoice = 0;
    _slurs.clear();
    _hairpins.clear();
    _lyrics.clear();
    _annotations.clear();
    _bowedSkills = const {};
    _chordSymbols.clear();
    _tabVoicings.clear();
    _tabBarres.clear();
    _clefChanges.clear();
    _keyChanges.clear();
    _tempoChanges.clear();
    _inlineClefs.clear();
    _timeChanges.clear();
    _repeatStarts.clear();
    _repeatEnds.clear();
    _voltas.clear();
    _navigation.clear();
    _tuplets.clear();
    clearSelection();
  }

  /// Replace the whole document with the contents of [score] (undoable).
  ///
  /// This is the exact inverse of [buildScore] for everything an
  /// [EditorElement] can hold — chords, articulations, ties, dynamics, slurs,
  /// hairpins, lyrics and the pickup all survive, so **save → reopen is
  /// lossless**. (It used to keep only `pitches.first` and drop ties,
  /// articulations, dynamics and the pickup, which silently destroyed the
  /// user's work on reopen.)
  ///
  /// Bar-anchored attributes are recovered too: mid-score clef/key/time changes
  /// and repeat barlines re-anchor onto their bar's first element.
  ///
  /// Per-note attributes are recovered too: ornaments and grace notes ride the
  /// element as it is rebuilt.
  ///
  /// Voices 3 and 4 are read-only and retain their original bar positions
  /// when edits change the lengths of the first two voices.
  ///
  /// Returns the imported IDs mapped to local IDs so an ensemble can
  /// reconnect cross-staff chords after all parts have loaded.
  Map<String, String> loadScore(
    Score score, {
    Clef? clefOverride,
    List<LicensedWork> credits = const [],
  }) {
    _snapshot();
    _credits = List.unmodifiable(credits);
    _v1.clear();
    _v2.clear();
    _activeVoice = 0;
    _slurs.clear();
    _hairpins.clear();
    _lyrics.clear();
    _annotations.clear();
    _bowedSkills = const {};
    _chordSymbols.clear();
    _tabVoicings.clear();
    _tabBarres.clear();
    _clefChanges.clear();
    _keyChanges.clear();
    _tempoChanges.clear();
    _timeChanges.clear();
    _repeatStarts.clear();
    _repeatEnds.clear();
    _voltas.clear();
    _navigation.clear();
    _tuplets.clear();
    _inlineClefs.clear();
    clef = clefOverride ?? score.clef;
    keySignature = score.keySignature;
    timeSignature = score.timeSignature ?? TimeSignature.fourFour;
    tempo = score.tempo;
    metadata = withoutMusicXmlCredits(score.metadata);
    pickup = _pickupOf(score);
    // Dynamics live in a side list keyed by element id, so they have to be
    // re-anchored onto the elements as we rebuild them.
    final dynamics = {for (final d in score.dynamics) d.elementId: d.level};
    // Old element id → the fresh id we assign, so imported slurs/lyrics re-anchor.
    final remap = <String, String>{};
    for (final measure in score.measures) {
      // MusicXML represents a whole-bar rest as a whole note even when the
      // implicit opening bar is shorter. Pack it at its sounding length.
      NoteDuration restDuration(RestElement rest, List<MusicElement> voice) =>
          identical(measure, score.measures.first) &&
                  voice.length == 1 &&
                  rest.duration == const NoteDuration(DurationBase.whole)
              ? pickup ?? rest.duration
              : rest.duration;

      List<String> importVoice(
        List<MusicElement> voice,
        List<EditorElement> target,
      ) {
        final ids = <String>[];
        for (final el in voice) {
          final id = _newId();
          ids.add(id);
          if (el.id != null) remap[el.id!] = id;
          target.add(
            switch (el) {
              NoteElement() => EditorElement._fromNote(el, id, dynamics[el.id]),
              RestElement() => EditorElement.rest(
                  restDuration(el, voice),
                  id: id,
                  hidden: el.hidden,
                ),
            },
          );
        }
        return ids;
      }

      final barNewIds = importVoice(measure.elements, _v1);
      final barV2NewIds = importVoice(measure.voice2, _v2);
      final firstIdInBar = barNewIds.firstOrNull ?? barV2NewIds.firstOrNull;
      // Recover mid-bar clef changes: each InlineClefChange sits at an onset
      // (fraction of a whole note from the bar start); anchor it to the element
      // whose preceding-duration in the bar equals that onset (the inverse of
      // the [_withInlineClefs] stamp). Onset 0 would coincide with a bar-start
      // clef, which the [clefChange] recovery below already owns, so skip it.
      if (measure.inlineClefs.isNotEmpty) {
        for (final ic in measure.inlineClefs) {
          // Anchor to a voice-1 element at this onset; failing that (the clef
          // was anchored in voice 2, whose boundaries needn't match voice 1's),
          // try voice 2.
          if (!_recoverInlineClef(ic, measure, 0, barNewIds)) {
            _recoverInlineClef(ic, measure, 1, barV2NewIds);
          }
        }
      }
      // Recover bar-start clef / key changes by anchoring them to the bar's
      // first element, so save → reopen keeps them (the inverse of
      // [_withMidScoreChanges]).
      if (firstIdInBar != null) {
        final cc = measure.clefChange;
        if (cc != null) _clefChanges[firstIdInBar] = cc;
        final kc = measure.keyChange;
        if (kc != null) _keyChanges[firstIdInBar] = kc;
        final tmpo = measure.tempoChange;
        if (tmpo != null) _tempoChanges[firstIdInBar] = tmpo;
        final tc = measure.timeChange;
        if (tc != null) _timeChanges[firstIdInBar] = tc;
        if (measure.startRepeat) _repeatStarts.add(firstIdInBar);
        if (measure.endRepeat) _repeatEnds.add(firstIdInBar);
        final vol = measure.volta;
        if (vol != null) _voltas[firstIdInBar] = vol;
        final nav = measure.navigation;
        if (nav != null) _navigation[firstIdInBar] = nav;
      }
      // Recover tuplets: a span's [startIndex..endIndex] index into its own
      // voice's elements, so map onto the new ids we assigned in reading order
      // for that voice (voice 0 = voice 1's stream, voice 1 = voice 2's).
      for (final span in measure.tuplets) {
        final newIds = switch (span.voice) {
          0 => barNewIds,
          1 => barV2NewIds,
          _ => null, // voices 3-4 aren't editable here
        };
        if (newIds == null || span.endIndex >= newIds.length) continue;
        _tuplets.add(
          Tuplet(
            newIds.sublist(span.startIndex, span.endIndex + 1),
            actual: span.actual,
            normal: span.normal,
            hidden: span.hidden,
          ),
        );
      }
    }
    _preserved = _PreservedVoices.read(score, _newId, remap);
    for (final s in score.slurs) {
      final start = remap[s.startId], end = remap[s.endId];
      if (start != null && end != null) {
        _slurs.add(Slur(start, end, placement: s.placement));
      }
    }
    for (final h in score.hairpins) {
      final start = remap[h.startId], end = remap[h.endId];
      if (start != null && end != null) {
        _hairpins.add(Hairpin(start, end, h.type, above: h.above));
      }
    }
    for (final ly in score.lyrics) {
      final id = remap[ly.elementId];
      if (id != null) {
        ((_lyrics[id] ??= {})[ly.verse] ??= []).add(ly);
      }
    }
    for (final a in score.annotations) {
      final id = remap[a.elementId];
      if (id != null && a.text.isNotEmpty) {
        _annotations.add(reanchorAnnotation(a, id));
      }
    }
    for (final c in score.chordSymbols) {
      final id = remap[c.elementId];
      // Re-anchored to this document's id for the note the symbol sat on, the
      // same way every other attachment is.
      if (id != null) {
        _chordSymbols.add(c.copyWith(elementId: id));
      }
    }
    for (final v in score.tabVoicings) {
      final id = remap[v.noteId];
      if (id != null && v.strings.isNotEmpty) {
        _tabVoicings[id] = List.of(v.strings);
      }
    }
    for (final b in score.tabBarres) {
      final id = remap[b.noteId];
      if (id != null) {
        _tabBarres[id] = TabBarre(id, b.fret, lowestString: b.lowestString);
      }
    }
    clearSelection();
    return remap;
  }

  /// Use the declared length or the sounding duration of the longest voice.
  /// Only promote lengths representable by the editor without rounding.
  static NoteDuration? _pickupOf(Score score) {
    if (score.measures.isEmpty) return null;
    final total = pickupDuration(score.measures.first);
    if (total == null) return null;
    for (final base in DurationBase.values) {
      for (var dots = 0; dots <= 2; dots++) {
        final candidate = NoteDuration(base, dots: dots);
        if (candidate.toFraction() == total) return candidate;
      }
    }
    return null;
  }

  void setTimeSignature(TimeSignature value) {
    if (value == timeSignature) return;
    _snapshot();
    timeSignature = value;
  }

  void setKeySignature(KeySignature value) {
    if (value == keySignature) return;
    _snapshot();
    keySignature = value;
  }

  void setClef(Clef value) {
    if (value == clef) return;
    _snapshot();
    clef = value;
  }

  /// The mid-score clef / key / time changes as (element id → value), read-only.
  Map<String, Clef> get clefChanges => Map.unmodifiable(_clefChanges);
  Map<String, KeySignature> get keyChanges => Map.unmodifiable(_keyChanges);
  Map<String, TimeSignature> get timeChanges => Map.unmodifiable(_timeChanges);

  /// The mid-*bar* clef changes as (element id → clef), read-only.
  Map<String, Clef> get inlineClefs => Map.unmodifiable(_inlineClefs);

  /// Set (or clear, with null) a **mid-bar clef change** that takes effect right
  /// before element [id], at its onset within its bar (vs [setClefChangeAt],
  /// which draws at the bar start). Undoable; a no-op for an unknown id or an
  /// unchanged value. Element-anchored, so it rides re-barring. If [id] is the
  /// first element of its bar, the change draws at the bar start.
  void setInlineClefAt(String id, Clef? clef) {
    if (_indexOf(id) < 0) return;
    if (_inlineClefs[id] == clef) return;
    _snapshot();
    if (clef == null) {
      _inlineClefs.remove(id);
    } else {
      _inlineClefs[id] = clef;
    }
  }

  /// The mid-score tempo changes as (element id → mark), read-only.
  Map<String, Tempo> get tempoChanges => Map.unmodifiable(_tempoChanges);

  /// The mid-score tempo mark anchored at element [id], or null.
  Tempo? tempoChangeAt(String id) => _tempoChanges[id];

  /// Set (or clear, with null) the document's **initial tempo** (metronome mark
  /// at the start of the piece). Undoable; a no-op for an unchanged value.
  void setInitialTempo(Tempo? value) {
    if (value == tempo) return;
    _snapshot();
    tempo = value;
  }

  /// Set (or clear, with null) a **mid-score tempo change** that takes effect at
  /// the start of the bar containing element [id]. Undoable; element-anchored
  /// like [setClefChangeAt], so it rides re-barring. Does not affect bar
  /// capacity, so it is a pure post-reflow stamp.
  void setTempoChangeAt(String id, Tempo? mark) {
    if (_indexOf(id) < 0) return;
    if (_tempoChanges[id] == mark) return;
    _snapshot();
    if (mark == null) {
      _tempoChanges.remove(id);
    } else {
      _tempoChanges[id] = mark;
    }
  }

  /// Set (or clear, with null) a **mid-score clef change** that takes effect at
  /// the start of the bar containing element [id]. Undoable; a no-op for an
  /// unknown id or an unchanged value.
  ///
  /// The change is anchored to the element, not to a bar number, so it rides
  /// along as the music is re-barred by [reflow] — insert a note earlier and the
  /// clef change stays with its note rather than jumping to the wrong bar.
  void setClefChangeAt(String id, Clef? clef) {
    if (_indexOf(id) < 0) return;
    if (_clefChanges[id] == clef) return;
    _snapshot();
    if (clef == null) {
      _clefChanges.remove(id);
    } else {
      _clefChanges[id] = clef;
    }
  }

  /// Set (or clear, with null) a **mid-score key change** at the start of the bar
  /// containing element [id]. Undoable; element-anchored exactly like
  /// [setClefChangeAt], so it rides re-barring. (Does not affect bar capacity.)
  void setKeyChangeAt(String id, KeySignature? key) {
    if (_indexOf(id) < 0) return;
    if (_keyChanges[id] == key) return;
    _snapshot();
    if (key == null) {
      _keyChanges.remove(id);
    } else {
      _keyChanges[id] = key;
    }
  }

  /// Set (or clear, with null) a **mid-score time-signature change** at the bar
  /// containing element [id]. Undoable; element-anchored like the others, but
  /// this one re-bars from the anchor onward (the new meter changes bar
  /// capacity), so it is applied inside [reflow].
  void setTimeChangeAt(String id, TimeSignature? time) {
    if (_indexOf(id) < 0) return;
    if (_timeChanges[id] == time) return;
    _snapshot();
    if (time == null) {
      _timeChanges.remove(id);
    } else {
      _timeChanges[id] = time;
    }
  }

  /// Whether the bar containing element [id] starts / ends a repeat.
  bool repeatStartsAt(String id) => _repeatStarts.contains(id);
  bool repeatEndsAt(String id) => _repeatEnds.contains(id);

  /// Toggle a repeat barline at the bar containing element [id]. Undoable;
  /// element-anchored like the mid-score changes, so it rides re-barring. A
  /// start repeat draws `‖:` at that bar's left; an end repeat draws `:‖` at its
  /// right — both are booleans on the [crisp_notation] `Measure`, and playback
  /// expands them (`playbackTimeline`).
  void toggleRepeatStartAt(String id) => _toggleRepeat(_repeatStarts, id);
  void toggleRepeatEndAt(String id) => _toggleRepeat(_repeatEnds, id);

  void _toggleRepeat(Set<String> set, String id) {
    if (_indexOf(id) < 0) return;
    _snapshot();
    if (!set.add(id)) set.remove(id);
  }

  /// The volta (ending) number / navigation mark at the bar of element [id].
  int? voltaAt(String id) => _voltas[id];
  NavigationMark? navigationAt(String id) => _navigation[id];

  /// Set (or clear, with null) the **volta ending number** (1, 2, …) on the bar
  /// containing element [id]. Undoable; element-anchored, drawn as an ending
  /// bracket over the bar. Numbers < 1 clear it.
  void setVoltaAt(String id, int? volta) {
    if (_indexOf(id) < 0) return;
    final v = (volta != null && volta >= 1) ? volta : null;
    if (_voltas[id] == v) return;
    _snapshot();
    if (v == null) {
      _voltas.remove(id);
    } else {
      _voltas[id] = v;
    }
  }

  /// Set (or clear, with null) a **navigation mark** (D.C./D.S./coda/segno/fine)
  /// on the bar containing element [id]. Undoable; element-anchored, drawn above
  /// the staff, and expanded by `playbackTimeline`.
  void setNavigationAt(String id, NavigationMark? mark) {
    if (_indexOf(id) < 0) return;
    if (_navigation[id] == mark) return;
    _snapshot();
    if (mark == null) {
      _navigation.remove(id);
    } else {
      _navigation[id] = mark;
    }
  }

  /// The tuplet group containing element [id], or null.
  Tuplet? tupletOf(String id) {
    for (final t in _tuplets) {
      if (t.memberIds.contains(id)) return t;
    }
    return null;
  }

  /// Group the elements at [ids] into an [actual]:[normal] tuplet (default a
  /// 3:2 triplet). No-op unless there are ≥2 ids that are **consecutive** in the
  /// stream and none already belong to a tuplet. Undoable.
  void addTuplet(Iterable<String> ids, {int actual = 3, int normal = 2}) {
    final idList = ids.toList();
    if (idList.length < 2 || actual < 2 || normal < 1) return;
    final indices = [for (final id in idList) _indexOf(id)];
    if (indices.any((i) => i < 0)) return;
    indices.sort();
    // Consecutive in the stream?
    if (indices.last - indices.first != indices.length - 1) return;
    final ordered = [for (final i in indices) _elements[i].id];
    if (ordered.any((id) => tupletOf(id) != null)) return; // already tupleted
    _snapshot();
    _tuplets.add(Tuplet(ordered, actual: actual, normal: normal));
  }

  /// Remove the tuplet group containing element [id] (undoable; no-op if none).
  void removeTupletAt(String id) {
    final t = tupletOf(id);
    if (t == null) return;
    _snapshot();
    _tuplets.remove(t);
  }

  // ---- rendering ---------------------------------------------------------

  /// Pack both voices according to [rhythmPolicy]. An empty document renders
  /// a single whole-rest bar so the staff stays wide.
  Score buildScore() {
    return _scoreCache ??= Score(
      clef: clef,
      keySignature: keySignature,
      timeSignature: timeSignature,
      tempo: tempo,
      metadata: metadata,
      measures: _buildMeasures(),
      // Markings resolve by element id, and crisp_notation matches ids across
      // voices, so harvest both voices — a dynamic/lyric on a voice-2 note
      // renders on that note. Empty [_v2] leaves this identical to voice-1-only.
      dynamics: [
        for (final e in [..._v1, ..._v2])
          if (!e.isRest && e.dynamic != null) DynamicMarking(e.id, e.dynamic!),
        ..._preserved.dynamics,
      ],
      slurs: List.of(_slurs),
      hairpins: List.of(_hairpins),
      lyrics: [
        for (final id in _allIds)
          if (_lyrics[id] != null)
            for (final verse in _lyrics[id]!.values)
              for (final lyric in verse) reanchorLyric(lyric, id),
      ],
      annotations: List.of(_annotations),
      chordSymbols: List.of(_chordSymbols),
      tabVoicings: [
        for (final id in _allIds)
          if (_tabVoicings[id] case final List<int> strings)
            TabVoicing(id, strings),
      ],
      tabBarres: [
        for (final id in _allIds)
          if (_tabBarres[id] case final TabBarre b) b,
      ],
    );
  }

  /// Pack each voice once. Apply shared markings after combining the
  /// voices so anchors in a longer second voice still have a bar to mark.
  List<Measure> _buildMeasures() {
    if (_v1.isEmpty && _v2.isEmpty && _preserved.bars.isNotEmpty) {
      return _preserved.bars;
    }
    final scale = _tupletScale(_tuplets);
    List<Measure> pack(List<EditorElement> voice) => reflow(
          [for (final e in voice) e.toElement()],
          timeSignature: timeSignature,
          pickup: pickup,
          timeChanges: _timeChangesFor(voice, scale),
          durationScale: scale,
          tuplets: _tuplets,
          onContinuation: _recordContinuation,
          split: _rhythmPolicy == RhythmPolicy.split,
        );

    final upper = _withTuplets(pack(_v1));
    final bars = _v2.isEmpty ? upper : _withVoice2(upper, pack(_v2));
    return _preserved
        .merge(_withMidScoreChanges(_withInlineClefs(bars, scale)));
  }

  List<Measure> _withVoice2(List<Measure> bars, List<Measure> v2) {
    // Voice-2 tuplets bracket on voice 2 (crisp_notation draws inner-voice
    // tuplets from Measure.tuplets whose span.voice != 0).
    final v2Tuplets = _tupletSpansByBar(v2, voice: 1);
    final n = bars.length > v2.length ? bars.length : v2.length;
    final out = <Measure>[];
    for (var i = 0; i < n; i++) {
      final lower = i < v2.length ? v2[i] : null;
      // When only the lower hand has music, it sets the bar's meter and
      // pickup. The upper hand's placeholder must follow that same grid.
      final base = _v1.isNotEmpty && i < bars.length
          ? bars[i]
          : lower!.copyWith(elements: const [RestElement(NoteDuration.whole)]);
      final upperLength = base.actualDuration;
      final lowerLength = lower?.actualDuration;
      final spans = v2Tuplets[i];
      out.add(
        base.copyWith(
          voice2: lower?.elements ?? const [],
          actualDuration: lowerLength != null &&
                  (upperLength == null || lowerLength > upperLength)
              ? lowerLength
              : upperLength,
          tuplets: spans == null ? base.tuplets : [...base.tuplets, ...spans],
        ),
      );
    }
    return out;
  }

  /// Use the same packed measures as the editor so switching views preserves
  /// meter, pickups, tuplets, ties and the element ids used for selection.
  GrandStaff buildGrandStaff() => _grandCache ??=
      _grandStaff(buildScore(), splitMidi: 60, splitChords: false);

  /// Stamps mid-score clef / key changes onto the reflowed [bars].
  ///
  /// A change anchored to an element takes effect at the start of the bar that
  /// element landed in; [crisp_notation]'s engine then carries that clef/key
  /// forward until the next change, so only the changing bars are marked.
  /// Redundant anchors (same value as the running one) are skipped so nothing
  /// draws twice, and a bar with several anchors of a kind takes the last one in
  /// reading order.
  ///
  /// Repeat barlines are stamped here too (booleans, so `copyWith` only ever
  /// sets them true — an unanchored bar is left untouched at false).
  ///
  /// The all-empty fast path returns [bars] untouched, so a document with no
  /// mid-score changes renders byte-for-byte as before — every existing golden
  /// holds.
  List<Measure> _withMidScoreChanges(List<Measure> bars) {
    if (_clefChanges.isEmpty &&
        _inlineClefs.isEmpty &&
        _keyChanges.isEmpty &&
        _tempoChanges.isEmpty &&
        _repeatStarts.isEmpty &&
        _repeatEnds.isEmpty &&
        _voltas.isEmpty &&
        _navigation.isEmpty) {
      return bars;
    }
    var runningClef = clef;
    var runningKey = keySignature;
    var runningTempo = tempo;
    final out = <Measure>[];
    for (var bi = 0; bi < bars.length; bi++) {
      final m = bars[bi];
      final v2ids = m.voice2.isEmpty
          ? const <String>[]
          : [
              for (final e in m.voice2)
                if (e.id != null) e.id!,
            ];
      final openingClefs =
          m.inlineClefs.takeWhile((change) => change.onset == Fraction.zero);
      var next = openingClefs.isEmpty
          ? m
          : m.copyWith(
              inlineClefs: m.inlineClefs.skip(openingClefs.length).toList(),
            );
      final clefHere = openingClefs.lastOrNull?.clef ??
          _anchoredIn(m, _clefChanges, extraIds: v2ids);
      if (clefHere != null && clefHere != runningClef) {
        next = next.copyWith(clefChange: clefHere);
      }
      runningClef =
          next.inlineClefs.lastOrNull?.clef ?? clefHere ?? runningClef;
      final keyHere = _anchoredIn(m, _keyChanges, extraIds: v2ids);
      if (keyHere != null && keyHere != runningKey) {
        next = next.copyWith(keyChange: keyHere);
        runningKey = keyHere;
      }
      final tempoHere = _anchoredIn(m, _tempoChanges, extraIds: v2ids);
      if (tempoHere != null && tempoHere != runningTempo) {
        next = next.copyWith(tempoChange: tempoHere);
        runningTempo = tempoHere;
      }
      if (_anchoredInSet(m, _repeatStarts, extraIds: v2ids)) {
        next = next.copyWith(startRepeat: true);
      }
      if (_anchoredInSet(m, _repeatEnds, extraIds: v2ids)) {
        next = next.copyWith(endRepeat: true);
      }
      final voltaHere = _anchoredIn(m, _voltas, extraIds: v2ids);
      if (voltaHere != null) next = next.copyWith(volta: voltaHere);
      final navHere = _anchoredIn(m, _navigation, extraIds: v2ids);
      if (navHere != null) next = next.copyWith(navigation: navHere);
      out.add(next);
    }
    return out;
  }

  /// Stamps mid-*bar* clef changes onto the reflowed [bars].
  ///
  /// For each bar, walks its elements accumulating the onset (a [Fraction] of a
  /// whole note from the bar start, using the same tuplet-scaled durations
  /// [reflow] packed with), and emits an [InlineClefChange] at the onset of any
  /// element anchored in [_inlineClefs]. crisp_notation draws the new clef right
  /// before that element and carries it forward.
  ///
  /// [_withMidScoreChanges] converts onset-zero anchors to bar-start changes.
  List<Measure> _withInlineClefs(
    List<Measure> bars,
    Map<String, Fraction> scale,
  ) {
    if (_inlineClefs.isEmpty) return bars;
    final out = <Measure>[];
    for (var bi = 0; bi < bars.length; bi++) {
      final m = bars[bi];
      final changes = <InlineClefChange>[];
      _collectInlineClefs(m.elements, scale, changes);
      _collectInlineClefs(m.voice2, scale, changes);
      if (changes.isEmpty) {
        out.add(m);
        continue;
      }
      changes.sort((a, b) => a.onset.compareTo(b.onset));
      out.add(m.copyWith(inlineClefs: changes));
    }
    return out;
  }

  /// Appends an [InlineClefChange] for each element of [els] anchored in
  /// [_inlineClefs], at its tuplet-scaled onset from the bar start.
  void _collectInlineClefs(
    List<MusicElement> els,
    Map<String, Fraction> scale,
    List<InlineClefChange> out,
  ) {
    var onset = Fraction.zero;
    for (final el in els) {
      final id = el.id;
      final change = _inlineClefs[id];
      if (change != null) {
        out.add(InlineClefChange(onset, change));
      }
      var dur = el.duration.toFraction();
      final s = id == null ? null : scale[id];
      if (s != null) dur = dur * s;
      onset = onset + dur;
    }
  }

  /// Inline clefs use sounding time, including all enclosing tuplets.
  bool _recoverInlineClef(
    InlineClefChange ic,
    Measure bar,
    int voice,
    List<String> newIds,
  ) {
    var onset = Fraction.zero;
    for (var i = 0; i < newIds.length; i++) {
      if (onset == ic.onset && onset != Fraction.zero) {
        _inlineClefs[newIds[i]] = ic.clef;
        return true;
      }
      onset = onset + bar.effectiveDurationAt(i, voice: voice);
    }
    return false;
  }

  /// Whether any element of [m] — or any voice-2 id in [extraIds] that landed in
  /// this bar — carries an anchor in [ids].
  bool _anchoredInSet(
    Measure m,
    Set<String> ids, {
    List<String> extraIds = const [],
  }) =>
      m.elements.any((e) => e.id != null && ids.contains(e.id)) ||
      extraIds.any(ids.contains);

  /// Nested tuplet ratios multiply, including hidden time modifications.
  Map<String, Fraction> _tupletScale(List<Tuplet> groups) {
    final scales = <String, Fraction>{};
    for (final group in groups) {
      final ratio = group.scale;
      for (final id in group.memberIds) {
        final outer = scales[id];
        scales[id] = outer == null ? ratio : outer * ratio;
      }
    }
    return scales;
  }

  /// [_timeChanges] re-keyed onto [voice]'s element ids by cumulative onset.
  ///
  /// A meter change is bar-level: it re-bars the WHOLE system, both voices. But
  /// [_timeChanges] anchors it to one element id, which lives in only one
  /// voice's stream — so passing the raw map to the other voice's [reflow] left
  /// that voice at the old capacity and desynced the barlines. Both voices share
  /// barlines and pack on the same grid, so a change anchored at grid-onset X
  /// (in either voice) applies to whichever element starts at X in [voice].
  /// Re-key by onset so a change entered in either voice re-bars both.
  ///
  /// Onset is the prefix sum of scaled (sounding) durations, matching how
  /// [reflow] accumulates. A change whose onset has no element in [voice] (a
  /// note straddles that point — no shared barline is possible there, which is
  /// musically ill-defined) is dropped for that voice. Empty map → const {}, so
  /// a document with no meter changes is byte-identical.
  Map<String, TimeSignature> _timeChangesFor(
    List<EditorElement> voice,
    Map<String, Fraction> scale, {
    List<List<EditorElement>>? voices,
  }) {
    if (_timeChanges.isEmpty) return const {};
    Fraction scaledDur(EditorElement e) {
      final d = e.duration.toFraction();
      final s = scale[e.id];
      return s == null ? d : d * s;
    }

    // Onset of every anchored element (anchors live in one voice or the other).
    final onsetOf = <String, Fraction>{};
    for (final v in voices ?? [_v1, _v2]) {
      var acc = Fraction(0, 1);
      for (final e in v) {
        onsetOf[e.id] = acc;
        acc = acc + scaledDur(e);
      }
    }
    // (onset, id) for the target voice, in reading order.
    final targetOnsets = <(Fraction, String)>[];
    var acc = Fraction(0, 1);
    for (final e in voice) {
      targetOnsets.add((acc, e.id));
      acc = acc + scaledDur(e);
    }
    final out = <String, TimeSignature>{};
    _timeChanges.forEach((id, ts) {
      final onset = onsetOf[id];
      if (onset == null) return;
      for (final (o, tid) in targetOnsets) {
        if (o == onset) {
          out[tid] = ts;
          break;
        }
      }
    });
    return out;
  }

  /// Emits a [TupletSpan] per group over the index range its members occupy in
  /// the bar they landed in. A group is skipped (no bracket) when re-barring has
  /// split its members across bars or made them non-contiguous — the group data
  /// survives, so it reappears if a later edit makes it valid again.
  ///
  /// Empty-list fast path keeps repeat-free / tuplet-free scores byte-identical.
  List<Measure> _withTuplets(List<Measure> bars) {
    if (_tuplets.isEmpty) return bars;
    final perBar = _tupletSpansByBar(bars, voice: 0);
    if (perBar.isEmpty) return bars;
    return [
      for (var b = 0; b < bars.length; b++)
        if (perBar[b] case final spans?)
          bars[b].copyWith(tuplets: [...bars[b].tuplets, ...spans])
        else
          bars[b],
    ];
  }

  /// Tuplet spans per bar index for ONE voice's reflowed [voiceBars], stamped
  /// with [voice] (0 = the primary voice, 1 = voice 2) so the engraver brackets
  /// the right voice. A group is emitted only when every member landed in this
  /// voice's bars, in one bar, contiguously — so scanning voice 2 naturally skips
  /// a voice-1 group (its ids aren't in [voiceBars]) and vice versa.
  Map<int, List<TupletSpan>> _tupletSpansByBar(
    List<Measure> voiceBars, {
    required int voice,
  }) {
    final perBar = <int, List<TupletSpan>>{};
    for (final location in _tupletLocations(voiceBars, _tuplets)) {
      (perBar[location.bar] ??= []).add(
        TupletSpan(
          location.start,
          location.end,
          actual: location.group.actual,
          normal: location.group.normal,
          hidden: location.group.hidden,
          voice: voice,
        ),
      );
    }
    return perBar;
  }

  Iterable<({Tuplet group, int bar, int start, int end})> _tupletLocations(
    List<Measure> bars,
    List<Tuplet> groups, {
    int voice = 0,
  }) sync* {
    // element id → (bar index, index within that bar).
    final pos = <String, (int, int)>{};
    for (var b = 0; b < bars.length; b++) {
      final els = voice == 0 ? bars[b].elements : bars[b].voice2;
      for (var i = 0; i < els.length; i++) {
        final id = els[i].id;
        if (id != null) pos[id] = (b, i);
      }
    }
    for (final t in groups) {
      final locs = [
        for (final id in t.memberIds)
          if (pos[id] case final p?) p,
      ];
      if (locs.length != t.memberIds.length) continue; // not all in this voice
      final bar = locs.first.$1;
      if (locs.any((l) => l.$1 != bar)) continue; // crosses a barline
      final idxs = [for (final l in locs) l.$2]..sort();
      if (idxs.last - idxs.first != idxs.length - 1) continue; // not contiguous
      yield (group: t, bar: bar, start: idxs.first, end: idxs.last);
    }
  }

  /// The value anchored to an element within [m] (last anchor in reading order
  /// wins), or null if none of [m]'s elements carry an anchor in [changes]. A
  /// voice-1 anchor wins; failing that, voice-2 ids in [extraIds] (this bar's,
  /// in reading order) are consulted, so a change anchored on a voice-2 note
  /// still stamps its bar.
  V? _anchoredIn<V>(
    Measure m,
    Map<String, V> changes, {
    List<String> extraIds = const [],
  }) {
    V? found;
    for (final el in m.elements) {
      final id = el.id;
      if (id != null && changes.containsKey(id)) found = changes[id];
    }
    if (found != null) return found;
    for (final id in extraIds) {
      if (changes.containsKey(id)) found = changes[id];
    }
    return found;
  }

  int get barCount => buildScore().measures.length;
}

/// How [reflow] handles a note that overruns its bar.
enum RhythmPolicy {
  /// Short-fill the bar and start the note fresh in the next (kid sandbox).
  spill,

  /// Split the note into tied notes across the barline (Studio).
  split,
}

/// The note values [reflow]'s split mode can write, largest first (dotted before
/// plain of the same base, since dotted is larger). Whole … sixteenth, 0–1 dots
/// — the range the editor supports.
final List<(NoteDuration, Fraction)> _notatableValues = () {
  final v = <(NoteDuration, Fraction)>[
    for (final base in DurationBase.values)
      if (base.index <= DurationBase.sixteenth.index)
        for (final dots in [1, 0])
          (
            NoteDuration(base, dots: dots),
            NoteDuration(base, dots: dots).toFraction()
          ),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  return v;
}();

/// Writes [total] exactly, largest values first. Return an empty list if
/// the editor cannot express the entire duration.
List<NoteDuration> notate(Fraction total) {
  // Dotted sixteenths give a grid of 1/32, but a single tick cannot be
  // written. Every larger count is a sum of twos and threes.
  if (total <= Fraction.zero || 32 % total.denominator != 0) return const [];
  final tick = Fraction(1, 32);
  final out = <NoteDuration>[];
  var remaining = total;
  for (final (duration, value) in _notatableValues) {
    while (value <= remaining && remaining - value != tick) {
      out.add(duration);
      remaining = remaining - value;
    }
  }
  return remaining == Fraction.zero ? out : const [];
}

/// Plan all bars before emitting the first tie. A failed tail must never
/// leave half a note in the score or retry the same remainder forever.
List<List<NoteDuration>>? _splitDurations(
  Fraction remaining,
  Fraction room,
  Fraction full,
) {
  final bars = <List<NoteDuration>>[];
  while (remaining > Fraction.zero) {
    final take = remaining <= room ? remaining : room;
    final pieces = notate(take);
    if (pieces.isEmpty) return null;
    bars.add(pieces);
    remaining = remaining - take;
    room = full;
  }
  return bars;
}

/// A tuplet group: the [memberIds] (consecutive notes/rests) are played [actual]
/// in the time of [normal] of their written value — a triplet is 3:2, a
/// quintuplet 5:4. Immutable; the document owns the list.
class Tuplet {
  Tuplet(
    List<String> memberIds, {
    required this.actual,
    required this.normal,
    this.hidden = false,
  }) : memberIds = List.unmodifiable(memberIds);

  final List<String> memberIds;
  final int actual;
  final int normal;
  final bool hidden;

  /// The factor a member's written duration is scaled by when it sounds and
  /// when [reflow] packs it into a bar (normal/actual — 2/3 for a triplet).
  Fraction get scale => Fraction(normal, actual);

  Tuplet copy() => Tuplet(
        memberIds,
        actual: actual,
        normal: normal,
        hidden: hidden,
      );
}

/// Place the two authored voices on separate staves. For a single voice,
/// split pitches at middle C, including the individual tones of a chord.
GrandStaff grandStaffFromScore(Score score, {int splitMidi = 60}) =>
    _grandStaff(score, splitMidi: splitMidi, splitChords: true);

GrandStaff _grandStaff(
  Score score, {
  required int splitMidi,
  required bool splitChords,
}) {
  final separateHands = score.measures.any((m) => m.voice2.isNotEmpty);

  // The Workshop selects a chord as a unit by its lowest pitch. Tab and
  // Loop Studio can spread its tones across staves. Only the original note
  // owns the id, so attached text and markings appear once.
  MusicElement split(MusicElement el, bool upper) {
    if (el is RestElement) return upper ? el : RestElement(el.duration);
    final note = el as NoteElement;
    final owns = (note.pitches.first.midiNumber >= splitMidi) == upper;
    if (!splitChords || note.pitches.length == 1) {
      return owns ? note : RestElement(note.duration);
    }
    final pitches = [
      for (final p in note.pitches)
        if ((p.midiNumber >= splitMidi) == upper) p,
    ];
    if (pitches.isEmpty) return RestElement(note.duration);
    if (pitches.length == note.pitches.length) return note;
    return NoteElement(
      pitches: pitches,
      duration: note.duration,
      id: owns ? note.id : null,
      tieToNext: note.tieToNext,
      articulations: note.articulations,
    );
  }

  Measure project(Measure bar, bool upper) {
    final voice = separateHands && !upper ? 1 : 0;
    final elements = separateHands
        ? bar.voiceAt(voice)
        : [for (final e in bar.elements) split(e, upper)];
    // Both staves have fixed clefs. Keep the packed bar boundaries and
    // translate the lower hand's tuplets to its own first voice.
    return Measure(
      elements.isEmpty && bar.measureRepeat == null && bar.multiRest == null
          ? const [RestElement(NoteDuration(DurationBase.whole))]
          : elements,
      tuplets: [
        for (final t in bar.tupletsForVoice(voice))
          if (voice == 0)
            t
          else
            TupletSpan(
              t.startIndex,
              t.endIndex,
              actual: t.actual,
              normal: t.normal,
              hidden: t.hidden,
            ),
      ],
      pickup: bar.pickup,
      actualDuration: bar.actualDuration,
      timeChange: bar.timeChange,
      keyChange: bar.keyChange,
      tempoChange: upper ? bar.tempoChange : null,
      inlineTempos: upper ? bar.inlineTempos : const [],
      startRepeat: bar.startRepeat,
      endRepeat: bar.endRepeat,
      repeatTimes: bar.repeatTimes,
      volta: bar.volta,
      voltaNumbers: bar.voltaNumbers,
      voltaText: bar.voltaText,
      voltaOpenEnd: bar.voltaOpenEnd,
      voltaContinued: bar.voltaContinued,
      navigation: upper ? bar.navigation : null,
      multiRest: bar.multiRest,
      measureRepeat: bar.measureRepeat,
      sectionLabel: upper ? bar.sectionLabel : null,
      barline: bar.barline,
      number: bar.number,
    );
  }

  Score staff(bool upper) {
    final measures = [for (final m in score.measures) project(m, upper)];
    final ids = {
      for (final m in measures)
        for (final e in m.elements)
          if (e.id != null) e.id!,
    };
    // A span can only be resolved within one Score. Cross-staff slurs and
    // hairpins stay in the document but have no single-staff projection.
    return Score(
      clef: upper ? Clef.treble : Clef.bass,
      keySignature: score.keySignature,
      timeSignature: score.timeSignature,
      tempo: upper ? score.tempo : null,
      measures: measures,
      dynamics: [
        for (final d in score.dynamics)
          if (ids.contains(d.elementId)) d,
      ],
      lyrics: [
        for (final l in score.lyrics)
          if (ids.contains(l.elementId)) l,
      ],
      chordSymbols: [
        for (final c in score.chordSymbols)
          if (ids.contains(c.elementId)) c,
      ],
      annotations: [
        for (final a in score.annotations)
          if (ids.contains(a.elementId)) a,
      ],
      slurs: [
        for (final s in score.slurs)
          if (ids.contains(s.startId) && ids.contains(s.endId)) s,
      ],
      hairpins: [
        for (final h in score.hairpins)
          if (ids.contains(h.startId) && ids.contains(h.endId)) h,
      ],
    );
  }

  return GrandStaff(upper: staff(true), lower: staff(false));
}

/// Pack events into measures using the opening [timeSignature], optional
/// [pickup] and later [timeChanges]. With [split] enabled, a note crossing a
/// bar line becomes tied fragments. Otherwise it starts in the next bar.
List<Measure> reflow(
  List<MusicElement> elements, {
  required TimeSignature timeSignature,
  NoteDuration? pickup,
  Map<String, TimeSignature> timeChanges = const {},
  Map<String, Fraction> durationScale = const {},
  bool split = false,
  List<Tuplet> tuplets = const [],
  void Function(String fragment, String source)? onContinuation,
}) {
  if (elements.isEmpty) {
    return const [
      Measure([RestElement(NoteDuration(DurationBase.whole))]),
    ];
  }
  final zero = Fraction(0, 1);
  final pickupCap = pickup?.toFraction();
  final bars = <Measure>[];
  var current = <MusicElement>[];
  var filled = zero;
  var isFirst = true;
  // Unlike clef/key, a time change alters bar *capacity*, so it can't be a
  // post-reflow stamp — it lives here. `meter`/`full` track the running meter,
  // and `barTimeChange` is stamped on the bar currently being accumulated (a
  // meter change starts a fresh bar and marks it). With no timeChanges this all
  // stays inert, so the output is byte-identical to the single-meter packer.
  var meter = timeSignature;
  var full = meter.toFraction();
  TimeSignature? barTimeChange;
  // The opening bar holds only the anacrusis (when set); every later bar is
  // a full measure. The short opening bar is flagged as a pickup.
  Fraction capacity() => (isFirst && pickupCap != null) ? pickupCap : full;
  void flush() {
    final isPickupBar = isFirst && pickupCap != null;
    bars.add(
      Measure(
        current,
        pickup: isPickupBar,
        // An anacrusis must SAY how long it is, not just that it is one. The
        // `pickup` flag is enough for the renderer, which draws no missing-beat
        // warning, but anything measuring musical time advances a bar by
        // `actualDuration ?? meter` — so a short bar that declared nothing
        // advanced a WHOLE bar, placing every later tempo change late by
        // (full bar − pickup).
        //
        // The length stamped is what the bar actually HOLDS, not the capacity
        // the user picked. The two agree whenever the anacrusis is complete;
        // when it is short the contents are the honest answer, and it is also
        // what `_pickupOf` recovers on reopen, so the two directions agree.
        actualDuration: isPickupBar ? filled : null,
        timeChange: barTimeChange,
      ),
    );
    current = [];
    filled = zero;
    isFirst = false;
    barTimeChange = null;
  }

  // Keep a contiguous tuplet together when it fits in a fresh bar. Its
  // sounding durations cannot be re-written as ordinary tied note values.
  final startingGroups = <String, Tuplet>{};
  if (split) {
    for (final group in tuplets) {
      if (group.memberIds.isEmpty) continue;
      final id = group.memberIds.first;
      final outer = startingGroups[id];
      if (outer == null || group.memberIds.length > outer.memberIds.length) {
        startingGroups[id] = group;
      }
    }
  }
  Fraction groupDuration(int start, Tuplet group) {
    var total = zero;
    for (final (offset, id) in group.memberIds.indexed) {
      final i = start + offset;
      if (i >= elements.length || elements[i].id != id) return zero;
      final scale = durationScale[id] ?? group.scale;
      total = total + elements[i].duration.toFraction() * scale;
    }
    return total;
  }

  for (final (index, el) in elements.indexed) {
    // A meter change must fall on a barline: close the current bar, switch
    // capacity, and mark the new bar. Anchored to the element id (like clef/key)
    // so it rides re-barring.
    final change = timeChanges[el.id];
    if (change != null && change != meter) {
      if (current.isNotEmpty) flush();
      meter = change;
      full = meter.toFraction();
      barTimeChange = change;
    }
    // A tuplet member fills the bar at its scaled (sounding) duration, not its
    // written one — 3 written eighths of a triplet occupy 2 eighths of the bar.
    final scale = durationScale[el.id];
    final d = scale == null
        ? el.duration.toFraction()
        : el.duration.toFraction() * scale;

    if (split && current.isNotEmpty) {
      if (filled >= capacity()) {
        flush();
      } else if (startingGroups[el.id] case final group?) {
        final total = groupDuration(index, group);
        if (total <= full && filled + total > capacity()) flush();
      }
    }

    if (!split || scale != null || filled + d <= capacity()) {
      if (filled > zero && filled + d > capacity()) flush();
      current.add(el);
      filled = filled + d;
      continue;
    }

    var plan = _splitDurations(d, capacity() - filled, full);
    if (plan == null && current.isNotEmpty) {
      // The short space left here may be unwritable even though a fresh
      // bar can hold the original duration (or an exact split of it).
      flush();
      if (d > full) plan = _splitDurations(d, full, full);
    }
    if (plan == null) {
      current.add(el);
      filled = filled + d;
      continue;
    }
    var pieceIndex = 0;
    for (final (bar, pieces) in plan.indexed) {
      if (bar > 0) flush();
      for (final (i, nd) in pieces.indexed) {
        final last = bar == plan.length - 1 && i == pieces.length - 1;
        final piece = _splitPiece(el, nd, pieceIndex, last: last);
        if (pieceIndex > 0 && el.id != null) {
          onContinuation?.call(piece.id!, el.id!);
        }
        current.add(piece);
        pieceIndex++;
        filled = filled + nd.toFraction();
      }
    }
  }
  if (current.isNotEmpty) flush();
  return bars;
}

/// Keep attack markings on the first piece. Every internal tie sustains all
/// chord tones. Only the last piece inherits the original outgoing ties.
MusicElement _splitPiece(
  MusicElement src,
  NoteDuration nd,
  int index, {
  required bool last,
}) {
  final baseId = src.id;
  final id = index == 0 || baseId == null ? baseId : '${baseId}s${index + 1}';
  if (src is RestElement) return RestElement(nd, id: id, hidden: src.hidden);
  final note = src as NoteElement;
  if (index == 0) {
    return note.copyWith(duration: nd, tieToNext: true, tiedPitches: const {});
  }
  return NoteElement(
    pitches: note.pitches,
    duration: nd,
    id: id,
    notehead: note.notehead,
    noteheadsByPitch: note.noteheadsByPitch,
    stemsDown: note.stemsDown,
    tieToNext: !last || note.tieToNext,
    tiedPitches: last ? note.tiedPitches : const {},
  );
}
