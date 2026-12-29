// lib/core/audio/loop_engine.dart
//
// Pure-Dart loop engine behind the Loop Mixer toy: a fixed set of 2-bar track
// patterns (all authored in C pentatonic, so any combination is consonant), an
// enabled set, and a mixdown of the enabled tracks to one seamless-looping WAV
// (offline-mix-then-loop: one player, one buffer → sample-accurate sync).
// Flutter-free, like synth.dart — unit-tested without a device.
//
// v2 (the groovebox ladder, PLAN.md): patterns are DATA (step grids), not
// closures — so variants, engraving, share tokens and generative variation all
// operate on one model. New: GrooveSpec (the whole groove as one serializable
// value), swing (off-eighth delay), per-track A/B/C variants, per-track
// levels, and a euclidean rhythm generator for drum patterns.
//
// Levels are combo-independent by design: each track carries an authored gain
// into mixStems' unit-peak-per-stem + soft-limiter mixdown, so toggling one
// card never changes how loud the others are. Renders are cached per spec so
// re-toggles are instant.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:characters/characters.dart';
import 'package:comet_beat/core/audio/crisp_dsp/biquad.dart';
import 'package:comet_beat/core/audio/crisp_dsp/modulated_delay.dart';
import 'package:comet_beat/core/audio/crisp_dsp/reverb.dart';
import 'package:comet_beat/core/audio/crisp_dsp/sample_edit.dart'
    show peakMagnitude;
import 'package:comet_beat/core/audio/fx/fx_chain.dart';
import 'package:comet_beat/core/audio/fx/fx_spec.dart';
import 'package:comet_beat/core/audio/loop_audio_fit.dart';
import 'package:comet_beat/core/audio/loop_automation.dart';
import 'package:comet_beat/core/audio/loop_instrument_render.dart'
    show renderCellsWithInstrument;
import 'package:comet_beat/core/audio/loop_style_recipes.dart';
import 'package:comet_beat/core/audio/loop_timing.dart';
import 'package:comet_beat/core/audio/loop_track_length.dart';
import 'package:comet_beat/core/audio/synth.dart';
import 'package:comet_beat/core/audio/tracker_engine.dart'
    show TrackerInstrument;
import 'package:comet_beat/core/audio/tracker_instrument_codec.dart'
    show instrumentFromJson, instrumentToJson, isSerializableInstrument;
import 'package:comet_beat/core/audio/wav_io.dart';
import 'package:comet_beat/core/licensing/license_obligations.dart';

export 'package:comet_beat/core/audio/loop_timing.dart';

/// An optional master send effect on the whole Loop Mixer output.
enum LoopSend { none, reverb, delay }

/// A5 — the two loop sends expressed in the shared [FxSpec] model, so a send
/// authored here can travel to the Audio Editor, Tracker, Instrument Builder or
/// Tab (and be tweaked or automated on the way).
///
/// Reproduces `_applySend`'s hardcoded params EXACTLY; `loop_send_fx_test.dart`
/// asserts that sample-for-sample. [LoopSend.none] has no spec — an empty chain
/// is dry.
FxSpec? fxForLoopSend(LoopSend send) => switch (send) {
      LoopSend.none => null,
      // No 'decay' key: reverbFx falls back to roomSize when it is absent, and
      // roomSize 0.6 / damping 0.4 are reverbFx's own defaults, which is what
      // `reverbFx(f, mix: 0.28)` has always used.
      LoopSend.reverb => const FxSpec(
          type: FxType.reverb,
          params: {'roomSize': 0.6, 'damping': 0.4, 'mix': 0.28},
        ),
      LoopSend.delay => const FxSpec(
          type: FxType.delay,
          params: {'delayMs': 300, 'feedback': 0.3, 'mix': 0.28},
        ),
    };

/// One melodic pattern cell: [midis] sounding for [steps] eighth-steps
/// (null or empty = rest). [velocity] is per-note dynamics 0..1 (1 = normal) —
/// soft/accent editing in the tune grid; it scales the note's synthesis gain.
///
/// Was a `({midis, steps})` record; promoted to a class to carry [velocity]
/// (and any future per-note attribute) while keeping value equality.
class PatternCell {
  const PatternCell({this.midis, required this.steps, this.velocity = 1.0});

  final List<int>? midis;
  final int steps;
  final double velocity;

  PatternCell copyWith({List<int>? midis, int? steps, double? velocity}) =>
      PatternCell(
        midis: midis ?? this.midis,
        steps: steps ?? this.steps,
        velocity: velocity ?? this.velocity,
      );

  @override
  bool operator ==(Object other) =>
      other is PatternCell &&
      other.steps == steps &&
      other.velocity == velocity &&
      _patternMidisEqual(other.midis, midis);

  @override
  int get hashCode =>
      Object.hash(steps, velocity, Object.hashAll(midis ?? const <int>[]));
}

bool _patternMidisEqual(List<int>? a, List<int>? b) {
  if (a == null || b == null) return a == b;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// A track's pattern for one 2-bar loop — data, renderable onto any timing.
sealed class LoopPattern {
  const LoopPattern();

  /// Render onto [timing]; pitched patterns shift every note by [transpose]
  /// semitones (drums ignore it), drum patterns render in [kit]'s timbre
  /// (pitched patterns ignore it).
  Float64List render(
    LoopTiming timing, {
    int transpose = 0,
    DrumKit kit = kDrumKitClean,
  });
}

/// A pitched pattern: cells laid back-to-back on the step grid.
class MelodicPattern extends LoopPattern {
  const MelodicPattern(this.instrument, this.cells);

  final Instrument instrument;

  /// Cell step counts must sum to [LoopTiming.totalSteps].
  final List<PatternCell> cells;

  @override
  Float64List render(
    LoopTiming timing, {
    int transpose = 0,
    DrumKit kit = kDrumKitClean,
  }) {
    assert(
      cells.fold<int>(0, (sum, c) => sum + c.steps) == timing.totalSteps,
      'pattern must fill its timing grid exactly',
    );
    return renderCells(cells, instrument, timing, transpose: transpose);
  }
}

/// Renders pitched [cells] back-to-back on [timing]'s step grid (any length —
/// the progression path renders 4 bars, authored patterns 2). Cell durations
/// come from boundary differences, so swing is applied and totals stay exact.
Float64List renderCells(
  List<PatternCell> cells,
  Instrument instrument,
  LoopTiming timing, {
  int transpose = 0,
}) {
  var step = 0;
  final segments = <Segment>[];
  for (final cell in cells) {
    segments.add(
      (
        freqs: [
          for (final m in cell.midis ?? const <int>[])
            midiToFrequency(m + transpose),
        ],
        ms: timing.boundaryMs(step + cell.steps) - timing.boundaryMs(step),
      ),
    );
    step += cell.steps;
  }
  final buffer = renderSegmentsRaw(segments, timbre: timbreFor(instrument));
  applyCellVelocities(buffer, cells, segments);
  return buffer;
}

/// Scales each cell's rendered samples by its [PatternCell.velocity] (per-note
/// dynamics). A note softer than its neighbours reads as quieter within the
/// stem; a uniform velocity is a no-op after the mixer's per-stem unit-peak
/// normalization (dynamics are relative). Shared by the plain and instrument
/// render paths so voiced tracks respect velocity too.
void applyCellVelocities(
  Float64List buffer,
  List<PatternCell> cells,
  List<Segment> segments,
) {
  var off = 0;
  for (var i = 0; i < segments.length && i < cells.length; i++) {
    final n = (segments[i].ms * kSampleRate) ~/ 1000;
    final v = cells[i].velocity.clamp(0.0, 1.0);
    if (v != 1.0) {
      final end = off + n < buffer.length ? off + n : buffer.length;
      for (var j = off; j < end; j++) {
        buffer[j] *= v;
      }
    }
    off += n;
  }
}

/// A pattern that IS audio: recorded PCM rather than notes to synthesise.
///
/// WS-L10. Every other [LoopPattern] describes music the engine then renders;
/// this one already IS the render. That is the whole of the change — an audio
/// track needs no new mix path, no second renderer and no parallel model,
/// because [_renderMix] only ever asked a track for a `Float64List`. It goes
/// through `mixStems` exactly like a synthesised stem, which means the per-track
/// level, the pan law, the D3 filter and every automation lane apply to it for
/// free rather than being reimplemented for audio.
///
/// [transpose] and [kit] are ignored: there are no notes to move and no drum
/// voices to re-timbre. Repitching a recording is a different feature (and a
/// destructive one), not a side effect of the groove's key.
class AudioPattern extends LoopPattern {
  AudioPattern(this.pcm);

  /// Mono float samples at [kSampleRate].
  final Float64List pcm;

  @override
  Float64List render(
    LoopTiming timing, {
    int transpose = 0,
    DrumKit kit = kDrumKitClean,
  }) =>
      fitAudioToLoop(pcm, timing.totalSamples);
}

/// An unpitched pattern: one boolean hit row per drum voice.
class DrumRowsPattern extends LoopPattern {
  const DrumRowsPattern(this.rows, {this.velocities});

  /// One entry per eighth note, for the full length of this pattern.
  final Map<Drum, List<bool>> rows;

  /// Optional per-hit dynamics 0..1 (1 = normal, lower = ghost), parallel to
  /// [rows]. Null (or a missing lane/step) = full — so a plain on/off pattern
  /// is unchanged and pre-accent share tokens/specs stay byte-identical.
  final Map<Drum, List<double>>? velocities;

  double _velAt(Drum drum, int step) {
    final v = velocities?[drum];
    if (v == null || step >= v.length) return 1.0;
    return v[step];
  }

  @override
  Float64List render(
    LoopTiming timing, {
    int transpose = 0,
    DrumKit kit = kDrumKitClean,
  }) {
    final hits = <(int, Drum)>[];
    final gains = <double>[];
    for (final MapEntry(key: drum, value: row) in rows.entries) {
      for (var step = 0; step < row.length; step++) {
        if (row[step]) {
          hits.add((timing.boundaryMs(step), drum));
          gains.add(_velAt(drum, step));
        }
      }
    }
    return renderDrumPattern(
      hits,
      totalMs: timing.totalMs,
      kit: kit,
      gains: gains,
    );
  }
}

/// Euclidean rhythm E([hits], [steps]): distributes hits as evenly as
/// possible (Bjorklund). [rotation] shifts the pattern earlier by that many
/// steps, letting callers pin the first hit where they want it.
List<bool> euclid(int hits, int steps, {int rotation = 0}) => [
      for (var i = 0; i < steps; i++)
        (((i + rotation) % steps + steps) % steps + 1) * hits ~/ steps >
            ((i + rotation) % steps + steps) % steps * hits ~/ steps,
    ];

/// Parses a drum row from a step string: `x` = hit, anything else = rest.
/// Authoring aid — `'x...x...x...x..x'` reads like a drum machine.
List<bool> stepRow(String pattern) =>
    [for (final ch in pattern.split('')) ch == 'x'];

/// The inverse of [stepRow] — used to carry captured beat rows in the share
/// token in the same drum-machine notation the patterns are authored in.
String rowToString(List<bool> row) =>
    [for (final hit in row) hit ? 'x' : '.'].join();

// --- Harmony: the chord-progression lane ---

/// A harmonic degree of C major the groove can sit on.
enum ChordDegree {
  i(0, [0, 4, 7], 'I'),
  ii(2, [0, 3, 7], 'ii'),
  iii(4, [0, 3, 7], 'iii'),
  iv(5, [0, 4, 7], 'IV'),
  v(7, [0, 4, 7], 'V'),
  vi(9, [0, 3, 7], 'vi');

  const ChordDegree(this.rootOffset, this.triad, this.label);

  /// Semitones of the chord root above C.
  final int rootOffset;

  /// Chord-tone intervals above the root (major or minor triad).
  final List<int> triad;

  final String label;
}

/// A 4-chord progression: one bar per chord → a 4-bar loop. The labels are
/// roman numerals — language-neutral, no l10n needed.
class Progression {
  const Progression(this.id, this.degrees);

  final String id;
  final List<ChordDegree> degrees;

  String get label => degrees.map((d) => d.label).join('–');
}

/// The offered progressions (the axis family — C pentatonic melodies work
/// over all of them).
const kProgressions = [
  Progression(
    'axis',
    [ChordDegree.i, ChordDegree.v, ChordDegree.vi, ChordDegree.iv],
  ),
  Progression(
    'classic',
    [ChordDegree.i, ChordDegree.iv, ChordDegree.v, ChordDegree.i],
  ),
  Progression(
    'ballad',
    [ChordDegree.vi, ChordDegree.iv, ChordDegree.i, ChordDegree.v],
  ),
  // A pentatonic melody stays consonant over all of these (the chords are
  // diatonic to C major); labels come from the roman numerals, so no l10n.
  Progression(
    'doowop',
    [ChordDegree.i, ChordDegree.vi, ChordDegree.iv, ChordDegree.v],
  ),
  Progression(
    'fifties',
    [ChordDegree.i, ChordDegree.vi, ChordDegree.ii, ChordDegree.v],
  ),
  Progression(
    'pachelbel',
    [ChordDegree.i, ChordDegree.v, ChordDegree.vi, ChordDegree.iii],
  ),
  Progression(
    'jazz',
    [ChordDegree.ii, ChordDegree.v, ChordDegree.i, ChordDegree.i],
  ),
  Progression(
    'blues',
    [ChordDegree.i, ChordDegree.iv, ChordDegree.i, ChordDegree.v],
  ),
  Progression(
    'emotional',
    [ChordDegree.i, ChordDegree.iii, ChordDegree.vi, ChordDegree.iv],
  ),
  Progression(
    'anthem',
    [ChordDegree.i, ChordDegree.iv, ChordDegree.vi, ChordDegree.v],
  ),
  Progression(
    'dreamy',
    [ChordDegree.iv, ChordDegree.i, ChordDegree.v, ChordDegree.vi],
  ),
  Progression(
    'cycle',
    [ChordDegree.vi, ChordDegree.ii, ChordDegree.v, ChordDegree.i],
  ),
  Progression(
    'rise',
    [ChordDegree.i, ChordDegree.ii, ChordDegree.iii, ChordDegree.iv],
  ),
  Progression(
    'epic',
    [ChordDegree.vi, ChordDegree.v, ChordDegree.iv, ChordDegree.v],
  ),
  Progression(
    'calm',
    [ChordDegree.i, ChordDegree.iii, ChordDegree.iv, ChordDegree.i],
  ),
  Progression(
    'wistful',
    [ChordDegree.vi, ChordDegree.iii, ChordDegree.iv, ChordDegree.i],
  ),
];

/// One bar of chord-relative cells: each cell's [tones] are chord-tone
/// indices (0 = root, 1 = third, 2 = fifth, 3 = root an octave up), resolved
/// per progression chord at render time. Step counts sum to one bar (8).
class ChordBar {
  const ChordBar(this.cells, {this.scaleSteps});

  final List<({List<int>? tones, int steps})> cells;

  /// Optional, parallel to [cells]: a nonzero entry moves that cell's (single)
  /// resolved note by that many C-major-pentatonic degrees — a passing or
  /// neighbour tone for generated melodies (see loop_style_recipes.dart), which
  /// only ever set it on off-beats so beats stay chord tones. Null (every
  /// authored bar) resolves exactly as before.
  final List<int>? scaleSteps;

  /// Resolves this bar onto [degree] as absolute midi cells. [baseMidi] is
  /// the C the roots build on; roots that would land above [foldAbove] fold
  /// down an octave (keeps the vi chord voiced low, like the authored vamp).
  List<PatternCell> resolve(
    ChordDegree degree, {
    required int baseMidi,
    required int foldAbove,
  }) {
    var root = baseMidi + degree.rootOffset;
    if (root > foldAbove) root -= 12;
    final shifts = scaleSteps;
    return [
      for (var i = 0; i < cells.length; i++)
        PatternCell(
          midis: cells[i].tones == null
              ? null
              : [
                  for (final t in cells[i].tones!)
                    shifts != null && i < shifts.length && shifts[i] != 0
                        ? pentatonicStep(
                            root + (t == 3 ? 12 : degree.triad[t]),
                            shifts[i],
                          )
                        : root + (t == 3 ? 12 : degree.triad[t]),
                ],
          steps: cells[i].steps,
        ),
    ];
  }
}

/// [midi] moved [degrees] notes along C major pentatonic (C D E G A) — up for
/// positive, down for negative. A start pitch outside the scale (F, B) counts
/// its first move as reaching the nearest scale tone in that direction.
int pentatonicStep(int midi, int degrees) {
  const penta = {0, 2, 4, 7, 9};
  var m = midi;
  final dir = degrees > 0 ? 1 : -1;
  for (var k = 0; k < degrees.abs(); k++) {
    do {
      m += dir;
    } while (!penta.contains(m % 12));
  }
  return m;
}

/// How a track plays in progression mode: chord-relative bar shapes (one per
/// variant) with its voicing register.
class ChordFollower {
  const ChordFollower({
    required this.instrument,
    required this.baseMidi,
    required this.foldAbove,
    required this.bars,
  });

  final Instrument instrument;
  final int baseMidi;
  final int foldAbove;

  /// One [ChordBar] per pattern variant (parallel to [LoopTrack.variants]).
  final List<ChordBar> bars;
}

/// One toggleable loop layer: an id (stable — used by l10n, tests and the
/// share token), an authored mix level, and its A/B/C pattern variants.
/// Tracks with a [chordFollower] re-voice per progression chord; the rest
/// tile their 2-bar pattern across the progression.
class LoopTrack {
  const LoopTrack({
    required this.id,
    required this.gain,
    required this.variants,
    this.chordFollower,
  });

  final String id;
  final double gain;

  /// At least one pattern; the card cycles through them (A → B → C → A).
  final List<LoopPattern> variants;

  final ChordFollower? chordFollower;

  bool get isPitched =>
      chordFollower != null || variants.any((v) => v is MelodicPattern);
}

/// The whole groove as one small serializable value: what's enabled, which
/// variant and level each track uses, tempo and swing. The engine is a pure
/// The tempo range the engine will accept. `LoopTiming.beatMs` is
/// `60000 ~/ tempoBpm`, so an unvalidated tempo divides by whatever arrives:
/// 0 threw IntegerDivisionByZeroException, a negative gave a negative
/// `totalSamples` (RangeError when allocating the mix buffer), >60000 collapsed
/// `beatMs` — and so `totalMs` — to 0 (modulo-by-zero in the playback ticker),
/// and 1 bpm rendered an 8-minute ~42 MB WAV synchronously. A share token is
/// user-pasteable free text, so this is untrusted input; every OTHER spec field
/// is already validated on the way in ([GrooveSpec.fromJson] / [applySpec]).
/// The UI only ever offers 75/100/120 (the values that keep the step grid
/// integral in both ms and samples).
const kMinTempoBpm = 40;
const kMaxTempoBpm = 240;

/// `spec → WAV` render (cached), which makes share tokens, save slots and
/// seam-swap scheduling trivial.
/// The pitch collection the pitched stems play in. Minor pentatonic reuses the
/// relative-major set (the same five notes a minor third up), so a groove in
/// minor is a rigid transposition of the authored C-major-pentatonic content —
/// every layer stays consonant for free (the "colour melody" rule).
enum GrooveScale { majorPentatonic, minorPentatonic }

class GrooveSpec {
  final LoopMeter meter;

  const GrooveSpec({
    this.meter = LoopMeter.fourFour,
    this.enabled = const {},
    this.variants = const {},
    this.levels = const {},
    this.pans = const {},
    this.filters = const {},
    this.trackSteps = const {},
    this.trackSwings = const {},
    this.automation = const {},
    this.extraTracks = const {},
    this.trackNames = const {},
    this.trackCredits = const {},
    this.tempoBpm = 100,
    this.swing = 0,
    this.progressionId,
    this.key = 0,
    this.scale = GrooveScale.majorPentatonic,
    this.kitId = 'clean',
    this.styleId = 'default',
    this.recipeId,
    this.recipeSeed = 0,
    this.trackPins = const {},
    this.userCells,
    this.userInstrument,
    this.beatRows,
    this.beatVels,
    this.trackOverrides,
    this.drumOverrides,
    this.drumOverrideVels,
    this.trackVoices,
  });

  final Set<String> enabled;
  final Map<String, int> variants;
  final Map<String, double> levels;

  /// Per-track stereo pan −1..1 (missing/0 = centre). Travels with save slots
  /// and share tokens like [levels].
  final Map<String, double> pans;

  /// Per-track filter −1 (dark) … 0 (off) … +1 (thin). Missing/0 = off. Travels
  /// like [levels] and [pans]: it is part of how a track sounds, not a live
  /// performance control like the MASTER filter, which stays out of the spec.
  final Map<String, double> filters;

  /// Per-track pattern length in eighth-steps (missing = the full 2-bar grid).
  ///
  /// Polymeter is not a performance control — it is the shape of the part, and
  /// a groove saved with a 3-step hat that comes back as a 16-step one is a
  /// different groove.
  final Map<String, int> trackSteps;

  /// Per-track swing (missing = follow the groove's global [swing]).
  ///
  /// Distinct from "the same value as the global one": a track can deliberately
  /// be set to the swing it would have followed anyway, and changing the
  /// groove's swing afterwards must not move it.
  final Map<String, double> trackSwings;

  /// Automation lanes: track id → parameter → one value per eighth-step.
  ///
  /// A1 specified this field, wrote the codec and tested it — and nothing ever
  /// carried it, so every lane a player drew was lost the moment they saved or
  /// shared. Absent for a groove with no lanes, which is why a lane is null
  /// rather than a flat lane everywhere else too.
  final AutomationLanes automation;

  /// Tracks the player added, id → the role they were made from (`'bass'` for a
  /// bass copy or a bass add), or the empty string for an empty track.
  ///
  /// Without this a groove could grow tracks but never save them: everything
  /// else here is keyed BY track id, and [LoopEngine.applySpec] drops ids it
  /// does not recognise — so a restored groove kept the settings of tracks that
  /// no longer existed and silently threw them away. Omitted when empty, so a
  /// groove using only the base band tokenises exactly as it did before.
  final Map<String, String> extraTracks;

  /// Player-given names override localized labels without changing track ids.
  final Map<String, String> trackNames;

  /// Save slots and share codes include muted material too.
  final Map<String, ScoreCredits> trackCredits;

  ScoreCredits get credits => ScoreCredits.shared(
        trackCredits.values.expand((credits) => credits.all),
      );

  final int tempoBpm;
  final double swing;

  /// Root pitch-class the groove is transposed to (0 = C … 11 = B).
  final int key;

  /// Major or minor pentatonic (minor = the relative-major set, +3 semitones).
  final GrooveScale scale;

  /// The drum-kit timbre id (a [kDrumKits] entry; 'clean' = the synth kit).
  final String kitId;

  /// The band-flavour id (a [kGrooveStyles] entry; 'default' = the original).
  final String styleId;

  /// A generated style ([kStyleRecipes] id) — when set it replaces [styleId]'s
  /// hand-authored band with the band [generateRecipeTracks] builds from
  /// ([recipeId], [recipeSeed]). Null for every groove made before the style
  /// catalog, which is why all three fields are omitted from the json then and
  /// old tokens decode exactly as before.
  final String? recipeId;

  /// The groove seed the generated band derives from.
  final int recipeSeed;

  /// Tracks pinned to their own (recipe, track-seed): a per-track dice roll,
  /// or a locked track carried across a whole-groove roll.
  final Map<String, RecipePin> trackPins;

  /// A [kProgressions] id, or null for the free 2-bar vamp.
  final String? progressionId;

  /// The sung user track's cells (see groove_capture.dart), if one exists —
  /// so a share token carries the singer's melody too.
  final List<PatternCell>? userCells;

  /// [Instrument] name the user track renders with.
  final String? userInstrument;

  /// The beatboxed drum rows (see beat_capture.dart) as step strings keyed
  /// by drum name — a share token carries the captured beat too.
  final Map<Drum, List<bool>>? beatRows;

  /// Optional per-hit dynamics for [beatRows] (parallel lists, 1 = normal).
  /// Only serialized when some hit is a ghost, so pre-accent tokens are
  /// byte-identical.
  final Map<Drum, List<double>>? beatVels;

  /// Symbolic edits replacing built-in pitched tracks. These must travel with
  /// save slots and share tokens just like the captured user tracks.
  final Map<String, List<PatternCell>>? trackOverrides;

  /// Edited hit-grids replacing built-in DRUM tracks (e.g. the 'drums' card),
  /// keyed by track id → drum-name → step string. Travels like [trackOverrides].
  final Map<String, Map<Drum, List<bool>>>? drumOverrides;

  /// Optional per-hit dynamics for [drumOverrides] (parallel lists, 1 = normal).
  final Map<String, Map<Drum, List<double>>>? drumOverrideVels;

  /// Serializable per-track instrument overrides. SoundFont references are
  /// intentionally omitted because their source file is not embedded here.
  final Map<String, TrackerInstrument>? trackVoices;

  /// The envelope (token prefix or project kind) must agree with the grid.
  /// Legacy readers cannot safely interpret a shorter pattern as 4/4.
  static GrooveSpec? fromEnvelope(
    Map<dynamic, dynamic> data, {
    required bool metered,
  }) {
    if (data.containsKey('meter') != metered) return null;
    final spec = GrooveSpec.fromJson(Map<String, dynamic>.from(data));
    return (spec.meter != LoopMeter.fourFour) == metered ? spec : null;
  }

  factory GrooveSpec.fromJson(Map<String, dynamic> json) {
    final meter = json.containsKey('meter')
        ? LoopMeter.fromSignature(json['meter'])
        : LoopMeter.fourFour;
    if (meter == null) throw const FormatException('Unknown groove meter');
    final width = meter.patternSteps;
    final spec = GrooveSpec(
      meter: meter,
      enabled: {...(json['e'] as List? ?? const []).cast<String>()},
      variants: {
        ...(json['v'] as Map? ?? const {})
            .cast<String, num>()
            .map((k, v) => MapEntry(k, v.toInt())),
      },
      levels: {
        ...(json['l'] as Map? ?? const {})
            .cast<String, num>()
            .map((k, v) => MapEntry(k, v.toDouble())),
      },
      pans: {
        ...(json['pn'] as Map? ?? const {})
            .cast<String, num>()
            .map((k, v) => MapEntry(k, v.toDouble().clamp(-1.0, 1.0))),
      },
      filters: {
        ...(json['fl'] as Map? ?? const {})
            .cast<String, num>()
            .map((k, v) => MapEntry(k, v.toDouble().clamp(-1.0, 1.0))),
      },
      trackSteps: _trackStepsFromJson(json['ts'], width),
      trackSwings: {
        ...(json['tw'] as Map? ?? const {})
            .cast<String, num>()
            .map((k, v) => MapEntry(k, v.toDouble().clamp(0.0, 0.6))),
      },
      automation: automationFromJson(json['au']),
      extraTracks: _extraTracksFromJson(json['xt']),
      trackNames: _trackNamesFromJson(json['xn']),
      trackCredits: {
        if (json['trackCredits'] case final Map<dynamic, dynamic> entries)
          for (final entry in entries.entries)
            if (entry.key is String && entry.value is Map)
              entry.key as String: ScoreCredits.fromJson(entry.value as Map),
      },
      // Untrusted: a hand-edited token must not divide the timing math by 0
      // (or by a negative). Clamped like `levels`/`swing` already are.
      tempoBpm:
          (json['t'] as num? ?? 100).toInt().clamp(kMinTempoBpm, kMaxTempoBpm),
      swing: (json['s'] as num? ?? 0).toDouble(),
      progressionId: json['p'] as String?,
      // Untrusted token: wrap the root into 0..11 rather than trust it.
      key: (((json['k'] as num? ?? 0).toInt() % 12) + 12) % 12,
      scale: json['sc'] == 'min'
          ? GrooveScale.minorPentatonic
          : GrooveScale.majorPentatonic,
      kitId: json['kt'] as String? ?? 'clean',
      styleId: json['st'] as String? ?? 'default',
      // Untrusted: an unknown recipe (a newer build's) falls back to the
      // style band rather than failing the whole token.
      recipeId: styleRecipeById(json['rc'] as String?)?.id,
      recipeSeed: switch (json['rs']) {
        final num n => n.toInt().clamp(0, kMaxRecipeSeed),
        _ => 0,
      },
      trackPins: _trackPinsFromJson(json['rp']),
      userCells: json['u'] is Map
          ? _cellsFromJson((json['u'] as Map)['c'], width)
          : null,
      userInstrument:
          json['u'] is Map ? (json['u'] as Map)['i'] as String? : null,
      beatRows: _beatRowsFromJson(json['b'], width),
      beatVels: _drumVelsFromJson(json['bv']),
      trackOverrides: _trackOverridesFromJson(json['o'], width),
      drumOverrides: _drumOverridesFromJson(json['dr'], width),
      drumOverrideVels: _drumOverrideVelsFromJson(json['drv']),
      trackVoices: _trackVoicesFromJson(json['iv']),
    );

    // Keep KU1's tolerant recovery of optional edits. KU2 must never turn
    // an incompatible edit into an empty track or a different preset.
    if (meter != LoopMeter.fourFour) {
      void checkMap(String key, Map<dynamic, dynamic>? decoded) {
        if (!json.containsKey(key)) return;
        final raw = json[key];
        if (raw is! Map || raw.length != (decoded?.length ?? 0)) {
          throw FormatException('Invalid groove field $key');
        }
      }

      if ((json.containsKey('u') && spec.userCells == null) ||
          (spec.recipeId == null &&
              (json.containsKey('rc') ||
                  json.containsKey('rp') ||
                  json.containsKey('rs'))) ||
          (spec.recipeId != null &&
              (json['rs'] is! int || json['rs'] != spec.recipeSeed))) {
        throw const FormatException('Incompatible groove data');
      }
      checkMap('rp', spec.trackPins);
      checkMap('b', spec.beatRows);
      checkMap('bv', spec.beatVels);
      checkMap('o', spec.trackOverrides);
      checkMap('dr', spec.drumOverrides);
      checkMap('drv', spec.drumOverrideVels);
      checkMap('au', spec.automation);
      for (final entry in spec.automation.entries) {
        final raw = (json['au'] as Map)[entry.key] as Map;
        if (raw.length != entry.value.length) {
          throw const FormatException('Invalid automation');
        }
      }
    }
    spec._validateGrid();
    return spec;
  }

  void _validateGrid() {
    final recipe = styleRecipeById(recipeId);
    if ((recipe != null && recipe.meter != meter) ||
        trackPins.values
            .any((pin) => styleRecipeById(pin.recipeId)?.meter != meter)) {
      throw const FormatException('Recipe or pin belongs to another meter');
    }
    if (meter == LoopMeter.fourFour) return;
    final width = meter.patternSteps;
    bool badCells(List<PatternCell> cells) =>
        cells.any((c) => c.steps <= 0) ||
        cells.fold<int>(0, (n, cell) => n + cell.steps) != width;
    if (styleId != 'default' ||
        (recipeId != null && recipe == null) ||
        (recipe == null && trackPins.isNotEmpty) ||
        (userCells != null && badCells(userCells!)) ||
        (trackOverrides?.values.any(badCells) ?? false) ||
        trackSteps.values.any((n) => n > width || !isLoopTrackLength(n))) {
      throw const FormatException('Incompatible groove grid');
    }

    void checkDrums(
      Map<Drum, List<bool>>? rows,
      Map<Drum, List<double>>? velocities,
    ) {
      if ((rows?.values.any((row) => row.length != width) ?? false) ||
          (velocities?.entries.any(
                (e) => rows?[e.key] == null || e.value.length != width,
              ) ??
              false)) {
        throw const FormatException('Incompatible drum grid');
      }
    }

    checkDrums(beatRows, beatVels);
    for (final id in {...?drumOverrides?.keys, ...?drumOverrideVels?.keys}) {
      checkDrums(drumOverrides?[id], drumOverrideVels?[id]);
    }
    for (final lanes in automation.values) {
      for (final lane in lanes.values) {
        if (lane.values.isEmpty ||
            lane.values.length > width * 2 ||
            lane.values.any((v) => !v.isFinite)) {
          throw const FormatException('Invalid automation lane');
        }
      }
    }
  }

  /// Compact json (defaults omitted) — the share token payload.
  Map<String, dynamic> toJson() => {
        if (meter != LoopMeter.fourFour) 'meter': meter.signature,
        'e': enabled.toList()..sort(),
        if (variants.values.any((v) => v != 0))
          'v': {
            for (final e in variants.entries)
              if (e.value != 0) e.key: e.value,
          },
        if (levels.values.any((l) => l != 1.0))
          'l': {
            for (final e in levels.entries)
              if (e.value != 1.0)
                e.key: double.parse(e.value.toStringAsFixed(2)),
          },
        // Omitted at centre so pre-pan `KU1.` tokens stay byte-identical.
        if (pans.values.any((p) => p != 0.0))
          'pn': {
            for (final e in pans.entries)
              if (e.value != 0.0)
                e.key: double.parse(e.value.toStringAsFixed(2)),
          },
        // Same rule again: omitted while every track is unfiltered.
        if (filters.values.any((f) => f != 0.0))
          'fl': {
            for (final e in filters.entries)
              if (e.value != 0.0)
                e.key: double.parse(e.value.toStringAsFixed(2)),
          },
        if (trackSteps.values.any((s) => s != meter.patternSteps))
          'ts': {
            for (final id in trackSteps.keys.toList()..sort())
              if (trackSteps[id] != meter.patternSteps) id: trackSteps[id],
          },
        if (trackSwings.isNotEmpty)
          'tw': {
            for (final id in trackSwings.keys.toList()..sort())
              id: double.parse(trackSwings[id]!.toStringAsFixed(2)),
          },
        // Lane values are NOT rounded on the way out, unlike the scalars above:
        // a lane is compared for equality when a spec is cached, and rounding a
        // value here would make a groove that had just been loaded differ from
        // the one that was saved.
        if (automation.values.any((p) => p.isNotEmpty))
          'au': automationToJson(automation),
        if (extraTracks.isNotEmpty)
          'xt': {
            for (final id in extraTracks.keys.toList()..sort())
              id: extraTracks[id],
          },
        if (trackCredits.isNotEmpty)
          'trackCredits': {
            for (final id in trackCredits.keys.toList()..sort())
              id: trackCredits[id]!.toJson(),
          },
        if (trackNames.isNotEmpty)
          'xn': {
            for (final id in trackNames.keys.toList()..sort())
              id: trackNames[id],
          },
        't': tempoBpm,
        if (swing != 0) 's': double.parse(swing.toStringAsFixed(2)),
        if (progressionId != null) 'p': progressionId,
        // Omitted at defaults so pre-key `KU1.` tokens stay byte-identical.
        if (key != 0) 'k': key,
        if (scale == GrooveScale.minorPentatonic) 'sc': 'min',
        if (kitId != 'clean') 'kt': kitId,
        if (styleId != 'default') 'st': styleId,
        if (recipeId != null) ...{
          'rc': recipeId,
          'rs': recipeSeed,
          if (trackPins.isNotEmpty)
            'rp': {
              for (final id in trackPins.keys.toList()..sort())
                id: trackPins[id].toString(),
            },
        },
        if (userCells != null)
          'u': {
            'c': _cellsToJson(userCells!),
            if (userInstrument != null) 'i': userInstrument,
          },
        if (beatRows != null)
          'b': {
            for (final e in beatRows!.entries) e.key.name: rowToString(e.value),
          },
        if (beatVels != null && _drumVelsHaveGhost(beatVels!))
          'bv': _drumVelsToJson(beatVels!),
        if (trackOverrides != null && trackOverrides!.isNotEmpty)
          'o': {
            for (final id in trackOverrides!.keys.toList()..sort())
              id: _cellsToJson(trackOverrides![id]!),
          },
        if (drumOverrides != null && drumOverrides!.isNotEmpty)
          'dr': {
            for (final id in drumOverrides!.keys.toList()..sort())
              id: {
                for (final e in drumOverrides![id]!.entries)
                  e.key.name: rowToString(e.value),
              },
          },
        if (drumOverrideVels != null &&
            drumOverrideVels!.values.any(_drumVelsHaveGhost))
          'drv': {
            for (final id in drumOverrideVels!.keys.toList()..sort())
              if (_drumVelsHaveGhost(drumOverrideVels![id]!))
                id: _drumVelsToJson(drumOverrideVels![id]!),
          },
        if (trackVoices != null && trackVoices!.isNotEmpty)
          'iv': {
            for (final id in trackVoices!.keys.toList()..sort())
              id: instrumentToJson(trackVoices![id]!),
          },
      };

  /// Canonical identity — the render-cache key.
  String get cacheKey => jsonEncode(toJson());
}

List<dynamic> _cellsToJson(List<PatternCell> cells) => [
      // 2-element [midis, steps] at full velocity keeps pre-velocity tokens
      // byte-identical; a soft/accent note adds a 3rd velocity element.
      for (final c in cells)
        if (c.velocity == 1.0)
          [c.midis, c.steps]
        else
          [c.midis, c.steps, double.parse(c.velocity.toStringAsFixed(2))],
    ];

/// Parses cells from token json; null on any structural violation (foreign
/// tokens must never crash or smuggle absurd data in).
List<PatternCell>? _cellsFromJson(dynamic json, int width) {
  if (json is! List) return null;
  final cells = <PatternCell>[];
  var total = 0;
  for (final entry in json) {
    if (entry is! List || entry.length < 2 || entry.length > 3) return null;
    final midisRaw = entry[0];
    final steps = entry[1];
    if (steps is! int || steps < 1) return null;
    var velocity = 1.0;
    if (entry.length == 3) {
      final v = entry[2];
      if (v is num) velocity = v.toDouble().clamp(0.0, 1.0);
    }
    List<int>? midis;
    if (midisRaw != null) {
      if (midisRaw is! List) return null;
      midis = [];
      for (final m in midisRaw) {
        if (m is! int || m < 0 || m > 127) return null;
        midis.add(m);
      }
    }
    cells.add(PatternCell(midis: midis, steps: steps, velocity: velocity));
    total += steps;
  }
  return total == width ? cells : null;
}

/// Parses built-in track overrides; malformed individual entries are ignored
/// so a damaged optional edit cannot invalidate an otherwise usable token.
Map<String, List<PatternCell>>? _trackOverridesFromJson(
  dynamic json,
  int width,
) {
  if (json is! Map) return null;
  final overrides = <String, List<PatternCell>>{};
  for (final MapEntry(:key, :value) in json.entries) {
    if (key is! String || key.isEmpty) continue;
    final cells = _cellsFromJson(value, width);
    if (cells != null) overrides[key] = cells;
  }
  return overrides.isEmpty ? null : overrides;
}

/// Parses per-track pattern lengths.
///
/// Only lengths in [kLoopTrackLengths] up to the pattern width keep the
/// rendered loop bounded. KU1 drops invalid lengths. KU2 rejects the token.
Map<String, int> _trackStepsFromJson(dynamic json, int width) {
  if (json == null) return const {};
  if (json is! Map) {
    if (width != kPatternSteps) {
      throw const FormatException('Invalid track lengths');
    }
    return const {};
  }
  final out = <String, int>{};
  for (final MapEntry(:key, :value) in json.entries) {
    if (key is! String || key.isEmpty) continue;
    if (width != kPatternSteps &&
        (value is! int || value > width || !isLoopTrackLength(value))) {
      throw const FormatException('Invalid track length');
    }
    if (value is! num) continue;
    final steps = value.toInt();
    if (steps != width && isLoopTrackLength(steps)) out[key] = steps;
  }
  return out;
}

/// Parses recipe track pins (id → `recipeId:seed`); malformed entries are
/// skipped so one bad pin cannot sink the token.
Map<String, RecipePin> _trackPinsFromJson(dynamic json) {
  if (json is! Map) return const {};
  final out = <String, RecipePin>{};
  for (final MapEntry(:key, :value) in json.entries) {
    if (key is! String || !kRecipeTrackIds.contains(key)) continue;
    final pin = RecipePin.tryParse(value);
    if (pin != null) out[key] = pin;
  }
  return out;
}

/// Parses the added-track roster (id → role id, `''` = an empty track).
///
/// Untrusted like every other token field: a non-string entry is skipped rather
/// than throwing, and an id is capped in length so a hostile token cannot make
/// the roster enormous. The role is NOT validated here — [LoopEngine.applySpec]
/// resolves it against the style actually in use and drops what it cannot find,
/// which is the only place that knows.
Map<String, String> _extraTracksFromJson(dynamic json) {
  if (json is! Map) return const {};
  final out = <String, String>{};
  for (final MapEntry(:key, :value) in json.entries) {
    if (key is! String || key.isEmpty || key.length > 64) continue;
    if (value is! String || value.length > 64) continue;
    out[key] = value;
  }
  return out;
}

/// Parses player-given track names. Length-capped for the same reason, and
/// trimmed so a name of pure whitespace reads as no name at all.
Map<String, String> _trackNamesFromJson(dynamic json) {
  if (json is! Map) return const {};
  final out = <String, String>{};
  for (final MapEntry(:key, :value) in json.entries) {
    if (key is! String || key.isEmpty || key.length > 64) continue;
    if (value is! String) continue;
    final name = value.trim();
    if (name.isEmpty ||
        name.characters.length > LoopEngine.maxTrackNameLength) {
      continue;
    }
    out[key] = name;
  }
  return out;
}

/// Parses embedded track voices defensively. Unsupported or malformed voices
/// are skipped; a share token must remain usable even if it came from a newer
/// app version with an instrument type this build cannot decode.
Map<String, TrackerInstrument>? _trackVoicesFromJson(dynamic json) {
  if (json is! Map) return null;
  final voices = <String, TrackerInstrument>{};
  for (final MapEntry(:key, :value) in json.entries) {
    if (key is! String || key.isEmpty || value is! Map) continue;
    try {
      voices[key] = instrumentFromJson(value.cast<String, dynamic>());
    } catch (_) {
      // Ignore one unavailable voice rather than rejecting the whole groove.
    }
  }
  return voices.isEmpty ? null : voices;
}

/// True if any lane carries a non-full (ghost/accent) hit — the gate for
/// emitting velocity json at all, so a plain on/off beat stays byte-identical.
bool _drumVelsHaveGhost(Map<Drum, List<double>> vels) =>
    vels.values.any((row) => row.any((v) => v != 1.0));

/// Per-lane velocity lists → json, dropping lanes that are all-normal.
Map<String, dynamic> _drumVelsToJson(Map<Drum, List<double>> vels) => {
      for (final e in vels.entries)
        if (e.value.any((v) => v != 1.0))
          e.key.name: [
            for (final v in e.value) double.parse(v.toStringAsFixed(2)),
          ],
    };

/// Parses per-lane velocity lists from token json; null on structural
/// violation (a foreign token must never crash or smuggle data). Values are
/// clamped to 0..1.
Map<Drum, List<double>>? _drumVelsFromJson(dynamic json) {
  if (json is! Map) return null;
  final out = <Drum, List<double>>{};
  for (final MapEntry(:key, :value) in json.entries) {
    final drum = Drum.values.asNameMap()[key];
    if (drum == null || value is! List) return null;
    out[drum] = [
      for (final v in value)
        if (v is num) v.toDouble().clamp(0.0, 1.0) else 1.0,
    ];
  }
  return out.isEmpty ? null : out;
}

/// Per-track drum-override velocities from token json (id → {drum: [vels]}).
Map<String, Map<Drum, List<double>>>? _drumOverrideVelsFromJson(dynamic json) {
  if (json is! Map) return null;
  final out = <String, Map<Drum, List<double>>>{};
  for (final MapEntry(:key, :value) in json.entries) {
    if (key is! String) return null;
    final vels = _drumVelsFromJson(value);
    if (vels != null) out[key] = vels;
  }
  return out.isEmpty ? null : out;
}

/// Parses beat rows from token json; null on any structural violation.
Map<Drum, List<bool>>? _beatRowsFromJson(dynamic json, int width) {
  if (json is! Map) return null;
  final rows = <Drum, List<bool>>{};
  for (final MapEntry(:key, :value) in json.entries) {
    final drum = Drum.values.asNameMap()[key];
    if (drum == null || value is! String || value.length != width) {
      return null;
    }
    rows[drum] = stepRow(value);
  }
  return rows.isEmpty ? null : rows;
}

/// Per-track drum overrides from token json (id → {drum: stepString}); null on
/// any structural violation (a foreign token must never crash or smuggle data).
Map<String, Map<Drum, List<bool>>>? _drumOverridesFromJson(
  dynamic json,
  int width,
) {
  if (json is! Map) return null;
  final out = <String, Map<Drum, List<bool>>>{};
  for (final MapEntry(:key, :value) in json.entries) {
    if (key is! String) return null;
    final rows = _beatRowsFromJson(value, width);
    if (rows != null) out[key] = rows;
  }
  return out.isEmpty ? null : out;
}

/// Groove share token: `KU1.` (4/4) or `KU2.` (explicit meter) + url-safe base64 of the spec's compact json.
/// Small enough to paste into any chat, fully serverless (matches the app's
/// everything-on-device stance).
String encodeGrooveToken(GrooveSpec spec) {
  final prefix = spec.meter == LoopMeter.fourFour ? 'KU1.' : 'KU2.';
  return '$prefix${base64UrlEncode(utf8.encode(jsonEncode(spec.toJson())))}';
}

/// Parses a share token back to a [GrooveSpec]; null for anything invalid
/// (wrong prefix, broken base64/json) — never throws on foreign input.
GrooveSpec? decodeGrooveToken(String token) {
  final trimmed = token.trim();
  final metered = trimmed.startsWith('KU2.');
  if (!metered && !trimmed.startsWith('KU1.')) return null;
  try {
    final json = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(trimmed.substring(4)))),
    );
    if (json is! Map<String, dynamic>) return null;
    return GrooveSpec.fromEnvelope(json, metered: metered);
  } catch (_) {
    return null;
  }
}

// --- The authored content: everything in C pentatonic (C D E G A) ---

const _c2 = 36, _e2 = 40, _g2 = 43, _a2 = 45, _c3 = 48, _g3 = 55, _a3 = 57;
const _c4 = 60, _d4 = 62, _e4 = 64, _g4 = 67, _a4 = 69;
const _g5 = 79, _a5 = 81, _c6 = 84;

const _aMin = [_a3, _c4, _e4];
const _cMaj = [_c4, _e4, _g4];

/// The Loop Mixer's built-in band. Order = display order on the screen.
final List<LoopTrack> kLoopMixerTracks = [
  LoopTrack(
    id: 'drums',
    gain: 0.50,
    variants: [
      // A — straight backbeat with a pickup kick leaning into the wrap.
      DrumRowsPattern({
        Drum.kick: stepRow('x...x...x...x..x'),
        Drum.snare: stepRow('..x...x...x...x.'),
        Drum.hat: stepRow('.x.x.x.x.x.x.x.x'),
      }),
      // B — euclidean kick E(3,8) per bar under running hats.
      DrumRowsPattern({
        Drum.kick: [
          ...euclid(3, 8, rotation: 2),
          ...euclid(3, 8, rotation: 2),
        ],
        Drum.snare: stepRow('....x.......x...'),
        Drum.hat: stepRow('xxxxxxxxxxxxxxxx'),
      }),
      // C — half-time: wide kick/snare, quarter-note hats.
      DrumRowsPattern({
        Drum.kick: stepRow('x.........x.....'),
        Drum.snare: stepRow('........x.......'),
        Drum.hat: stepRow('x.x.x.x.x.x.x.x.'),
      }),
      // D — busy syncopated kick under running 16th hats.
      DrumRowsPattern({
        Drum.kick: stepRow('x..x..x.x..x..x.'),
        Drum.snare: stepRow('....x.......x...'),
        Drum.hat: stepRow('xxxxxxxxxxxxxxxx'),
      }),
    ],
  ),
  const LoopTrack(
    id: 'bass',
    gain: 0.55,
    // In progression mode the bass re-voices per chord: root motion (A),
    // octave pump (B), syncopated root+fifth (C) — mirrors the vamp variants.
    chordFollower: ChordFollower(
      instrument: Instrument.cello,
      baseMidi: 36, // C2 register
      foldAbove: 45, // keep every root at or below A2
      bars: [
        ChordBar([
          (tones: [0], steps: 2),
          (tones: [0], steps: 2),
          (tones: [2], steps: 2),
          (tones: [0], steps: 2),
        ]),
        ChordBar([
          (tones: [0], steps: 1),
          (tones: [3], steps: 1),
          (tones: [0], steps: 1),
          (tones: [3], steps: 1),
          (tones: [0], steps: 1),
          (tones: [3], steps: 1),
          (tones: [0], steps: 1),
          (tones: [3], steps: 1),
        ]),
        ChordBar([
          (tones: [0], steps: 3),
          (tones: null, steps: 1),
          (tones: [2], steps: 2),
          (tones: [0], steps: 2),
        ]),
      ],
    ),
    variants: [
      // A — root-motion quarters.
      MelodicPattern(Instrument.cello, [
        PatternCell(midis: [_c2], steps: 2),
        PatternCell(midis: [_c2], steps: 2),
        PatternCell(midis: [_g2], steps: 2),
        PatternCell(midis: [_a2], steps: 2),
        PatternCell(midis: [_e2], steps: 2),
        PatternCell(midis: [_g2], steps: 2),
        PatternCell(midis: [_a2], steps: 2),
        PatternCell(midis: [_g2], steps: 2),
      ]),
      // B — octave-pump eighths.
      MelodicPattern(Instrument.cello, [
        PatternCell(midis: [_c2], steps: 1),
        PatternCell(midis: [_c3], steps: 1),
        PatternCell(midis: [_c2], steps: 1),
        PatternCell(midis: [_c3], steps: 1),
        PatternCell(midis: [_g2], steps: 1),
        PatternCell(midis: [_g3], steps: 1),
        PatternCell(midis: [_a2], steps: 1),
        PatternCell(midis: [_a3], steps: 1),
        PatternCell(midis: [_a2], steps: 1),
        PatternCell(midis: [_a3], steps: 1),
        PatternCell(midis: [_a2], steps: 1),
        PatternCell(midis: [_a3], steps: 1),
        PatternCell(midis: [_g2], steps: 1),
        PatternCell(midis: [_g3], steps: 1),
        PatternCell(midis: [_e2], steps: 1),
        PatternCell(midis: [_g2], steps: 1),
      ]),
      // C — syncopated dotted-quarter feel.
      MelodicPattern(Instrument.cello, [
        PatternCell(midis: [_c2], steps: 3),
        PatternCell(steps: 1),
        PatternCell(midis: [_g2], steps: 2),
        PatternCell(midis: [_a2], steps: 2),
        PatternCell(midis: [_c2], steps: 3),
        PatternCell(steps: 1),
        PatternCell(midis: [_a2], steps: 2),
        PatternCell(midis: [_g2], steps: 2),
      ]),
      // D — a rising-then-falling pentatonic walk in steady quarters.
      MelodicPattern(Instrument.cello, [
        PatternCell(midis: [_c2], steps: 2),
        PatternCell(midis: [_e2], steps: 2),
        PatternCell(midis: [_g2], steps: 2),
        PatternCell(midis: [_a2], steps: 2),
        PatternCell(midis: [_g2], steps: 2),
        PatternCell(midis: [_e2], steps: 2),
        PatternCell(midis: [_c2], steps: 2),
        PatternCell(midis: [_g2], steps: 2),
      ]),
    ],
  ),
  const LoopTrack(
    id: 'chords',
    gain: 0.30,
    // Progression mode: the pad/stabs/arpeggio re-voice on each chord.
    chordFollower: ChordFollower(
      instrument: Instrument.flute,
      baseMidi: 60, // C4 register
      foldAbove: 67, // vi folds down to A3, like the authored vamp voicing
      bars: [
        ChordBar([
          (tones: [0, 1, 2], steps: 8),
        ]),
        ChordBar([
          (tones: null, steps: 1),
          (tones: [0, 1, 2], steps: 1),
          (tones: null, steps: 2),
          (tones: [0, 1, 2], steps: 1),
          (tones: null, steps: 3),
        ]),
        ChordBar([
          (tones: [0], steps: 1),
          (tones: [1], steps: 1),
          (tones: [2], steps: 1),
          (tones: [1], steps: 1),
          (tones: [0], steps: 1),
          (tones: [1], steps: 1),
          (tones: [2], steps: 1),
          (tones: [1], steps: 1),
        ]),
      ],
    ),
    variants: [
      // A — held pads: C major, then A minor.
      MelodicPattern(Instrument.flute, [
        PatternCell(midis: _cMaj, steps: 8),
        PatternCell(midis: _aMin, steps: 8),
      ]),
      // B — off-beat stabs.
      MelodicPattern(Instrument.piano, [
        PatternCell(steps: 1),
        PatternCell(midis: _cMaj, steps: 1),
        PatternCell(steps: 2),
        PatternCell(midis: _cMaj, steps: 1),
        PatternCell(steps: 3),
        PatternCell(steps: 1),
        PatternCell(midis: _aMin, steps: 1),
        PatternCell(steps: 2),
        PatternCell(midis: _aMin, steps: 1),
        PatternCell(steps: 3),
      ]),
      // C — arpeggiated eighths.
      MelodicPattern(Instrument.piano, [
        PatternCell(midis: [_c4], steps: 1),
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(midis: [_g4], steps: 1),
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(midis: [_c4], steps: 1),
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(midis: [_g4], steps: 1),
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(midis: [_a3], steps: 1),
        PatternCell(midis: [_c4], steps: 1),
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(midis: [_c4], steps: 1),
        PatternCell(midis: [_a3], steps: 1),
        PatternCell(midis: [_c4], steps: 1),
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(midis: [_c4], steps: 1),
      ]),
    ],
  ),
  const LoopTrack(
    id: 'melody',
    gain: 0.40,
    variants: [
      // A — the v1 riff.
      MelodicPattern(Instrument.piano, [
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(midis: [_g4], steps: 1),
        PatternCell(midis: [_a4], steps: 1),
        PatternCell(steps: 1),
        PatternCell(midis: [_g4], steps: 1),
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(midis: [_d4], steps: 2),
        PatternCell(midis: [_c4], steps: 1),
        PatternCell(midis: [_d4], steps: 1),
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(midis: [_g4], steps: 1),
        PatternCell(midis: [_a4], steps: 2),
        PatternCell(midis: [_g4], steps: 1),
        PatternCell(midis: [_e4], steps: 1),
      ]),
      // B — an answering phrase with held notes.
      MelodicPattern(Instrument.piano, [
        PatternCell(midis: [_g4], steps: 2),
        PatternCell(midis: [_a4], steps: 1),
        PatternCell(midis: [_g4], steps: 1),
        PatternCell(midis: [_e4], steps: 2),
        PatternCell(midis: [_d4], steps: 2),
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(midis: [_d4], steps: 1),
        PatternCell(midis: [_c4], steps: 2),
        PatternCell(midis: [_d4], steps: 2),
        PatternCell(midis: [_e4], steps: 2),
      ]),
      // C — a sparse call.
      MelodicPattern(Instrument.piano, [
        PatternCell(midis: [_e4], steps: 1),
        PatternCell(steps: 3),
        PatternCell(midis: [_g4], steps: 1),
        PatternCell(steps: 3),
        PatternCell(midis: [_a4], steps: 1),
        PatternCell(steps: 3),
        PatternCell(midis: [_g4], steps: 1),
        PatternCell(steps: 3),
      ]),
    ],
  ),
  LoopTrack(
    id: 'sparkle',
    gain: 0.28,
    variants: [
      // A — rare high dings.
      const MelodicPattern(Instrument.musicBox, [
        PatternCell(steps: 2),
        PatternCell(midis: [_c6], steps: 1),
        PatternCell(steps: 3),
        PatternCell(midis: [_a5], steps: 1),
        PatternCell(steps: 1),
        PatternCell(steps: 2),
        PatternCell(midis: [_g5], steps: 1),
        PatternCell(steps: 3),
        PatternCell(midis: [_c6], steps: 1),
        PatternCell(steps: 1),
      ]),
      // B — a running high arpeggio.
      MelodicPattern(Instrument.musicBox, [
        for (var i = 0; i < 4; i++) ...const [
          PatternCell(midis: [_c6], steps: 1),
          PatternCell(midis: [_a5], steps: 1),
          PatternCell(midis: [_g5], steps: 1),
          PatternCell(midis: [_a5], steps: 1),
        ],
      ]),
      // C — one ding per bar.
      const MelodicPattern(Instrument.musicBox, [
        PatternCell(steps: 7),
        PatternCell(midis: [_c6], steps: 1),
        PatternCell(steps: 7),
        PatternCell(midis: [_g5], steps: 1),
      ]),
    ],
  ),
];

// --- Styles: alternate whole-band pattern sets ("many flavours") ---
//
// A [GrooveStyle] re-points the five cards at a different pattern set and biases
// the tempo/swing/kit/scale toward that flavour. Every style keeps the SAME
// track ids (so enabled/variant/level state carries across a switch) and every
// pitched note stays in the C-pentatonic set, so any combination is consonant —
// the same guarantee the key/scale transposition then preserves.

/// A driving four-on-the-floor band: kick every beat, octave-pump bass, stabby
/// pad, bright hook.
final List<LoopTrack> _fourTracks = [
  LoopTrack(
    id: 'drums',
    gain: 0.50,
    variants: [
      DrumRowsPattern({
        Drum.kick: stepRow('x.x.x.x.x.x.x.x.'),
        Drum.snare: stepRow('..x...x...x...x.'),
        Drum.hat: stepRow('.x.x.x.x.x.x.x.x'),
      }),
      DrumRowsPattern({
        Drum.kick: stepRow('x.x.x.x.x.x.x.x.'),
        Drum.clap: stepRow('..x...x...x...x.'),
        Drum.hat: stepRow('xxxxxxxxxxxxxxxx'),
      }),
    ],
  ),
  const LoopTrack(
    id: 'bass',
    gain: 0.55,
    chordFollower: ChordFollower(
      instrument: Instrument.cello,
      baseMidi: 36,
      foldAbove: 45,
      bars: [
        ChordBar([
          (tones: [0], steps: 1),
          (tones: [3], steps: 1),
          (tones: [0], steps: 1),
          (tones: [3], steps: 1),
          (tones: [0], steps: 1),
          (tones: [3], steps: 1),
          (tones: [0], steps: 1),
          (tones: [3], steps: 1),
        ]),
      ],
    ),
    variants: [
      MelodicPattern(Instrument.cello, [
        PatternCell(midis: [_c2], steps: 1),
        PatternCell(midis: [_c3], steps: 1), //
        PatternCell(midis: [_c2], steps: 1),
        PatternCell(midis: [_c3], steps: 1),
        PatternCell(midis: [_g2], steps: 1),
        PatternCell(midis: [_g3], steps: 1),
        PatternCell(midis: [_g2], steps: 1),
        PatternCell(midis: [_g3], steps: 1),
        PatternCell(midis: [_a2], steps: 1),
        PatternCell(midis: [_a3], steps: 1),
        PatternCell(midis: [_a2], steps: 1),
        PatternCell(midis: [_a3], steps: 1),
        PatternCell(midis: [_g2], steps: 1),
        PatternCell(midis: [_g3], steps: 1),
        PatternCell(midis: [_e2], steps: 1),
        PatternCell(midis: [_g2], steps: 1),
      ]),
      MelodicPattern(Instrument.cello, [
        PatternCell(midis: [_c2], steps: 2),
        PatternCell(midis: [_c2], steps: 2), //
        PatternCell(midis: [_g2], steps: 2),
        PatternCell(midis: [_a2], steps: 2),
        PatternCell(midis: [_c2], steps: 2),
        PatternCell(midis: [_c2], steps: 2),
        PatternCell(midis: [_a2], steps: 2),
        PatternCell(midis: [_g2], steps: 2),
      ]),
    ],
  ),
  const LoopTrack(
    id: 'chords',
    gain: 0.30,
    chordFollower: ChordFollower(
      instrument: Instrument.flute,
      baseMidi: 60,
      foldAbove: 67,
      bars: [
        ChordBar([
          (tones: [0, 1, 2], steps: 2),
          (tones: null, steps: 2),
          (tones: [0, 1, 2], steps: 2),
          (tones: null, steps: 2),
        ]),
      ],
    ),
    variants: [
      MelodicPattern(Instrument.flute, [
        PatternCell(midis: [_c4, _e4, _g4], steps: 2),
        PatternCell(steps: 2), //
        PatternCell(midis: [_c4, _e4, _g4], steps: 2),
        PatternCell(steps: 2),
        PatternCell(midis: [_a3, _c4, _e4], steps: 2),
        PatternCell(steps: 2),
        PatternCell(midis: [_a3, _c4, _e4], steps: 2),
        PatternCell(steps: 2),
      ]),
      MelodicPattern(Instrument.flute, [
        PatternCell(midis: [_c4, _e4, _g4], steps: 8),
        PatternCell(midis: [_a3, _c4, _e4], steps: 8),
      ]),
    ],
  ),
  const LoopTrack(
    id: 'melody',
    gain: 0.34,
    variants: [
      MelodicPattern(Instrument.piano, [
        PatternCell(midis: [_e4], steps: 2),
        PatternCell(midis: [_g4], steps: 2), //
        PatternCell(midis: [_a4], steps: 2),
        PatternCell(midis: [_g4], steps: 2),
        PatternCell(midis: [_e4], steps: 2),
        PatternCell(midis: [_c4], steps: 2),
        PatternCell(midis: [_d4], steps: 2),
        PatternCell(midis: [_e4], steps: 2),
      ]),
      MelodicPattern(Instrument.piano, [
        PatternCell(midis: [_g4], steps: 4),
        PatternCell(midis: [_a4], steps: 4), //
        PatternCell(midis: [_g4], steps: 4),
        PatternCell(midis: [_e4], steps: 4),
      ]),
    ],
  ),
  LoopTrack(
    id: 'sparkle',
    gain: 0.26,
    variants: [
      const MelodicPattern(Instrument.musicBox, [
        PatternCell(midis: [_c6], steps: 1),
        PatternCell(steps: 3), //
        PatternCell(midis: [_a5], steps: 1), PatternCell(steps: 3),
        PatternCell(midis: [_g5], steps: 1), PatternCell(steps: 3),
        PatternCell(midis: [_c6], steps: 1), PatternCell(steps: 3),
      ]),
      MelodicPattern(Instrument.musicBox, [
        for (var i = 0; i < 4; i++) ...[
          const PatternCell(midis: [_c6], steps: 1),
          const PatternCell(midis: [_a5], steps: 1), //
          const PatternCell(midis: [_g5], steps: 1),
          const PatternCell(midis: [_a5], steps: 1),
        ],
      ]),
    ],
  ),
];

/// A laid-back lo-fi band: sparse kick, long mellow roots, warm pad, gentle
/// sparse melody.
final List<LoopTrack> _chillTracks = [
  LoopTrack(
    id: 'drums',
    gain: 0.46,
    variants: [
      DrumRowsPattern({
        Drum.kick: stepRow('x.......x..x....'),
        Drum.snare: stepRow('....x.......x...'),
        Drum.hat: stepRow('x.x.x.x.x.x.x.x.'),
      }),
      DrumRowsPattern({
        Drum.kick: stepRow('x.......x.......'),
        Drum.rim: stepRow('....x.......x...'),
        Drum.hat: stepRow('..x...x...x...x.'),
      }),
    ],
  ),
  const LoopTrack(
    id: 'bass',
    gain: 0.52,
    chordFollower: ChordFollower(
      instrument: Instrument.cello,
      baseMidi: 36,
      foldAbove: 45,
      bars: [
        ChordBar([
          (tones: [0], steps: 4),
          (tones: [2], steps: 4),
        ]),
      ],
    ),
    variants: [
      MelodicPattern(Instrument.cello, [
        PatternCell(midis: [_c2], steps: 4),
        PatternCell(midis: [_g2], steps: 4), //
        PatternCell(midis: [_a2], steps: 4),
        PatternCell(midis: [_g2], steps: 4),
      ]),
      MelodicPattern(Instrument.cello, [
        PatternCell(midis: [_c2], steps: 6),
        PatternCell(steps: 2), //
        PatternCell(midis: [_a2], steps: 6), PatternCell(steps: 2),
      ]),
    ],
  ),
  const LoopTrack(
    id: 'chords',
    gain: 0.28,
    chordFollower: ChordFollower(
      instrument: Instrument.flute,
      baseMidi: 60,
      foldAbove: 67,
      bars: [
        ChordBar([
          (tones: [0, 1, 2], steps: 8),
        ]),
      ],
    ),
    variants: [
      MelodicPattern(Instrument.flute, [
        PatternCell(midis: [_c4, _e4, _g4], steps: 8),
        PatternCell(midis: [_a3, _c4, _e4], steps: 8),
      ]),
      MelodicPattern(Instrument.flute, [
        PatternCell(midis: [_e4, _g4], steps: 8),
        PatternCell(midis: [_c4, _e4], steps: 8),
      ]),
    ],
  ),
  const LoopTrack(
    id: 'melody',
    gain: 0.32,
    variants: [
      MelodicPattern(Instrument.musicBox, [
        PatternCell(midis: [_g4], steps: 4),
        PatternCell(midis: [_e4], steps: 4), //
        PatternCell(midis: [_a4], steps: 4),
        PatternCell(midis: [_g4], steps: 4),
      ]),
      MelodicPattern(Instrument.musicBox, [
        PatternCell(steps: 2),
        PatternCell(midis: [_e4], steps: 2), //
        PatternCell(midis: [_g4], steps: 4),
        PatternCell(steps: 2), PatternCell(midis: [_a4], steps: 2),
        PatternCell(midis: [_g4], steps: 4),
      ]),
    ],
  ),
  const LoopTrack(
    id: 'sparkle',
    gain: 0.24,
    variants: [
      MelodicPattern(Instrument.musicBox, [
        PatternCell(steps: 7),
        PatternCell(midis: [_c6], steps: 1), //
        PatternCell(steps: 7), PatternCell(midis: [_g5], steps: 1),
      ]),
      MelodicPattern(Instrument.musicBox, [
        PatternCell(midis: [_a5], steps: 4),
        PatternCell(steps: 4), //
        PatternCell(midis: [_g5], steps: 4), PatternCell(steps: 4),
      ]),
    ],
  ),
];

/// Master inserts are saved alongside the groove on the timeline. They
/// stay outside the share token and must still distinguish cached audio,
/// undo states and consecutive recorded passes.
String loopMasterFxKey(List<FxSpec> chain) =>
    chain.isEmpty ? '' : jsonEncode([for (final fx in chain) fx.toJson()]);

/// Undo keeps references to the original tracks, including session-only PCM.
/// Saving or sharing still uses [LoopEngine.spec] without those recordings.
class LoopSnapshot {
  LoopSnapshot._(
    this.spec,
    this._extras,
    this._voices,
    this.masterFxChain,
  );

  final List<FxSpec> masterFxChain;

  final GrooveSpec spec;
  final List<LoopTrack> _extras;
  final Map<String, TrackerInstrument> _voices;
}

/// A section/scene snapshot for the arrangement grid (§G-1): just which layers
/// are on and their variants, so tapping a scene relaunches that whole layer
/// set at once.
class GrooveScene {
  const GrooveScene(this.enabled, this.variants);
  final Set<String> enabled;
  final Map<String, int> variants;
}

/// One selectable band flavour: a whole-band [tracks] set plus the tempo /
/// swing / kit / scale it defaults to.
class GrooveStyle {
  const GrooveStyle(
    this.id, {
    required this.tracks,
    this.tempoBpm = 100,
    this.swing = 0,
    this.kitId = 'clean',
    this.scale = GrooveScale.majorPentatonic,
  });

  final String id;
  final List<LoopTrack> tracks;
  final int tempoBpm;
  final double swing;
  final String kitId;
  final GrooveScale scale;
}

/// The offered styles. `default` is the original band; ids are stable (they go
/// in the share token). Adding a style is pure data — author its `tracks`.
final List<GrooveStyle> kGrooveStyles = [
  GrooveStyle('default', tracks: kLoopMixerTracks),
  GrooveStyle('four', tracks: _fourTracks, tempoBpm: 120, kitId: 'deep'),
  GrooveStyle(
    'chill',
    tracks: _chillTracks,
    tempoBpm: 75,
    swing: 0.33,
    kitId: 'lofi',
  ),
];

/// Resolve a style id to its band (unknown ids → the default style).
GrooveStyle grooveStyleById(String id) =>
    kGrooveStyles.firstWhere((s) => s.id == id, orElse: () => kGrooveStyles[0]);

/// The drum fill that replaces the drum track every 4th loop (any variant):
/// bar 1 stays a groove, bar 2 opens up and lands a snare run into the wrap.
final DrumRowsPattern kDrumFillPattern = DrumRowsPattern({
  Drum.kick: stepRow('x...x...x.......'),
  Drum.snare: stepRow('..x...x...x.xxxx'),
  Drum.hat: stepRow('.x.x.x.x.x.x....'),
});

final _waltzFill = DrumRowsPattern({
  Drum.kick: stepRow('x.....x.....'),
  Drum.snare: stepRow('..x.x...xxxx'),
  Drum.hat: stepRow('x.x.x.x.....'),
});

final _jigFill = DrumRowsPattern({
  Drum.kick: stepRow('x.....x..x..'),
  Drum.snare: stepRow('...x...xxxxx'),
  Drum.hat: stepRow('x..x..x.....'),
});

/// How a live note relates to the groove's harmony (jam mode feedback).
enum JamFit { chordTone, scaleTone, outside }

/// Holds the groove state and renders the current spec to a loopable WAV.
class LoopEngine {
  LoopEngine({
    List<LoopTrack>? tracks,
    int tempoBpm = 100,
    LoopMeter meter = LoopMeter.fourFour,
  })  : _meter = meter,
        _baseTracks = tracks ?? kLoopMixerTracks,
        // The field initializer bypasses the clamping setter, so clamp here too.
        _tempoBpm = tempoBpm < kMinTempoBpm
            ? kMinTempoBpm
            : (tempoBpm > kMaxTempoBpm ? kMaxTempoBpm : tempoBpm) {
    if (tracks == null && meter != LoopMeter.fourFour) {
      _baseTracks = _blankTracks();
    }
  }

  /// The sung layer's track id.
  static const userTrackId = 'voice';
  static const _voiceCopyPrefix = 'voice:';

  /// The beatboxed layer's track id.
  static const beatTrackId = 'beat';

  List<LoopTrack> _baseTracks;
  String _styleId = 'default';
  LoopMeter _meter;
  LoopMeter get meter => _meter;
  int get patternSteps => meter.patternSteps;

  // New meters start with silent roles. Playing a 4/4 preset here would
  // silently displace notes when the bar length changes.
  List<LoopTrack> _blankTracks() => [
        for (final role in kLoopMixerTracks)
          LoopTrack(
            id: role.id,
            gain: role.gain,
            variants: [
              if (role.variants.first case final MelodicPattern tune)
                MelodicPattern(tune.instrument, _emptyPattern.cells)
              else
                DrumRowsPattern(
                  {Drum.kick: List<bool>.filled(patternSteps, false)},
                ),
            ],
          ),
      ];

  LoopTrack? _userTrack;
  LoopTrack? _userBeatTrack;

  /// Per-track pitched cell overrides (LM-UX4c): when set, a built-in stem
  /// plays these authored-C cells (transposed at render) instead of its variant
  /// / progression shape — so the kid's edit replaces that part. A 2-bar
  /// pattern that tiles across a progression, like the plain stem path.
  final Map<String, List<PatternCell>> _cellOverrides = {};

  /// The current override for [id], or null. Seeds the tune editor.
  List<PatternCell>? trackCellsOverride(String id) => _cellOverrides[id];

  /// Replace a built-in track's pattern with [cells] (authored-C).
  ///
  /// A run of pure rests is a real, EMPTY pattern and is kept as the override
  /// (that is how "clear voice" silences a part). Only a null/empty list drops
  /// the override and restores the preset — see [clearTrackCells].
  void setTrackCells(String id, List<PatternCell> cells) {
    if (cells.isEmpty) {
      _trackCredits.remove(id);
      _cellOverrides.remove(id);
    } else {
      _cellOverrides[id] = List.of(cells);
    }
    _clearRenderCaches();
  }

  void clearTrackCells(String id) {
    if (_cellOverrides.remove(id) != null) {
      _trackCredits.remove(id);
      _clearRenderCaches();
    }
  }

  /// Per-track DRUM-row overrides: when set, a built-in drum stem (e.g. the
  /// 'drums' card) plays the kid's edited hit-grid instead of its variant
  /// pattern — the drum twin of [setTrackCells], so the beat editor edits the
  /// actual card rather than a parallel overlay. Travels with the spec.
  final Map<String, DrumRowsPattern> _drumOverrides = {};

  /// The current drum override for [id], or null. Seeds the beat editor.
  DrumRowsPattern? trackDrumsOverride(String id) => _drumOverrides[id];

  /// The drum hit-grid a drum track currently plays: its override if edited,
  /// else its active variant pattern. Null if [id] isn't a drum track. Seeds
  /// the beat editor so the kid edits from what's actually sounding.
  DrumRowsPattern? drumRowsFor(String id) {
    final override = _drumOverrides[id];
    if (override != null) return override;
    for (final track in tracks) {
      if (track.id != id) continue;
      final pat = track.variants[_variantOf(track)];
      return pat is DrumRowsPattern ? pat : null;
    }
    return null;
  }

  /// Replace a built-in drum track's pattern with [rows]. An all-empty grid is
  /// kept as an EMPTY pattern (silences the part); only null restores the
  /// preset variant pattern.
  void setTrackDrums(String id, DrumRowsPattern? rows) {
    if (rows == null) {
      _drumOverrides.remove(id);
    } else {
      _drumOverrides[id] = rows;
    }
    _clearRenderCaches();
  }

  /// The selected band flavour ([kGrooveStyles]). Setting it re-points the five
  /// cards at that style's pattern set and biases the tempo/swing/kit/scale
  /// toward the flavour; enabled/variant/level state carries across (same ids).
  String get styleId => _styleId;
  set styleId(String id) {
    if (meter != LoopMeter.fourFour) return;
    final style = grooveStyleById(id);
    // Picking a hand-authored style while a generated one plays must swap the
    // band back even when the style id itself is unchanged.
    if (style.id == _styleId && _recipeId == null) return;
    _styleId = style.id;
    _recipeId = null;
    _trackPins.clear();
    _baseTracks = style.tracks;
    _tempoBpm = style.tempoBpm.clamp(kMinTempoBpm, kMaxTempoBpm);
    _swing = style.swing;
    _kit = drumKitById(style.kitId);
    _scale = style.scale;
    _clearRenderCaches();
  }

  // --- Generated styles (loop_style_recipes.dart) ---------------------------

  String? _recipeId;
  int _recipeSeed = 0;
  final Map<String, RecipePin> _trackPins = {};

  /// Tracks the dice must not change (a UI lock pin; not in the spec — what a
  /// lock PRESERVES is in the spec as a [RecipePin], so undo/share hold).
  final Set<String> lockedTracks = {};

  /// The active generated style, or null for a hand-authored [styleId] band.
  String? get recipeId => _recipeId;
  int get recipeSeed => _recipeSeed;
  Map<String, RecipePin> get trackPins => Map.unmodifiable(_trackPins);

  /// Switches the band to the one [recipeId] generates from [seed]. With
  /// [bias] the recipe's tempo/swing/kit/scale/progression are applied too
  /// (a fresh pick); [applySpec] passes false and restores the saved values.
  /// Unknown ids are ignored (returns false).
  bool setRecipe(
    String recipeId,
    int seed, {
    Map<String, RecipePin> pins = const {},
    bool bias = true,
  }) {
    final recipe = styleRecipeById(recipeId);
    if (recipe == null ||
        recipe.meter != meter ||
        pins.values
            .any((pin) => styleRecipeById(pin.recipeId)?.meter != meter)) {
      return false;
    }
    _recipeId = recipe.id;
    _recipeSeed = seed.clamp(0, kMaxRecipeSeed);
    _trackPins
      ..clear()
      ..addAll({
        for (final e in pins.entries)
          if (kRecipeTrackIds.contains(e.key)) e.key: e.value,
      });
    _baseTracks =
        generateRecipeTracks(recipe, _recipeSeed, pins: Map.of(_trackPins));
    if (bias) {
      final b = recipeBias(recipe, _recipeSeed);
      _tempoBpm = b.tempoBpm.clamp(kMinTempoBpm, kMaxTempoBpm);
      _swing = b.swing;
      _kit = drumKitById(b.kitId);
      _scale = b.scale;
      _key = 0;
      Progression? found;
      for (final p in kProgressions) {
        if (p.id == b.progressionId) found = p;
      }
      _progression = found;
    }
    _clearRenderCaches();
    return true;
  }

  /// The (recipe, track-seed) [trackId] currently plays, or null when no
  /// generated style is active.
  RecipePin? effectivePin(String trackId) {
    final rid = _recipeId;
    if (rid == null || !kRecipeTrackIds.contains(trackId)) return null;
    return _trackPins[trackId] ??
        RecipePin(rid, deriveTrackSeed(rid, _recipeSeed, trackId));
  }

  /// Whole-groove dice: a new generated band from [recipeId] + [seed]. Locked
  /// tracks keep exactly what they play (pinned to their current recipe/seed)
  /// and their variant. Everything else — including old per-track pins — is
  /// fresh.
  void rollGroove(String recipeId, int seed) {
    if (styleRecipeById(recipeId)?.meter != meter) return;
    final keep = <String, RecipePin>{
      for (final id in lockedTracks)
        if (effectivePin(id) case final pin?) id: pin,
    };
    // A lock on a hand-authored band has nothing to pin it to (no recipe to
    // regenerate it from), so the first roll away from such a band replaces it.
    setRecipe(recipeId, seed, pins: keep);
    for (final id in kRecipeTrackIds) {
      if (!lockedTracks.contains(id)) variants.remove(id);
    }
  }

  /// Per-track dice: [trackId] gets a fresh take of the CURRENT recipe from
  /// [trackSeed]; every other track is untouched. No-op (false) when locked,
  /// when no generated style is active, or for a non-generated track.
  bool rollTrack(String trackId, int trackSeed) {
    final rid = _recipeId;
    if (rid == null ||
        lockedTracks.contains(trackId) ||
        !kRecipeTrackIds.contains(trackId)) {
      return false;
    }
    _trackPins[trackId] = RecipePin(rid, trackSeed.clamp(0, kMaxRecipeSeed));
    final recipe = styleRecipeById(rid)!;
    _baseTracks = generateRecipeTracks(
      recipe,
      _recipeSeed,
      pins: Map.of(_trackPins),
    );
    _clearRenderCaches();
    return true;
  }

  /// The built-in band plus the captured user tracks (voice / beatbox).
  /// Copies made with [duplicateTrack].
  ///
  /// The band used to be a fixed roster, which I had recorded as right for a
  /// young audience. Wrong premise: CometBeat scales up to students and
  /// hobbyists on the Scratch model, where adding another of something is the
  /// ordinary way to go further — not an advanced feature to be withheld.
  final List<LoopTrack> _extraTracks = [];

  List<LoopTrack> get tracks => [
        ..._baseTracks,
        if (_userTrack != null) _userTrack!,
        if (_userBeatTrack != null) _userBeatTrack!,
        ..._extraTracks,
      ];

  /// What each added track was made from: its id → the base-band role id it
  /// carries (`'bass'`), or [emptyTrackRole] for one added empty.
  ///
  /// This is what makes an added track SAVEABLE. Everything else about a track
  /// is keyed by id and already travels in the spec; the one thing that could
  /// not be reconstructed was that the track existed at all and where its
  /// patterns came from.
  final Map<String, String> _extraRoles = {};

  /// The role an empty track carries: none.
  static const emptyTrackRole = '';

  /// The instrument an empty track plays once notes are drawn into it.
  ///
  /// Piano rather than the voice track's flute: an empty track is drawn on the
  /// tune grid a note at a time, and a percussive attack makes each tap audible
  /// as a separate event, where a sustained flute blurs a run into one line.
  static const emptyTrackInstrument = Instrument.piano;

  /// What an empty track plays: one rest filling the grid. It renders silence,
  /// which is what makes the FIRST note drawn into it audible on its own.
  MelodicPattern get _emptyPattern => MelodicPattern(
        emptyTrackInstrument,
        [PatternCell(steps: patternSteps)],
      );

  /// Whether [id] is a copy, and so may be removed again.
  bool isExtraTrack(String id) => _extraTracks.any((t) => t.id == id);

  /// Whether [id] is an added EMPTY track — the only kind that starts silent
  /// and the only kind whose name is meaningless until it is renamed.
  bool isEmptyTrack(String id) => _extraRoles[id] == emptyTrackRole;

  /// The added-track roster (id → role), for the spec.
  Map<String, String> get extraTrackRoles => Map.unmodifiable(_extraRoles);

  /// Player-given track names, id → name. Empty for a groove nobody renamed.
  final Map<String, String> _trackNames = {};
  final Map<String, ScoreCredits> _trackCredits = {};

  ScoreCredits creditsFor(String id) =>
      _trackCredits[id] ?? const ScoreCredits.empty();

  ScoreCredits creditsForParts(Iterable<String> ids) =>
      ScoreCredits.byPart(ids.map((id) => creditsFor(id).all));

  void _setCredits(String id, ScoreCredits credits) {
    if (credits.all.isEmpty) {
      _trackCredits.remove(id);
    } else {
      _trackCredits[id] = credits;
    }
  }

  /// [id]'s player-given name, or null when it still uses the app's own.
  String? trackName(String id) => _trackNames[id];

  static const maxTrackNameLength = 40;

  /// Names [id], or clears the name with null / blank. A name is trimmed and
  /// capped at 40 characters — the label it lands in is one line on a chip.
  void setTrackName(String id, String? name) {
    if (!tracks.any((t) => t.id == id)) return;
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) {
      _trackNames.remove(id);
    } else {
      _trackNames[id] =
          trimmed.characters.take(maxTrackNameLength).toString().trimRight();
    }
  }

  /// An id like `bass-2` that nothing is using yet.
  String _freeTrackId(String from) {
    // Keep repeated copies within the token's 64-character id budget.
    final taken = {for (final t in tracks) t.id};
    for (var n = 2;; n++) {
      final id = '$from-$n'.length <= 64 ? '$from-$n' : 'track-$n';
      if (!taken.contains(id)) return id;
    }
  }

  /// Adds a copy of track [id], returning the new id, or null if [id] is not a
  /// track.
  ///
  /// The copy carries everything that makes the original sound as it does —
  /// level, pan, variant, pattern length, swing, automation, an edited pattern,
  /// a saved instrument voice. A copy that arrived at default settings would
  /// not be a copy: you would have to rebuild it before you could vary it,
  /// which is the entire reason for duplicating.
  ///
  /// It starts enabled, because you duplicated it in order to hear it.
  String? duplicateTrack(String id) {
    final source = tracks.where((t) => t.id == id).firstOrNull;
    if (source == null) return null;
    final copy = _freeTrackId(id);

    // A recorded/imported tune has no permanent preset. Give the copy a
    // silent base in the same instrument and save its notes as an override,
    // so clearing or replacing the original cannot change the saved copy.
    final tune =
        id == userTrackId ? source.variants.first as MelodicPattern : null;
    _extraTracks.add(
      LoopTrack(
        id: copy,
        gain: source.gain,
        variants: tune == null
            ? source.variants
            : [MelodicPattern(tune.instrument, _emptyPattern.cells)],
        chordFollower: source.chordFollower,
      ),
    );

    // A copy of a copy still records the ROLE, not the copy it came from, so a
    // restored groove rebuilds it from a pattern set that will still exist.
    _extraRoles[copy] = tune == null
        ? _extraRoles[id] ?? id
        : '$_voiceCopyPrefix${tune.instrument.name}';
    _setCredits(copy, creditsFor(id));
    final name = trackName(id);
    if (name != null) {
      final taken = _trackNames.values.toSet();
      for (var n = 2;; n++) {
        final suffix = ' $n';
        final stem = name.characters.take(maxTrackNameLength - suffix.length);
        final candidate = stem.toString().trimRight() + suffix;
        if (!taken.contains(candidate)) {
          _trackNames[copy] = candidate;
          break;
        }
      }
    }

    levels[copy] = levels[id] ?? 1.0;
    pans[copy] = pans[id] ?? 0.0;
    if (_trackFilters.containsKey(id)) _trackFilters[copy] = _trackFilters[id]!;
    variants[copy] = variants[id] ?? 0;
    if (_trackSteps.containsKey(id)) _trackSteps[copy] = _trackSteps[id]!;
    if (_trackSwing.containsKey(id)) _trackSwing[copy] = _trackSwing[id]!;
    final lanes = _automation[id];
    if (lanes != null) {
      _automation[copy] = <AutomationParam, AutomationLane>{...lanes};
    }
    final cells = _cellOverrides[id] ?? tune?.cells;
    if (cells != null) _cellOverrides[copy] = List<PatternCell>.of(cells);
    final drums =
        _drumOverrides[id] ?? (id == beatTrackId ? userBeatPattern : null);
    if (drums != null) _drumOverrides[copy] = drums;
    // The captured layer might no longer exist when this copy is loaded.
    if (id == beatTrackId) _extraRoles[copy] = 'drums';
    final voice = _trackVoices[id];
    if (voice != null) _trackVoices[copy] = voice;

    enabled.add(copy);
    _clearRenderCaches();
    return copy;
  }

  /// Adds a track playing [roleId]'s authored patterns — a second bass, a
  /// second drum kit — returning its id, or null if [roleId] is not a role in
  /// the current band.
  ///
  /// Unlike [duplicateTrack] this carries NO settings across: it is a fresh
  /// instance of the role, not a copy of the one already playing. It does start
  /// on a variant no enabled track of that role is using, though, because two
  /// tracks playing the identical pattern in unison are indistinguishable from
  /// one louder track — tapping "add a bass" and hearing only a volume bump
  /// reads as broken. With a free variant you hear a second PART.
  ///
  /// It starts enabled, for the same reason a copy does: you asked to hear it.
  String? addRoleTrack(String roleId) {
    final role = _baseTracks.where((t) => t.id == roleId).firstOrNull;
    if (role == null) return null;
    final id = _freeTrackId(roleId);

    _extraTracks.add(
      LoopTrack(
        id: id,
        gain: role.gain,
        variants: role.variants,
        chordFollower: role.chordFollower,
      ),
    );
    _extraRoles[id] = roleId;

    final taken = {
      for (final t in tracks)
        if (t.id != id && enabled.contains(t.id) && _roleOf(t.id) == roleId)
          _variantOf(t),
    };
    for (var v = 0; v < role.variants.length; v++) {
      if (!taken.contains(v)) {
        if (v != 0) variants[id] = v;
        break;
      }
    }

    enabled.add(id);
    _clearRenderCaches();
    return id;
  }

  /// The role a track carries: itself for the base band, its source role for an
  /// added one.
  String _roleOf(String id) => _extraRoles[id] ?? id;

  /// The role marker for an audio track: not a role at all.
  ///
  /// Distinct from [emptyTrackRole] because the two behave oppositely on load —
  /// an empty track is rebuilt exactly (there is nothing to rebuild), while an
  /// audio track CANNOT be, since its PCM does not travel. See [addAudioTrack].
  static const audioTrackRole = '@audio';

  /// Adds a track that plays [pcm] instead of synthesising notes, returning its
  /// id. WS-L10.
  ///
  /// The audio is fitted to the loop's exact sample count — resampled, never
  /// tiled (see `loop_audio_fit.dart` for why that distinction is the whole
  /// problem). From there it is an ordinary track: [levels], [pans], the
  /// per-track filter and every automation lane apply to it through the same
  /// `mixStems` call as a synthesised stem.
  ///
  /// ⚠️ It does NOT survive a save. A `GrooveSpec` is a paste-able share token
  /// and cannot carry megabytes of PCM; the home for that is a `Project` file
  /// (WS-W1), which bakes audio rather than tokenising it. So an audio track is
  /// deliberately left out of the spec's roster — a token that promised the
  /// track and silently restored it empty would be worse than one that never
  /// claimed to have it.
  String addAudioTrack(Float64List pcm, {double gain = 0.5}) {
    final id = _freeTrackId('audio');
    _extraTracks.add(
      LoopTrack(id: id, gain: gain, variants: [AudioPattern(pcm)]),
    );
    _extraRoles[id] = audioTrackRole;
    enabled.add(id);
    _clearRenderCaches();
    return id;
  }

  /// Whether [id] plays recorded audio rather than synthesised notes.
  bool isAudioTrack(String id) => _extraRoles[id] == audioTrackRole;

  /// The PCM [id] plays, or null when it is not an audio track.
  Float64List? audioPcm(String id) {
    for (final track in tracks) {
      if (track.id != id) continue;
      final pattern = track.variants.first;
      return pattern is AudioPattern ? pattern.pcm : null;
    }
    return null;
  }

  /// How far [id]'s audio is being stretched to fill the loop (1 = exact).
  ///
  /// Exposed rather than hidden because it is the number that decides whether
  /// this feature sounds like a looper or like a chipmunk: a couple of percent
  /// is the "stopped recording a moment late" case and is inaudible, while 2×
  /// means the take and the loop disagree about how long a bar is. A UI should
  /// offer to change the LOOP at that point, not the audio.
  double audioStretchOf(String id) {
    final pcm = audioPcm(id);
    if (pcm == null) return 1;
    return audioFitRatio(pcm.length, timing.totalSamples);
  }

  /// Adds a silent pitched track, returning its id.
  ///
  /// The uncapped end of the ladder: a track with nothing in it, for a part the
  /// authored band does not have. It arrives ENABLED but silent — every cell is
  /// a rest — so drawing the first note on the tune grid is immediately audible
  /// rather than needing the track switched on afterwards.
  String addEmptyTrack() {
    final id = _freeTrackId('track');
    _extraTracks.add(
      LoopTrack(
        id: id,
        gain: 0.5,
        variants: [_emptyPattern],
      ),
    );
    _extraRoles[id] = emptyTrackRole;
    enabled.add(id);
    _clearRenderCaches();
    return id;
  }

  /// Removes a copy. A base-band track is refused rather than hidden — losing
  /// the drums to a stray tap would be worse than refusing the tap.
  bool removeExtraTrack(String id) {
    if (!isExtraTrack(id)) return false;
    _extraTracks.removeWhere((t) => t.id == id);
    _extraRoles.remove(id);
    _clearTrackSettings(id);
    return true;
  }

  void _clearTrackSettings(String id) {
    _trackNames.remove(id);
    _trackCredits.remove(id);
    enabled.remove(id);
    levels.remove(id);
    pans.remove(id);
    _trackFilters.remove(id);
    variants.remove(id);
    _trackSteps.remove(id);
    _trackSwing.remove(id);
    _automation.remove(id);
    _cellOverrides.remove(id);
    _drumOverrides.remove(id);
    _trackVoices.remove(id);
    _clearRenderCaches();
  }

  /// Installs (or replaces) the beatboxed layer from a captured pattern
  /// (beat_capture.dart) — a normal drum track from here on.
  void setUserBeatTrack(DrumRowsPattern pattern) {
    _userBeatTrack = LoopTrack(
      id: beatTrackId,
      gain: 0.5,
      variants: [pattern],
    );
    _clearRenderCaches();
  }

  void clearUserBeatTrack() {
    _userBeatTrack = null;
    _clearTrackSettings(beatTrackId);
  }

  /// The user beat track's pattern, if one is installed — so a caller can share
  /// the current beat (e.g. via the shared-groove bridge). Null when the beat is
  /// only the style's built-in groove.
  DrumRowsPattern? get userBeatPattern =>
      _userBeatTrack?.variants.first as DrumRowsPattern?;

  /// The user melodic ("voice") track's cells, if installed — read by the Loop
  /// Mixer's tune editor (the pitched twin of [userBeatPattern]).
  List<PatternCell>? get userTrackCells =>
      (_userTrack?.variants.first as MelodicPattern?)?.cells;

  /// Installs (or replaces) the sung layer from captured cells
  /// (groove_capture.dart) — a normal track from here on: toggleable,
  /// level-able, engraved, tokenized.
  void setUserTrack(
    List<PatternCell> cells, {
    Instrument instrument = Instrument.flute,
    ScoreCredits credits = const ScoreCredits.empty(),
  }) {
    _setCredits(userTrackId, credits);
    _userTrack = LoopTrack(
      id: userTrackId,
      gain: 0.5,
      variants: [MelodicPattern(instrument, cells)],
    );
    _clearRenderCaches();
  }

  void clearUserTrack() {
    _userTrack = null;
    _clearTrackSettings(userTrackId);
  }

  final Set<String> enabled = {};

  /// Active variant index per track (missing = 0 = variant A).
  final Map<String, int> variants = {};

  /// Per-track level 0..1 multiplied onto the authored gain (missing = 1).
  final Map<String, double> levels = {};

  /// Per-track stereo pan −1 (hard left) … 0 (centre) … +1 (hard right).
  /// Missing = 0 = centre. The whole loop renders mono (byte-identical to the
  /// pre-pan path) until at least one enabled track is panned off centre, at
  /// which point [renderLoop]/[renderVariedLoop] switch to the stereo mixdown.
  final Map<String, double> pans = {};

  /// The pan of [id] (0 = centre).
  double panOf(String id) => pans[id] ?? 0.0;

  /// Sets the pan of [id] (clamped −1..1). Centre (0) is stored so the value
  /// round-trips through the spec; the render still folds to mono when NO
  /// enabled track is panned.
  void setPan(String id, double value) {
    pans[id] = value.clamp(-1.0, 1.0);
  }

  /// Whether any currently-enabled track is panned off centre — the switch
  /// between the mono and stereo mixdown.
  bool get _anyPanned =>
      tracks.any((t) => enabled.contains(t.id) && (pans[t.id] ?? 0) != 0);

  int _tempoBpm;
  int get tempoBpm => _tempoBpm;
  set tempoBpm(int bpm) {
    // Clamped like [swing]: `beatMs` divides by this, so 0/negative/absurd
    // values break the timing math rather than just sounding odd. See
    // [kMinTempoBpm].
    final clamped = bpm.clamp(kMinTempoBpm, kMaxTempoBpm);
    if (clamped == _tempoBpm) return;
    _tempoBpm = clamped;
    _clearRenderCaches();
  }

  double _swing = 0;
  double get swing => _swing;
  set swing(double value) {
    final clamped = meter == LoopMeter.sixEight ? 0.0 : value.clamp(0.0, 0.6);
    if (clamped == _swing) return;
    _swing = clamped;
    _clearRenderCaches();
  }

  int _key = 0;
  int get key => _key;
  set key(int value) {
    final wrapped = ((value % 12) + 12) % 12;
    if (wrapped == _key) return;
    _key = wrapped;
    _clearRenderCaches();
  }

  GrooveScale _scale = GrooveScale.majorPentatonic;
  GrooveScale get scale => _scale;
  set scale(GrooveScale value) {
    if (value == _scale) return;
    _scale = value;
    _clearRenderCaches();
  }

  DrumKit _kit = kDrumKitClean;
  DrumKit get kit => _kit;
  String get kitId => _kit.id;
  set kitId(String id) {
    final next = drumKitById(id);
    if (next.id == _kit.id) return;
    _kit = next;
    _clearRenderCaches();
  }

  /// Semitones every pitched note is shifted by. Minor pentatonic borrows the
  /// relative-major set (+3), so the authored C-major-pentatonic content lands
  /// on the requested key's pentatonic collection either way — consonant for
  /// free. The five sounding pitch-classes are `{0,2,4,7,9} + pitchTranspose`.
  int get pitchTranspose =>
      _key + (_scale == GrooveScale.minorPentatonic ? 3 : 0);

  Progression? _progression;
  Progression? get progression => _progression;

  /// null = the free 2-bar vamp; a [kProgressions] entry = a 4-bar song loop
  /// where chord-following tracks re-voice per bar.
  set progression(Progression? value) {
    if (value?.id == _progression?.id) return;
    assert(
      value == null || value.degrees.length == 4,
      'progressions are one bar per chord × 4',
    );
    _progression = value;
    _clearRenderCaches();
  }

  /// Automation lanes — a per-track value that MOVES across the loop.
  ///
  /// A2 renders [AutomationParam.level] only; pan and filter follow on the same
  /// seam. Empty = no automation anywhere, which is the case that must stay
  /// byte-identical to a build without this feature.
  final AutomationLanes _automation = {};

  /// [id]'s lane for [param], or null when it has none.
  AutomationLane? automationFor(String id, AutomationParam param) =>
      _automation[id]?[param];

  /// Sets or clears [id]'s lane for [param].
  void setAutomation(String id, AutomationParam param, AutomationLane? lane) {
    final byParam = _automation[id];
    if (lane == null) {
      if (byParam == null || byParam.remove(param) == null) return;
      if (byParam.isEmpty) _automation.remove(id);
    } else {
      if (byParam != null && byParam[param] == lane) return;
      (_automation[id] ??= {})[param] = lane;
    }
    _clearRenderCaches();
  }

  /// True when any track has any lane — the fast path out of every automation
  /// cost when a groove does not use it.
  bool get hasAutomation => _automation.isNotEmpty;

  /// [id]'s lane for [param] sampled to one value per SAMPLE, or null.
  ///
  /// Null rather than a flat array when there is no lane, so the mixer can skip
  /// the work entirely and the render stays byte-identical.
  Float64List? _envelope(String id, AutomationParam param) {
    final lane = automationFor(id, param);
    if (lane == null || lane.isEmpty) return null;
    final samples = timing.totalSamples;
    final steps = timing.totalSteps;
    final out = Float64List(samples);
    for (var i = 0; i < samples; i++) {
      // Which eighth-step this sample falls in; the lane wraps, so a lane
      // shorter than the loop repeats across it.
      out[i] = param.valueAt(lane.at((i * steps) ~/ samples));
    }
    return out;
  }

  /// [id]'s level lane sampled to one multiplier per SAMPLE, or null.
  ///
  /// Null rather than a flat array when there is no lane, so the mixer can skip
  /// the multiply entirely and the render stays byte-identical.
  Float64List? _levelEnvelope(String id) =>
      _envelope(id, AutomationParam.level);

  // --- D3: a filter per TRACK ------------------------------------------------
  //
  // The master filter has always been one knob over the whole mix, which can
  // only make everything dull at once. The move worth having is the opposite:
  // dull the bass while the hats stay bright, then open it across the loop. That
  // needs the filter to be per track, and it needs to be real DSP rather than a
  // scalar, which is why `AutomationParam.filter` rendered nothing until now.

  /// Per-track one-knob filter, −1 (full low-pass, dark) … 0 (off) … +1 (full
  /// high-pass, thin). Absent = 0 = the track is untouched.
  ///
  /// Same knob as [masterFilter] and the same cutoff mapping, so "all the way
  /// left is muffled" means the same thing on a track as on the master. Unlike
  /// the master's, this one is part of the spec: it belongs to the track the way
  /// its level and pan do, so it has to survive a save slot.
  final Map<String, double> _trackFilters = {};

  /// [id]'s filter position (0 = off).
  double trackFilter(String id) => _trackFilters[id] ?? 0.0;

  /// Sets [id]'s filter (clamped −1..1). Exactly 0 is stored as "no filter", so
  /// a track that has been swept back to the middle costs nothing again.
  void setTrackFilter(String id, double value) {
    final v = value.clamp(-1.0, 1.0);
    if (trackFilter(id) == v) return;
    if (v == 0) {
      _trackFilters.remove(id);
    } else {
      _trackFilters[id] = v;
    }
    _clearRenderCaches();
  }

  /// The cutoff one filter position means. Null = no filtering at all.
  ///
  /// Shared with [_applyMasterFilter] so the two knobs sweep identically: a
  /// log sweep down to ~250 Hz on the low-pass side, up to ~3.5 kHz on the
  /// high-pass side, both at a gentle Q that colours rather than resonates.
  static ({BiquadKind kind, double freq})? _filterShape(double v) {
    if (v == 0) return null;
    if (v < 0) {
      return (
        kind: BiquadKind.lowpass,
        freq: 18000 * pow(250 / 18000, -v).toDouble(),
      );
    }
    return (
      kind: BiquadKind.highpass,
      freq: 20 * pow(3500 / 20, v).toDouble(),
    );
  }

  /// The filter insert for [id], or null when the track has neither a filter
  /// position nor a filter lane — in which case its stem reaches the mix
  /// untouched, which is what keeps an unfiltered groove byte-identical.
  Float64List Function(Float64List)? _trackFilterInsert(String id) {
    final lane = automationFor(id, AutomationParam.filter);
    final fixed = trackFilter(id);
    if (lane == null && fixed == 0) return null;
    return (x) => _filterStem(x, fixed: fixed, lane: lane);
  }

  /// Runs one normalised stem through its filter.
  ///
  /// Two things here are not obvious:
  ///
  /// TWO COPIES, KEEP THE SECOND — the same trick [_applySend] uses. A biquad
  /// starts with zero memory, but a loop's first sample follows its LAST one, so
  /// a single pass renders a filter that has not converged yet and the seam
  /// clicks. Filtering two copies and keeping the second gives the filter the
  /// previous iteration's history, i.e. the periodic steady state.
  ///
  /// BOTH FILTERS ALWAYS RUN when there is a lane. A lane can cross the middle,
  /// and one [Biquad] has one fixed kind, so the low-pass and high-pass are both
  /// fed every sample and the position selects between them. That is not waste
  /// for its own sake: at the crossing the low-pass sits at ~18 kHz and the
  /// high-pass at ~20 Hz, so both are essentially dry and the switch is
  /// inaudible. Picking one filter per render and jumping to the other mid-loop
  /// would restart its memory and click.
  Float64List _filterStem(
    Float64List x, {
    required double fixed,
    AutomationLane? lane,
  }) {
    final n = x.length;
    if (n == 0) return x;
    const sr = kSampleRate * 1.0;
    const q = 0.9;

    // The position at each sample: the lane if there is one (which REPLACES the
    // knob, exactly as the level and pan lanes replace theirs), else the knob.
    //
    // Indexed against the LOOP's length, not this stem's: a stem can be shorter
    // than the loop (mixStems truncates and pads), and scaling the lane into the
    // stem instead would speed the sweep up on exactly those tracks.
    final steps = timing.totalSteps;
    final samples = timing.totalSamples;
    double positionAt(int i) => lane == null
        ? fixed
        : AutomationParam.filter.valueAt(lane.at((i * steps) ~/ samples));

    final lp = Biquad(BiquadKind.lowpass, freq: 18000, sampleRate: sr, q: q);
    final hp = Biquad(BiquadKind.highpass, freq: 20, sampleRate: sr, q: q);
    final out = Float64List(n);
    var lastV = double.nan;
    // Pass 0 warms the filters up, pass 1 is the buffer that is kept.
    for (var pass = 0; pass < 2; pass++) {
      for (var i = 0; i < n; i++) {
        final v = positionAt(i);
        if (v != lastV) {
          final shape = _filterShape(v);
          // setFreq retunes WITHOUT clearing the memory, which is what lets a
          // stepped lane sweep without a click at every step boundary.
          if (shape != null) {
            (shape.kind == BiquadKind.lowpass ? lp : hp).setFreq(shape.freq);
          }
          lastV = v;
        }
        final dry = x[i];
        final wetLp = lp.process(dry);
        final wetHp = hp.process(dry);
        if (pass == 1) out[i] = v == 0 ? dry : (v < 0 ? wetLp : wetHp);
      }
    }
    return out;
  }

  /// True when any track carries a filter position or a filter lane — the fast
  /// path out of building insert closures for a groove that uses neither.
  bool get _anyTrackFiltered =>
      _trackFilters.isNotEmpty ||
      _automation.values.any((p) => p.containsKey(AutomationParam.filter));

  /// Per-track swing (absent = the groove's global swing).
  ///
  /// Giving one track its own shuffle while the rest stay straight is how a
  /// groove gets a human feel — a swung hat over a straight bass.
  final Map<String, double> _trackSwing = {};

  /// [id]'s swing, or the global one.
  double trackSwing(String id) => _trackSwing[id] ?? _swing;

  /// Whether [id] carries its own swing rather than following the groove's.
  /// Distinct from `trackSwing(id) == swing`, which is also true when a track
  /// has deliberately been set to the same value.
  bool hasOwnSwing(String id) => _trackSwing.containsKey(id);

  /// Sets [id]'s swing, or clears it back to the global value with null.
  void setTrackSwing(String id, double? value) {
    if (meter == LoopMeter.sixEight) return;
    if (value == null) {
      if (_trackSwing.remove(id) == null) return;
    } else {
      // Same range as the global `swing` setter above.
      final v = value.clamp(0.0, 0.6);
      if (_trackSwing[id] == v) return;
      _trackSwing[id] = v;
    }
    _clearRenderCaches();
  }

  /// [timing], but swung the way this track asks.
  ///
  /// Safe to vary per track because swing does NOT change a stem's length:
  /// `boundaryMs` only delays ODD steps, and a loop spans an even number of
  /// them, so every stem still ends on the same sample. That is the invariant
  /// keeping stems aligned and the seam click-free — if a future swing model
  /// moved the final boundary, per-track swing would have to go.
  LoopTiming _timingFor(String id) {
    final own = trackSwing(id);
    if (own == _swing) return timing;
    return LoopTiming(
      tempoBpm: _tempoBpm,
      meter: meter,
      swing: own,
      bars: timing.bars,
    );
  }

  /// Per-track pattern length in eighth-steps (absent = the full 2-bar grid).
  ///
  /// A shorter track loops sooner than the rest — the groovebox move where a
  /// 3-step hat walks around a 4-step bass.
  final Map<String, int> _trackSteps = {};

  /// [id]'s loop length in steps, or the full grid.
  int trackSteps(String id) => _trackSteps[id] ?? patternSteps;

  /// Sets [id]'s loop length. A value outside [kLoopTrackLengths] is refused
  /// rather than clamped: the allowed set is what bounds the render buffer, and
  /// quietly rounding 5 to 4 would be a lie about what is playing.
  bool setTrackSteps(String id, int steps) {
    if (steps > patternSteps || !isLoopTrackLength(steps)) return false;
    if (trackSteps(id) == steps) return true;
    if (steps == patternSteps) {
      _trackSteps.remove(id);
    } else {
      _trackSteps[id] = steps;
    }
    _clearRenderCaches();
    return true;
  }

  /// Steps the loop must span for every track length to land whole — see
  /// [loopRenderSteps]. With no shortened track this is the 2-bar grid, so an
  /// ordinary groove is unchanged.
  int get _loopSteps => loopRenderSteps(patternSteps, _trackSteps.values);

  /// [cells] cut to this track's length and repeated across the loop.
  /// Returns the input untouched when nothing is shortened.
  List<PatternCell> _fitCells(String id, List<PatternCell> cells) {
    final len = trackSteps(id);
    if (len == patternSteps && _loopSteps == patternSteps) return cells;
    return tileCellsTo(takeSteps(cells, len), _loopSteps);
  }

  /// The drum-row equivalent of [_fitCells].
  DrumRowsPattern _fitRows(String id, DrumRowsPattern pattern) {
    final len = trackSteps(id);
    if (len == patternSteps && _loopSteps == patternSteps) return pattern;
    final vels = pattern.velocities;
    return DrumRowsPattern(
      {
        for (final MapEntry(key: drum, value: row) in pattern.rows.entries)
          drum: tileRowTo(row.take(len).toList(), _loopSteps),
      },
      velocities: vels == null
          ? null
          : {
              for (final MapEntry(key: drum, value: row) in vels.entries)
                drum: tileValuesTo(row.take(len).toList(), _loopSteps),
            },
    );
  }

  LoopTiming get timing => LoopTiming(
        meter: meter,
        tempoBpm: _tempoBpm,
        swing: _swing,
        // Polymeter lengthens the rendered loop so a short track is never cut
        // off at the seam. Under a progression the loop is the progression's,
        // and per-track lengths do not apply (yet).
        bars: _progression == null
            ? _loopSteps ~/ meter.stepsPerBar
            : _progression!.degrees.length,
      );

  /// The 2-bar grid authored patterns render on (tiled in progression mode).
  LoopTiming get _vampTiming =>
      LoopTiming(meter: meter, tempoBpm: _tempoBpm, swing: _swing);

  /// The ids of tracks that cannot be serialised at all.
  ///
  /// Only audio tracks, and only because their PCM does not fit in a token. They
  /// are filtered out of EVERY field of the spec rather than just the roster —
  /// an id left behind in `enabled` or `levels` would still change the token,
  /// so a groove that merely gained a recording would look different to the
  /// share dialog while restoring identically.
  Set<String> get _unserialisableIds => {
        for (final e in _extraRoles.entries)
          if (e.value == audioTrackRole) e.key,
      };

  /// Snapshot of the whole groove (serializable — share token, save slots).
  ///
  /// Excludes anything that cannot be serialised. Use [renderIdentity] rather
  /// than this to key a cache: the two are deliberately different.
  GrooveSpec get spec => _specWithout(_unserialisableIds);

  /// Everything that decides what the loop SOUNDS like, as one string.
  ///
  /// Not the same as `spec.cacheKey`, and the difference matters: the spec
  /// leaves audio tracks out because their PCM cannot travel in a share token,
  /// so keying the render cache on it would mean an audio track's level, pan,
  /// filter or lane could be changed and the cached WAV served back unchanged.
  /// That is exactly the bug this getter exists to prevent — it was a real one
  /// for the ten minutes between excluding audio from the spec and writing
  /// this.
  ///
  /// The PCM itself is keyed by identity: replacing a recording gives a new
  /// [AudioPattern], and a new identity is precisely the signal that the fit
  /// has to be redone.
  String get renderIdentity {
    final audio = _unserialisableIds;
    final base = _specWithout(const {}).cacheKey;
    if (audio.isEmpty) return base;
    final ids = audio.toList()..sort();
    final stamps = [
      for (final id in ids)
        '$id:${identityHashCode(audioPcm(id) ?? const Object())}',
    ];
    return '$base#au:${stamps.join(',')}';
  }

  GrooveSpec _specWithout(Set<String> skip) => GrooveSpec(
        meter: meter,
        enabled: {
          for (final id in enabled)
            if (!skip.contains(id)) id,
        },
        variants: {
          for (final e in variants.entries)
            if (!skip.contains(e.key)) e.key: e.value,
        },
        levels: {
          for (final e in levels.entries)
            if (!skip.contains(e.key)) e.key: e.value,
        },
        pans: {
          for (final e in pans.entries)
            if (e.value != 0.0 && !skip.contains(e.key)) e.key: e.value,
        },
        filters: {
          for (final e in _trackFilters.entries)
            if (!skip.contains(e.key)) e.key: e.value,
        },
        trackSteps: {
          for (final e in _trackSteps.entries)
            if (!skip.contains(e.key)) e.key: e.value,
        },
        trackSwings: {
          for (final e in _trackSwing.entries)
            if (!skip.contains(e.key)) e.key: e.value,
        },
        // Copied a level deeper than the maps above: the inner map is mutable
        // and lives on in the engine, so a snapshot sharing it would change
        // under whoever is holding it.
        automation: {
          for (final e in _automation.entries)
            if (!skip.contains(e.key))
              e.key: <AutomationParam, AutomationLane>{...e.value},
        },
        extraTracks: {
          for (final e in _extraRoles.entries)
            if (!skip.contains(e.key)) e.key: e.value,
        },
        trackCredits: {
          for (final e in _trackCredits.entries)
            if (!skip.contains(e.key)) e.key: e.value,
        },
        trackNames: {
          for (final e in _trackNames.entries)
            if (!skip.contains(e.key)) e.key: e.value,
        },
        tempoBpm: _tempoBpm,
        swing: _swing,
        progressionId: _progression?.id,
        key: _key,
        scale: _scale,
        kitId: _kit.id,
        styleId: _styleId,
        recipeId: _recipeId,
        recipeSeed: _recipeSeed,
        trackPins: Map.of(_trackPins),
        userCells: (_userTrack?.variants.first as MelodicPattern?)?.cells,
        userInstrument: _userTrack == null
            ? null
            : (_userTrack!.variants.first as MelodicPattern).instrument.name,
        beatRows: (_userBeatTrack?.variants.first as DrumRowsPattern?)?.rows,
        beatVels:
            (_userBeatTrack?.variants.first as DrumRowsPattern?)?.velocities,
        trackOverrides: {
          for (final entry in _cellOverrides.entries)
            if (!skip.contains(entry.key))
              entry.key: List<PatternCell>.of(entry.value),
        },
        drumOverrides: {
          for (final entry in _drumOverrides.entries)
            entry.key: {
              for (final r in entry.value.rows.entries)
                r.key: List<bool>.of(r.value),
            },
        },
        drumOverrideVels: {
          for (final entry in _drumOverrides.entries)
            if (entry.value.velocities != null)
              entry.key: {
                for (final r in entry.value.velocities!.entries)
                  r.key: List<double>.of(r.value),
              },
        },
        trackVoices: {
          for (final entry in _trackVoices.entries)
            if (isSerializableInstrument(entry.value)) entry.key: entry.value,
        },
      );

  LoopSnapshot snapshot() => LoopSnapshot._(
        _specWithout(const {}),
        List.of(_extraTracks),
        Map.of(_trackVoices),
        List.unmodifiable(masterFxChain),
      );

  void restoreSnapshot(LoopSnapshot snapshot) {
    _applySpec(snapshot.spec, snapshot: snapshot);
    masterFxChain = List.of(snapshot.masterFxChain);
  }

  /// Restores a saved groove, dropping unknown track ids.
  void applySpec(GrooveSpec next) => _applySpec(next);

  void _applySpec(GrooveSpec next, {LoopSnapshot? snapshot}) {
    next._validateGrid();
    // Loading an authored grid over a generated one must remove the old
    // band even if the two grooves share a meter.
    if (next.meter != meter ||
        (meter != LoopMeter.fourFour &&
            _recipeId != null &&
            next.recipeId == null)) {
      _meter = next.meter;
      _styleId = 'default';
      _recipeId = null;
      _trackPins.clear();
      _baseTracks =
          meter == LoopMeter.fourFour ? kLoopMixerTracks : _blankTracks();
      _clearRenderCaches();
    }
    // Select the style FIRST (swaps the pattern set + applies its tempo/swing/
    // kit/scale bias); the explicit fields below then override that bias, so a
    // saved groove restores its exact tempo/kit/etc. rather than the default.
    styleId = next.styleId;
    // A generated band replaces the style's; its bias is NOT applied — the
    // explicit tempo/kit/progression fields below restore what was saved.
    if (next.recipeId != null) {
      setRecipe(
        next.recipeId!,
        next.recipeSeed,
        pins: next.trackPins,
        bias: false,
      );
    }
    // Install the sung layer first so 'voice' counts as a known id below.
    final userCells = next.userCells;
    if (userCells != null) {
      setUserTrack(
        userCells,
        instrument: Instrument.values.asNameMap()[next.userInstrument] ??
            Instrument.flute,
      );
    } else {
      _userTrack = null;
    }
    final beatRows = next.beatRows;
    if (beatRows != null) {
      setUserBeatTrack(DrumRowsPattern(beatRows, velocities: next.beatVels));
    } else {
      _userBeatTrack = null;
    }
    // Rebuild the added tracks BEFORE `known` is taken, or every setting keyed
    // to one of them would be dropped as an unknown id below. A role that no
    // longer exists in this style is skipped rather than guessed at — the track
    // is gone, and its settings go with it.
    _extraTracks.clear();
    _extraRoles.clear();
    if (snapshot != null) {
      _extraTracks.addAll(snapshot._extras);
      _extraRoles.addAll(next.extraTracks);
    } else {
      _restoreExtraTracks(next);
    }
    _clearRenderCaches();

    final known = tracks.map((t) => t.id).toSet();
    _trackCredits.clear();
    for (final entry in next.trackCredits.entries) {
      if (known.contains(entry.key)) _setCredits(entry.key, entry.value);
    }
    _trackNames
      ..clear()
      ..addAll({
        for (final e in next.trackNames.entries)
          if (known.contains(e.key)) e.key: e.value,
      });
    final overrideEntries = next.trackOverrides?.entries ??
        const <MapEntry<String, List<PatternCell>>>[];
    _cellOverrides
      ..clear()
      ..addAll({
        for (final entry in overrideEntries)
          if (known.contains(entry.key) &&
              entry.key != userTrackId &&
              entry.key != beatTrackId)
            entry.key: List<PatternCell>.of(entry.value),
      });
    _drumOverrides
      ..clear()
      ..addAll({
        for (final entry in next.drumOverrides?.entries ??
            const <MapEntry<String, Map<Drum, List<bool>>>>[])
          if (known.contains(entry.key) &&
              entry.key != userTrackId &&
              entry.key != beatTrackId)
            entry.key: DrumRowsPattern(
              {
                for (final r in entry.value.entries)
                  r.key: List<bool>.of(r.value),
              },
              velocities: next.drumOverrideVels?[entry.key],
            ),
      });
    _trackVoices
      ..clear()
      ..addAll({
        for (final entry in snapshot?._voices.entries ??
            next.trackVoices?.entries ??
            const <MapEntry<String, TrackerInstrument>>[])
          if (known.contains(entry.key) && entry.key != beatTrackId)
            entry.key: entry.value,
      });
    enabled
      ..clear()
      ..addAll(next.enabled.where(known.contains));
    variants
      ..clear()
      ..addAll({
        for (final e in next.variants.entries)
          if (known.contains(e.key)) e.key: e.value,
      });
    levels
      ..clear()
      ..addAll({
        for (final e in next.levels.entries)
          if (known.contains(e.key)) e.key: e.value.clamp(0.0, 1.0),
      });
    pans
      ..clear()
      ..addAll({
        for (final e in next.pans.entries)
          if (known.contains(e.key)) e.key: e.value.clamp(-1.0, 1.0),
      });
    _trackFilters
      ..clear()
      ..addAll({
        for (final e in next.filters.entries)
          if (known.contains(e.key) && e.value != 0.0)
            e.key: e.value.clamp(-1.0, 1.0),
      });
    // Replaced wholesale, like levels and pans — NOT merged. A loaded groove
    // says what every track's length, swing and lanes are, including "none",
    // and merging would leave a shortened hat or a drawn fade behind from
    // whatever was on screen before.
    _trackSteps
      ..clear()
      ..addAll({
        for (final e in next.trackSteps.entries)
          if (known.contains(e.key) &&
              e.value < patternSteps &&
              isLoopTrackLength(e.value))
            e.key: e.value,
      });
    _trackSwing
      ..clear()
      ..addAll({
        if (meter != LoopMeter.sixEight)
          for (final e in next.trackSwings.entries)
            if (known.contains(e.key)) e.key: e.value.clamp(0.0, 0.6),
      });
    _automation
      ..clear()
      ..addAll({
        for (final e in next.automation.entries)
          if (known.contains(e.key) && e.value.isNotEmpty)
            e.key: <AutomationParam, AutomationLane>{...e.value},
      });
    tempoBpm = next.tempoBpm;
    swing = next.swing;
    key = next.key;
    scale = next.scale;
    kitId = next.kitId;
    Progression? found;
    for (final p in kProgressions) {
      if (p.id == next.progressionId) found = p;
    }
    progression = found;
  }

  void _restoreExtraTracks(GrooveSpec next) {
    for (final id in next.extraTracks.keys.toList()..sort()) {
      final role = next.extraTracks[id]!;
      if (id.isEmpty ||
          id == userTrackId ||
          id == beatTrackId ||
          _baseTracks.any((t) => t.id == id)) {
        continue;
      }
      final copiedVoice = role.startsWith(_voiceCopyPrefix)
          ? Instrument.values
              .asNameMap()[role.substring(_voiceCopyPrefix.length)]
          : null;
      if (role == emptyTrackRole || copiedVoice != null) {
        _extraTracks.add(
          LoopTrack(
            id: id,
            gain: 0.5,
            variants: copiedVoice == null
                ? [_emptyPattern]
                : [MelodicPattern(copiedVoice, _emptyPattern.cells)],
          ),
        );
        _extraRoles[id] = role;
        continue;
      }
      final source = _baseTracks.where((t) => t.id == role).firstOrNull ??
          (role == userTrackId ? _userTrack : null) ??
          (role == beatTrackId ? _userBeatTrack : null);
      if (source == null) continue;
      _extraTracks.add(
        LoopTrack(
          id: id,
          gain: source.gain,
          variants: source.variants,
          chordFollower: source.chordFollower,
        ),
      );
      _extraRoles[id] = role;
    }
  }

  // Rendered stems per (track, variant) at the current tempo/swing, and
  // mixed WAVs per spec — synthesis is the expensive part, so a re-toggle
  // or a variant flip back is instant.
  final Map<String, Float64List> _stemCache = {};
  final Map<String, Uint8List> _wavCache = {};

  void _clearRenderCaches() {
    _stemCache.clear();
    _wavCache.clear();
  }

  /// Per-track voice override: render this pitched track's cells through a saved
  /// [TrackerInstrument] (a formula OR sampled/soundbank voice) instead of its
  /// built-in [Instrument] timbre — the same notes-on-a-grid the tracker plays.
  /// A live control (not in the share token). Drums are unaffected.
  final Map<String, TrackerInstrument> _trackVoices = {};

  void setTrackVoice(String trackId, TrackerInstrument? voice) {
    if (voice == null) {
      _trackVoices.remove(trackId);
    } else {
      _trackVoices[trackId] = voice;
    }
    _clearRenderCaches();
  }

  TrackerInstrument? trackVoice(String trackId) => _trackVoices[trackId];

  /// A master send effect on the whole mix (a live control; not persisted in the
  /// spec/share token). Different sends cache to different WAV keys.
  LoopSend send = LoopSend.none;

  /// A5 — the master bus insert chain in the shared [FxSpec] model, i.e. the
  /// same effects the Audio Editor, Tracker, Instrument Builder and Tab use.
  ///
  /// When non-empty this REPLACES [send], so a groove with no chain renders
  /// through exactly the old two-preset path and stays byte-identical. Like
  /// [send] and [masterFilter] it is a LIVE control outside the spec, so the
  /// `KU1.` share token is untouched — but it is part of the cache key, so
  /// changing it re-renders.
  List<FxSpec> masterFxChain = <FxSpec>[];

  /// One-knob master filter (a live "make it sound produced" sweep, not
  /// persisted): −1 = full low-pass (dark/muffled, for a breakdown) … 0 = off …
  /// +1 = full high-pass (thin/opened-up, for a drop). Clamped on set.
  double _masterFilter = 0;
  double get masterFilter => _masterFilter;
  set masterFilter(double value) => _masterFilter = value.clamp(-1.0, 1.0);

  // Cache-key suffix for the master bus (send + filter) — both are live controls
  // outside the spec, so the WAV cache must distinguish them.
  String get _masterBusKey {
    final fxHash = Object.hashAll([
      for (final fx in masterFxChain) fx.cacheKey,
    ]);
    final fxKey = masterFxChain.isEmpty ? '' : '#fx:$fxHash';
    return (send == LoopSend.none ? '' : '#send:${send.name}') +
        fxKey +
        (_masterFilter == 0 ? '' : '#filt:${_masterFilter.toStringAsFixed(2)}');
  }

  /// A5 test hook: the master-bus cache-key suffix. The send / FX chain /
  /// filter are LIVE controls outside the spec, so if one of them failed to
  /// reach this key a tweak would silently serve a stale WAV from cache — worth
  /// asserting directly rather than inferring from rendered audio.
  ///
  /// (Named `...ForTest` rather than annotated `@visibleForTesting`: this file
  /// is deliberately Flutter-free and `meta` is not a direct dependency.)
  String get wavCacheKeySuffixForTest => _masterBusKey;

  /// A5 test hook: the master-bus processing (send / FX chain / filter) applied
  /// to one mixed loop buffer, including the two-copy seam warm-up.
  Int16List applySendForTest(Int16List pcm) => _applySend(pcm);

  // The mix-bus cutoff for the current knob: a log sweep so the move feels even.
  // Low-pass from ~18 kHz (barely there) down to ~250 Hz (deep muffle);
  // high-pass from ~20 Hz (open) up to ~3.5 kHz (thin). The mapping lives in
  // [_filterShape] so the per-TRACK filter sweeps identically.
  Float64List _applyMasterFilter(Float64List f) {
    final shape = _filterShape(_masterFilter);
    if (shape == null) return f;
    return biquadFx(
      f,
      kind: shape.kind,
      sampleRate: kSampleRate * 1.0,
      freq: shape.freq,
      q: 0.9,
    );
  }

  /// Applies the [send] effect + the master filter to a mixed [pcm] via a
  /// Float64 round-trip.
  Int16List _applySend(Int16List pcm) {
    if (send == LoopSend.none && masterFxChain.isEmpty && _masterFilter == 0) {
      return pcm;
    }
    final n = pcm.length;
    // Pre-roll one full loop: reverb/delay start with zero-initialized state and
    // truncate the tail at the buffer end, so a single-pass render is NOT the
    // steady state of a REPEATING signal — the first ~300 ms of every iteration
    // would be echo-free and the echoes sounding at the loop end would vanish at
    // the wrap (an audible "delay drops out on the downbeat"). Effecting two
    // copies and keeping the SECOND gives the effect the previous iteration's
    // history, i.e. the periodic steady state. One loop of warmup fully covers
    // these settings (a 300 ms / fb 0.3 delay decays to 0.3^16 over a 4.8 s loop).
    final f = Float64List(n * 2);
    for (var i = 0; i < n; i++) {
      final s = pcm[i] / 32768.0;
      f[i] = s;
      f[n + i] = s;
    }
    // A hand-built chain wins over the two presets. It runs on the SAME
    // two-copy buffer, so an arbitrary chain inherits the periodic-steady-state
    // guarantee above for free — that is why this is here and not around the
    // call.
    var wet = masterFxChain.isNotEmpty
        ? applyFxChain(f, masterFxChain, kSampleRate)
        : switch (send) {
            LoopSend.reverb => reverbFx(f, mix: 0.28),
            LoopSend.delay =>
              delayFx(f, delayMs: 300, feedback: 0.3, mix: 0.28),
            LoopSend.none => f,
          };
    // The filter runs on the two-copy buffer too, so its state has converged by
    // the second copy — the seam stays click-free.
    wet = _applyMasterFilter(wet);
    final out = Int16List(n);
    for (var i = 0; i < n; i++) {
      // The second copy is the converged, seam-continuous loop.
      out[i] = (wet[n + i] * 32768).round().clamp(-32768, 32767);
    }
    return out;
  }

  /// Stereo counterpart of [_applySend]: splits the interleaved (L,R) buffer,
  /// runs the SAME per-channel reverb/delay + master filter (so the seam-safe
  /// two-copy trick and click-free convergence carry over), and re-interleaves.
  /// The two channels get independent effect state — a naturally decorrelated,
  /// wider tail — which is exactly right for a panned mix.
  Int16List _applySendStereo(Int16List interleaved) {
    if (send == LoopSend.none && masterFxChain.isEmpty && _masterFilter == 0) {
      return interleaved;
    }
    final frames = interleaved.length ~/ 2;
    final left = Int16List(frames);
    final right = Int16List(frames);
    for (var i = 0; i < frames; i++) {
      left[i] = interleaved[i * 2];
      right[i] = interleaved[i * 2 + 1];
    }
    final wetL = _applySend(left);
    final wetR = _applySend(right);
    final out = Int16List(frames * 2);
    for (var i = 0; i < frames; i++) {
      out[i * 2] = wetL[i];
      out[i * 2 + 1] = wetR[i];
    }
    return out;
  }

  LoopTrack _track(String id) => tracks.firstWhere((t) => t.id == id);

  /// Toggles [id]; returns true if the track is now enabled.
  bool toggle(String id) {
    assert(tracks.any((t) => t.id == id), 'unknown track "$id"');
    if (!enabled.remove(id)) {
      enabled.add(id);
      return true;
    }
    return false;
  }

  /// A lightweight snapshot of just the live layer state (enabled set +
  /// variants), for the section/scene grid (§G-1). Cheaper than a full spec —
  /// a scene launch swaps the layers, not the tempo/key/style.
  GrooveScene captureScene() => GrooveScene({...enabled}, {...variants});

  /// Render a section arrangement (§G-2): play each of [scenes] for
  /// [loopsPerScene] loops back-to-back and concatenate into one track — the
  /// "it's just one loop" → "a whole arranged track" export. Only the layer
  /// set changes per section (tempo/key/kit/etc. stay), so every section is the
  /// same loop length. Restores the pre-call layer state; empty in → empty out.
  /// [repeats] gives each scene its own number of passes (A×4, B×2, A×4); when
  /// it is null every scene plays [loopsPerScene] times, which is the older
  /// whole-arrangement behaviour.
  ///
  /// The channel layout is [renderLoop]'s: each section is exactly the loop
  /// that section plays live, so it is MONO ([right] null) unless a section
  /// pans a track, and then STEREO for the whole track — a mono section is
  /// duplicated to both sides rather than folding the panned ones down. (This
  /// used to fold everything to mono, so a panned arrangement exported without
  /// its stereo image while the single-loop export kept it.)
  ({Float64List left, Float64List? right}) renderArrangement(
    List<GrooveScene> scenes, {
    int loopsPerScene = 2,
    List<int>? repeats,
  }) {
    if (scenes.isEmpty || loopsPerScene < 1) {
      return (left: Float64List(0), right: null);
    }
    final saved = captureScene();
    final sections = <({Float64List left, Float64List? right})>[];
    var total = 0;
    var stereo = false;
    try {
      for (var s = 0; s < scenes.length; s++) {
        final scene = scenes[s];
        applyScene(scene);
        final section = wavToChannels(readWavPcm16(renderLoop()));
        if (section.right != null) stereo = true;
        final passes = (repeats != null && s < repeats.length)
            ? (repeats[s] < 1 ? 1 : repeats[s])
            : loopsPerScene;
        for (var i = 0; i < passes; i++) {
          sections.add(section);
          total += section.left.length;
        }
      }
    } finally {
      applyScene(saved);
    }
    final left = Float64List(total);
    final right = stereo ? Float64List(total) : null;
    var offset = 0;
    for (final section in sections) {
      final n = section.left.length;
      left.setRange(offset, offset + n, section.left);
      right?.setRange(offset, offset + n, section.right ?? section.left);
      offset += n;
    }
    return (left: left, right: right);
  }

  /// Apply a [scene]: replace the enabled set + variants with its snapshot
  /// (unknown ids dropped defensively). Tempo/key/style/etc. are untouched.
  void applyScene(GrooveScene scene) {
    final known = tracks.map((t) => t.id).toSet();
    enabled
      ..clear()
      ..addAll(scene.enabled.where(known.contains));
    variants
      ..clear()
      ..addAll({
        for (final e in scene.variants.entries)
          if (known.contains(e.key)) e.key: e.value,
      });
  }

  /// Advances [id] to its next pattern variant; returns the new index.
  int cycleVariant(String id) {
    final track = _track(id);
    final next = ((variants[id] ?? 0) + 1) % track.variants.length;
    variants[id] = next;
    return next;
  }

  /// Rolls [id] to a RANDOM variant, preferring a different one from the current
  /// when there's a choice; returns the new index. (Per-card "roll" — a fresh
  /// in-style take for just this stem.)
  int rollVariant(String id, {Random? rng}) {
    final track = _track(id);
    final count = track.variants.length;
    if (count <= 1) return 0;
    final r = rng ?? Random();
    final current = variants[id] ?? 0;
    var next = r.nextInt(count);
    if (next == current) next = (next + 1) % count; // guarantee a change
    variants[id] = next;
    return next;
  }

  int _variantOf(LoopTrack track) =>
      (variants[track.id] ?? 0).clamp(0, track.variants.length - 1);

  /// The pitched cells the groove currently plays for [id] (progression-
  /// resolved and tiled in progression mode), or null for unpitched patterns.
  /// Powers the live engraving.
  List<PatternCell>? cellsFor(String id) {
    final override = _cellOverrides[id];
    if (override != null) return override;
    final track = _track(id);
    final variant = _variantOf(track);
    final prog = _progression;
    if (prog != null && track.chordFollower != null) {
      final follower = track.chordFollower!;
      final bar = follower.bars[variant.clamp(0, follower.bars.length - 1)];
      return [
        for (final degree in prog.degrees)
          ...bar.resolve(
            degree,
            baseMidi: follower.baseMidi,
            foldAbove: follower.foldAbove,
          ),
      ];
    }
    final pattern = track.variants[variant];
    if (pattern is! MelodicPattern) return null;
    if (prog == null) return pattern.cells;
    return [
      for (var r = 0; r < prog.degrees.length ~/ 2; r++) ...pattern.cells,
    ];
  }

  // --- WS-L5: copying a pattern from one track to another ------------------
  //
  // "Copy A to B, change one thing" is how sequencer users actually work, and
  // until now the only copy in the Loop Studio was of a whole SECTION. The
  // level below it — this track's notes, onto that track — had no route at all.
  //
  // Note what this deliberately is NOT: it is not a copy into a variant slot.
  // A variant here is authored DATA, not an editable slot, so there is no "B"
  // to copy into; what a track plays instead of its variant is an override, and
  // that is what this writes. See the WS-L5 note in PLAN.md.

  /// The synth voice [id] currently SOUNDS through, or null when it is not a
  /// pitched track.
  ///
  /// Exposed because the timbre used to stop at the engine's edge: converting a
  /// groove for the Tracker went Loop → `MultiPartScore` → `TrackerSong`, and
  /// notation carries no synth voice, so every part arrived on the Tracker's
  /// FIRST instrument (piano). A cello line opened as a piano line — the same
  /// notes through a different voice, which reads as "the two modes sound
  /// different". They need not: the Tracker's `AdditiveInstrument` wraps this
  /// very enum and renders through the same `timbreFor` + `renderSegmentsRaw`
  /// path, so carrying the value across makes them identical rather than merely
  /// similar.
  Instrument? instrumentFor(String id) {
    final track = tracks.where((t) => t.id == id).firstOrNull;
    if (track == null) return null;
    final follower = track.chordFollower;
    if (follower != null &&
        (_progression != null || _cellOverrides.containsKey(id))) {
      return follower.instrument;
    }
    final pattern = track.variants[_variantOf(track)];
    return pattern is MelodicPattern ? pattern.instrument : null;
  }

  /// The AUTHORED 2-bar cells [id] plays, or null when it is not pitched.
  ///
  /// Deliberately not [cellsFor], which in progression mode returns the
  /// four-bar RESOLVED shape — writing that back as an override would be a
  /// pattern of the wrong length, and the render asserts on exactly that.
  List<PatternCell>? _authoredCells(String id) {
    final override = _cellOverrides[id];
    if (override != null) return override;
    final track = tracks.where((t) => t.id == id).firstOrNull;
    if (track == null) return null;
    final pattern = track.variants[_variantOf(track)];
    return pattern is MelodicPattern ? pattern.cells : null;
  }

  /// Whether [from]'s pattern can be copied onto [to].
  ///
  /// Pitched to pitched and drums to drums only. A drum grid on a melody track
  /// is not a transposition problem, it is meaningless — the rows are kick,
  /// snare and hat, not pitches — so the pairing is refused rather than
  /// silently producing noise.
  bool canCopyPattern(String from, String to) {
    if (from == to) return false;
    if (!tracks.any((t) => t.id == from) || !tracks.any((t) => t.id == to)) {
      return false;
    }
    // An audio track has no pattern in either direction: its stem IS a
    // recording, and there is nothing symbolic to copy or to overwrite.
    if (isAudioTrack(from) || isAudioTrack(to)) return false;
    if (drumRowsFor(from) != null) return drumRowsFor(to) != null;
    if (_authoredCells(from) != null) return _authoredCells(to) != null;
    return false;
  }

  /// Copies [from]'s pattern onto [to], returning false when they do not pair.
  ///
  /// The copy is DEEP. `setTrackCells` already copies its list, but
  /// `setTrackDrums` stores the [DrumRowsPattern] object it is given — so
  /// handing it the source's pattern would leave both tracks sharing one grid,
  /// and editing either would silently edit the other. That is the same
  /// aliasing bug that bit the track copy, one level down.
  bool copyPattern(String from, String to) {
    if (!canCopyPattern(from, to)) return false;
    final drums = drumRowsFor(from);
    if (drums != null) {
      setTrackDrums(
        to,
        DrumRowsPattern(
          {
            for (final row in drums.rows.entries)
              row.key: List<bool>.of(row.value),
          },
          velocities: drums.velocities == null
              ? null
              : {
                  for (final v in drums.velocities!.entries)
                    v.key: List<double>.of(v.value),
                },
        ),
      );
      return true;
    }
    final cells = _authoredCells(from);
    if (cells == null) return false;
    if (to == userTrackId) {
      setUserTrack(
        List.of(cells),
        instrument: instrumentFor(to) ?? Instrument.flute,
        credits: creditsFor(from),
      );
    } else {
      setTrackCells(to, cells);
      _setCredits(to, creditsFor(from));
    }
    return true;
  }

  /// The tracks [from]'s pattern could be copied onto, in display order.
  List<String> copyTargetsFor(String from) => [
        for (final t in tracks)
          if (canCopyPattern(from, t.id)) t.id,
      ];

  /// [cellsFor] transposed into the current [key]/[scale] — what actually
  /// sounds. The live engraving, the follow-along target and the Song-Book
  /// export use this so the written notes match the heard ones. ([cellsFor]
  /// itself stays authored-C, since the render paths transpose at synthesis.)
  List<PatternCell>? engravedCellsFor(String id) {
    final authored = cellsFor(id);
    if (authored == null) return null;
    // Keep editors on the authored grid. Exports follow the repetitions
    // heard in playback, including overrides under a progression.
    final cells = _progression == null
        ? _fitCells(id, authored)
        : tileCellsTo(authored, timing.totalSteps);
    final t = pitchTranspose;
    if (t == 0) return cells;
    return [
      for (final c in cells)
        PatternCell(
          midis: c.midis?.map((m) => m + t).toList(),
          steps: c.steps,
          velocity: c.velocity,
        ),
    ];
  }

  Float64List _stemFor(LoopTrack track) {
    final variant = _variantOf(track);
    final voice = _trackVoices[track.id]?.id ?? '';
    // The drum override is keyed by object identity (a new edited pattern is a
    // new instance), so a fresh edit never reads a stale cached stem.
    final drumOv = _drumOverrides[track.id];
    final ov = drumOv != null ? '#do${identityHashCode(drumOv)}' : '';
    // An audio stem depends on the PCM and on the loop's sample count and
    // nothing else — keying it on the variant/progression/swing terms below
    // would be harmless but misleading, and keying it on identity is what makes
    // replacing the recording drop the cached fit.
    final pattern = track.variants[variant];
    if (pattern is AudioPattern) {
      final audioKey = '${track.id}#audio${identityHashCode(pattern)}'
          '#n${timing.totalSamples}';
      return _stemCache[audioKey] ??= _renderStem(track, variant);
    }
    final key = '${track.id}#$variant#${_progression?.id ?? 'vamp'}#$voice$ov'
        '#len${trackSteps(track.id)}#loop$_loopSteps'
        '#sw${trackSwing(track.id).toStringAsFixed(3)}';
    return _stemCache[key] ??= _renderStem(track, variant);
  }

  Float64List _renderStem(LoopTrack track, int variant) {
    // Audio short-circuits everything below. A recording has no variant to
    // pick, no progression to re-voice against, no instrument to render
    // through and no pattern to shorten — it is already the stem, and the only
    // question is its LENGTH.
    final pattern = track.variants[variant];
    if (pattern is AudioPattern) return pattern.render(timing);

    // A saved-instrument voice override renders this track's cells through the
    // instrument instead of its built-in timbre (drums have no midi cells, so
    // they fall through to the default render).
    final voice = _trackVoices[track.id];
    final prog = _progression;
    final t = pitchTranspose;

    // A per-track DRUM override plays the kid's edited hit-grid for a built-in
    // drum stem (e.g. the 'drums' card). Tiled under a progression like the
    // plain drum path (drums don't re-voice per chord).
    final drumOverride = _drumOverrides[track.id];
    if (drumOverride != null) {
      if (prog == null) {
        return _fitRows(track.id, drumOverride)
            .render(_timingFor(track.id), kit: _kit);
      }
      final twoBars = drumOverride.render(_vampTiming, kit: _kit);
      final reps = prog.degrees.length ~/ 2;
      final out = Float64List(twoBars.length * reps);
      for (var r = 0; r < reps; r++) {
        out.setAll(r * twoBars.length, twoBars);
      }
      return out;
    }

    // A per-track cell override (LM-UX4c) plays the kid's edited pattern instead
    // of the variant/progression shape — a 2-bar pattern that tiles under a
    // progression, exactly like the plain stem path below.
    final cellsOverride = _cellOverrides[track.id];
    if (cellsOverride != null) {
      final inst = track.chordFollower?.instrument ??
          (track.variants[variant] is MelodicPattern
              ? (track.variants[variant] as MelodicPattern).instrument
              : Instrument.flute);
      Float64List one(LoopTiming tm, List<PatternCell> cs) => voice != null
          ? renderCellsWithInstrument(cs, voice, tm, transpose: t)
          : renderCells(cs, inst, tm, transpose: t);
      if (prog == null) {
        return one(_timingFor(track.id), _fitCells(track.id, cellsOverride));
      }
      final twoBars = one(_vampTiming, cellsOverride);
      final reps = prog.degrees.length ~/ 2;
      final out = Float64List(twoBars.length * reps);
      for (var r = 0; r < reps; r++) {
        out.setAll(r * twoBars.length, twoBars);
      }
      return out;
    }

    if (prog == null) {
      final tm = _timingFor(track.id);
      final pat = track.variants[variant];
      if (voice != null && pat is MelodicPattern) {
        return renderCellsWithInstrument(
          _fitCells(track.id, pat.cells),
          voice,
          tm,
          transpose: t,
        );
      }
      // A shortened (or lengthened-loop) track cannot go through
      // LoopPattern.render: MelodicPattern asserts its cells fill the 2-bar
      // grid exactly, which is the very thing polymeter breaks. Render the
      // fitted cells directly instead; an untouched track still takes the
      // original path and is byte-identical.
      if (trackSteps(track.id) != patternSteps || _loopSteps != patternSteps) {
        if (pat is MelodicPattern) {
          return renderCells(
            _fitCells(track.id, pat.cells),
            pat.instrument,
            tm,
            transpose: t,
          );
        }
        if (pat is DrumRowsPattern) {
          return _fitRows(track.id, pat).render(tm, kit: _kit);
        }
      }
      return pat.render(tm, transpose: t, kit: _kit);
    }

    final follower = track.chordFollower;
    if (follower != null) {
      // Re-voice the bar shape on each progression chord.
      final bar = follower.bars[variant.clamp(0, follower.bars.length - 1)];
      final cells = [
        for (final degree in prog.degrees)
          ...bar.resolve(
            degree,
            baseMidi: follower.baseMidi,
            foldAbove: follower.foldAbove,
          ),
      ];
      return voice != null
          ? renderCellsWithInstrument(cells, voice, timing, transpose: t)
          : renderCells(cells, follower.instrument, timing, transpose: t);
    }

    // Everything else tiles its 2-bar pattern across the progression —
    // exact, because the swung step grid is periodic per bar.
    final pat = track.variants[variant];
    final twoBars = (voice != null && pat is MelodicPattern)
        ? renderCellsWithInstrument(pat.cells, voice, _vampTiming, transpose: t)
        : pat.render(_vampTiming, transpose: t, kit: _kit);
    final reps = prog.degrees.length ~/ 2;
    final out = Float64List(twoBars.length * reps);
    for (var r = 0; r < reps; r++) {
      out.setAll(r * twoBars.length, twoBars);
    }
    return out;
  }

  /// Authored parts on a blank grid have no generated backing to vary.
  bool get supportsVariations =>
      meter == LoopMeter.fourFour || _recipeId != null;

  bool get _hasFill =>
      supportsVariations &&
      enabled.contains('drums') &&
      (meter == LoopMeter.fourFour || !_drumOverrides.containsKey('drums'));

  /// The current groove as one loop-ready WAV (an empty enabled set renders
  /// silence of the full loop length). With [fill], the drum track (if
  /// enabled) plays the meter’s fill instead of its variant — the seam
  /// scheduler uses this every 4th loop.
  Uint8List renderLoop({bool fill = false}) {
    final filling = fill && _hasFill;
    final key = '$renderIdentity${filling ? '#fill' : ''}$_masterBusKey';
    return _wavCache[key] ??= _renderMix(
      stem: (track) => filling && track.id == 'drums'
          ? _fillStemFor(track)
          : _stemFor(track),
    );
  }

  /// Mixes the enabled tracks' [stem]s into one loop WAV. Renders MONO — exactly
  /// the pre-pan path — unless a track is panned off centre ([_anyPanned]), in
  /// which case it renders INTERLEAVED STEREO with a constant-power pan law; the
  /// master send/filter is applied per channel either way.
  Uint8List _renderMix({required Float64List Function(LoopTrack) stem}) {
    final total = timing.totalSamples;
    if (_anyPanned) {
      final panned = [
        for (final track in tracks)
          if (enabled.contains(track.id)) track,
      ];
      return wavBytesStereo(
        _applySendStereo(
          mixStemsStereo(
            [
              for (final track in tracks)
                if (enabled.contains(track.id))
                  (
                    samples: stem(track),
                    gain:
                        track.gain * (levels[track.id] ?? 1.0).clamp(0.0, 1.0),
                    pan: (pans[track.id] ?? 0.0).clamp(-1.0, 1.0),
                  ),
            ],
            totalSamples: total,
            // Same rule as the mono path: null unless something is automated,
            // so the stereo mixer's inner loop is untouched otherwise.
            envelopes: hasAutomation
                ? [for (final t in panned) _levelEnvelope(t.id)]
                : null,
            pans: hasAutomation
                ? [
                    for (final t in panned)
                      _envelope(t.id, AutomationParam.pan),
                  ]
                : null,
            inserts: _anyTrackFiltered
                ? [for (final t in panned) _trackFilterInsert(t.id)]
                : null,
          ),
        ),
      );
    }
    final mixed = [
      for (final track in tracks)
        if (enabled.contains(track.id)) track,
    ];
    return wavBytes(
      _applySend(
        mixStems(
          [
            for (final track in mixed)
              (
                samples: stem(track),
                gain: track.gain * (levels[track.id] ?? 1.0).clamp(0.0, 1.0),
              ),
          ],
          totalSamples: total,
          // Null when nothing is automated, so the mixer's inner loop is
          // untouched and the render is byte-identical to before.
          envelopes: hasAutomation
              ? [for (final track in mixed) _levelEnvelope(track.id)]
              : null,
          // Same rule for the per-track filter: no filter anywhere, no inserts,
          // and the mix takes exactly the path it took before D3.
          inserts: _anyTrackFiltered
              ? [for (final track in mixed) _trackFilterInsert(track.id)]
              : null,
        ),
      ),
    );
  }

  // --- Jam mode: harmony fit for a live played/sung note ---

  /// The chord sounding in bar [bar] of the loop: the progression's degree,
  /// or the vamp's C↔Am alternation.
  ChordDegree chordAtBar(int bar) {
    final prog = _progression;
    if (prog != null) return prog.degrees[bar % prog.degrees.length];
    return bar.isEven ? ChordDegree.i : ChordDegree.vi;
  }

  /// How a played/sung [midi] fits the groove at [bar]: a tone of the
  /// sounding chord, a pentatonic scale tone, or outside. Both sets shift with
  /// the current [key]/[scale] (via [pitchTranspose]) so grading matches what
  /// actually sounds.
  JamFit jamFit(int midi, {required int bar}) {
    final degree = chordAtBar(bar);
    final t = pitchTranspose;
    final pc = midi % 12;
    for (final interval in degree.triad) {
      if ((degree.rootOffset + interval + t) % 12 == pc) {
        return JamFit.chordTone;
      }
    }
    for (final p in const [0, 2, 4, 7, 9]) {
      if ((p + t) % 12 == pc) return JamFit.scaleTone;
    }
    return JamFit.outside;
  }

  // --- Infinite mode: seeded per-iteration variation ---

  /// Renders the groove with a deterministic per-[iteration] mutation:
  /// hats drop in and out, snare ghosts appear, and 2-step melody notes
  /// occasionally split into an ornament with a pentatonic neighbour. Same
  /// (spec, iteration) → identical bytes (the seam scheduler relies on it);
  /// bass/chords/sparkle reuse their cached stems, so the per-seam cost is
  /// one drum placement + at most one melody render.
  Uint8List renderVariedLoop(int iteration, {bool fill = false}) {
    if (enabled.isEmpty || !supportsVariations) return renderLoop();
    final rng = Random(spec.cacheKey.hashCode ^ (iteration * 2654435761));
    final filling = fill && _hasFill;
    return _renderMix(
      stem: (track) => switch (track.id) {
        'drums' => filling ? _fillStemFor(track) : _variedDrumStem(track, rng),
        'melody' => _variedMelodyStem(track, rng),
        _ => _stemFor(track),
      },
    );
  }

  Float64List _variedDrumStem(LoopTrack track, Random rng) {
    if (meter != LoopMeter.fourFour && _drumOverrides.containsKey(track.id)) {
      return _stemFor(track);
    }
    final pattern = track.variants[_variantOf(track)];
    if (pattern is! DrumRowsPattern) return _stemFor(track);
    final varied = <Drum, List<bool>>{
      for (final MapEntry(key: drum, value: row) in pattern.rows.entries)
        drum: [
          for (var step = 0; step < row.length; step++)
            switch (drum) {
              // The kick anchors the groove — never mutated.
              Drum.kick => row[step],
              // Hats breathe: drop some, sprinkle new ones on off-eighths.
              Drum.hat => row[step]
                  ? rng.nextDouble() > 0.18
                  : step % meter.stepsPerPulse != 0 && rng.nextDouble() < 0.12,
              // Occasional snare ghosts on the bar's back half.
              Drum.snare => row[step] ||
                  (step % meter.stepsPerBar > meter.stepsPerBar ~/ 2 &&
                      !row[step] &&
                      rng.nextDouble() < 0.06),
              // Extended kit voices (open hat, clap, tom, rim, cowbell) pass
              // through the jam variation unchanged — authored as placed.
              _ => row[step],
            },
        ],
    };
    final drums = DrumRowsPattern(
      varied,
      velocities: meter == LoopMeter.fourFour ? null : pattern.velocities,
    );
    final prog = _progression;
    if (prog == null) {
      return _fitRows(track.id, drums).render(_timingFor(track.id), kit: _kit);
    }
    final stem = drums.render(_vampTiming, kit: _kit);
    final reps = prog.degrees.length ~/ 2;
    final out = Float64List(stem.length * reps);
    for (var r = 0; r < reps; r++) {
      out.setAll(r * stem.length, stem);
    }
    return out;
  }

  // C-pentatonic pitch classes, for ornament neighbours.
  static const _pentatonic = [0, 2, 4, 7, 9];

  int _pentatonicNeighbour(int midi, Random rng) {
    final up = rng.nextBool();
    for (var candidate = midi + (up ? 1 : -1);
        (candidate - midi).abs() <= 4;
        candidate += up ? 1 : -1) {
      if (_pentatonic.contains(candidate % 12)) return candidate;
    }
    return midi;
  }

  Float64List _variedMelodyStem(LoopTrack track, Random rng) {
    if (meter != LoopMeter.fourFour &&
        (_cellOverrides.containsKey(track.id) ||
            _trackVoices.containsKey(track.id))) {
      return _stemFor(track);
    }
    final cells = cellsFor(track.id);
    final pattern = track.variants[_variantOf(track)];
    if (cells == null || pattern is! MelodicPattern) return _stemFor(track);
    final varied = <PatternCell>[
      for (final cell in cells)
        if (cell.midis?.length == 1 &&
            cell.steps == 2 &&
            rng.nextDouble() < 0.35) ...[
          // Split a 2-step note into note + pentatonic neighbour ornament.
          PatternCell(midis: cell.midis, steps: 1),
          PatternCell(
            midis: [_pentatonicNeighbour(cell.midis!.single, rng)],
            steps: 1,
          ),
        ] else
          cell,
    ];
    return renderCells(
      _progression == null ? _fitCells(track.id, varied) : varied,
      pattern.instrument,
      _timingFor(track.id),
      transpose: pitchTranspose,
    );
  }

  /// Replace only the final two bars, including on longer polymetric loops.
  Float64List _fillStemFor(LoopTrack track) {
    final fill = switch (meter) {
      LoopMeter.fourFour => kDrumFillPattern,
      LoopMeter.threeFour => _waltzFill,
      LoopMeter.sixEight => _jigFill,
    };
    final ending =
        _stemCache['drums#fill'] ??= fill.render(_vampTiming, kit: _kit);
    if (ending.length == timing.totalSamples) return ending;
    // mixStems normalizes each entire stem. Match the peak before splicing
    // so the fill cannot turn earlier bars up or down. Leave both caches intact.
    final original = _stemFor(track);
    final peak = peakMagnitude(original);
    final fillPeak = peakMagnitude(ending);
    if (peak == 0 || fillPeak == 0) return original;
    final start = original.length - ending.length;
    final stem = Float64List(original.length)..setRange(0, start, original);
    for (var i = 0; i < ending.length; i++) {
      stem[start + i] = ending[i] / fillPeak * peak;
    }
    return stem;
  }
}
