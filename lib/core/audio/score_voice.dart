import 'package:comet_beat/core/audio/score_performance.dart';
import 'package:comet_beat/core/notation/playing_state.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';

// Note-on velocity per dynamic level — mirrors crisp_notation_core's MIDI writer
// so the rendered dynamics match an exported MIDI. Gain is velocity/127, so the
// louder a mark the closer to unity; the caller's normalize restores overall
// level (relative dynamics are what matter). mf (80) → 0.63.
const Map<DynamicLevel, int> _dynamicVelocity = {
  DynamicLevel.pppp: 8,
  DynamicLevel.ppp: 20,
  DynamicLevel.pp: 33,
  DynamicLevel.p: 49,
  DynamicLevel.mp: 64,
  DynamicLevel.mf: 80,
  DynamicLevel.f: 96,
  DynamicLevel.ff: 112,
  DynamicLevel.fff: 122,
  DynamicLevel.ffff: 127,
  DynamicLevel.sf: 112,
  DynamicLevel.sfz: 118,
  DynamicLevel.sffz: 124,
  DynamicLevel.fz: 112,
  DynamicLevel.rf: 100,
  DynamicLevel.fp: 96,
};

/// Levels that accent one note rather than setting a lasting level (they don't
/// carry forward the way p/f/… do).
const Set<DynamicLevel> _momentary = {
  DynamicLevel.sf,
  DynamicLevel.sfz,
  DynamicLevel.sffz,
  DynamicLevel.fz,
  DynamicLevel.rf,
  DynamicLevel.fp,
};

enum CelloStroke { bowed, legato, pizzicato }

/// One simultaneous attack, or silence if [midis] is empty.
class ScoreStrike {
  const ScoreStrike(
    this.midis,
    this.ms, {
    this.stroke = CelloStroke.bowed,
    this.gain = 1,
    this.skipMs = 0,
    this.trimMs = 0,
  });

  final List<int> midis;
  final int ms;
  final CelloStroke stroke;
  final double gain;

  /// Portions of this attack outside a practice loop. Keep the original
  /// timing so sampled attacks and decaying strings resume mid-note.
  final int skipMs;
  final int trimMs;
  int get sourceMs => skipMs + ms + trimMs;
}

/// Resolve written state before repeats, mutes and loop selection. A slur
/// connects neighbours in one voice, including notes between its endpoints.
class ScorePhrasing {
  ScorePhrasing(Score score) {
    final dynamics = {
      for (final mark in score.dynamics) mark.elementId: mark.level,
    };
    final starts = <String, List<String>>{};
    for (final slur in score.slurs) {
      (starts[slur.startId] ??= []).add(slur.endId);
    }
    for (var voice = 0; voice < 4; voice++) {
      if (!score.measures.any((m) => m.voiceAt(voice).isNotEmpty)) continue;
      _states.addAll(playingStates(score, voice: voice));
      // Only a later endpoint in this voice can close a slur. Ignore
      // broken imports instead of connecting every remaining note.
      final upcoming = {
        if (starts.isNotEmpty)
          for (final m in score.measures)
            for (final e in m.voiceAt(voice).whereType<NoteElement>()) e.id,
      };
      final ends = <String>{};
      String? previous;
      var velocity = 80;
      var fifths = score.keySignature.fifths;
      for (final bar in score.measures) {
        fifths = bar.keyChange?.fifths ?? fifths;
        for (final e in bar.voiceAt(voice)) {
          if (e is RestElement) previous = null;
          if (e is! NoteElement) continue;
          _keys[e] = fifths;
          final id = e.id;
          final mark = dynamics[id];
          final marked = _dynamicVelocity[mark];
          if (marked != null && !_momentary.contains(mark)) velocity = marked;
          // Imported velocity wins on this note. A simultaneous lasting
          // dynamic still applies to subsequent notes in the same voice.
          var level =
              e.velocity ?? marked ?? (dynamics.isEmpty ? null : velocity);
          if (level != null) {
            if (e.articulations.contains(Articulation.accent)) level += 15;
            if (e.articulations.contains(Articulation.marcato)) level += 20;
            _gains[e] = level.clamp(0, 127) / 127;
          }
          if (id != null) {
            notes[id] = e;
            if (previous != null && ends.isNotEmpty) _joined[id] = previous;
            ends.remove(id);
            if (upcoming.remove(id) && starts.containsKey(id)) {
              ends.addAll(starts[id]!.where(upcoming.contains));
            }
          }
          previous = id;
        }
      }
    }
  }

  final notes = <String, NoteElement>{};
  final _gains = Map<NoteElement, double>.identity();
  final _keys = Map<NoteElement, int>.identity();
  final _states = <String, PlayingState>{};
  final _joined = <String, String>{};
}

/// Pitches attacked together share their original expression until release.
class _HeldChord {
  _HeldChord(this.head, this.pitches, this.onset, this.quarterMs, this.stroke);

  final NoteElement head;
  List<Pitch> pitches;
  final int onset;
  final int quarterMs;
  final CelloStroke stroke;
}

class _Stem {
  final strikes = <ScoreStrike>[];
  int end = 0;
}

/// A voice usually needs one stem. When just part of a chord sustains,
/// the held pitches overlap the next attack and need a parallel stem.
class ScoreVoice {
  ScoreVoice(
    this.phrasing, {
    this.shift = 0,
    this.fromMs = 0,
    this.untilMs,
  });

  final ScorePhrasing phrasing;
  final int shift;
  final int fromMs;
  final int? untilMs;
  final _stems = <_Stem>[];
  final _held = <_HeldChord>[];
  NoteElement? _last;
  int _cursor = 0;
  CelloStroke _stroke = CelloStroke.bowed;

  void add(
    NoteElement note, {
    required int onset,
    required int stop,
    required int quarterMs,
  }) {
    if (stop <= onset || stop <= _cursor || note.pitches.isEmpty) return;
    if (stop <= fromMs && !note.hasOutgoingTie) return;
    final prior = _last;
    final adjacent = prior != null && _cursor == onset;
    var fresh = note.pitches;
    if (adjacent && prior.hasOutgoingTie) {
      final carry = {
        for (final p in note.pitches)
          if (prior.tiesPitchToNext(p)) p,
      };
      if (carry.isEmpty) {
        _releaseAll();
      } else {
        for (var i = _held.length - 1; i >= 0; i--) {
          final group = _held[i];
          if (group.pitches.every(carry.contains)) continue;
          final released =
              group.pitches.where((p) => !carry.contains(p)).toList();
          _release(group, released);
          if (released.length == group.pitches.length) {
            _held.removeAt(i);
          } else {
            group.pitches = group.pitches.where(carry.contains).toList();
          }
        }
        fresh = note.pitches.where((p) => !carry.contains(p)).toList();
      }
    } else {
      _releaseAll();
    }

    // Follow ties beyond the window to resolve attack lengths. New notes
    // outside the window cannot contribute any sound to it.
    if (fresh.isNotEmpty && (untilMs == null || onset < untilMs!)) {
      final plucked = phrasing._states[note.id] == PlayingState.pizzicato;
      final joined = adjacent &&
          onset > fromMs &&
          !prior.articulations.contains(Articulation.staccato) &&
          prior.id != null &&
          phrasing._joined[note.id] == prior.id &&
          _stroke != CelloStroke.pizzicato;
      _stroke = plucked
          ? CelloStroke.pizzicato
          : joined
              ? CelloStroke.legato
              : CelloStroke.bowed;
      final start = onset < _cursor ? _cursor : onset;
      _held.add(_HeldChord(note, fresh, start, quarterMs, _stroke));
    }
    _last = note;
    _cursor = stop;
  }

  void _releaseAll() {
    for (final group in _held) {
      _release(group, group.pitches);
    }
    _held.clear();
  }

  // Clip after ties and ornaments have been resolved. Shortening the
  // written note first would restart a trill or replay a staccato attack.
  void _append(
    _Stem stem,
    int at,
    int ms,
    List<int> midis, {
    CelloStroke stroke = CelloStroke.bowed,
    double gain = 1,
  }) {
    final until = untilMs;
    final start = at < fromMs ? fromMs : at;
    final end = until != null && at + ms > until ? until : at + ms;
    if (end <= start) return;
    stem.strikes.add(
      ScoreStrike(
        midis,
        end - start,
        stroke: stroke,
        gain: gain,
        skipMs: start - at,
        trimMs: at + ms - end,
      ),
    );
  }

  _Stem _stemFor(int onset) {
    for (final stem in _stems) {
      if (stem.end <= onset) return stem;
    }
    final stem = _Stem();
    _stems.add(stem);
    return stem;
  }

  void _release(_HeldChord group, List<Pitch> pitches) {
    if (_cursor <= fromMs) return;
    final head = group.head;
    final onset = group.onset;
    // Reuse a free stem and pad any preceding gap. Stem count depends on
    // simultaneous sounding groups, independent of the number of bars.
    final stem = _stemFor(onset);
    if (onset > stem.end) _append(stem, stem.end, onset - stem.end, const []);
    stem.end = _cursor;
    final duration = _cursor - onset;
    final playMs = head.articulations.contains(Articulation.staccato)
        ? (duration * 0.55).round()
        : duration;
    final attacks = attacksFor(
      head,
      playMs,
      quarterMs: group.quarterMs,
      fifths: phrasing._keys[head] ?? 0,
    );
    for (final attack in attacks) {
      final delta = shift + attack.midi - head.pitches.first.midiNumber;
      _append(
        stem,
        onset + attack.atMs,
        attack.lengthMs,
        [for (final p in pitches) p.midiNumber + delta],
        stroke: attack.atMs > 0 && group.stroke == CelloStroke.legato
            ? CelloStroke.bowed
            : group.stroke,
        gain: phrasing._gains[head] ?? 1,
      );
    }
    if (playMs < duration) {
      _append(stem, onset + playMs, duration - playMs, const []);
    }
  }

  List<List<ScoreStrike>> finish() {
    _releaseAll();
    return [for (final stem in _stems) stem.strikes];
  }
}
