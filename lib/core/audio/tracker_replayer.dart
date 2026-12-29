// lib/core/audio/tracker_replayer.dart
//
// The tick-based Tracker REPLAYER — the audio engine for the classic MOD
// effect-column PITCH commands (phase 2). Where the offline renderer
// (tracker_engine.dart) renders each note in isolation as a segment, the
// replayer walks order → pattern → row → TICK holding per-channel pitch / volume
// / LFO state across ticks, so effects that need cross-tick continuity —
// portamento, vibrato, tremolo, arpeggio — become possible. It synthesizes each
// additive channel with a PHASE-ACCUMULATING oscillator (`phase += 2π·f/sr` per
// sample, exactly like [renderNoteWithEffect]) so a time-varying frequency stays
// phase-continuous.
//
// Commands implemented here (additive voices):
//   0xy arpeggio · 1xx porta up · 2xx porta down · 3xx tone porta ·
//   4xy vibrato · 5xy tone-porta+vol-slide · 6xy vibrato+vol-slide ·
//   7xy tremolo · Axy volume slide (per-tick) · Cxx set volume.
//
// FLOW commands (phase 3) that change the ORDER/timeline are resolved at render
// time by [walkFlow], which expands order→pattern→row under the flow rules into
// the flat sequence of rows actually played, then renders that flattened song
// through the same per-channel path (so pitch commands AND non-additive voices
// keep working). Implemented: Bxx position jump · Dxx pattern break (with the
// classic decimal row param). The row-timing map maps each flat row back to its
// (orderIndex, patternIndex, row) so the playhead can follow the non-linear
// sequence. Implemented too: Exy extended — E1x/E2x fine porta, E3x glissando
// control, E4x/E7x vibrato/tremolo waveform (sine/saw/square), E5x set-finetune,
// E9x retrigger, EAx/EBx fine volume, ECx note cut, EDx note delay (per-tick, in
// ReplayVoice) + E6x pattern loop and EEx pattern delay (row-level flow, in
// walkFlow), plus Rxy retrigger+volslide (kFxRetrigVolSlide) and Txy tremor
// (kFxTremor). Fxx SET-SPEED (param <0x20 →
// ticks/row) AND SET-TEMPO (param ≥0x20 → BPM): [walkFlow] annotates every played
// row with the speed/tempo IN EFFECT for that row. A song with a single (or no)
// value renders UNIFORMLY (the top-of-module value, [songInitialSpeed]/
// [songInitialTempo]/[effectiveTiming]) — byte-identical to before. A MID-SONG
// change ([songUsesVariableTiming]) routes through [_replayVariable]: each row's
// duration follows its own tempo (laid back-to-back at accumulated sample
// offsets), so a tempo drop lengthens the song and songTotalMs/resolveTimingMap
// track the summed per-row durations.
//
// PER-CELL INSTRUMENT ([TrackerCell.instrument], 1-based into
// [TrackerSong.instruments]): a note can switch a channel's timbre, persisting
// per channel — so one channel can play piano then flute. Honoured on ADDITIVE
// channels (the tick oscillator re-reads the pool timbre) AND on SAMPLE channels
// (the tick voice swaps `cur` to the pool's SampleInstrument — see
// [_renderSampleChannelInto]). A per-cell reference to a non-additive pool
// instrument that is neither additive nor sample keeps the channel's own voice.
//
// 9xx sample-offset works on SAMPLE voices — the sample tick voice starts the
// read pointer at param×256 (and [SampleInstrument.renderChannel] does the same
// on the effect-free fallback path). MID-SONG speed/tempo CHANGES are handled by
// the variable render (see the Fxx note above). So an imported module's per-tick
// pitch/volume effects (porta/vibrato/tremolo/Cxx/Axy/arp/extended) now actually
// SOUND on its SAMPLED channels, not just additive ones.
//
// Mixing (see Trap A in docs/TRACKER_REPLAYER_HANDOVER.md): the replayer sums
// voices at a FIXED-normalized amplitude (each additive voice divided by its
// timbre's harmonic-sum, so peak ≤ 1) × the channel gain, then a tanh soft-knee —
// it does NOT unit-peak each stem per render. That is the whole point: a Cxx or a
// tremolo changes the summed amplitude audibly, instead of being normalized away.
// This is a deliberate divergence from the offline `mixStems` path, gated to the
// replayer (only songs that `usesCommands`). Non-additive channels (sfxr / sample
// / percussion) fall back to the offline whole-channel render, unit-peaked × gain
// like `mixStems`, so they still sound (their per-note effects are ignored for
// now — documented limitation).
//
// The state machine is exposed pure (no audio) via [traceChannel] for trajectory
// tests — see test/tracker_replayer_test.dart.
//
// Flutter-free → unit-tested without a device.

import 'dart:math';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/crisp_dsp/biquad.dart';
import 'package:comet_beat/core/audio/crisp_dsp/lfo.dart';
import 'package:comet_beat/core/audio/fx/fx_chain.dart';
import 'package:comet_beat/core/audio/fx/fx_spec.dart';
import 'package:comet_beat/core/audio/macro_sequence.dart';
import 'package:comet_beat/core/audio/mod/opl_voice.dart';
import 'package:comet_beat/core/audio/synth.dart';
import 'package:comet_beat/core/audio/tracker_engine.dart';
import 'package:comet_beat/core/audio/tracker_profile.dart';

import 'package:comet_beat/core/audio/tracker_replay.dart'
    show kFxVolumeSlide, kFxSetVolume, kDefaultTicksPerRow;
import 'package:comet_beat/core/audio/tracker_song.dart';
// Re-exported so every existing importer of this file keeps seeing
// periodForPitch / slidePitchByPeriod / kPortaSemitonesPerUnit / PitchDomain /
// ReplayProfile at the same address they always did.
export 'package:comet_beat/core/audio/tracker_profile.dart';

part 'tracker_replay_voice.dart';
part 'tracker_flow.dart';

// --- Command nibbles ---------------------------------------------------------

const int kFxArpeggio = 0x0; // 0xy (only when the param is non-zero)
const int kFxPortaUp = 0x1; // 1xx
const int kFxPortaDown = 0x2; // 2xx
const int kFxTonePorta = 0x3; // 3xx
const int kFxVibrato = 0x4; // 4xy
const int kFxTonePortaVolSlide = 0x5; // 5xy = 3xx (memory) + Axy
const int kFxVibratoVolSlide = 0x6; // 6xy = 4xy (continue) + Axy
const int kFxTremolo = 0x7; // 7xy
const int kFxSetPan =
    0x8; // 8xx — set channel pan: 0x00 left … 0x80 centre … 0xFF right
const int kFxSampleOffset =
    0x9; // 9xx — start a sample at xx×256 (sample voices)
const int kFxPositionJump = 0xB; // Bxx — continue at order xx, row 0
const int kFxPatternBreak = 0xD; // Dxx — next order entry, row = decimal(xx)
const int kFxSetSpeed = 0xF; // Fxx — <0x20 set speed (ticks/row); ≥0x20 tempo

/// Set speed (ticks per row) over the FULL 1–255 range, unambiguously.
///
/// [kFxSetSpeed] is MOD's `Fxx`, where the single parameter is overloaded: below
/// 0x20 it means speed, at or above it means tempo. That works for MOD and XM,
/// which really do encode it that way. IT and S3M do NOT — they have separate
/// `Axx` (speed, 1–255) and `Txx` (tempo) commands, so a legitimate `A99`
/// (speed 153) has no representation in `Fxx` at all and used to be clamped to
/// 0x1F. That silently truncated any IT/S3M passage built on a slow speed: on
/// `buddhia3.it` the final rows played at speed 31 instead of 153 and the render
/// came out 47 s short of libopenmpt's.
///
/// So IT/S3M `Axx` maps here instead, and the parameter is just the speed.
///
/// Value note: this has collided TWICE, so check properly before adding a
/// command — and check BOTH namespaces. The taken set is not just the `kFx*`
/// constants: `module_convert.dart` also switches on RAW hex literals, which is
/// what round one turned on (0x12 was a hardcoded S5x set-panbrello-waveform).
/// Round two was two workstreams picking 0x14 concurrently.
/// `tracker_fx_command_ids_test.dart` now parses this file and asserts the
/// kFx/kEx values are pairwise distinct, so a third round fails a test rather
/// than shipping a silently unreachable command.
const int kFxSetSpeedFull = 0x14;
const int kFxExtended =
    0xE; // Exy — sub-command in the high nibble of the param

// Exy sub-commands (the high nibble of the param; the low nibble is the value).
const int kExFinePortaUp = 0x1; // E1x — bump pitch up x fine units, once
const int kExFinePortaDown = 0x2; // E2x — bump pitch down x, once
const int kExPatternLoop = 0x6; // E60 set loop start · E6x loop back x times
const int kExRetrigger = 0x9; // E9x — retrigger the note every x ticks
const int kExFineVolUp = 0xA; // EAx — raise volume by x, once
const int kExFineVolDown = 0xB; // EBx — lower volume by x, once
const int kExNoteCut = 0xC; // ECx — cut the note (volume 0) at tick x
const int kExNoteDelay = 0xD; // EDx — delay the note trigger until tick x
const int kExGlissando =
    0x3; // E3x — 1: tone-porta snaps output to whole semitones · 0: off
const int kExVibratoWaveform = 0x4; // E4x — 0 sine · 1 saw(ramp) · 2 square
const int kExSetFinetune =
    0x5; // E5x — nudge the note's tune; 8 = centre, <8 flat, >8 sharp
const int kExTremoloWaveform = 0x7; // E7x — 0 sine · 1 saw(ramp) · 2 square
const int kExPatternDelay =
    0xE; // EEx — repeat the current row x extra times (row-level, in walkFlow)

/// E0x — toggle the Amiga/GUS HARDWARE output low-pass filter (the "LED" filter):
/// `E00` turns it OFF, `E01` turns it ON. Unlike Zxx ([kFxSetFilter], a per-VOICE
/// resonant filter with a 0..127 cutoff), this is a GLOBAL, fixed ~3.3 kHz
/// one-pole low-pass over the whole MASTER MIX, toggled on/off and persisting
/// across rows/orders until toggled again (see [hardwareFilterSchedule] /
/// [_HardwareLowPass]). S3M/IT spell the SAME hardware filter `S0x`; cross-format
/// importers map `S0x` ↔ `E0x` ([_s3mSpecialToFx] / [_fxToLetterEffect]). Default
/// OFF → no filtering → a render is byte-identical to the pre-filter engine.
const int kExSetHardwareFilter = 0x0;

/// Rxy — retrigger the note every y ticks, applying volume change code x on each
/// retrigger (the XM table). Not a 0x0–0xF nibble, so it never collides with the
/// classic MOD commands; importers can map XM effect 0x1B onto it.
const int kFxRetrigVolSlide = 0x1B;

/// Gxx — set GLOBAL volume (0x00–0x40), scaling the whole mix. XM effect 'G'
/// (0x10). A post-mix scalar, not a per-voice command; persists across rows.
const int kFxSetGlobalVolume = 0x10;

/// Hxy — GLOBAL volume slide: x raises, y lowers the global volume by that much
/// per tick (classic volume-slide semantics). XM effect 'H' (0x11).
const int kFxGlobalVolSlide = 0x11;

/// Pxy — PAN slide (XM effect 'P', 0x19): high nibble x slides the pan RIGHT, low
/// nibble y slides it LEFT, per tick. Modelled at ROW granularity in
/// [_panRegions] (like [kFxTempoSlide]): each row carrying Pxy steps the pan by
/// `(x−y) × (speed) / 128`, clamped to −1..1. Stereo-only.
const int kFxPanSlide = 0x19;

/// Txy — TEMPO slide (S3M/IT effect 'T'): high nibble 1 slides the tempo (BPM)
/// UP by the low nibble, else DOWN. Modelled at ROW granularity in [walkFlow] —
/// each row carrying Txx steps the tempo by `amount × (speed−1)` (the per-tick
/// slide summed over the row's non-first ticks), so it rides the existing
/// per-row-tempo variable-timing render. Clamped to a valid BPM (32–255).
const int kFxTempoSlide = 0x1F;

/// Txy — tremor: pulse the note ON for x ticks then OFF for y, repeating. XM
/// effect T and S3M/IT effect I map here.
const int kFxTremor = 0x1D;

/// Yxy — panbrello: a stereo pan LFO (IT/S3M).
const int kFxPanbrello = 0x1E;

/// Panbrello depth: pan units (−1…+1) per depth-nibble, so `Y_8` swings half
/// the field either way.
///
/// Was 1/15, which is the natural guess if you think of the nibble as 0–15 of a
/// full sweep. Measured against libopenmpt with the pan metric it is 1/16: our
/// travel came out 1.07 against their 0.99, once the pan LAW was fixed and the
/// comparison meant anything. Under the old constant-power law the same depth
/// measured 0.89 and looked SHALLOW — the law was hiding the sign of the error
/// as well as its size.
const double kPanbrelloDepthPerUnit = 1 / 16;

/// Set the panbrello LFO WAVEFORM (S3M/IT `S5x`): 0 sine · 1 saw(ramp) · 2
/// square. Persistent per-channel control state — the panbrello counterpart of
/// the vibrato (E4x) / tremolo (E7x) waveform selects — honored by the panbrello
/// LFO in [ReplayVoice.tick]. S3M/IT-only (like [kFxPanbrello] / [kFxSetFilter]);
/// no MOD/XM equivalent, so cross-format importers map `S5x` here. NB: 0x12 is
/// already taken by [kFxSetSpeedFull]; this uses 0x15 to avoid that collision.
const int kFxSetPanbrelloWaveform = 0x15;

/// `SAx` — set the HIGH byte of the sample-start offset (S3M/IT special
/// sub-command `S A x`). It seeds a per-channel high-offset MEMORY that a
/// SUBSEQUENT [kFxSampleOffset] (`9xx`) combines with, following the IT/OpenMPT
/// convention: the effective start = `(highOffset << 16) | (param9xx << 8)`
/// samples — the `9xx` param is the MIDDLE byte (`param × 256`) and `SAx` adds
/// the HIGH byte (`x × 65536`). The memory persists per channel until another
/// `SAx` changes it (effect memory), and is honoured by the sample tick voices
/// via [ReplayVoice.sampleReadStart]. S3M/IT-only (no MOD/XM equivalent), so
/// cross-format importers map `SAx` here; with a 0 high-offset a plain `9xx`
/// render is byte-identical to the classic behaviour. The next free command
/// code after the panbrello-waveform command.
const int kFxSetHighOffset = 0x13;

/// `S9x` — IT/S3M SOUND-CONTROL sub-command, carried in the low nibble of the
/// param (`_param & 0xF`). The two audible pairs are honoured by the sample tick
/// voices:
///   • `S9E` (0xE) — play FORWARD (the default); `S9F` (0xF) — play BACKWARD,
///     i.e. reverse sample playback: the read pointer DECREMENTS. A fresh
///     backward trigger with no `9xx` offset seeds at the sample end and walks
///     down to index 0, where a one-shot is exhausted (see [_readLoopedSample]'s
///     `backward` guard). For a LOOPING sample the pointer wraps back up by one
///     loop length at the loop start (a bounded reverse loop). Set on the voice
///     as [ReplayVoice.playBackward]; it persists per channel until cleared.
///   • `S90` (0x0) — surround OFF (the default); `S91` (0x1) — surround ON: the
///     classic IT pseudo-surround, rendering the note CENTRE with the RIGHT
///     output channel PHASE-INVERTED (R = −L) in the STEREO path. In the MONO
///     render surround has no audible effect (there is only one channel), so it
///     is a documented no-op there. Set on the voice as [ReplayVoice.surround].
/// Other `S9x` sub-commands (no audible target) are carried but ignored. With
/// the defaults (forward, surround-off) a render is byte-identical to the
/// pre-S9x behaviour.
///
/// ⚠️ 0x16, not 0x14 — 0x14 is [kFxSetSpeedFull]. Do not read a "free list" out
/// of a neighbouring comment: several commands collided that way, each author
/// reasoning from a snapshot that another commit had already invalidated.
/// `tracker_replayer_test.dart` reads THIS FILE and fails on any duplicate, so
/// add the constant and let the test tell you.
const int kFxSetSoundControl = 0x16;

/// `S7x` — IT/S3M PAST-NOTE / NNA control, carried in the low nibble of the param
/// (`_param & 0xF`). Honoured by the native NNA voice orchestration in
/// [_renderNativeTickZoneVoices]:
///   • `S70`/`S71`/`S72` — PAST-NOTE actions: cut / note-off (key-off) / fade the
///     channel's currently-ringing BACKGROUND (NNA) voices — every overlapping
///     voice that started on an EARLIER row than the command and is still active,
///     leaving the foreground note (the run containing this row) untouched. `S70`
///     hard-cuts at the command row, `S71` triggers the release (key-off) variant,
///     `S72` applies the instrument's fade-out from the command row.
///   • `S73`/`S74`/`S75`/`S76` — SET-NNA: install a per-channel override of the
///     New-Note Action used for the PREDECESSOR of the NEXT note on this channel:
///     cut / continue / note-off / note-fade. The override replaces the
///     instrument's `nativeNna` (NOT the duplicate-check action) for subsequent
///     notes on the channel until another `S7[3-6]` changes it. It is stored as
///     the engine's INTERNAL action code (0 = cut, 1 = note-off/release, 2 = fade,
///     3 = continue/leave), matching the switch that already consumes
///     `nativeNnaOf`.
///   • `S77`/`S78` vol-env off/on, `S79`/`S7A` pan-env off/on, `S7B`/`S7C`
///     pitch/filter-env off/on — per-voice envelope TOGGLES, applied by the
///     sample tick voices. Each sets a persistent enable flag on the channel's
///     [ReplayVoice] ([ReplayVoice.volEnvEnabled] / `panEnvEnabled` /
///     `pitchEnvEnabled`, all DEFAULT enabled). When a flag is OFF the matching
///     native envelope is SKIPPED for that voice — the sample plays at its base
///     volume / pan / pitch for that dimension, as if the instrument carried no
///     such envelope. The flags persist across rows and streaming chunk
///     boundaries with the rest of the voice state.
/// With no `S7x` present a render is byte-identical to the pre-S7x behaviour.
/// Command code 0x17 — 0x16 is [kFxSetSoundControl]; 0x12/0x18/0x1A remain free.
const int kFxSetPastNote = 0x17;

/// Zxx — set the resonant low-pass FILTER (IT effect 'Z'): `Z00..Z7F` set the
/// cutoff (the param IS the 0..127 cutoff), `Z80..ZFF` set the resonance (param
/// `& 0x7F`). Decoded per-voice in [ReplayVoice.armRow]; applied by the sample
/// tick voices via a stateful [Biquad] low-pass. Carried across streaming chunks
/// with the rest of the voice state.
const int kFxSetFilter = 0x1C;

/// Corner frequency (Hz) of the Amiga/GUS HARDWARE output low-pass toggled by
/// E0x/S0x ([kExSetHardwareFilter]). The classic Amiga "LED"/Paula filter and the
/// ST3 SoundBlaster/GUS output filter both sit around ~3.3 kHz; modelled as a
/// single-pole (6 dB/oct) low-pass over the master mix.
const double kAmigaFilterCutoffHz = 3300.0;

// --- IT resonant low-pass filter mapping (OpenMPT/IT formula) -----------------
//
// Cutoff (0..127) → corner frequency (Hz):
//   fc = 110 · 2^(0.25 + cutoff/24)
// This is OpenMPT's `CutOffToFrequency` with the neutral filter modifier (256,
// i.e. no filter-envelope/cutoff-swing offset): `computedCutoff = cutoff·512`
// and `fc = 110·2^(0.25 + computedCutoff/(24·512))`. Clamped to [120 Hz,
// Nyquist]. cutoff 127 ≈ 5.1 kHz (near-open); low cutoffs get dark, as IT is.
//
// Resonance (0..127) → biquad Q:
//   Q = 0.70710678 · 10^(1.2 · resonance/127)
// resonance 0 → Butterworth Q≈0.707 (no resonant peak); 127 → Q≈11.2 (≈+24 dB
// peak). This drives the RBJ low-pass [Biquad] resonance directly.
double itFilterCutoffHz(int cutoff, {double sampleRate = kSampleRate + 0.0}) {
  final c = cutoff.clamp(0, 127).toDouble();
  final fc = 110.0 * pow(2.0, 0.25 + c / 24.0);
  final nyquist = sampleRate / 2.0;
  return fc.clamp(120.0, nyquist - 1.0);
}

double itFilterResonanceQ(int resonance) {
  final r = resonance.clamp(0, 127).toDouble();
  return 0.70710678 * pow(10.0, 1.2 * r / 127.0);
}

// --- Filter-envelope cutoff modulation (OpenMPT/IT) ---------------------------
//
// When an IT instrument's third envelope is a FILTER envelope, its 0..64 value
// modulates the cutoff. Following OpenMPT's `CutOffToFrequency(cutoff,
// flt_modifier)`: the envelope value `v` (0..64) becomes the filter modifier
// `flt = v·4` (0..256), and
//   computedCutoff = clamp(cutoff · (flt + 256), 0, 127·512)
//   fc = 110 · 2^(0.25 + computedCutoff/(24·512))
// v = 64 → flt = 256 → computedCutoff = cutoff·512 → the NEUTRAL cutoff (matches
// [itFilterCutoffHz] with no envelope). Lower values darken (v = 0 → cutoff·256,
// i.e. ~one octave down). This lets a rising envelope open the filter over the
// note and a falling envelope close it. [fltModifier] is 0..256.
double itFilterCutoffHzMod(
  int cutoff,
  int fltModifier, {
  double sampleRate = kSampleRate + 0.0,
}) {
  final c = cutoff.clamp(0, 127);
  final m = fltModifier.clamp(0, 256);
  final computed = (c * (m + 256)).clamp(0, 127 * 512).toDouble();
  final fc = 110.0 * pow(2.0, 0.25 + computed / (24.0 * 512.0));
  final nyquist = sampleRate / 2.0;
  return fc.clamp(120.0, nyquist - 1.0);
}

// --- Tuning constants (MUSICAL APPROXIMATIONS, not period-accurate MOD) -------
//
// Real MOD effects operate on Amiga period units; we model pitch in fractional
// semitones, so these map a command's param to a per-tick semitone/volume delta.
// Chosen for a pleasant musical feel; documented so the trajectory tests pin
// them.

// The `PORTA_PERIOD` compile-time gate that used to live here is GONE.
//
// It existed while we did not know which slide model was right, and it was
// wrong in shape as well as default: the model is a per-FORMAT property, so one
// global switch could never be right for a library holding MOD, XM, S3M and IT
// at once. XM and IT are linear by definition; MOD and S3M are period, which is
// what libopenmpt, libxmp and micromod all do and what took the portamento
// fixtures from 0.55 to 1.000 against them.
//
// Where a real PREFERENCE remains — MOD/S3M hardware-accurate versus the
// gentler evenly-spaced reading — it is now a user setting
// (`SettingsService.authenticSlides`), resolved into each song's
// [ReplayProfile] at import. A voice consults nothing global; see
// [trackerAuthenticSlidesDefault].

/// Vibrato phase advance (radians) per speed-unit (x), per tick.
///
/// ProTracker adds `x*4` to an **8-bit** position each tick and indexes a
/// 32-entry table with `(pos >> 2) & 0x1F`, taking the sign from `pos < 128`.
/// The position wraps every 256 units, so a full cycle takes 256/(4x) =
/// **64/x ticks**. We had 32/x, i.e. every vibrato in every module ran at
/// exactly twice its intended rate — the residual PLAN.md §6 X1 measured at
/// 0.02 and could not explain. No reading of the format gives 32/x; this was a
/// plain bug, not one of the deliberate approximations, so it is fixed
/// unconditionally rather than behind the period-accuracy gate.
const double kVibratoRadPerSpeedUnit = 2 * pi / 64;

/// Tremolo depth: volume units (0..64) per depth-unit (y).
///
/// ProTracker computes `(sineTable[i] * y) >> 6` — one shift LESS than vibrato,
/// so 255·y/64, nearly four volume units per depth-unit. We had 1.0, a quarter
/// of the real swing. Cosine-based spectral similarity is amplitude-invariant
/// and so read tremolo at 0.999 while it was four times too shallow; the
/// envelope correlation is the metric that sees this.
const double kTremoloDepthPerUnit = 255 / 64;

/// Tremolo phase advance (radians) per speed-unit (x), per tick — same 64/x
/// cycle as vibrato, and it had the same doubled rate.
const double kTremoloRadPerSpeedUnit = 2 * pi / 64;

/// Panbrello phase advance (radians) per speed-unit (x), per tick: a full cycle
/// takes **256/x ticks**, IT's own rule — a 256-entry table stepped by the
/// speed nibble.
///
/// This sat at 32/x for a long time with a comment admitting it was unverified,
/// because ProTracker has no panbrello and the 64/x finding that fixed vibrato
/// therefore said nothing about it. Declining to guess was right; the evidence
/// simply had to be gone and got. Counting pan sweeps off the reference renders
/// of `test/fixtures/fmt/panbrello_*.it`:
///
///                     ours(32/x)   openmpt   xmp   256/x predicts
///   speed 4           18           3         2     2.25
///   speed 2            9           2         1     1.125
///
/// So it ran EIGHT times too fast. The two references differ by one count from
/// each other, which is phase and rounding around a partial cycle rather than a
/// disagreement — they bracket the prediction, we were nowhere near it.
///
/// ⚠️ Panning is invisible to the sweep's spectral and envelope metrics, which
/// both downmix to mono; these fixtures read 1.000 and 0.93 while this was
/// eight times out. It took a pan-trajectory metric to see it at all.
const double kPanbrelloRadPerSpeedUnit = 2 * pi / 256;

/// The full channel volume (classic tracker 0..64).
const int kMaxVolume = 64;

// --- Row-timing map ----------------------------------------------------------

/// One entry of the replayer's timing map: the wall-clock onset of a played row,
/// with the order/pattern/row it corresponds to. Under flow commands (phase 3)
/// the cadence and order become non-uniform; the Advanced screen's playhead reads
/// this instead of assuming fixed pattern lengths.
class RowTiming {
  const RowTiming(this.startMs, this.orderIndex, this.patternIndex, this.row);

  final int startMs;
  final int orderIndex;
  final int patternIndex;
  final int row;

  @override
  String toString() =>
      'RowTiming($startMs ms, order $orderIndex, pat $patternIndex, row $row)';
}

/// The result of a replay: the mixed PCM16 and the row-timing map.
class ReplayResult {
  const ReplayResult(this.pcm, this.timing);

  final Int16List pcm;
  final List<RowTiming> timing;
}

// --- Audio rendering ---------------------------------------------------------

double _freqOfMidi(double midi) => 440.0 * pow(2.0, (midi - 69.0) / 12.0);

double _tanh(double x) {
  final e = exp(2 * x);
  return (e - 1) / (e + 1);
}

/// The row after [from] (exclusive) in [cells] that (re)triggers a note, or
/// `cells.length` if none — the end of the current note's run (for the envelope).
int _nextTriggerRow(List<TrackerCell> cells, int from) {
  for (var r = from + 1; r < cells.length; r++) {
    if (ReplayVoice.triggers(cells[r])) return r;
  }
  return cells.length;
}

/// The run length in SECONDS of the note (re)triggered at row [from] — from its
/// row start to the next trigger (or the pattern end) — the envelope's timebase.
double _runSeconds(
  List<TrackerCell> cells,
  int from,
  int rows,
  TrackerTiming timing,
) {
  final runEnd = _nextTriggerRow(cells, from);
  final endSample =
      runEnd < rows ? timing.stepStartSample(runEnd) : timing.totalSamples;
  final runSamples = endSample - timing.stepStartSample(from);
  return runSamples > 0 ? runSamples / kSampleRate : 0.001;
}

/// Whether [instrument] is an additive voice the replayer synthesizes tick-wise.
Instrument? _additiveOf(TrackerInstrument instrument) =>
    instrument is AdditiveInstrument ? instrument.instrument : null;

/// Renders a NON-additive channel note by note, so each note is played by its
/// EFFECTIVE instrument — the channel's [channelInstrument] by default, swapped
/// to `pool[cell.instrument-1]` when a cell names a per-cell instrument (any
/// type; persists per channel, tracker-style). This is what lets a sample
/// channel pick a different sample per note (module fidelity + the per-note
/// enabler for 9xx / mid-song timing).
///
/// Each note is rendered over its EXACT run: the trigger cell plus a dummy
/// cap-trigger at the run's end (so the instrument's run-length-dependent
/// envelope fades exactly where the whole-channel render would), then only the
/// run's samples are copied in. Consequence: with no instrument change this is
/// BYTE-IDENTICAL to `channelInstrument.renderChannel(cells, timing)` — the
/// regression guard the tests pin. Cost is one `renderChannel` per note (each
/// only synthesizes its single note), fine for offline render.
Float64List renderChannelPerNote(
  TrackerInstrument channelInstrument,
  List<TrackerCell> cells,
  TrackerTiming timing,
  List<TrackerInstrument> pool, {
  VolumeEnvelope? envelope,
}) {
  final stem = Float64List(timing.totalSamples);
  // One reusable whole-song scratch buffer for every note render on this
  // channel — instead of a fresh Float64List(totalSamples) per note-run inside
  // each renderChannel. Cuts allocation from O(notes × song) to O(song) per
  // channel. Each note clears only its own run window before rendering, so the
  // reuse is byte-identical to the fresh-buffer path (see the fillRange below).
  final scratch = Float64List(timing.totalSamples);
  final rows = cells.length;
  var curInst = channelInstrument;
  var startStep = 0;
  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final sustainSteps = run.$2;
    final releaseSteps = run.$3;
    final steps = sustainSteps + releaseSteps;

    final trigger = cells[startStep];
    if (trigger.instrument > 0 && trigger.instrument - 1 < pool.length) {
      curInst = pool[trigger.instrument - 1];
    }
    if (midi != null) {
      final capRow = startStep + sustainSteps;
      final one = List<TrackerCell>.filled(rows, TrackerCell.empty)
        ..[startStep] = trigger;
      if (capRow < rows) {
        // An isolated run needs the same boundary semantics as the source
        // channel. A following note is a tracker choke, not a key-off: use a
        // dummy retrigger so SampleInstrument keeps full sustain through the
        // boundary. Only an explicit release run should enter ADSR release.
        one[capRow] =
            releaseSteps > 0 ? TrackerCell.noteCut : TrackerCell(midi: midi);
      }
      final s = timing.stepStartSample(startStep);
      final endRow = startStep + steps;
      final e =
          endRow < rows ? timing.stepStartSample(endRow) : timing.totalSamples;
      // Clear ONLY this note's run window before rendering it. Required for
      // correctness: a previous note's NNA / release tail may have written past
      // its own window into this one. We only ever read [s, lim) (lim <= e), and
      // each later note clears its own window, so tails past e are never read.
      scratch.fillRange(s, min(e, scratch.length), 0.0);
      final buf = curInst.renderChannel(one, timing, into: scratch);
      final lim = min(e, min(buf.length, stem.length));
      final instrumentEnvelope =
          curInst is SampleInstrument ? curInst.nativeVolumeEnvelope : null;
      if (envelope == null || instrumentEnvelope != null) {
        for (var i = s; i < lim; i++) {
          stem[i] += buf[i];
        }
      } else {
        // Shape each note by the volume envelope (time from the note's onset).
        for (var i = s; i < lim; i++) {
          stem[i] += buf[i] * envelope.levelAt((i - s) / kSampleRate * 1000);
        }
      }
    }
    startStep += steps;
  }
  return stem;
}

/// Whether [cells] carry any PER-TICK pitch/volume effect (porta/tone-porta/
/// vibrato/tremolo/vol-slide/set-volume/arpeggio/extended) — the ones that need
/// the tick voice to sound. Flow (Bxx/Dxx/E6x) and 9xx are handled elsewhere and
/// don't count here. SAx (kFxSetHighOffset) DOES count: it seeds the per-channel
/// high-offset memory a later 9xx reads, so its channel must run the tick voice
/// (armRow) even if it carries no other per-tick effect.
/// Whether an instrument's zones carry a New-Note Action or duplicate check —
/// i.e. whether the channel is POLYPHONIC and needs the NNA voice renderer.
///
/// NNA is a property of the INSTRUMENT, not of the pattern, so a channel can
/// need polyphony while carrying no effect command at all. The dispatch used to
/// ask only `_hasPerTickEffect`, which meant a plain column of notes on an
/// NNA instrument went to the one-note-at-a-time fast path and the whole NNA
/// model never ran. Three fixes aimed at the NNA code changed the measurement
/// by exactly nothing before this turned out to be why.
bool _needsNnaVoices(TrackerInstrument instrument) {
  if (instrument is! MultiSampleInstrument) return false;
  for (final zone in instrument.zones.values) {
    if (nativeNnaOf(zone) != 0 || nativeDctOf(zone) != 0) return true;
  }
  return false;
}

/// Impulse Tracker's New-Note-Action encoding → the engine's action code.
///
/// IT numbers them `0` cut, `1` continue, `2` note off, `3` note fade. The
/// engine's switch uses `0` cut, `1` release, `2` fade, `3` leave alone. The two
/// agree only on `cut`, so passing IT's number through unmapped meant three of
/// the four actions did something else entirely — see the call site.
int _engineActionForItNna(int itNna) => switch (itNna) {
      1 => 3, // continue → leave the ringing voice alone
      2 => 1, // note off → release it
      3 => 2, // note fade → fade it out
      _ => 0, // cut
    };

/// Samples per TICK, from a row-start table and that row's tick count.
///
/// The release model needs a tick duration and most of the render helpers never
/// see a `TrackerTiming` — but every one of them receives `rowStart`, and a row
/// is exactly `ticksPerRow` ticks long, so the tick falls out of what is already
/// in scope. Threading tempo through seven signatures instead would be the
/// cascade this file has been bitten by before.
double _tickSamplesFrom(List<int> rowStart, List<int> ticksPerRow) =>
    rowStart.length > 1 && ticksPerRow.isNotEmpty && ticksPerRow.first > 0
        ? (rowStart[1] - rowStart[0]) / ticksPerRow.first
        : 0.0;

/// The gain still applied to a RELEASED voice, [relSamples] after its release.
///
/// Trackers and our own authored songs release differently, and conflating them
/// is why NNA note-off and note-fade both measured wrong (`nna_off.it` envelope
/// 0.34, `nna_fade.it` 0.21, against references agreeing at 0.94 and 0.99):
///
///   * With [ReplayProfile.trackerRelease], a FADEOUT is a LINEAR ramp — IT
///     counts `0x10000` down by `fadeout << 6` per tick, so it empties in
///     `1024 / fadeout` ticks, two ticks at the fixture's 512. And if the
///     instrument has a volume ENVELOPE, that envelope's release segment is the
///     whole release; the caller already applies it, so anything further here
///     would be a second decay on top of it.
///   * Without it — our own authored songs, and MOD/S3M which have neither
///     envelopes nor fadeout — the exponential below is the intended behaviour
///     rather than an approximation of a tracker, so it is left exactly as it
///     was and those renders stay byte-identical.
double _releaseGain({
  required bool released,
  required int relSamples,
  required int nativeFadeout,
  required bool hasVolumeEnvelope,
  required ReplayProfile profile,
  required double tickSamples,
}) {
  if (!released) return 1.0;
  if (profile.trackerRelease) {
    if (nativeFadeout > 0 && tickSamples > 0) {
      final fadeSamples = (1024.0 / nativeFadeout) * tickSamples;
      return (1.0 - relSamples / fadeSamples).clamp(0.0, 1.0);
    }
    if (hasVolumeEnvelope) return 1.0;
  }
  final fadeRate = nativeFadeout / 1024.0;
  return fadeRate > 0
      ? exp(-fadeRate * relSamples / kSampleRate * 8.0)
      : exp(-relSamples / (0.03 * kSampleRate));
}

bool _hasPerTickEffect(List<TrackerCell> cells) {
  for (final c in cells) {
    final cmd = c.fxCmd;
    if (cmd == kFxPortaUp ||
        cmd == kFxPortaDown ||
        cmd == kFxTonePorta ||
        cmd == kFxVibrato ||
        cmd == kFxTonePortaVolSlide ||
        cmd == kFxVibratoVolSlide ||
        cmd == kFxTremolo ||
        cmd == kFxVolumeSlide ||
        cmd == kFxSetVolume ||
        cmd == kFxRetrigVolSlide ||
        cmd == kFxTremor ||
        cmd == kFxPanbrello ||
        cmd == kFxSetPanbrelloWaveform ||
        // 8xx set-pan and Pxy pan-slide are not per-TICK effects — 8xx lands
        // once on tick 0 — but they need the same effect-aware render path,
        // because the simpler note path this predicate falls through to has no
        // pan at all. Omitting them meant a channel whose ONLY effect was `8xx`
        // rendered dead centre: measured travel 0.00 where libopenmpt gives
        // 0.50. Nothing caught it because every comparison downmixed to mono
        // until the pan metric existed (PLAN.md §6).
        //
        // Same reasoning the doc comment above already gives for SAx, which is
        // likewise not per-tick and likewise has to count.
        cmd == kFxSetPan ||
        cmd == kFxPanSlide ||
        cmd == kFxSetFilter ||
        cmd == kFxSetHighOffset ||
        cmd == kFxSetSoundControl ||
        cmd == kFxSetPastNote ||
        cmd == kFxExtended) {
      return true;
    }
    if (cmd == kFxArpeggio && c.fxParam != 0) return true;
  }
  return false;
}

/// Maps a neighbour-tap integer position [j] to a valid sample index for the
/// 4-point cubic read, resolving it CONSISTENTLY with the main read position:
///  • a forward loop wraps a tap past the loop end back to the loop start, and
///    clamps a tap that runs off the front of the sample (idx-1 < 0) to 0;
///  • a ping-pong loop folds the tap through [foldLoopPosition] (the same fold
///    the read pointer follows), so a tap on the reflected side reads the
///    reflected sample;
///  • a non-looping sample clamps taps to the sample bounds (like [resampleCubic]
///    endpoint handling) — the very start of a sample repeats sample[0].
int _wrapSampleIndex(
  int j,
  int len,
  bool loops,
  bool pingPong,
  int loopStart,
  int loopLen,
) {
  if (loops && loopLen > 0) {
    if (pingPong) {
      final folded =
          foldLoopPosition(j.toDouble(), loopStart, loopLen, pingPong: true)
              .floor();
      return folded < 0 ? 0 : (folded >= len ? len - 1 : folded);
    }
    final loopEnd = loopStart + loopLen;
    if (j >= loopEnd) {
      final w = loopStart + ((j - loopStart) % loopLen);
      return w < 0 ? 0 : (w >= len ? len - 1 : w);
    }
  }
  return j < 0 ? 0 : (j >= len ? len - 1 : j);
}

/// Reads [sample] at the fractional position [readPos] using **4-point cubic
/// (Catmull-Rom) interpolation** — the tick-voice analogue of the offline
/// [resampleCubic] pitcher, so command songs get the same smoother resampling as
/// the simple-song path instead of 2-point linear. Fetches the four neighbours
/// `s[idx-1..idx+2]`, each mapped through [_wrapSampleIndex] so loop / ping-pong
/// wrap is respected per tap (MultiPLAY's looped-neighbour handling,
/// ../MultiPLAY/src/sample_builtintype.h:288-305), and blends by the fractional
/// part. Allocation-free (top-level helper calls, no closures) for the hot
/// streaming loop. Returns null when a one-shot (non-looping) sample is
/// exhausted, so callers can stop the note — same signalling as before.
double? _readLoopedSample(
  Float64List sample,
  double readPos,
  bool loops,
  bool pingPong,
  int loopStart,
  int loopLen, {
  bool backward = false,
}) {
  if (sample.isEmpty) return null;
  var src = readPos;
  if (loops && loopLen > 0) {
    if (pingPong) {
      src = foldLoopPosition(readPos, loopStart, loopLen, pingPong: true);
    } else {
      final loopEnd = loopStart + loopLen;
      if (src >= loopEnd || src < loopStart) {
        src = loopStart + ((src - loopStart) % loopLen);
      }
    }
  }

  var idx = src.floor();
  if (!loops) {
    // One-shot exhaustion: forward runs off the END, backward runs off the
    // START (index 0). A forward render never sets [backward], so this is
    // byte-identical to the classic top-only guard.
    if (backward ? idx < 0 : idx >= sample.length - 1) return null;
  } else {
    if (idx < 0 || idx >= sample.length) {
      final span = loopLen > 0 ? loopLen : sample.length;
      final start = loopLen > 0 ? loopStart : 0;
      idx = start + ((idx - start) % span);
    }
    idx = idx.clamp(0, sample.length - 1).toInt();
  }

  final frac = src - src.floor();
  final len = sample.length;
  final p0 = sample[
      _wrapSampleIndex(idx - 1, len, loops, pingPong, loopStart, loopLen)];
  final p1 =
      sample[_wrapSampleIndex(idx, len, loops, pingPong, loopStart, loopLen)];
  final p2 = sample[
      _wrapSampleIndex(idx + 1, len, loops, pingPong, loopStart, loopLen)];
  final p3 = sample[
      _wrapSampleIndex(idx + 2, len, loops, pingPong, loopStart, loopLen)];
  final t2 = frac * frac;
  final t3 = t2 * frac;
  return 0.5 *
      (2 * p1 +
          (-p0 + p2) * frac +
          (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 +
          (-p0 + 3 * p1 - 3 * p2 + p3) * t3);
}

/// Test-only handle on the private tick-voice cubic reader [_readLoopedSample],
/// so interpolation-quality tests can exercise the exact production read. Not
/// used by production code (see test/interpolation_quality_test.dart).
double? readLoopedSampleForTest(
  Float64List sample,
  double readPos, {
  bool loops = false,
  bool pingPong = false,
  int loopStart = 0,
  int loopLen = 0,
}) =>
    _readLoopedSample(sample, readPos, loops, pingPong, loopStart, loopLen);

/// Stereo counterpart of the per-tick sample voice. It keeps the native right
/// waveform while applying the same pitch/volume/effect state as the mono tick
/// path. [rowStart] is absolute within the returned buffer, so this also serves
/// variable-tempo flow renders.
({Float64List left, Float64List right}) _renderSampleChannelStereoTicks(
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticksPerRow,
  List<TrackerInstrument>? pool, {
  (Float64List, Float64List)? into,
}) {
  final tickSamplesLocal = _tickSamplesFrom(rowStart, ticksPerRow);
  final total = rowStart.last;
  // Optional caller-provided scratch (whole-song export): zero-fill and reuse
  // instead of allocating a fresh per-run buffer. Peak/scale run over [0,total)
  // exactly as before, so the result is byte-identical.
  final left =
      into != null ? (into.$1..fillRange(0, total, 0.0)) : Float64List(total);
  final right =
      into != null ? (into.$2..fillRange(0, total, 0.0)) : Float64List(total);
  final env = channel.volumeEnvelope;
  final hasEnv = env != null && !env.isEmpty;
  const declickSec = 0.003;
  final rows = cells.length;
  var cur = channel.instrument is SampleInstrument ? channel.instrument : null;
  final voice = ReplayVoice(profile: channel.profile);
  var readPos = 0.0;
  var noteStartSample = 0;
  var releaseStartSample = 0;
  var rowPan = channel.pan.clamp(-1.0, 1.0);

  // §4 sample-voice macros (OPT-IN) — volume/pitch/arpeggio like the mono path,
  // plus PAN (meaningful only in stereo). Empty (the default) → byte-identical.
  MacroSequence? volMacro, pitchMacro, arpMacro, panMacro;
  if (channel.instrument is SampleInstrument) {
    for (final m in (channel.instrument as SampleInstrument).macros) {
      if (m.isEmpty) continue;
      switch (m.target) {
        case MacroTarget.volume:
          volMacro = m;
        case MacroTarget.pitch:
          pitchMacro = m;
        case MacroTarget.arpeggio:
          arpMacro = m;
        case MacroTarget.pan:
          panMacro = m;
        case MacroTarget.duty:
          break;
      }
    }
  }
  final hasMacros = volMacro != null ||
      pitchMacro != null ||
      arpMacro != null ||
      panMacro != null;
  var macroTick = 0;

  for (var r = 0; r < rows; r++) {
    final cell = cells[r];
    final cellInst = cell.instrument;
    if (cellInst > 0 &&
        pool != null &&
        cellInst - 1 < pool.length &&
        pool[cellInst - 1] is SampleInstrument) {
      cur = pool[cellInst - 1];
    }
    if (cell.fxCmd == kFxSetPan) {
      rowPan = _panFromParam(cell.fxParam);
    } else if (cell.fxCmd == kFxPanSlide) {
      final rightAmount = (cell.fxParam >> 4) & 0xF;
      final leftAmount = cell.fxParam & 0xF;
      rowPan = (rowPan + (rightAmount - leftAmount) * ticksPerRow[r] / 128.0)
          .clamp(-1.0, 1.0);
    }
    voice.armRow(cell);
    if (voice.releasedThisRow) releaseStartSample = rowStart[r];
    if (voice.retriggeredThisRow) {
      final os = cur is SampleInstrument ? cur.offsetScale : 1.0;
      if (cur is SampleInstrument) {
        voice.armFilterOnTrigger(
          cur.filterCutoff,
          cur.filterResonance,
          cur.nativeFilterEnvelope,
        );
      }
      readPos = voice.reverseSeed(
        voice.sampleReadStart(cell, os),
        cur is SampleInstrument ? cur.sample.length : 0,
      );
      noteStartSample = rowStart[r];
      macroTick = 0;
    }
    if ((!voice.active && !voice.released && !voice.hasPendingNote) ||
        cur is! SampleInstrument ||
        cur.sample.isEmpty) {
      continue;
    }

    final baseMidi = cur.baseMidi;
    final sample = cur.sample;
    final sampleRight = cur.sampleRight;
    final loops = cur.loops;
    final pingPong = cur.pingPong;
    final loopStart = cur.loopStart;
    final loopLen = cur.loopLength;
    // A held note uses the IT sustain loop until a key-off. The tick voice is
    // only entered for effect-bearing rows, so it must make the same choice as
    // SampleInstrument.renderChannel instead of silently falling through to
    // the ordinary playback loop.
    final useSustainLoop = cur.sustainLoops;
    final playbackLoopStart = useSustainLoop ? cur.sustainLoopStart : loopStart;
    final playbackLoopLength = useSustainLoop ? cur.sustainLoopLength : loopLen;
    final playbackPingPong = useSustainLoop ? cur.sustainPingPong : pingPong;
    final playbackLoops = useSustainLoop || loops;
    final rowS = rowStart[r];
    final rowE = rowStart[r + 1];
    final tpr = ticksPerRow[r] < 1 ? 1 : ticksPerRow[r];
    for (var k = 0; k < tpr; k++) {
      final ts = rowS + ((rowE - rowS) * k) ~/ tpr;
      final te = rowS + ((rowE - rowS) * (k + 1)) ~/ tpr;
      final state = voice.tick(k, tpr);
      if (state.retrigger) {
        readPos = voice.playBackward ? (sample.length - 1).toDouble() : 0.0;
        noteStartSample = ts;
        macroTick = 0;
      }
      if (!voice.active && !voice.released) continue;
      var vol = (state.volume / kMaxVolume) * voice.noteVolume * cur.volume;
      var macroSemis = 0.0;
      var macroPan = 0.0;
      if (hasMacros) {
        if (volMacro != null) {
          vol *= volMacro.valueAt(macroTick, fallback: 64).clamp(0, 64) / 64.0;
        }
        if (pitchMacro != null) macroSemis += pitchMacro.valueAt(macroTick);
        if (arpMacro != null) macroSemis += arpMacro.valueAt(macroTick);
        if (panMacro != null) macroPan += panMacro.valueAt(macroTick) / 32.0;
        macroTick++;
      }
      for (var i = ts; i < te && i < total; i++) {
        final activeLoopStart = voice.released ? loopStart : playbackLoopStart;
        final activeLoopLength = voice.released ? loopLen : playbackLoopLength;
        final activePingPong = voice.released ? pingPong : playbackPingPong;
        final activeLoops = voice.released ? loops : playbackLoops;
        final activeLoopEnd = activeLoopStart + activeLoopLength;
        if (voice.playBackward) {
          // Reverse loop wrap (see the mono path): a backward pointer off the
          // FRONT of a forward loop jumps back up by one loop length.
          if (activeLoops &&
              !activePingPong &&
              activeLoopLength > 0 &&
              readPos < activeLoopStart) {
            readPos += activeLoopLength;
          }
        } else if (activeLoops &&
            !activePingPong &&
            activeLoopLength > 0 &&
            readPos >= activeLoopEnd) {
          readPos = activeLoopStart +
              ((readPos - activeLoopStart) % activeLoopLength);
        }
        final value = _readLoopedSample(
          sample,
          readPos,
          activeLoops,
          activePingPong,
          activeLoopStart,
          activeLoopLength,
          backward: voice.playBackward,
        );
        if (value == null) break;
        final rightValue = sampleRight == null
            ? value
            : _readLoopedSample(
                  sampleRight,
                  readPos,
                  activeLoops,
                  activePingPong,
                  activeLoopStart,
                  activeLoopLength,
                  backward: voice.playBackward,
                ) ??
                0.0;
        // Per-voice resonant low-pass (IT initial cutoff/resonance + Zxx + the
        // filter-cutoff envelope). A no-op pass-through when the voice is
        // unfiltered; updateFilterEnv is a no-op without a filter envelope.
        voice.updateFilterEnv((i - noteStartSample) / kSampleRate * 1000);
        final fValue = voice.filterOut(value);
        final fRight =
            sampleRight == null ? fValue : voice.filterOutRight(rightValue);
        final t = (i - noteStartSample) / kSampleRate;
        final attack = t < declickSec ? t / declickSec : 1.0;
        final nativeEnv = voice.volEnvEnabled ? cur.nativeVolumeEnvelope : null;
        final level = nativeEnv?.levelAt(t * 1000, released: voice.released) ??
            (hasEnv ? env.levelAt(t * 1000) : 1.0);
        final pan = (rowPan +
                state.pan +
                macroPan +
                (channel.panEnvelope?.panAt(t * 1000) ?? 0.0) +
                (voice.panEnvEnabled
                    ? (cur.nativePanEnvelope?.panAt(t * 1000) ?? 0.0)
                    : 0.0))
            .clamp(-1.0, 1.0);
        final relSamples = max(0, i - releaseStartSample);
        final release = _releaseGain(
          released: voice.released,
          relSamples: relSamples,
          nativeFadeout: cur.nativeFadeout,
          hasVolumeEnvelope: cur.nativeVolumeEnvelope != null,
          profile: channel.profile,
          tickSamples: tickSamplesLocal,
        );
        final amount = vol * attack * level * release;
        // Anti-click: hard-cut residue tail (panned as the note was) vs. a
        // soft-start fade-in applied equally to both channels of one output
        // sample. Mirror this block byte-for-byte in the streaming stereo path.
        final double outL, outR;
        if (voice.noteCut) {
          voice.residueStepStereo();
          outL = voice.resOutL;
          outR = voice.resOutR;
        } else {
          final sg = voice.softStartGain();
          final double cl, cr;
          if (voice.surround) {
            // IT/S3M pseudo-surround (S91): render the note CENTRE with the
            // RIGHT channel PHASE-INVERTED, i.e. R = −L. Pan / stereo-sample
            // balance is bypassed while surround is on; the left value drives
            // both channels so the anti-correlation is exact.
            final centre = fValue * amount * sg;
            cl = centre;
            cr = -centre;
          } else if (sampleRight != null) {
            final leftGain = pan > 0 ? 1.0 - pan : 1.0;
            final rightGain = pan < 0 ? 1.0 + pan : 1.0;
            cl = fValue * amount * leftGain * sg;
            cr = fRight * amount * rightGain * sg;
          } else {
            final panG = channel.profile.panLaw.gains(pan.toDouble());
            cl = fValue * amount * panG.left * sg;
            cr = fValue * amount * panG.right * sg;
          }
          voice.keepResidueStereo(cl, cr);
          outL = cl;
          outR = cr;
        }
        left[i] += outL;
        right[i] += outR;
        final pitch = voice.pitchEnvEnabled
            ? (cur.nativePitchEnvelope?.semitonesAt(
                  t * 1000,
                  released: voice.released,
                ) ??
                0.0)
            : 0.0;
        final incr =
            pow(2.0, (state.pitch - baseMidi + pitch + macroSemis) / 12.0);
        readPos += voice.playBackward ? -incr : incr;
      }
    }
  }

  final nativeSample = channel.instrument is SampleInstrument &&
      !(channel.instrument as SampleInstrument).normalize;
  var peak = 0.0;
  if (!nativeSample) {
    for (var i = 0; i < total; i++) {
      peak = max(peak, max(left[i].abs(), right[i].abs()));
    }
    if (peak == 0) return (left: left, right: right);
  }
  final scale = nativeSample ? channel.gain : channel.gain / peak;
  for (var i = 0; i < total; i++) {
    left[i] *= scale;
    right[i] *= scale;
  }
  return (left: left, right: right);
}

/// Renders a SAMPLE channel through a per-tick voice: a fractional resampling
/// read-pointer whose advance follows the tick voice's instantaneous PITCH
/// (porta/vibrato/arpeggio) and whose amplitude follows its VOLUME (tremolo/Cxx/
/// Axy) — the sample-instrument analogue of the additive tick voice. So an
/// imported module's pitch/volume effects actually sound on its sampled channels.
/// Per-cell instrument switches the sample; 9xx sets the start offset; a note is
/// one-shot (no loop, matching [SampleInstrument.renderChannel]); a short attack
/// declick + the channel [VolumeEnvelope] shape it. Unit-peak × gain like the
/// other non-additive paths.
void _renderSampleChannelInto(
  Float64List mix,
  TrackerChannel channel,
  List<TrackerCell> cells,
  TrackerTiming timing,
  int ticksPerRow,
  int sampleOffset, {
  List<TrackerInstrument>? pool,
}) {
  // Tick length for the release model; `timing` is available here, unlike
  // in the row-table helpers.
  final tickSamplesLocal = ticksPerRow > 0
      ? (timing.stepStartSample(1) - timing.stepStartSample(0)) / ticksPerRow
      : 0.0;
  final env = channel.volumeEnvelope;
  final hasEnv = env != null && !env.isEmpty;
  const declickSec = 0.003;
  final stem = Float64List(timing.totalSamples);
  final rows = cells.length;
  var cur = channel.instrument is SampleInstrument ? channel.instrument : null;
  final voice = ReplayVoice(profile: channel.profile);
  var readPos = 0.0; // fractional index into the current sample
  var noteStartSample = 0;
  var releaseStartSample = 0;

  // §4 sample-voice macros (OPT-IN): per-tick volume/pitch/arpeggio modulation
  // read from the channel's sample instrument. Empty (the default) → the vol/incr
  // expressions below are untouched, so an existing render stays byte-identical.
  MacroSequence? volMacro, pitchMacro, arpMacro;
  if (channel.instrument is SampleInstrument) {
    for (final m in (channel.instrument as SampleInstrument).macros) {
      if (m.isEmpty) continue;
      switch (m.target) {
        case MacroTarget.volume:
          volMacro = m;
        case MacroTarget.pitch:
          pitchMacro = m;
        case MacroTarget.arpeggio:
          arpMacro = m;
        case MacroTarget.pan:
        case MacroTarget.duty:
          break; // not applied on the sample path (documented follow-up)
      }
    }
  }
  final hasMacros = volMacro != null || pitchMacro != null || arpMacro != null;
  var macroTick = 0; // ticks since the current note-on (drives the macros)

  for (var r = 0; r < rows; r++) {
    final cellInst = cells[r].instrument;
    if (cellInst > 0 &&
        pool != null &&
        cellInst - 1 < pool.length &&
        pool[cellInst - 1] is SampleInstrument) {
      cur = pool[cellInst - 1];
    }
    voice.armRow(cells[r]);
    if (voice.releasedThisRow) releaseStartSample = timing.stepStartSample(r);
    if (voice.retriggeredThisRow) {
      final c = cells[r];
      final os = cur is SampleInstrument ? cur.offsetScale : 1.0;
      if (cur is SampleInstrument) {
        voice.armFilterOnTrigger(
          cur.filterCutoff,
          cur.filterResonance,
          cur.nativeFilterEnvelope,
        );
      }
      readPos = voice.reverseSeed(
        voice.sampleReadStart(c, os),
        cur is SampleInstrument ? cur.sample.length : 0,
      );
      noteStartSample = timing.stepStartSample(r);
    }
    if ((!voice.active && !voice.released && !voice.hasPendingNote) ||
        cur is! SampleInstrument ||
        cur.sample.isEmpty) {
      continue;
    }

    final baseMidi = cur.baseMidi;
    final s = cur.sample;
    final loops = cur.loops;
    final pingPong = cur.pingPong;
    final loopStart = cur.loopStart;
    final loopLen = cur.loopLength;
    final useSustainLoop = cur.sustainLoops;
    final playbackLoopStart = useSustainLoop ? cur.sustainLoopStart : loopStart;
    final playbackLoopLength = useSustainLoop ? cur.sustainLoopLength : loopLen;
    final playbackPingPong = useSustainLoop ? cur.sustainPingPong : pingPong;
    final playbackLoops = useSustainLoop || loops;
    final rowStart = timing.stepStartSample(r);
    final rowEnd =
        r + 1 < rows ? timing.stepStartSample(r + 1) : timing.totalSamples;
    for (var k = 0; k < ticksPerRow; k++) {
      final ts = rowStart + ((rowEnd - rowStart) * k) ~/ ticksPerRow;
      final te = rowStart + ((rowEnd - rowStart) * (k + 1)) ~/ ticksPerRow;
      final state = voice.tick(k, ticksPerRow);
      if (state.retrigger) {
        readPos = voice.playBackward ? (s.length - 1).toDouble() : 0.0;
        noteStartSample = ts;
        macroTick = 0; // a fresh note-on restarts the macros
      }
      if (!voice.active && !voice.released) continue;
      var vol = (state.volume / kMaxVolume) * voice.noteVolume * cur.volume;
      // Macro modulation for THIS tick (no-op when absent → byte-identical).
      var macroSemis = 0.0;
      if (hasMacros) {
        if (volMacro != null) {
          vol *= volMacro.valueAt(macroTick, fallback: 64).clamp(0, 64) / 64.0;
        }
        if (pitchMacro != null) macroSemis += pitchMacro.valueAt(macroTick);
        if (arpMacro != null) macroSemis += arpMacro.valueAt(macroTick);
        macroTick++;
      }
      for (var i = ts; i < te && i < stem.length; i++) {
        final activeLoopStart = voice.released ? loopStart : playbackLoopStart;
        final activeLoopLength = voice.released ? loopLen : playbackLoopLength;
        final activePingPong = voice.released ? pingPong : playbackPingPong;
        final activeLoops = voice.released ? loops : playbackLoops;
        final activeLoopEnd = activeLoopStart + activeLoopLength;
        if (voice.playBackward) {
          // Reverse loop wrap: a backward pointer that walks off the FRONT of a
          // forward loop jumps back up by one loop length (bounded reverse loop).
          if (activeLoops &&
              !activePingPong &&
              activeLoopLength > 0 &&
              readPos < activeLoopStart) {
            readPos += activeLoopLength;
          }
        } else if (activeLoops &&
            !activePingPong &&
            activeLoopLength > 0 &&
            readPos >= activeLoopEnd) {
          readPos = activeLoopStart +
              ((readPos - activeLoopStart) % activeLoopLength);
        }
        final sampleVal = _readLoopedSample(
          s,
          readPos,
          activeLoops,
          activePingPong,
          activeLoopStart,
          activeLoopLength,
          backward: voice.playBackward,
        );
        if (sampleVal == null) break; // one-shot: sample exhausted (front/back)
        final t = (i - noteStartSample) / kSampleRate;
        final attack = t < declickSec ? t / declickSec : 1.0;
        final nativeEnv = voice.volEnvEnabled ? cur.nativeVolumeEnvelope : null;
        final el = nativeEnv?.levelAt(t * 1000, released: voice.released) ??
            (hasEnv ? env.levelAt(t * 1000) : 1.0);
        final relSamples = max(0, i - releaseStartSample);
        final release = _releaseGain(
          released: voice.released,
          relSamples: relSamples,
          nativeFadeout: cur.nativeFadeout,
          hasVolumeEnvelope: cur.nativeVolumeEnvelope != null,
          profile: channel.profile,
          tickSamples: tickSamplesLocal,
        );
        // Anti-click: a hard cut (ECx) emits a decaying residue tail instead of
        // an instant zero; a real trigger fades in over the soft-start ramp.
        voice.updateFilterEnv(t * 1000);
        if (voice.noteCut) {
          stem[i] += voice.residueStep();
        } else {
          final sg = voice.softStartGain();
          final out =
              voice.filterOut(sampleVal) * vol * attack * el * release * sg;
          stem[i] += voice.keepResidue(out);
        }
        final pitch = voice.pitchEnvEnabled
            ? (cur.nativePitchEnvelope?.semitonesAt(
                  t * 1000,
                  released: voice.released,
                ) ??
                0.0)
            : 0.0;
        final incr =
            pow(2.0, (state.pitch - baseMidi + pitch + macroSemis) / 12.0);
        readPos += voice.playBackward ? -incr : incr;
      }
    }
  }

  final nativeSample = channel.instrument is SampleInstrument &&
      !(channel.instrument as SampleInstrument).normalize;
  var peak = 0.0;
  if (!nativeSample) {
    for (final v in stem) {
      if (v.abs() > peak) peak = v.abs();
    }
    if (peak == 0) return;
  }
  final scale = nativeSample ? channel.gain : channel.gain / peak;
  final n = min(stem.length, mix.length - sampleOffset);
  for (var i = 0; i < n; i++) {
    mix[sampleOffset + i] += stem[i] * scale;
  }
}

/// The variable-timing sibling of [_renderSampleChannelInto]: the same per-tick
/// resampling read-pointer (pitch/volume effects + sample loop), but over
/// VARIABLE row spans — row `r` runs from absolute sample `rowStart[r]` to
/// `rowStart[r+1]`, subdivided into `ticksPerRow[r]` ticks. So a SAMPLE channel
/// that carries per-tick effects (porta/vibrato/tremolo/Cxx/Axy) AND a mid-song
/// tempo/speed change (or a per-pattern length change) plays those effects
/// instead of falling back to one-shot-per-note. Mixes into the absolute-offset
/// `mix` (rowStart is already absolute), unit-peak × gain like the other
/// non-additive paths.
void _renderSampleChannelIntoVariable(
  List<double> mix,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticksPerRow,
  List<TrackerInstrument>? pool, {
  void Function(int i, double v)? nativeSink,
}) {
  final tickSamplesLocal = _tickSamplesFrom(rowStart, ticksPerRow);
  // Bounded-memory direct path: when a NATIVE (normalize==false) run is rendered
  // for the stereo export, [nativeSink] receives each produced sample already
  // scaled by the channel gain (== the `mix[i] += stem[i] * gain` the buffered
  // path would emit) so no whole-run `stem`/output buffer is allocated at all.
  // The caller must only pass a sink when scale == channel.gain (native sample).
  final useSink = nativeSink != null;
  final env = channel.volumeEnvelope;
  final hasEnv = env != null && !env.isEmpty;
  const declickSec = 0.003;
  final rows = cells.length;
  final stemLen = rowStart[rows];
  final stem = useSink ? Float64List(0) : Float64List(stemLen);
  var cur = channel.instrument is SampleInstrument ? channel.instrument : null;
  final voice = ReplayVoice(profile: channel.profile);
  var readPos = 0.0;
  var noteStartSample = 0;
  var releaseStartSample = 0;

  // §4 sample-voice macros (OPT-IN) — variable-timing twin of the uniform sample
  // path. Empty (the default) → the vol/read-rate below are the originals.
  MacroSequence? volMacro, pitchMacro, arpMacro;
  if (channel.instrument is SampleInstrument) {
    for (final m in (channel.instrument as SampleInstrument).macros) {
      if (m.isEmpty) continue;
      switch (m.target) {
        case MacroTarget.volume:
          volMacro = m;
        case MacroTarget.pitch:
          pitchMacro = m;
        case MacroTarget.arpeggio:
          arpMacro = m;
        case MacroTarget.pan:
        case MacroTarget.duty:
          break;
      }
    }
  }
  final hasMacros = volMacro != null || pitchMacro != null || arpMacro != null;
  var macroTick = 0;

  for (var r = 0; r < rows; r++) {
    final cellInst = cells[r].instrument;
    if (cellInst > 0 &&
        pool != null &&
        cellInst - 1 < pool.length &&
        pool[cellInst - 1] is SampleInstrument) {
      cur = pool[cellInst - 1];
    }
    voice.armRow(cells[r]);
    if (voice.releasedThisRow) releaseStartSample = rowStart[r];
    if (voice.retriggeredThisRow) {
      final c = cells[r];
      final os = cur is SampleInstrument ? cur.offsetScale : 1.0;
      if (cur is SampleInstrument) {
        voice.armFilterOnTrigger(
          cur.filterCutoff,
          cur.filterResonance,
          cur.nativeFilterEnvelope,
        );
      }
      readPos = voice.sampleReadStart(c, os);
      noteStartSample = rowStart[r];
      macroTick = 0;
    }
    if ((!voice.active && !voice.released && !voice.hasPendingNote) ||
        cur is! SampleInstrument ||
        cur.sample.isEmpty) {
      continue;
    }

    final baseMidi = cur.baseMidi;
    final s = cur.sample;
    final loops = cur.loops;
    final pingPong = cur.pingPong;
    final loopStart = cur.loopStart;
    final loopLen = cur.loopLength;
    final useSustainLoop = cur.sustainLoops;
    final playbackLoopStart = useSustainLoop ? cur.sustainLoopStart : loopStart;
    final playbackLoopLength = useSustainLoop ? cur.sustainLoopLength : loopLen;
    final playbackPingPong = useSustainLoop ? cur.sustainPingPong : pingPong;
    final playbackLoops = useSustainLoop || loops;
    final rowS = rowStart[r];
    final rowE = rowStart[r + 1];
    final tpr = ticksPerRow[r] < 1 ? 1 : ticksPerRow[r];
    for (var k = 0; k < tpr; k++) {
      final ts = rowS + ((rowE - rowS) * k) ~/ tpr;
      final te = rowS + ((rowE - rowS) * (k + 1)) ~/ tpr;
      final state = voice.tick(k, tpr);
      if (state.retrigger) {
        readPos = 0.0;
        noteStartSample = ts;
        macroTick = 0;
      }
      if (!voice.active && !voice.released) continue;
      var vol = (state.volume / kMaxVolume) * voice.noteVolume * cur.volume;
      var macroSemis = 0.0;
      if (hasMacros) {
        if (volMacro != null) {
          vol *= volMacro.valueAt(macroTick, fallback: 64).clamp(0, 64) / 64.0;
        }
        if (pitchMacro != null) macroSemis += pitchMacro.valueAt(macroTick);
        if (arpMacro != null) macroSemis += arpMacro.valueAt(macroTick);
        macroTick++;
      }
      for (var i = ts; i < te && i < stemLen; i++) {
        final activeLoopStart = voice.released ? loopStart : playbackLoopStart;
        final activeLoopLength = voice.released ? loopLen : playbackLoopLength;
        final activePingPong = voice.released ? pingPong : playbackPingPong;
        final activeLoops = voice.released ? loops : playbackLoops;
        final activeLoopEnd = activeLoopStart + activeLoopLength;
        if (activeLoops &&
            !activePingPong &&
            activeLoopLength > 0 &&
            readPos >= activeLoopEnd) {
          readPos = activeLoopStart +
              ((readPos - activeLoopStart) % activeLoopLength);
        }
        final sampleVal = _readLoopedSample(
          s,
          readPos,
          activeLoops,
          activePingPong,
          activeLoopStart,
          activeLoopLength,
        );
        if (sampleVal == null) break; // one-shot: sample exhausted
        final t = (i - noteStartSample) / kSampleRate;
        final attack = t < declickSec ? t / declickSec : 1.0;
        final nativeEnv = voice.volEnvEnabled ? cur.nativeVolumeEnvelope : null;
        final el = nativeEnv?.levelAt(t * 1000, released: voice.released) ??
            (hasEnv ? env.levelAt(t * 1000) : 1.0);
        final relSamples = max(0, i - releaseStartSample);
        final release = _releaseGain(
          released: voice.released,
          relSamples: relSamples,
          nativeFadeout: cur.nativeFadeout,
          hasVolumeEnvelope: cur.nativeVolumeEnvelope != null,
          profile: channel.profile,
          tickSamples: tickSamplesLocal,
        );
        // Anti-click: hard-cut residue tail vs. soft-start fade-in (see the
        // buffered [_renderSampleChannelInto] emit). [sv] is the finished value
        // BEFORE channel gain, so the residue tracks the pre-gain scalar.
        voice.updateFilterEnv(t * 1000);
        final double sv;
        if (voice.noteCut) {
          sv = voice.residueStep();
        } else {
          final sg = voice.softStartGain();
          final out =
              voice.filterOut(sampleVal) * vol * attack * el * release * sg;
          sv = voice.keepResidue(out);
        }
        if (useSink) {
          // Native (scale == channel.gain): emit the finished PCM sample value
          // directly — identical to the buffered `mix[i] += stem[i] * gain`.
          nativeSink(i, sv * channel.gain);
        } else {
          stem[i] += sv;
        }
        final pitch = voice.pitchEnvEnabled
            ? (cur.nativePitchEnvelope?.semitonesAt(
                  t * 1000,
                  released: voice.released,
                ) ??
                0.0)
            : 0.0;
        readPos +=
            pow(2.0, (state.pitch - baseMidi + pitch + macroSemis) / 12.0);
      }
    }
  }

  // samples were streamed to the sink; no stem to mix down.
  if (useSink) {
    return;
  }

  final nativeSample = channel.instrument is SampleInstrument &&
      !(channel.instrument as SampleInstrument).normalize;
  var peak = 0.0;
  if (!nativeSample) {
    for (final v in stem) {
      if (v.abs() > peak) peak = v.abs();
    }
    if (peak == 0) return;
  }
  final scale = nativeSample ? channel.gain : channel.gain / peak;
  final n = min(stem.length, mix.length);
  for (var i = 0; i < n; i++) {
    mix[i] += stem[i] * scale;
  }
}

/// The synthesis parameters of an additive [inst] (harmonics + envelope + the
/// L1 harmonic norm used to keep the voice's peak ≤ 1). Recomputed whenever a
/// per-cell instrument switches the additive timbre.
({List<double> harmonics, double attackSec, double decay, double harmNorm})
    _timbreParamsOf(Instrument inst) {
  final t = timbreFor(inst);
  var norm = 0.0;
  for (final h in t.harmonics) {
    norm += h.abs();
  }
  return (
    harmonics: t.harmonics,
    attackSec: t.attackMs / 1000,
    decay: t.decay,
    harmNorm: norm == 0 ? 1 : norm,
  );
}

/// Bakes a PROCEDURAL [inst] (a non-sample, non-additive voice — plucked string,
/// FM, sfxr, subtractive) into a one-shot [SampleInstrument] so the per-tick
/// sample voice ([_renderSampleChannelInto]) can apply pitch/volume effects to
/// it. Renders ONE reference note — the channel's first sounding pitch, else
/// middle C — across [timing], then roots that PCM at the reference MIDI.
///
/// This is a sampler tradeoff, and deliberately opt-in: the baked voice's timbre
/// becomes pitch-independent (a real instrument's does not), and a note held
/// longer than the reference render decays to silence. For a technique-
/// articulated preview that is the right tradeoff; for a faithful offline render
/// the caller leaves `articulateProcedural` off and the whole-channel render is
/// used instead.
SampleInstrument _bakeProceduralToSample(
  TrackerInstrument inst,
  List<TrackerCell> cells,
  TrackerTiming timing,
) {
  var refMidi = 60;
  for (final c in cells) {
    final m = c.midi;
    if (m != null && m > 0) {
      refMidi = m;
      break;
    }
  }
  // One sustained reference note for the whole pattern, so any note the sample
  // voice later plays is covered by the baked PCM.
  final refCells = <TrackerCell>[
    TrackerCell(midi: refMidi),
    ...List<TrackerCell>.filled(cells.length - 1, TrackerCell.empty),
  ];
  final pcm = inst.renderChannel(refCells, timing);
  return SampleInstrument('baked_${inst.id}', pcm, baseMidi: refMidi);
}

/// Renders a PULSE channel through a per-tick voice: a square oscillator whose
/// DUTY (0..1), pitch and amplitude follow the §4 macros tick by tick — the
/// chiptune PWM voice. Reached only when the pulse carries macros (a macro-free
/// pulse uses the cheaper whole-channel [PulseInstrument.renderChannel]).
void _renderPulseChannelInto(
  Float64List mix,
  TrackerChannel channel,
  List<TrackerCell> cells,
  TrackerTiming timing,
  int ticksPerRow,
  int sampleOffset,
) {
  final pulse = channel.instrument as PulseInstrument;
  final gain = channel.gain;
  final baseDuty = pulse.duty.clamp(0.02, 0.98);
  MacroSequence? volMacro, pitchMacro, arpMacro, dutyMacro;
  for (final m in pulse.macros) {
    if (m.isEmpty) continue;
    switch (m.target) {
      case MacroTarget.volume:
        volMacro = m;
      case MacroTarget.pitch:
        pitchMacro = m;
      case MacroTarget.arpeggio:
        arpMacro = m;
      case MacroTarget.duty:
        dutyMacro = m;
      case MacroTarget.pan:
        break; // mono mix — pan is a no-op here
    }
  }
  var macroTick = 0;
  const declickSec = 0.003;
  final voice = ReplayVoice(profile: channel.profile);
  var phase = 0.0;
  final rows = cells.length;
  for (var r = 0; r < rows; r++) {
    voice.armRow(cells[r]);
    if (voice.retriggeredThisRow) {
      phase = 0;
      voice.noteStartSample = sampleOffset + timing.stepStartSample(r);
      voice.noteSeconds = _runSeconds(cells, r, rows, timing);
      macroTick = 0;
    }
    if (!voice.active && !voice.hasPendingNote) continue;
    final rowStart = sampleOffset + timing.stepStartSample(r);
    final rowEnd = sampleOffset +
        (r + 1 < rows ? timing.stepStartSample(r + 1) : timing.totalSamples);
    for (var k = 0; k < ticksPerRow; k++) {
      final ts = rowStart + ((rowEnd - rowStart) * k) ~/ ticksPerRow;
      final te = rowStart + ((rowEnd - rowStart) * (k + 1)) ~/ ticksPerRow;
      final state = voice.tick(k, ticksPerRow);
      if (state.retrigger) {
        phase = 0;
        voice.noteStartSample = ts;
        voice.noteSeconds = _runSeconds(cells, r, rows, timing);
        macroTick = 0;
      }
      if (!voice.active) continue;
      var pitch = state.pitch;
      var vol = (state.volume / kMaxVolume) * voice.noteVolume * gain;
      var duty = baseDuty;
      if (pitchMacro != null) pitch += pitchMacro.valueAt(macroTick);
      if (arpMacro != null) pitch += arpMacro.valueAt(macroTick);
      if (volMacro != null) {
        vol *= volMacro.valueAt(macroTick, fallback: 64).clamp(0, 64) / 64.0;
      }
      if (dutyMacro != null) {
        duty = (dutyMacro.valueAt(macroTick, fallback: 32).clamp(0, 63) / 63.0)
            .clamp(0.02, 0.98);
      }
      macroTick++;
      final inc = _freqOfMidi(pitch) / kSampleRate;
      for (var i = ts; i < te && i < mix.length; i++) {
        final t = (i - voice.noteStartSample) / kSampleRate;
        if (t < 0) continue;
        final attack = t < declickSec ? t / declickSec : 1.0;
        mix[i] += ((phase - phase.floorToDouble()) < duty ? 0.6 : -0.6) *
            vol *
            attack;
        phase += inc;
      }
    }
  }
}

/// Renders one channel's [cells] into [mix] starting at [sampleOffset]. Additive
/// voices synthesize per tick (honouring commands); other instruments fall back
/// to the offline whole-channel render (unit-peak × gain), so they still sound.
///
/// [articulateProcedural] (default off) opts a procedural voice into the baked-
/// sample tick path so its per-tick techniques sound — see the branch below.
void _renderChannelInto(
  Float64List mix,
  TrackerChannel channel,
  List<TrackerCell> cells,
  TrackerTiming timing,
  int ticksPerRow,
  int sampleOffset, {
  List<TrackerInstrument>? pool,
  bool articulateProcedural = false,
}) {
  if (channel.muted || !cells.any((c) => !c.isEmpty)) return;

  if (channel.instrument is MultiSampleInstrument &&
      (_hasPerTickEffect(cells) || _needsNnaVoices(channel.instrument))) {
    _renderMultiSampleChannelInto(
      mix,
      channel,
      cells,
      timing,
      ticksPerRow,
      sampleOffset,
    );
    return;
  }

  final inst = _additiveOf(channel.instrument);
  if (inst == null) {
    // A PULSE voice with §4 macros renders through its own tick voice so the
    // duty/volume/pitch macros modulate per tick; a macro-free pulse keeps the
    // whole-channel render below (byte-identical).
    if (channel.instrument is PulseInstrument &&
        (channel.instrument as PulseInstrument).macros.isNotEmpty) {
      _renderPulseChannelInto(
        mix,
        channel,
        cells,
        timing,
        ticksPerRow,
        sampleOffset,
      );
      return;
    }
    // A SAMPLE channel that carries per-tick pitch/volume effects (porta/
    // vibrato/tremolo/Cxx/Axy/arp/extended), a resonant filter, or §4 instrument
    // MACROS renders through the sample TICK voice so those actually SOUND (the
    // whole-channel render can't do per-tick modulation). Effect-free,
    // filter-free, macro-free sample channels — and sfxr/percussion — keep the
    // unchanged non-additive render below (byte-identical).
    if (channel.instrument is SampleInstrument &&
        (_hasPerTickEffect(cells) ||
            (channel.instrument as SampleInstrument).hasFilter ||
            (channel.instrument as SampleInstrument).macros.isNotEmpty)) {
      _renderSampleChannelInto(
        mix,
        channel,
        cells,
        timing,
        ticksPerRow,
        sampleOffset,
        pool: pool,
      );
      return;
    }
    // Opt-in ([articulateProcedural], default OFF so every module/tracker render
    // stays byte-identical): a PROCEDURAL voice (plucked/FM/sfxr — rendered at a
    // FIXED pitch by its whole-channel render, so per-tick pitch/volume effects
    // are otherwise silent) is BAKED to a one-shot sample and routed through the
    // sample tick voice, so its techniques (vibrato/porta/tremolo/…) actually
    // sound. The tab "articulate techniques" preview turns this on.
    if (articulateProcedural &&
        channel.instrument is! SampleInstrument &&
        channel.instrument is! MultiSampleInstrument &&
        _hasPerTickEffect(cells)) {
      final baked = TrackerChannel.derivedFrom(
        channel,
        id: channel.id,
        instrument: _bakeProceduralToSample(channel.instrument, cells, timing),
        rows: cells.length,
      );
      _renderSampleChannelInto(
        mix,
        baked,
        cells,
        timing,
        ticksPerRow,
        sampleOffset,
      );
      return;
    }
    // Non-additive: build the channel stem, unit-peak × gain, sum at true
    // amplitude. With no per-cell instrument this is the unchanged whole-channel
    // render; with per-cell instruments it's a per-note render (each note played
    // by its pool instrument) that is BYTE-IDENTICAL to the whole render when the
    // instrument doesn't change (see renderChannelPerNote).
    final hasPerCell = pool != null && cells.any((c) => c.instrument != 0);
    final env = channel.volumeEnvelope;
    final hasEnv = env != null && !env.isEmpty;
    final stem = (hasPerCell || hasEnv)
        ? renderChannelPerNote(
            channel.instrument,
            cells,
            timing,
            pool ?? const <TrackerInstrument>[],
            envelope: hasEnv ? env : null,
          )
        : channel.instrument.renderChannel(cells, timing);
    var peak = 0.0;
    for (final v in stem) {
      if (v.abs() > peak) peak = v.abs();
    }
    if (peak == 0) return;
    final scale = channel.instrument is SampleInstrument &&
            !(channel.instrument as SampleInstrument).normalize
        ? channel.gain
        : channel.gain / peak;
    final n = min(stem.length, mix.length - sampleOffset);
    for (var i = 0; i < n; i++) {
      mix[sampleOffset + i] += stem[i] * scale;
    }
    return;
  }

  // The current additive timbre — the channel's by default, swapped when a cell
  // names an additive pool instrument (persists per channel, tracker-style).
  var tp = _timbreParamsOf(inst);
  final gain = channel.gain;

  // §4 instrument macros (OPT-IN): per-tick volume/pitch/arpeggio modulation
  // read from the channel's additive instrument. Empty (the default) → the
  // arithmetic below is untouched, so an existing render stays byte-identical.
  MacroSequence? volMacro, pitchMacro, arpMacro;
  if (channel.instrument is AdditiveInstrument) {
    for (final m in (channel.instrument as AdditiveInstrument).macros) {
      if (m.isEmpty) continue;
      switch (m.target) {
        case MacroTarget.volume:
          volMacro = m;
        case MacroTarget.pitch:
          pitchMacro = m;
        case MacroTarget.arpeggio:
          arpMacro = m;
        case MacroTarget.pan:
        case MacroTarget.duty:
          break; // not applied on the additive path (documented follow-up)
      }
    }
  }
  final hasMacros = volMacro != null || pitchMacro != null || arpMacro != null;
  var macroTick = 0; // ticks since the current note-on (drives the macros)

  final voice = ReplayVoice(profile: channel.profile);
  final rows = cells.length;
  for (var r = 0; r < rows; r++) {
    // Per-cell instrument: switch the additive timbre if the cell names an
    // additive pool instrument (a non-additive reference is ignored here).
    final cellInst = cells[r].instrument;
    if (cellInst > 0 && pool != null && cellInst - 1 < pool.length) {
      final pi = _additiveOf(pool[cellInst - 1]);
      if (pi != null) tp = _timbreParamsOf(pi);
    }
    voice.armRow(cells[r]);
    // Only a note that ACTUALLY triggers at tick 0 resets the envelope state
    // now. A pending EDx delay must NOT touch it here — a prior note may still be
    // ringing through ticks 0..x-1, and moving its start would re-attack it. The
    // delayed note sets its own start/run when it fires in the tick loop below.
    if (voice.retriggeredThisRow) {
      voice.oscPhase = 0;
      voice.noteStartSample = sampleOffset + timing.stepStartSample(r);
      voice.noteSeconds = _runSeconds(cells, r, rows, timing);
      macroTick = 0; // a fresh note-on restarts the macros
    }
    // A silent row: no live note and nothing pending to trigger this row.
    if (!voice.active && !voice.hasPendingNote) continue;

    final rowStart = sampleOffset + timing.stepStartSample(r);
    final rowEnd = sampleOffset +
        (r + 1 < rows ? timing.stepStartSample(r + 1) : timing.totalSamples);
    for (var k = 0; k < ticksPerRow; k++) {
      final ts = rowStart + ((rowEnd - rowStart) * k) ~/ ticksPerRow;
      final te = rowStart + ((rowEnd - rowStart) * (k + 1)) ~/ ticksPerRow;
      final state = voice.tick(k, ticksPerRow);
      // A retrigger (E9x) or a delayed note (EDx) restarts the envelope here —
      // at the actual fire tick, so a delayed note's start/run are set only when
      // it sounds (never disturbing a prior ringing note earlier in the row).
      if (state.retrigger) {
        voice.oscPhase = 0;
        voice.noteStartSample = ts;
        voice.noteSeconds = _runSeconds(cells, r, rows, timing);
        macroTick = 0; // an E9x/EDx (re)trigger restarts the macros
      }
      if (!voice.active) continue; // pre-delay silence / never triggered
      // Apply the macros to THIS tick's pitch/volume (no-op when absent, so the
      // freq/volScale below are the exact original expressions).
      var pitch = state.pitch;
      var volScale = (state.volume / kMaxVolume) * voice.noteVolume * gain;
      if (hasMacros) {
        if (pitchMacro != null) pitch += pitchMacro.valueAt(macroTick);
        if (arpMacro != null) pitch += arpMacro.valueAt(macroTick);
        if (volMacro != null) {
          volScale *=
              volMacro.valueAt(macroTick, fallback: 64).clamp(0, 64) / 64.0;
        }
        macroTick++;
      }
      final freq = _freqOfMidi(pitch);
      final phaseInc = 2 * pi * freq / kSampleRate;
      for (var i = ts; i < te && i < mix.length; i++) {
        final t = (i - voice.noteStartSample) / kSampleRate;
        if (t < 0) continue;
        final attack = t < tp.attackSec ? t / tp.attackSec : 1.0;
        final env = attack * exp(-tp.decay * t / voice.noteSeconds);
        var sample = 0.0;
        for (var h = 0; h < tp.harmonics.length; h++) {
          sample += tp.harmonics[h] * sin(voice.oscPhase * (h + 1));
        }
        final el = channel.volumeEnvelope?.levelAt(t * 1000) ?? 1.0;
        mix[i] += (sample / tp.harmNorm) * env * volScale * el;
        voice.oscPhase += phaseInc;
      }
    }
  }
}

// --- Opt-in deterministic TPDF dither (float→Int16 quantisation) -------------
//
// The final quantisation `round(tanh(mix)·0.95·32767)` truncates the float mix
// to signed 16-bit. Plain rounding makes the quantisation error a DETERMINISTIC
// function of the signal, so on quiet, slowly-varying material it shows up as
// harmonic distortion correlated with the signal. Adding a small triangular-PDF
// (TPDF) dither before rounding DECORRELATES that error — the quantisation noise
// becomes white and signal-independent (the standard dither result), at the cost
// of a slightly raised (but flat) noise floor. This is a real quality OPTION;
// it is OFF by default so the default render is byte-identical + reproducible.
//
// TPDF = the sum of two independent uniform values in [-0.5, +0.5] LSB, giving a
// triangular distribution over [-1, +1] LSB — exactly one quantisation step of
// support, the classic choice for 16-bit dither. We deliberately do NOT add
// noise-shaping / error-feedback: keeping the dither a pure per-sample function
// of the PRNG (no cross-sample state, channels independent) is what lets the
// STREAMING conversion produce byte-identical output to the whole-render one —
// both advance the same seeded PRNG over the same L,R,L,R sample order.
//
// The PRNG is a tiny deterministic xorshift32 (NOT `Math.random`, which is
// banned + non-reproducible): seeded from a fixed constant (or a caller-supplied
// seed), so the same input renders to the same dithered bytes every run.

/// The default dither PRNG seed — a fixed constant, so a dithered render with no
/// explicit seed is still reproducible run-to-run.
const int kDefaultDitherSeed = 0x9E3779B9;

/// A deterministic TPDF ditherer for the final float→Int16 quantisation. Holds a
/// seeded xorshift32 PRNG advanced once per emitted uniform (two per sample).
/// Passing `null` anywhere a `PcmDither?` is accepted means NO dither → the exact
/// original `round(...)` behaviour (bit-identical). Construct ONE per render and
/// thread it through every conversion so the whole sequence is deterministic.
class PcmDither {
  PcmDither({int seed = kDefaultDitherSeed})
      : _state =
            (seed & 0xFFFFFFFF) == 0 ? kDefaultDitherSeed : seed & 0xFFFFFFFF;

  // xorshift32 state, kept in the low 32 bits and never zero.
  int _state;

  /// One xorshift32 step → a uniform double in [-0.5, +0.5).
  double _nextUniform() {
    var x = _state;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _state = x & 0xFFFFFFFF;
    return _state / 4294967296.0 - 0.5;
  }

  /// The next TPDF sample (sum of two independent uniforms) in [-1, +1] LSB.
  double nextTriangular() => _nextUniform() + _nextUniform();

  /// Quantise a value [scaled] ALREADY in the int16 domain (i.e.
  /// `tanh(mix)·0.95·32767`) by adding TPDF dither, then rounding.
  int quantizeScaled(double scaled) => (scaled + nextTriangular()).round();
}

/// Converts a Float64 mix to PCM16 with the same tanh soft-knee as [mixStems].
/// With a non-null [dither] each sample is TPDF-dithered before rounding;
/// null leaves it bit-identical to plain rounding.
Int16List _mixToPcm(Float64List mix, [PcmDither? dither]) {
  final out = Int16List(mix.length);
  for (var i = 0; i < mix.length; i++) {
    final s = _tanh(mix[i]) * 0.95 * 32767;
    out[i] = dither == null ? s.round() : dither.quantizeScaled(s);
  }
  return out;
}

/// Whether any cell in [rows] (row-major `rows[r][channel]`) carries a global-
/// volume command (Gxx set or Hxy slide) — the gate that decides whether a
/// render pays for the [globalVolumeEnvelope] pass.
bool _hasGlobalVolume(List<List<TrackerCell>> rows) {
  for (final row in rows) {
    for (final c in row) {
      if (c.fxCmd == kFxSetGlobalVolume || c.fxCmd == kFxGlobalVolSlide) {
        return true;
      }
    }
  }
  return false;
}

/// The per-sample GLOBAL-volume scale (0..1) over a played row sequence, driven
/// by Gxx (set, 0x00–0x40) and Hxy (slide: x up / y down per tick). Global
/// volume persists across rows, starting at full (0x40). [rows] is row-major
/// (`rows[r][channel]`); [rowStart] gives each row's start sample (length ==
/// rows.length) and [totalSamples] bounds the last row. Returns null when no
/// Gxx/Hxy appears, so the caller skips the multiply and the common render stays
/// byte-identical. First Gxx/Hxy on a row wins (scanned across channels).
Float64List? globalVolumeEnvelope(
  List<List<TrackerCell>> rows,
  List<int> rowStart,
  int totalSamples,
  int ticksPerRow, {
  int startVolume = 64,
}) {
  if (!_hasGlobalVolume(rows)) return null;
  final env = Float64List(totalSamples);
  final tpr = ticksPerRow < 1 ? 1 : ticksPerRow;
  var gv = startVolume.clamp(0, 64);
  for (var r = 0; r < rows.length; r++) {
    int? setTo;
    int? slide;
    for (final c in rows[r]) {
      if (c.fxCmd == kFxSetGlobalVolume) {
        setTo ??= c.fxParam;
      } else if (c.fxCmd == kFxGlobalVolSlide) {
        slide ??= c.fxParam;
      }
    }
    if (setTo != null) gv = setTo.clamp(0, 64);
    final rowS = rowStart[r];
    final rowE = r + 1 < rows.length ? rowStart[r + 1] : totalSamples;
    if (slide == null) {
      final s = gv / 64.0;
      for (var i = rowS; i < rowE && i < totalSamples; i++) {
        env[i] = s;
      }
    } else {
      final up = (slide >> 4) & 0xF;
      final down = slide & 0xF;
      for (var k = 0; k < tpr; k++) {
        if (k > 0) gv = (gv + up - down).clamp(0, 64); // slide on ticks >= 1
        final ts = rowS + ((rowE - rowS) * k) ~/ tpr;
        final te = rowS + ((rowE - rowS) * (k + 1)) ~/ tpr;
        final s = gv / 64.0;
        for (var i = ts; i < te && i < totalSamples; i++) {
          env[i] = s;
        }
      }
    }
  }
  return env;
}

// --- Amiga/GUS hardware output low-pass filter (E0x / S0x) --------------------
//
// A GLOBAL, fixed one-pole low-pass over the MASTER MIX, toggled on/off by E0x
// (MOD/XM) and S0x (S3M/IT) — the same hardware filter (Amiga "LED"/Paula, ST3
// SB/GUS output). It is NOT a per-voice command: it sits at the very output, so
// it is applied AFTER the mix + global volume, right before PCM quantisation.
// The toggle persists across rows AND order boundaries (like global volume),
// starting OFF; a song with no E0x/S0x builds no schedule and renders
// byte-identically to the pre-filter engine.

/// Whether any cell in [rows] (row-major `rows[r][channel]`) carries the
/// hardware-filter toggle E0x ([kFxExtended] with sub-nibble
/// [kExSetHardwareFilter]) — the gate that decides whether a render pays for the
/// [hardwareFilterSchedule] scan + the low-pass pass.
bool _hasHardwareFilter(List<List<TrackerCell>> rows) {
  for (final row in rows) {
    for (final c in row) {
      if (c.fxCmd == kFxExtended &&
          ((c.fxParam >> 4) & 0xF) == kExSetHardwareFilter) {
        return true;
      }
    }
  }
  return false;
}

/// The per-sample ON/OFF schedule of the Amiga/GUS hardware low-pass over a
/// played row sequence, driven by E0x (`E00` off · `E01`+ on). The filter
/// persists across rows/orders, starting OFF. [rows] is row-major
/// (`rows[r][channel]`); [rowStart] gives each row's start sample and
/// [totalSamples] bounds the last row. Returns null when no E0x appears, so the
/// caller skips the filter and the render stays byte-identical. First E0x on a
/// row wins (scanned across channels). Entry i is 1 when the filter is ON for
/// output sample i.
Uint8List? hardwareFilterSchedule(
  List<List<TrackerCell>> rows,
  List<int> rowStart,
  int totalSamples,
) {
  if (!_hasHardwareFilter(rows)) return null;
  final sched = Uint8List(totalSamples);
  var on = false;
  for (var r = 0; r < rows.length; r++) {
    int? toggle;
    for (final c in rows[r]) {
      if (c.fxCmd == kFxExtended &&
          ((c.fxParam >> 4) & 0xF) == kExSetHardwareFilter) {
        toggle ??= c.fxParam & 0xF;
      }
    }
    if (toggle != null) on = toggle != 0; // E00 off, E01+ on
    if (!on) continue;
    final rowS = rowStart[r];
    final rowE = r + 1 < rows.length ? rowStart[r + 1] : totalSamples;
    for (var i = rowS; i < rowE && i < totalSamples; i++) {
      sched[i] = 1;
    }
  }
  return sched;
}

/// The one-pole (6 dB/oct) smoothing coefficient for a low-pass at [cutoffHz]:
/// `alpha = dt / (RC + dt)`, `RC = 1 / (2π·fc)`, `dt = 1/sampleRate`.
double _onePoleAlpha(double cutoffHz, double sampleRate) {
  final dt = 1.0 / sampleRate;
  final rc = 1.0 / (2.0 * pi * cutoffHz);
  return dt / (rc + dt);
}

/// A fixed one-pole low-pass modelling the Amiga/GUS hardware output filter at
/// [kAmigaFilterCutoffHz]. State (`_y`) carries across [process] calls AND across
/// streaming chunk boundaries, so a streamed render matches the whole-song one.
/// When the filter is OFF the sample passes through unchanged and the state
/// TRACKS the input, so toggling back ON resumes without a discontinuity.
class _HardwareLowPass {
  _HardwareLowPass([
    double cutoffHz = kAmigaFilterCutoffHz,
    double sampleRate = kSampleRate + 0.0,
  ]) : _alpha = _onePoleAlpha(cutoffHz, sampleRate);

  final double _alpha;
  double _y = 0.0;

  double process(double x, bool on) {
    if (on) {
      _y += _alpha * (x - _y);
      return _y;
    }
    _y = x;
    return x;
  }
}

/// Runs the Amiga/GUS hardware low-pass over [mix] in place for the sample ranges
/// where E0x is ON (from [hardwareFilterSchedule] over [rows]/[starts]). A no-op
/// (beyond the scan) when no E0x appears, so the common render stays
/// byte-identical.
void _applyHardwareFilterMix(
  Float64List mix,
  List<List<TrackerCell>> rows,
  List<int> starts,
) {
  final sched = hardwareFilterSchedule(rows, starts, mix.length);
  if (sched == null) return;
  final lp = _HardwareLowPass();
  for (var i = 0; i < mix.length; i++) {
    mix[i] = lp.process(mix[i], sched[i] != 0);
  }
}

/// The stereo sibling of [_applyHardwareFilterMix]: an INDEPENDENT one-pole runs
/// over each of [left]/[right] (the hardware filter is spatially neutral but each
/// output channel carries its own capacitor state).
void _applyHardwareFilterStereo(
  List<double> left,
  List<double> right,
  List<List<TrackerCell>> rows,
  List<int> starts,
) {
  final sched = hardwareFilterSchedule(rows, starts, left.length);
  if (sched == null) return;
  final lpL = _HardwareLowPass();
  final lpR = _HardwareLowPass();
  for (var i = 0; i < left.length; i++) {
    final on = sched[i] != 0;
    left[i] = lpL.process(left[i], on);
    right[i] = lpR.process(right[i], on);
  }
}

/// Whether [song] carries the Amiga/GUS hardware-filter toggle (E0x / S0x) in any
/// PLAYED pattern. The filter state persists across order boundaries (like global
/// volume), so a per-order / per-chunk streamed render only matches the whole-song
/// render when NO such command appears; used to route a filtered song onto the
/// whole-song float streaming path (see [songCanStreamFlowVariable]).
bool songUsesHardwareFilter(TrackerSong song) {
  for (final o in song.order) {
    if (o < 0 || o >= song.patterns.length) continue;
    for (final column in song.patterns[o].cells) {
      for (final cell in column) {
        if (cell.fxCmd == kFxExtended &&
            ((cell.fxParam >> 4) & 0xF) == kExSetHardwareFilter) {
          return true;
        }
      }
    }
  }
  return false;
}

// --- Stereo panning (Feature C) ----------------------------------------------
//
// Pan is a purely SPATIAL, post-mix operation: it never changes a voice's mono
// waveform, so the stereo path renders each channel to its own mono buffer with
// the existing [_renderChannelInto] (all pitch/volume commands intact), then
// distributes that buffer across L/R with a constant-power law. A channel's pan
// starts at [TrackerChannel.pan] and is overridden by 8xx cells (persisting per
// channel, like volume) — [_panRegions] walks the cells into contiguous
// (start,end,pan) spans so an 8xx mid-pattern re-pans from that row onward.

/// Maps an 8xx param (0x00 left … 0x80 centre … 0xFF right) to a pan of −1..1.
double _panFromParam(int param) => ((param - 0x80) / 0x80).clamp(-1.0, 1.0);

/// Interleaves separate [left]/[right] Float64 mixes into stereo PCM16 with the
/// same tanh soft-knee as [_mixToPcm].
Int16List _interleaveToPcm(
  List<double> left,
  List<double> right, [
  PcmDither? dither,
]) {
  final out = Int16List(left.length * 2);
  for (var i = 0; i < left.length; i++) {
    final l = _tanh(left[i]) * 0.95 * 32767;
    final r = _tanh(right[i]) * 0.95 * 32767;
    // Advance the PRNG in L,R,L,R order so the streaming stereo converter
    // (same order) is byte-identical.
    out[i * 2] = dither == null ? l.round() : dither.quantizeScaled(l);
    out[i * 2 + 1] = dither == null ? r.round() : dither.quantizeScaled(r);
  }
  return out;
}

/// The pan spans of [cells]: contiguous `(start,end,pan)` sample ranges covering
/// `[0,totalSamples)`, starting at [basePan] and switching wherever an 8xx cell
/// sets a new pan (from that row's sample onward, persisting like volume).
List<({int start, int end, double pan})> _panRegions(
  double basePan,
  List<TrackerCell> cells,
  TrackerTiming timing,
  int totalSamples, {
  int ticksPerRow = kDefaultTicksPerRow,
}) {
  final regions = <({int start, int end, double pan})>[];
  var pan = basePan;
  var regionStart = 0;
  for (var r = 0; r < cells.length; r++) {
    final c = cells[r];
    // 8xx sets the pan outright; Pxy slides it (row-granular step, like Txx).
    double? newPan;
    if (c.fxCmd == kFxSetPan) {
      newPan = _panFromParam(c.fxParam);
    } else if (c.fxCmd == kFxPanSlide) {
      final rightAmt = (c.fxParam >> 4) & 0xF;
      final leftAmt = c.fxParam & 0xF;
      final ticks = ticksPerRow > 1 ? ticksPerRow : 1;
      newPan = (pan + (rightAmt - leftAmt) * ticks / 128.0).clamp(-1.0, 1.0);
    }
    if (newPan != null && newPan != pan) {
      final s = timing.stepStartSample(r);
      if (s > regionStart) {
        regions.add((start: regionStart, end: s, pan: pan));
      }
      regionStart = s;
      pan = newPan;
    }
  }
  regions.add((start: regionStart, end: totalSamples, pan: pan));
  return regions;
}

({Float64List left, Float64List right})? _renderSampleNotesStereo(
  TrackerChannel channel,
  List<TrackerCell> cells,
  TrackerTiming timing,
  List<TrackerInstrument>? pool,
) {
  if (channel.instrument is! SampleInstrument) return null;
  final base = channel.instrument as SampleInstrument;
  if (!cells.any((c) => c.instrument != 0) &&
      (base.nativeNna != 0 || base.nativeDct != 0)) {
    final rendered = base.renderChannelStereo(cells, timing);
    final left = Float64List.fromList(rendered.left);
    final right = Float64List.fromList(rendered.right);
    final pan = channel.pan.clamp(-1.0, 1.0);
    final leftGain = pan > 0 ? 1.0 - pan : 1.0;
    final rightGain = pan < 0 ? 1.0 + pan : 1.0;
    final stereo = base.sampleRight != null;
    final panG = channel.profile.panLaw.gains(pan.toDouble());
    for (var i = 0; i < left.length; i++) {
      if (stereo) {
        left[i] *= leftGain;
        right[i] *= rightGain;
      } else {
        right[i] = left[i] * panG.right;
        left[i] *= panG.left;
      }
      left[i] *= channel.gain;
      right[i] *= channel.gain;
    }
    return (left: left, right: right);
  }
  final left = Float64List(timing.totalSamples);
  final right = Float64List(timing.totalSamples);
  var cur = base;
  var startStep = 0;
  var allNative = true;

  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final sustainSteps = run.$2;
    final releaseSteps = run.$3;
    final totalSteps = sustainSteps + releaseSteps;
    final trigger = cells[startStep];
    if (trigger.instrument > 0 &&
        pool != null &&
        trigger.instrument - 1 < pool.length) {
      final selected = pool[trigger.instrument - 1];
      if (selected is! SampleInstrument) return null;
      cur = selected;
    }
    if (midi != null) {
      final one = List<TrackerCell>.filled(cells.length, TrackerCell.empty)
        ..[startStep] = trigger;
      final capRow = startStep + sustainSteps;
      if (capRow < cells.length) {
        one[capRow] =
            releaseSteps > 0 ? TrackerCell.noteCut : TrackerCell(midi: midi);
      }
      final rendered = cur.renderChannelStereo(one, timing);
      final s = timing.stepStartSample(startStep);
      final e = min(
        startStep + totalSteps < cells.length
            ? timing.stepStartSample(startStep + totalSteps)
            : timing.totalSamples,
        timing.totalSamples,
      );
      final nativePan = cur.nativePanEnvelope;
      final hasRight = cur.sampleRight != null;
      allNative = allNative && !cur.normalize;
      final channelEnv = channel.volumeEnvelope;
      for (var i = s; i < e; i++) {
        final noteMs = (i - s) / kSampleRate * 1000;
        final vol = cur.nativeVolumeEnvelope == null
            ? channelEnv?.levelAt(noteMs) ?? 1.0
            : 1.0;
        final released = releaseSteps > 0 &&
            i - s >=
                timing.stepStartSample(sustainSteps) -
                    timing.stepStartSample(0);
        final pan = (channel.pan +
                (nativePan?.panAt(noteMs, released: released) ?? 0.0))
            .clamp(-1.0, 1.0);
        if (hasRight) {
          final leftGain = pan > 0 ? 1.0 - pan : 1.0;
          final rightGain = pan < 0 ? 1.0 + pan : 1.0;
          left[i] += rendered.left[i] * vol * leftGain;
          right[i] += rendered.right[i] * vol * rightGain;
        } else {
          final panG = channel.profile.panLaw.gains(pan.toDouble());
          left[i] += rendered.left[i] * vol * panG.left;
          right[i] += rendered.left[i] * vol * panG.right;
        }
      }
    }
    startStep += totalSteps;
  }

  var peak = 0.0;
  for (final v in left) {
    if (v.abs() > peak) peak = v.abs();
  }
  for (final v in right) {
    if (v.abs() > peak) peak = v.abs();
  }
  if (peak == 0) return (left: left, right: right);
  final scale = allNative ? channel.gain : channel.gain / peak;
  for (var i = 0; i < left.length; i++) {
    left[i] *= scale;
    right[i] *= scale;
  }
  return (left: left, right: right);
}

/// Renders sampled XM/IT zones through the tick voice. The ordinary
/// MultiSampleInstrument path already resolves zones for effect-free notes,
/// but its generic fallback cannot apply per-tick tracker commands. Each note
/// run is isolated so the selected zone, envelope, loop, and key-off state are
/// all evaluated from that run's native instrument.
class _NativeTickZoneVoice {
  _NativeTickZoneVoice({
    required this.midi,
    required this.zone,
    required this.startStep,
    required this.runSteps,
    required this.cells,
  });

  final int midi;
  final TrackerInstrument zone;
  final int startStep;
  final int runSteps;
  final List<TrackerCell> cells;
  int endSample = 1 << 60;
  int? releaseAt;
  int? fadeAt;
  // Step at which a release (NNA action 1) was first triggered on this voice.
  // The audio for the release variant is rendered lazily in pass 2, so we only
  // record the metadata here.
  int? releaseStep;
}

typedef _NativeTickZoneRenderer = ({Float64List left, Float64List? right})
    Function(
  TrackerInstrument zone,
  List<TrackerCell> cells,
);

List<TrackerCell> _isolatedTickZoneCells(
  List<TrackerCell> cells,
  int startStep,
  int runSteps,
) {
  final isolated = List<TrackerCell>.filled(cells.length, TrackerCell.empty);
  final end = min(startStep + runSteps, cells.length);
  isolated.setRange(startStep, end, cells, startStep);
  // ⚠️ No note-cut at the run boundary. There used to be one, which meant every
  // isolated voice fell silent where the NEXT note began — so a `continue`
  // action had nothing left to continue, and five ascending notes summed to
  // barely more than one (peak 4135 against a cut's 3415, where the references
  // build to four times the cut).
  //
  // Truncation is the MIXER's job and it already does it: NNA `cut` sets
  // `endSample` to the new note's start, which silences the voice at exactly
  // the sample this cell used to. The two were doing the same work, and only
  // one of them could tell the four actions apart.
  return isolated;
}

({Float64List left, Float64List? right}) _renderNativeTickZoneVoices(
  MultiSampleInstrument multi,
  List<TrackerCell> cells,
  List<int> rowStart,
  _NativeTickZoneRenderer render, {
  // The NNA mixer needs these for the tracker RELEASE model; see [_releaseGain].
  // They ride as named parameters so the four call sites read explicitly rather
  // than by position.
  required ReplayProfile profile,
  required double tickSamples,
}) {
  final total = rowStart.last;
  final left = Float64List(total);
  final voices = <_NativeTickZoneVoice>[];
  var startStep = 0;

  // Per-channel SET-NNA override (S73–S76): the engine-internal action code that
  // replaces the instrument's `nativeNna` for the predecessor of each subsequent
  // note. `overrideAt[r]` is the override in force at row r (null = none), scanned
  // forward so a `S7[3-6]` on an earlier row governs later notes. No `S7[3-6]`
  // present ⇒ every entry is null ⇒ byte-identical to the pre-S7x decision.
  final overrideAt = _setNnaOverrides(cells);

  // Pass 1: build voice metadata and resolve NNA/DCT actions WITHOUT rendering
  // any audio. Each note run walks the same as before; the only difference is
  // that no whole-song buffers are allocated here.
  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final runSteps = run.$2 + run.$3;
    if (midi != null) {
      final zone = multi.zoneForNoteVelocity(
        cells[startStep].nativeNote ?? midi,
        cells[startStep].volume,
      );
      if (zone != null) {
        final voiceCells = _isolatedTickZoneCells(cells, startStep, runSteps);
        final voice = _NativeTickZoneVoice(
          midi: midi,
          zone: zone,
          startStep: startStep,
          runSteps: runSteps,
          cells: voiceCells,
        );
        final newStart = rowStart[startStep];
        final nnaOverride = overrideAt[startStep];
        for (final old in voices) {
          if (old.endSample <= newStart) continue;
          final duplicate = _isNativeTickDuplicate(
            old,
            voice,
            nativeDctOf(zone),
          );
          // A set-NNA override (S73–S76) replaces the New-Note Action, but NOT
          // the duplicate-check action (DCA), matching IT semantics.
          // ⚠️ IT and the engine number these DIFFERENTLY, and the raw IT value
          // was being fed straight into the switch below:
          //
          //   IT      0 cut · 1 CONTINUE · 2 note off · 3 note fade
          //   engine  0 cut · 1 release  · 2 fade     · 3 leave alone
          //
          // So "continue" released the voice, "note off" faded it by a fadeout
          // of zero (i.e. did nothing), and "note fade" fell off the end of the
          // switch and did nothing at all. Only `cut` was right, and only
          // because both encodings spell it 0 — which is exactly why the `cut`
          // control passed at 0.999 while the other three did not.
          //
          // DCA needs no conversion: IT numbers it 0 cut · 1 note off · 2 note
          // fade, which already matches the engine. The `S7[3-6]` override is
          // stored as an engine code too, so both bypass the map.
          final action = duplicate
              ? nativeDcaOf(zone)
              : (nnaOverride ?? _engineActionForItNna(nativeNnaOf(old.zone)));
          // ⚠️ A voice is released or faded ONCE, by the note that displaced it.
          //
          // These were plain assignments, and a released or faded voice stays
          // in `voices` (its `endSample` is still open), so every LATER note
          // re-visited it and pushed the moment forward again. A fade meant to
          // finish 40 ms after note 2 was restarted by note 3, then note 4, and
          // never completed — which is why the fadeout arithmetic measured
          // exactly right at the call site (`fadeSamples=1764`, the two ticks
          // libxmp predicts) while the render still piled voices up to nearly
          // three times a cut's peak. The rate was never the problem; the
          // moment kept moving.
          switch (action) {
            case 0:
              old.endSample = newStart;
            case 1:
              old.releaseAt ??= newStart;
              // Record the release trigger step once (matches the original
              // guard that only rendered the release variant the first time).
              old.releaseStep ??= startStep;
            case 2:
              old.fadeAt ??= newStart;
          }
        }
        voices.add(voice);
      }
    }
    startStep += runSteps;
  }

  // Past-note actions (S70/S71/S72): apply cut / note-off / fade to the channel's
  // BACKGROUND voices at the command row. The foreground voice (the note run
  // spanning the command row — the one with the greatest start row ≤ r) is left
  // alone; every earlier voice still active at the command sample is acted on.
  _applyPastNoteActions(cells, rowStart, voices);

  // Pass 2: render and mix one voice at a time so voice buffers are never
  // co-resident. At most ~2 whole-song buffers (the note and its release
  // variant) are alive at once instead of one per overlapping voice.
  Float64List? rightStem;
  for (final voice in voices) {
    final rendered = render(voice.zone, voice.cells);
    // All voices in a single call share the same renderer, so its right-channel
    // presence is uniform; allocating the stem on first sight is equivalent to
    // the previous `voices.any((v) => v.right != null)` decision.
    if (rendered.right != null && rightStem == null) {
      rightStem = Float64List(total);
    }
    Float64List? releaseLeft;
    Float64List? releaseRight;
    if (voice.releaseAt != null) {
      final releasedCells = List<TrackerCell>.from(voice.cells);
      final rs = voice.releaseStep!;
      if (rs < releasedCells.length) {
        releasedCells[rs] = TrackerCell.noteCut;
      }
      final releasedRendered = render(voice.zone, releasedCells);
      releaseLeft = releasedRendered.left;
      releaseRight = releasedRendered.right;
    }
    final start = rowStart[voice.startStep];
    final end = voice.endSample.clamp(start, total);
    // NNA note-FADE. IT counts a fadeout down LINEARLY — `0x10000` less
    // `fadeout << 6` per tick, so `1024 / fadeout` ticks in all, two of them at
    // the fixture's 512 — where this decayed exponentially over hundreds of ms
    // and left faded voices ringing under the notes that replaced them
    // (`nna_fade.it`: envelope 0.21 against references agreeing at 0.99).
    //
    // ⚠️ This is a SECOND release path. Seven render sites share one release
    // expression and I fixed those first; the numbers did not move a hair,
    // because NNA voices are mixed here instead. A metric that does not budge
    // after a fix is telling you the code you changed never ran.
    final fadeout = nativeFadeoutOf(voice.zone);
    final fadeRate = fadeout / 1024.0;
    final fadeSamples = profile.trackerRelease && fadeout > 0 && tickSamples > 0
        ? (1024.0 / fadeout) * tickSamples
        : 0.0;
    if (rightStem != null) {
      for (var i = start; i < end; i++) {
        final released = voice.releaseAt != null && i >= voice.releaseAt!;
        final selected = released
            ? (releaseRight ?? releaseLeft)
            : (rendered.right ?? rendered.left);
        if (selected == null || i >= selected.length) continue;
        var gain = 1.0;
        if (voice.fadeAt != null && i >= voice.fadeAt!) {
          gain = fadeSamples > 0
              ? (1.0 - (i - voice.fadeAt!) / fadeSamples).clamp(0.0, 1.0)
              : exp(-fadeRate * (i - voice.fadeAt!) / kSampleRate * 8.0);
        }
        rightStem[i] += selected[i] * gain;
      }
    }
    for (var i = start; i < end; i++) {
      final released = voice.releaseAt != null && i >= voice.releaseAt!;
      final selected = released ? releaseLeft : rendered.left;
      if (selected == null || i >= selected.length) continue;
      var gain = 1.0;
      if (voice.fadeAt != null && i >= voice.fadeAt!) {
        gain = fadeSamples > 0
            ? (1.0 - (i - voice.fadeAt!) / fadeSamples).clamp(0.0, 1.0)
            : exp(-fadeRate * (i - voice.fadeAt!) / kSampleRate * 8.0);
      }
      left[i] += selected[i] * gain;
    }
  }
  return (left: left, right: rightStem);
}

/// Forward scan of `S73`–`S76` (SET-NNA) commands into a per-row override of the
/// engine-internal New-Note Action code (0 cut · 1 note-off · 2 fade · 3
/// continue; null = no override). The value at row r is the most recent set-NNA
/// at row ≤ r, so a command governs itself and every later note until changed.
/// Returns an all-null list (allocation only) when no set-NNA is present.
List<int?> _setNnaOverrides(List<TrackerCell> cells) {
  final out = List<int?>.filled(cells.length, null);
  int? cur;
  for (var r = 0; r < cells.length; r++) {
    final c = cells[r];
    if (c.fxCmd == kFxSetPastNote) {
      switch (c.fxParam & 0xF) {
        case 0x3: // S73 — set NNA = cut
          cur = 0;
        case 0x4: // S74 — set NNA = continue (leave the predecessor ringing)
          cur = 3;
        case 0x5: // S75 — set NNA = note-off (key-off/release)
          cur = 1;
        case 0x6: // S76 — set NNA = note-fade
          cur = 2;
        // Other S7x sub-commands don't change the NNA override.
      }
    }
    out[r] = cur;
  }
  return out;
}

/// Applies the `S70`/`S71`/`S72` PAST-NOTE actions to [voices] in place. For each
/// command row the foreground voice (the note run spanning that row) is excluded
/// and every earlier voice still active at the row's sample onset is cut (S70),
/// keyed-off (S71) or faded (S72). No `S70`–`S72` present ⇒ no-op.
void _applyPastNoteActions(
  List<TrackerCell> cells,
  List<int> rowStart,
  List<_NativeTickZoneVoice> voices,
) {
  for (var r = 0; r < cells.length; r++) {
    final c = cells[r];
    if (c.fxCmd != kFxSetPastNote) continue;
    final sub = c.fxParam & 0xF;
    if (sub > 0x2) continue; // 0/1/2 = past-note cut/off/fade; 3+ handled above
    final at = rowStart[r];
    // Foreground = the voice with the greatest start row ≤ r (the run that owns
    // this row). It is spared; the past/background voices are acted on.
    _NativeTickZoneVoice? foreground;
    for (final v in voices) {
      if (v.startStep <= r &&
          (foreground == null || v.startStep > foreground.startStep)) {
        foreground = v;
      }
    }
    for (final v in voices) {
      if (identical(v, foreground)) continue;
      if (v.startStep > r) continue; // not yet triggered at the command row
      if (v.endSample <= at) continue; // already silent
      switch (sub) {
        case 0x0: // S70 — past-note cut
          if (at < v.endSample) v.endSample = at;
        case 0x1: // S71 — past-note off (key-off / release)
          v.releaseAt ??= at;
          v.releaseStep ??= r;
        case 0x2: // S72 — past-note fade
          v.fadeAt ??= at;
      }
    }
  }
}

bool _isNativeTickDuplicate(
  _NativeTickZoneVoice old,
  _NativeTickZoneVoice next,
  int dct,
) {
  switch (dct) {
    case 1:
      return old.midi == next.midi;
    case 2:
      return old.zone.id == next.zone.id;
    case 3:
      return true;
    default:
      return false;
  }
}

void _renderMultiSampleChannelInto(
  Float64List mix,
  TrackerChannel channel,
  List<TrackerCell> cells,
  TrackerTiming timing,
  int ticksPerRow,
  int sampleOffset,
) {
  final multi = channel.instrument;
  if (multi is! MultiSampleInstrument) return;
  if (multi.nativeVoiceSemantics &&
      multi.zones.values.every((zone) => zone is SampleInstrument)) {
    final rowStart = [
      for (var row = 0; row < cells.length; row++) timing.stepStartSample(row),
      timing.totalSamples,
    ];
    final rendered = _renderNativeTickZoneVoices(
      multi,
      cells,
      rowStart,
      (zone, isolated) {
        final out = Float64List(timing.totalSamples);
        final zoneChannel = TrackerChannel.derivedFrom(
          channel,
          id: '${channel.id}:zone',
          instrument: zone,
          rows: cells.length,
        );
        _renderSampleChannelInto(
          out,
          zoneChannel,
          isolated,
          timing,
          ticksPerRow,
          0,
        );
        return (left: out, right: null);
      },
      profile: channel.profile,
      tickSamples: (rowStart.length > 1 && ticksPerRow > 0
          ? (rowStart[1] - rowStart[0]) / ticksPerRow
          : 0.0),
    );
    final n = min(rendered.left.length, mix.length - sampleOffset);
    for (var i = 0; i < n; i++) {
      mix[sampleOffset + i] += rendered.left[i];
    }
    return;
  }
  var startStep = 0;
  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final steps = run.$2 + run.$3;
    if (midi != null) {
      final zone = multi.zoneForNoteVelocity(
        cells[startStep].nativeNote ?? midi,
        cells[startStep].volume,
      );
      if (zone == null) {
        startStep += steps;
        continue;
      }
      if (zone is SampleInstrument || _additiveOf(zone) != null) {
        final isolated =
            List<TrackerCell>.filled(cells.length, TrackerCell.empty)
              ..setRange(
                startStep,
                min(startStep + steps, cells.length),
                cells,
                startStep,
              );
        final boundary = startStep + steps;
        if (boundary < isolated.length && isolated[boundary].isEmpty) {
          isolated[boundary] = TrackerCell.noteCut;
        }
        final zoneChannel = TrackerChannel.derivedFrom(
          channel,
          id: '${channel.id}:zone',
          instrument: zone,
          rows: cells.length,
        );
        if (zone is SampleInstrument) {
          _renderSampleChannelInto(
            mix,
            zoneChannel,
            isolated,
            timing,
            ticksPerRow,
            sampleOffset,
          );
        } else if (_additiveOf(zone) != null) {
          _renderChannelInto(
            mix,
            zoneChannel,
            isolated,
            timing,
            ticksPerRow,
            sampleOffset,
          );
        }
      }
    }
    startStep += steps;
  }
}

({Float64List left, Float64List right}) _renderMultiSampleChannelStereoTicks(
  TrackerChannel channel,
  List<TrackerCell> cells,
  TrackerTiming timing,
  int ticksPerRow, [
  _StereoScratch? scratch,
]) {
  final total = timing.totalSamples;
  // Reuse the channel accumulator across orders/channels when a scratch set is
  // supplied (uniform whole-song export); zero-fill first so the sum is exact.
  final left = scratch != null
      ? (scratch.chL..fillRange(0, total, 0.0))
      : Float64List(total);
  final right = scratch != null
      ? (scratch.chR..fillRange(0, total, 0.0))
      : Float64List(total);
  final multi = channel.instrument;
  if (multi is! MultiSampleInstrument) return (left: left, right: right);
  final rowStart = [
    for (var row = 0; row < cells.length; row++) timing.stepStartSample(row),
    timing.totalSamples,
  ];
  if (multi.nativeVoiceSemantics &&
      multi.zones.values.every((zone) => zone is SampleInstrument)) {
    final rendered = _renderNativeTickZoneVoices(
      multi,
      cells,
      rowStart,
      (zone, isolated) {
        final zoneChannel = TrackerChannel.derivedFrom(
          channel,
          id: '${channel.id}:zone',
          instrument: zone,
          rows: cells.length,
        );
        final stereo = _renderSampleChannelStereoTicks(
          zoneChannel,
          isolated,
          rowStart,
          List<int>.filled(cells.length, ticksPerRow),
          null,
        );
        return (left: stereo.left, right: stereo.right);
      },
      profile: channel.profile,
      tickSamples: (rowStart.length > 1 && ticksPerRow > 0
          ? (rowStart[1] - rowStart[0]) / ticksPerRow
          : 0.0),
    );
    return (
      left: rendered.left,
      right: rendered.right ?? Float64List.fromList(rendered.left),
    );
  }
  var startStep = 0;
  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final steps = run.$2 + run.$3;
    if (midi != null) {
      final zone = multi.zoneForNoteVelocity(
        cells[startStep].nativeNote ?? midi,
        cells[startStep].volume,
      );
      if (zone == null) {
        startStep += steps;
        continue;
      }
      if (zone is SampleInstrument || _additiveOf(zone) != null) {
        final isolated =
            List<TrackerCell>.filled(cells.length, TrackerCell.empty)
              ..setRange(
                startStep,
                min(startStep + steps, cells.length),
                cells,
                startStep,
              );
        final boundary = startStep + steps;
        if (boundary < isolated.length && isolated[boundary].isEmpty) {
          isolated[boundary] = TrackerCell.noteCut;
        }
        final zoneChannel = TrackerChannel.derivedFrom(
          channel,
          id: '${channel.id}:zone',
          instrument: zone,
          rows: cells.length,
        );
        late final ({Float64List left, Float64List right}) rendered;
        if (_additiveOf(zone) != null) {
          final zoneLeft = Float64List(timing.totalSamples);
          final zoneRight = Float64List(timing.totalSamples);
          _renderChannelIntoStereo(
            zoneLeft,
            zoneRight,
            zoneChannel,
            isolated,
            timing,
            ticksPerRow,
            0,
          );
          rendered = (left: zoneLeft, right: zoneRight);
        } else {
          rendered = _renderSampleChannelStereoTicks(
            zoneChannel,
            isolated,
            rowStart,
            List<int>.filled(cells.length, ticksPerRow),
            null,
            into: scratch != null ? (scratch.runL, scratch.runR) : null,
          );
        }
        for (var i = 0; i < left.length; i++) {
          left[i] += rendered.left[i];
          right[i] += rendered.right[i];
        }
      }
    }
    startStep += steps;
  }
  return (left: left, right: right);
}

void _renderMultiSampleChannelIntoVariable(
  List<double> mix,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticksPerRow,
) {
  final multi = channel.instrument;
  if (multi is! MultiSampleInstrument) return;
  if (multi.nativeVoiceSemantics &&
      multi.zones.values.every((zone) => zone is SampleInstrument)) {
    final rendered = _renderNativeTickZoneVoices(
      multi,
      cells,
      rowStart,
      (zone, isolated) {
        final out = Float64List(rowStart.last);
        final zoneChannel = TrackerChannel.derivedFrom(
          channel,
          id: '${channel.id}:zone',
          instrument: zone,
          rows: cells.length,
        );
        _renderSampleChannelIntoVariable(
          out,
          zoneChannel,
          isolated,
          rowStart,
          ticksPerRow,
          null,
        );
        return (left: out, right: null);
      },
      profile: channel.profile,
      tickSamples: _tickSamplesFrom(rowStart, ticksPerRow),
    );
    for (var i = 0; i < rendered.left.length && i < mix.length; i++) {
      mix[i] += rendered.left[i];
    }
    return;
  }
  var startStep = 0;
  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final steps = run.$2 + run.$3;
    if (midi != null) {
      final zone = multi.zoneForNoteVelocity(
        cells[startStep].nativeNote ?? midi,
        cells[startStep].volume,
      );
      if (zone == null) {
        startStep += steps;
        continue;
      }
      if (zone is SampleInstrument || _additiveOf(zone) != null) {
        final isolated =
            List<TrackerCell>.filled(cells.length, TrackerCell.empty)
              ..setRange(
                startStep,
                min(startStep + steps, cells.length),
                cells,
                startStep,
              );
        final boundary = startStep + steps;
        if (boundary < isolated.length && isolated[boundary].isEmpty) {
          isolated[boundary] = TrackerCell.noteCut;
        }
        final zoneChannel = TrackerChannel.derivedFrom(
          channel,
          id: '${channel.id}:zone',
          instrument: zone,
          rows: cells.length,
        );
        if (zone is SampleInstrument) {
          _renderSampleChannelIntoVariable(
            mix,
            zoneChannel,
            isolated,
            rowStart,
            ticksPerRow,
            null,
          );
        } else if (_additiveOf(zone) != null) {
          _renderChannelIntoVariable(
            mix,
            zoneChannel,
            isolated,
            rowStart,
            ticksPerRow,
            ticksPerRow.first,
          );
        }
      }
    }
    startStep += steps;
  }
}

/// Renders one channel's [cells] mono (via [_renderChannelInto]) then pans it
/// into the [left]/[right] stereo mixes at [sampleOffset], honouring the
/// channel's base pan and any 8xx pan changes ([_panRegions]).
/// Reusable per-pattern scratch buffers for the uniform whole-song stereo render
/// ([_replaySongStereoFloat] main branch). Every per-order channel render uses
/// buffers of the SAME `timing.totalSamples`, so one set is cleared and reused
/// for every channel/order instead of freshly allocating (and orphaning to the
/// GC) a whole-pattern Float64List per channel and per note run — the churn that
/// dominated the whole-file export peak. Reuse changes no arithmetic (buffers are
/// zero-filled before use), so the render stays byte-identical.
class _StereoScratch {
  _StereoScratch(this.len)
      : chL = Float64List(len),
        chR = Float64List(len),
        runL = Float64List(len),
        runR = Float64List(len),
        mono = Float64List(len);
  final int len;
  final Float64List chL; // channel-level accumulator (multi-sample tick render)
  final Float64List chR;
  final Float64List runL; // per-note-run sample render
  final Float64List runR;
  final Float64List mono; // mono pan path
}

void _renderChannelIntoStereo(
  Float64List left,
  Float64List right,
  TrackerChannel channel,
  List<TrackerCell> cells,
  TrackerTiming timing,
  int ticksPerRow,
  int sampleOffset, {
  List<TrackerInstrument>? pool,
  _StereoScratch? scratch,
}) {
  if (channel.muted || !cells.any((c) => !c.isEmpty)) return;

  if (channel.instrument is MultiSampleInstrument &&
      (_hasPerTickEffect(cells) || _needsNnaVoices(channel.instrument))) {
    final rendered = _renderMultiSampleChannelStereoTicks(
      channel,
      cells,
      timing,
      ticksPerRow,
      scratch,
    );
    final n = min(timing.totalSamples, left.length - sampleOffset);
    for (var i = 0; i < n; i++) {
      left[sampleOffset + i] += rendered.left[i];
      right[sampleOffset + i] += rendered.right[i];
    }
    return;
  }

  if (channel.instrument is SampleInstrument &&
      (_hasPerTickEffect(cells) ||
          (channel.instrument as SampleInstrument).macros.isNotEmpty)) {
    final rowStart = [
      for (var row = 0; row < cells.length; row++) timing.stepStartSample(row),
      timing.totalSamples,
    ];
    final rendered = _renderSampleChannelStereoTicks(
      channel,
      cells,
      rowStart,
      List<int>.filled(cells.length, ticksPerRow),
      pool,
    );
    final n = min(timing.totalSamples, left.length - sampleOffset);
    for (var i = 0; i < n; i++) {
      left[sampleOffset + i] += rendered.left[i];
      right[sampleOffset + i] += rendered.right[i];
    }
    return;
  }

  // ⚠️ The pan-envelope path further down is only REACHABLE if this fast path
  // declines the channel. `_renderSampleNotesStereo` pans a whole note at a
  // fixed position, so a channel carrying a pan envelope and no effects — the
  // ordinary case, since an envelope is not a command — returned from here with
  // the sweep silently dropped. Measured dead centre in both XM and IT while
  // both references swept hard left to hard right (`env/env_pan_sweep.*`).
  //
  // Same shape as the `8xx` set-pan bug: the shaping was implemented and
  // correct, and a dispatch above it meant nothing ever arrived.
  final panEnv = channel.panEnvelope;
  final hasPanEnv = panEnv != null && !panEnv.isEmpty;
  if (!_hasPerTickEffect(cells) &&
      !hasPanEnv &&
      !_needsNnaVoices(channel.instrument)) {
    final rendered = channel.instrument is SampleInstrument
        ? _renderSampleNotesStereo(channel, cells, timing, pool)
        : channel.instrument is MultiSampleInstrument
            ? _renderMultiSampleNotesStereo(channel, cells, timing, scratch)
            : null;
    if (rendered != null) {
      final n = min(timing.totalSamples, left.length - sampleOffset);
      for (var i = 0; i < n; i++) {
        left[sampleOffset + i] += rendered.left[i];
        right[sampleOffset + i] += rendered.right[i];
      }
      return;
    }
    // A non-sample pool instrument requires the existing mixed mono path.
  }

  final total = timing.totalSamples;
  final mono = scratch != null
      ? (scratch.mono..fillRange(0, total, 0.0))
      : Float64List(total);
  _renderChannelInto(mono, channel, cells, timing, ticksPerRow, 0, pool: pool);

  // A pan ENVELOPE auto-pans each note over time (base pan + the envelope offset,
  // clamped) — a per-note, per-sample sweep. It takes precedence over 8xx (which
  // it would otherwise fight); 8xx-only channels use the region path below.
  if (hasPanEnv) {
    final penv = panEnv;
    final rows = cells.length;
    var startStep = 0;
    for (final (midi, steps) in cellRuns(cells)) {
      if (midi != null) {
        final s = timing.stepStartSample(startStep);
        final e = startStep + steps < rows
            ? timing.stepStartSample(startStep + steps)
            : total;
        final end = min(e, total);
        for (var i = s; i < end; i++) {
          final o = sampleOffset + i;
          if (o >= left.length) break;
          final pan = (channel.pan + penv.panAt((i - s) / kSampleRate * 1000))
              .clamp(-1.0, 1.0);
          final panG = channel.profile.panLaw.gains(pan.toDouble());
          left[o] += mono[i] * panG.left;
          right[o] += mono[i] * panG.right;
        }
      }
      startStep += steps;
    }
    return;
  }

  for (final reg in _panRegions(
    channel.pan,
    cells,
    timing,
    total,
    ticksPerRow: ticksPerRow,
  )) {
    final panG = channel.profile.panLaw.gains(reg.pan.clamp(-1.0, 1.0));
    final lGain = panG.left;
    final rGain = panG.right;
    final end = min(reg.end, total);
    for (var i = reg.start; i < end; i++) {
      final o = sampleOffset + i;
      if (o >= left.length) break;
      left[o] += mono[i] * lGain;
      right[o] += mono[i] * rGain;
    }
  }
}

({Float64List left, Float64List right}) _renderMultiSampleNotesStereo(
  TrackerChannel channel,
  List<TrackerCell> cells,
  TrackerTiming timing, [
  _StereoScratch? scratch,
]) {
  final instrument = channel.instrument as MultiSampleInstrument;
  // Reuse the per-channel accumulator (chL/chR) and the per-run zone-render
  // scratch (runL/runR) when a scratch set is supplied (whole-song export), so
  // the note-run render allocates no whole-song transients. Byte-identical.
  final raw = instrument.renderChannelStereo(
    cells,
    timing,
    into: scratch != null ? (scratch.chL, scratch.chR) : null,
    runInto: scratch != null ? (scratch.runL, scratch.runR) : null,
  );
  // raw.left / raw.right are owned by this render (fresh, or the reused scratch
  // pair) and never aliased to each other, so pan/gain in place instead of
  // copying — two whole-song transients per channel eliminated.
  final left = raw.left;
  final right = raw.right;
  final pan = channel.pan.clamp(-1.0, 1.0);
  final hasNativeStereo = instrument.zones.values.any(
    (zone) => zone is SampleInstrument && zone.sampleRight != null,
  );
  final panG = channel.profile.panLaw.gains(pan.toDouble());
  final leftGain = pan > 0 ? 1.0 - pan : 1.0;
  final rightGain = pan < 0 ? 1.0 + pan : 1.0;
  for (var i = 0; i < left.length; i++) {
    if (hasNativeStereo) {
      left[i] *= leftGain;
      right[i] *= rightGain;
    } else {
      right[i] = left[i] * panG.right;
      left[i] *= panG.left;
    }
    left[i] *= channel.gain;
    right[i] *= channel.gain;
  }
  return (left: left, right: right);
}

// Render an insert once per channel, after its voices (including sample
// zones) have been combined and before global volume and hardware filtering.
// A bypassed rack keeps the original direct-to-mix arithmetic.
List<FxSpec> _replayInserts(TrackerChannel channel) {
  if (channel.muted) return const [];
  final chain = channel.fxChain;
  if (chain.isNotEmpty) {
    return chain.any((fx) => fx.enabled) ? chain : const [];
  }
  return channel.effects.isEmpty
      ? const []
      : fxChainForChannelPresets(channel.effects);
}

void _addWetMono(
  Float64List mix,
  Float64List stem,
  List<FxSpec> chain, {
  int offset = 0,
}) {
  final wet = applyFxChain(stem, chain, kSampleRate);
  for (var i = 0; i < wet.length; i++) {
    mix[offset + i] += wet[i];
  }
}

void _addWetStereo(
  List<double> left,
  List<double> right,
  List<double> stemL,
  List<double> stemR,
  List<FxSpec> chain, {
  int offset = 0,
}) {
  final wet = applyFxChainStereo(
    stemL is Float64List ? stemL : Float64List.fromList(stemL),
    stemR is Float64List ? stemR : Float64List.fromList(stemR),
    chain,
    kSampleRate,
  );
  for (var i = 0; i < wet.left.length; i++) {
    left[offset + i] += wet.left[i];
    right[offset + i] += wet.right[i];
  }
}

void _mixReplayChannel(
  Float64List mix,
  TrackerChannel channel,
  List<TrackerCell> cells,
  TrackerTiming timing,
  int ticks,
  int offset, {
  Float64List? right,
  List<TrackerInstrument>? pool,
  _StereoScratch? scratch,
  bool articulateProcedural = false,
}) {
  if (channel.muted) return;
  final chain = _replayInserts(channel);
  final dry = chain.isEmpty;
  final stem = dry ? mix : Float64List(timing.totalSamples);
  if (right == null) {
    _renderChannelInto(
      stem,
      channel,
      cells,
      timing,
      ticks,
      dry ? offset : 0,
      pool: pool,
      articulateProcedural: articulateProcedural,
    );
    if (!dry) _addWetMono(mix, stem, chain, offset: offset);
  } else {
    final stemR = dry ? right : Float64List(timing.totalSamples);
    _renderChannelIntoStereo(
      stem,
      stemR,
      channel,
      cells,
      timing,
      ticks,
      dry ? offset : 0,
      pool: pool,
      scratch: scratch,
    );
    if (!dry) _addWetStereo(mix, right, stem, stemR, chain, offset: offset);
  }
}

/// Replays a single pattern ([cells] per channel of [channels]) at [timing],
/// returning the mixed PCM16. Used for the current-pattern preview.
ReplayResult replayPattern(
  List<TrackerChannel> channels,
  List<List<TrackerCell>> cells,
  TrackerTiming timing, {
  int ticksPerRow = kDefaultTicksPerRow,
  List<TrackerInstrument>? pool,
}) {
  final speed = _firstFxx(cells, timing.rows, wantTempo: false);
  final ticks = speed > 0 ? speed : ticksPerRow;
  final mix = Float64List(timing.totalSamples);
  for (var c = 0; c < channels.length && c < cells.length; c++) {
    _mixReplayChannel(
      mix,
      channels[c],
      cells[c],
      timing,
      ticks,
      0,
      pool: pool,
    );
  }
  final (rows, starts) = _rowScan(cells, timing, 0);
  _applyGlobalVolumeMix(mix, rows, starts, ticks);
  _applyHardwareFilterMix(mix, rows, starts);
  return ReplayResult(_mixToPcm(mix), const [RowTiming(0, 0, 0, 0)]);
}

/// Row-major channel cells + each row's start sample for one pattern at
/// [sampleOffset] — the shape [globalVolumeEnvelope] consumes.
(List<List<TrackerCell>>, List<int>) _rowScan(
  List<List<TrackerCell>> cells,
  TrackerTiming timing,
  int sampleOffset,
) {
  final rows = <List<TrackerCell>>[];
  final starts = <int>[];
  for (var r = 0; r < timing.rows; r++) {
    rows.add([
      for (final col in cells)
        if (r < col.length) col[r] else TrackerCell.empty,
    ]);
    starts.add(sampleOffset + timing.stepStartSample(r));
  }
  return (rows, starts);
}

/// Multiplies the Gxx/Hxy global-volume envelope of [rows] into [mix] in place.
/// A no-op (and no allocation beyond the scan) when there is no global-volume
/// command, so the common render stays byte-identical.
void _applyGlobalVolumeMix(
  Float64List mix,
  List<List<TrackerCell>> rows,
  List<int> starts,
  int ticks,
) {
  final env = globalVolumeEnvelope(rows, starts, mix.length, ticks);
  if (env == null) return;
  for (var i = 0; i < mix.length; i++) {
    mix[i] *= env[i];
  }
}

/// The stereo sibling of [_applyGlobalVolumeMix]: the same global-volume envelope
/// multiplies into both [left] and [right] (global volume is spatially neutral).
void _applyGlobalVolumeStereo(
  List<double> left,
  List<double> right,
  List<List<TrackerCell>> rows,
  List<int> starts,
  int ticks,
) {
  final env = globalVolumeEnvelope(rows, starts, left.length, ticks);
  if (env == null) return;
  for (var i = 0; i < left.length; i++) {
    left[i] *= env[i];
    right[i] *= env[i];
  }
}

void _applySongGlobalVolume(List<double> mix, double gain) {
  if (gain >= 1.0) return;
  for (var i = 0; i < mix.length; i++) {
    mix[i] *= gain;
  }
}

/// Row-major channel cells + each played row's start sample for a flattened
/// (walkFlow) sequence — the [globalVolumeEnvelope] shape for the flow/variable
/// render paths. [rowStartOf] maps a played-row index to its start sample.
(List<List<TrackerCell>>, List<int>) _flatRowScan(
  List<PlayedRow> played,
  TrackerSong song,
  int channelCount,
  int Function(int i) rowStartOf,
) {
  final rows = <List<TrackerCell>>[];
  final starts = <int>[];
  for (var i = 0; i < played.length; i++) {
    final pr = played[i];
    rows.add([
      for (var c = 0; c < channelCount; c++)
        song.patterns[pr.patternIndex].cells[c][pr.row],
    ]);
    starts.add(rowStartOf(i));
  }
  return (rows, starts);
}

/// The stereo sibling of [replayPattern]: renders each channel mono then pans it
/// (per-channel [TrackerChannel.pan] + 8xx) into an INTERLEAVED stereo PCM16.
/// [ReplayResult.pcm] is interleaved L,R — wrap it with [wavBytesStereo].
ReplayResult replayPatternStereo(
  List<TrackerChannel> channels,
  List<List<TrackerCell>> cells,
  TrackerTiming timing, {
  int ticksPerRow = kDefaultTicksPerRow,
  List<TrackerInstrument>? pool,
}) {
  final speed = _firstFxx(cells, timing.rows, wantTempo: false);
  final ticks = speed > 0 ? speed : ticksPerRow;
  final total = timing.totalSamples;
  final left = Float64List(total);
  final right = Float64List(total);
  for (var c = 0; c < channels.length && c < cells.length; c++) {
    _mixReplayChannel(
      left,
      channels[c],
      cells[c],
      timing,
      ticks,
      0,
      right: right,
      pool: pool,
    );
  }
  final (gvRows, gvStarts) = _rowScan(cells, timing, 0);
  _applyGlobalVolumeStereo(left, right, gvRows, gvStarts, ticks);
  _applyHardwareFilterStereo(left, right, gvRows, gvStarts);
  return ReplayResult(
    _interleaveToPcm(left, right),
    const [RowTiming(0, 0, 0, 0)],
  );
}

/// Replays the whole [song] (its order list) into one mixed PCM16 + a row-timing
/// map. Command-free / flow-free songs render one [TrackerTiming.totalMs] per
/// order entry (uniform); when the song [songUsesFlow] the order is expanded by
/// [walkFlow] into the exact played sequence and rendered as one flattened
/// pattern. [resolveTimingMap] gives the same map without the audio. The Fxx
/// set-speed value is applied to the render but not to row durations (speed is
/// timing-neutral in our model). Side-effect-free.
ReplayResult replaySong(
  TrackerSong song, {
  int ticksPerRow = kDefaultTicksPerRow,
  PcmDither? dither,
  bool articulateProcedural = false,
}) {
  song.syncCurrent();
  // A MID-SONG tempo/speed change needs per-row durations — render that first
  // (it also expands flow via [walkFlow], so it subsumes flow+variable songs).
  if (songUsesVariableTiming(song)) {
    return _replayVariable(song, dither: dither);
  }
  // An Fxx set-speed command overrides the default ticks/row (effect
  // granularity); timing-safe (speed subdivides the row, not its duration).
  final initialTicks = song.initialSpeed > 0 ? song.initialSpeed : ticksPerRow;
  final ticks = songInitialSpeed(song, fallback: initialTicks);
  // Flow OR variable-length patterns both flatten the played sequence.
  if (songNeedsWalkRender(song)) {
    return _replayFlow(song, ticks, dither: dither);
  }

  // An Fxx set-tempo command sets the (uniform) render tempo.
  final timing = effectiveTiming(song);
  final channels = song.channels;
  final order = song.order;
  final patternSamples = timing.totalSamples;
  final mix = Float64List(patternSamples * order.length);
  final timingMap = <RowTiming>[];

  for (var o = 0; o < order.length; o++) {
    final patternIndex = order[o];
    final cells = song.patterns[patternIndex].cells;
    final sampleOffset = patternSamples * o;
    final baseMs = timing.totalMs * o;
    for (var r = 0; r < timing.rows; r++) {
      timingMap.add(
        RowTiming(baseMs + timing.stepOnsetMs(r).round(), o, patternIndex, r),
      );
    }
    for (var c = 0; c < channels.length && c < cells.length; c++) {
      _mixReplayChannel(
        mix,
        channels[c],
        cells[c],
        timing,
        ticks,
        sampleOffset,
        pool: song.instruments,
        articulateProcedural: articulateProcedural,
      );
    }
  }
  // Global volume (Gxx/Hxy) persists across the whole song, so build one
  // envelope over every order entry's rows rather than per-pattern.
  final gvRows = <List<TrackerCell>>[];
  final gvStarts = <int>[];
  for (var o = 0; o < order.length; o++) {
    final (rr, ss) =
        _rowScan(song.patterns[order[o]].cells, timing, patternSamples * o);
    gvRows.addAll(rr);
    gvStarts.addAll(ss);
  }
  _applyGlobalVolumeMix(mix, gvRows, gvStarts, ticks);
  _applySongGlobalVolume(mix, song.globalVolume);
  _applyHardwareFilterMix(mix, gvRows, gvStarts);
  return ReplayResult(_mixToPcm(mix, dither), timingMap);
}

/// The stereo sibling of [replaySong]: same order walk / flow expansion, but each
/// channel is panned (per-channel [TrackerChannel.pan] + 8xx) into an INTERLEAVED
/// stereo mix. [ReplayResult.pcm] is interleaved L,R — wrap with [wavBytesStereo].
ReplayResult replaySongStereo(
  TrackerSong song, {
  int ticksPerRow = kDefaultTicksPerRow,
  PcmDither? dither,
}) {
  final f = _replaySongStereoFloat(song, ticksPerRow: ticksPerRow);
  return ReplayResult(_interleaveToPcm(f.left, f.right, dither), f.timingMap);
}

/// The raw float stereo mixes of [replaySongStereo] (same routing / arithmetic),
/// BEFORE PCM16 quantisation. The bounded CLI export uses this to convert +
/// stream the whole-song render to disk block-by-block, so the whole-song int16
/// PCM and WAV copy are never held alongside the float accumulator.
({List<double> left, List<double> right, List<RowTiming> timingMap})
    songStereoFloat(
  TrackerSong song, {
  int ticksPerRow = kDefaultTicksPerRow,
}) =>
        _replaySongStereoFloat(song, ticksPerRow: ticksPerRow);

/// Quantises one float mix sample to signed PCM16 with the SAME tanh soft-knee
/// as [_interleaveToPcm] / [_mixToPcm], so a streamed conversion is byte-for-byte
/// identical to the in-memory render.
int pcm16Sample(double x, [PcmDither? dither]) {
  final s = _tanh(x) * 0.95 * 32767;
  return dither == null ? s.round() : dither.quantizeScaled(s);
}

/// The float L/R core of [replaySongStereo] — same routing / arithmetic, but it
/// returns the raw stereo float mixes (not yet quantised to PCM16). The bounded
/// CLI export streams these to disk block-by-block ([streamSongStereoWav]) so
/// the whole-song int16 + WAV copy are never held alongside the float
/// accumulator; the in-memory [replaySongStereo] wraps it with [_interleaveToPcm]
/// unchanged.
({List<double> left, List<double> right, List<RowTiming> timingMap})
    _replaySongStereoFloat(
  TrackerSong song, {
  int ticksPerRow = kDefaultTicksPerRow,
}) {
  song.syncCurrent();
  final initialTicks = song.initialSpeed > 0 ? song.initialSpeed : ticksPerRow;
  final ticks = songInitialSpeed(song, fallback: initialTicks);
  // Mirror the mono replaySong routing: mid-song tempo/speed → the per-row
  // stereo render; flow OR variable-length → the flattened stereo render.
  if (songUsesVariableTiming(song)) return _replayVariableStereoFloat(song);
  if (songNeedsWalkRender(song)) return _replayFlowStereoFloat(song, ticks);

  final timing = effectiveTiming(song);
  final channels = song.channels;
  final order = song.order;
  final patternSamples = timing.totalSamples;
  final left = Float64List(patternSamples * order.length);
  final right = Float64List(patternSamples * order.length);
  final timingMap = <RowTiming>[];
  // One reusable per-pattern scratch set for the whole render — every per-order
  // channel render is the same `patternSamples` length, so the transient
  // per-channel / per-run buffers are recycled instead of churned through the GC.
  final scratch = _StereoScratch(patternSamples);

  for (var o = 0; o < order.length; o++) {
    final patternIndex = order[o];
    final cells = song.patterns[patternIndex].cells;
    final sampleOffset = patternSamples * o;
    final baseMs = timing.totalMs * o;
    for (var r = 0; r < timing.rows; r++) {
      timingMap.add(
        RowTiming(baseMs + timing.stepOnsetMs(r).round(), o, patternIndex, r),
      );
    }
    for (var c = 0; c < channels.length && c < cells.length; c++) {
      _mixReplayChannel(
        left,
        channels[c],
        cells[c],
        timing,
        ticks,
        sampleOffset,
        right: right,
        pool: song.instruments,
        scratch: scratch,
      );
    }
  }
  final gvRows = <List<TrackerCell>>[];
  final gvStarts = <int>[];
  for (var o = 0; o < order.length; o++) {
    final (rr, ss) =
        _rowScan(song.patterns[order[o]].cells, timing, patternSamples * o);
    gvRows.addAll(rr);
    gvStarts.addAll(ss);
  }
  _applyGlobalVolumeStereo(left, right, gvRows, gvStarts, ticks);
  _applySongGlobalVolume(left, song.globalVolume);
  _applySongGlobalVolume(right, song.globalVolume);
  _applyHardwareFilterStereo(left, right, gvRows, gvStarts);
  return (left: left, right: right, timingMap: timingMap);
}

/// The flow render: expand the order via [walkFlow], flatten the played rows into
/// one long column per channel, and render that flattened song. Voice state
/// (porta/vibrato/oscillator phase) stays continuous across the flat rows, and
/// non-additive voices trigger at their flattened positions, so both stay
/// aligned with the reordered timeline.
ReplayResult _replayFlow(
  TrackerSong song,
  int ticksPerRow, {
  PcmDither? dither,
}) {
  final played = walkFlow(song);
  final channels = song.channels;
  final base = effectiveTiming(song); // Fxx set-tempo (uniform)
  final flatRows = played.isEmpty ? 1 : played.length;
  final flatTiming = base.copyWith(rows: flatRows);
  final mix = Float64List(flatTiming.totalSamples);

  for (var c = 0; c < channels.length; c++) {
    final flatCells = [
      for (final pr in played) song.patterns[pr.patternIndex].cells[c][pr.row],
    ];
    _mixReplayChannel(
      mix,
      channels[c],
      flatCells,
      flatTiming,
      ticksPerRow,
      0,
      pool: song.instruments,
    );
  }

  final (gvRows, gvStarts) = _flatRowScan(
    played,
    song,
    channels.length,
    flatTiming.stepStartSample,
  );
  _applyGlobalVolumeMix(mix, gvRows, gvStarts, ticksPerRow);
  _applySongGlobalVolume(mix, song.globalVolume);
  _applyHardwareFilterMix(mix, gvRows, gvStarts);

  final timingMap = [
    for (var i = 0; i < played.length; i++)
      RowTiming(
        flatTiming.stepOnsetMs(i).round(),
        played[i].orderIndex,
        played[i].patternIndex,
        played[i].row,
      ),
  ];
  return ReplayResult(_mixToPcm(mix, dither), timingMap);
}

/// The stereo sibling of [_replayFlow]: flatten the played rows then pan each
/// channel (per-channel [TrackerChannel.pan] + 8xx) into an interleaved mix.
({List<double> left, List<double> right, List<RowTiming> timingMap})
    _replayFlowStereoFloat(TrackerSong song, int ticksPerRow) {
  final played = walkFlow(song);
  final channels = song.channels;
  final base = effectiveTiming(song);
  final flatRows = played.isEmpty ? 1 : played.length;
  final flatTiming = base.copyWith(rows: flatRows);
  final left = Float64List(flatTiming.totalSamples);
  final right = Float64List(flatTiming.totalSamples);
  for (var c = 0; c < channels.length; c++) {
    final flatCells = [
      for (final pr in played) song.patterns[pr.patternIndex].cells[c][pr.row],
    ];
    _mixReplayChannel(
      left,
      channels[c],
      flatCells,
      flatTiming,
      ticksPerRow,
      0,
      right: right,
      pool: song.instruments,
    );
  }
  final (gvRows, gvStarts) = _flatRowScan(
    played,
    song,
    channels.length,
    flatTiming.stepStartSample,
  );
  _applyGlobalVolumeStereo(left, right, gvRows, gvStarts, ticksPerRow);
  _applySongGlobalVolume(left, song.globalVolume);
  _applySongGlobalVolume(right, song.globalVolume);
  _applyHardwareFilterStereo(left, right, gvRows, gvStarts);
  final timingMap = [
    for (var i = 0; i < played.length; i++)
      RowTiming(
        flatTiming.stepOnsetMs(i).round(),
        played[i].orderIndex,
        played[i].patternIndex,
        played[i].row,
      ),
  ];
  return (left: left, right: right, timingMap: timingMap);
}

// --- Variable-timing render (mid-song tempo/speed changes) -------------------

/// The mid-song-timing render: expand the order via [walkFlow] (which annotates
/// every played row with the tempo/speed in effect), lay the rows back-to-back
/// at accumulated sample offsets whose lengths follow each row's OWN tempo, and
/// render each channel across those variable boundaries. Additive voices use each
/// row's [PlayedRow.ticksPerRow] for tick granularity; non-additive voices are
/// placed per note over their run's summed duration. The row-timing map + length
/// use the ms-summed onsets so [TrackerSong.songTotalMs] and the transport agree.
ReplayResult _replayVariable(TrackerSong song, {PcmDither? dither}) {
  final played = walkFlow(song);
  final channels = song.channels;
  final def = song.timing.tempoBpm;
  final n = played.length;

  // Per-row sample boundaries: rowStart[i]..rowStart[i+1] is played row i.
  // Exact, via [rowOnsets] — this is the MONO variable path, and it is the one
  // I missed when the stereo path was made exact. The suite caught it as the
  // render disagreeing with `songTotalSamples`: half the renderer had stopped
  // compounding its rounding and half had not.
  final rowStart = rowOnsets(played, def, kSampleRate);
  final ticks = List<int>.filled(n, kDefaultTicksPerRow);
  for (var i = 0; i < n; i++) {
    ticks[i] = played[i].ticksPerRow;
  }
  final acc = rowStart[n];

  final mix = Float64List(acc);
  for (var c = 0; c < channels.length; c++) {
    final flatCells = [
      for (final pr in played) song.patterns[pr.patternIndex].cells[c][pr.row],
    ];
    final chain = _replayInserts(channels[c]);
    final stem = chain.isEmpty ? mix : Float64List(acc);
    _renderChannelIntoVariable(
      stem,
      channels[c],
      flatCells,
      rowStart,
      ticks,
      song.timing.stepsPerBeat,
      pool: song.instruments,
    );
    if (chain.isNotEmpty) _addWetMono(mix, stem, chain);
  }

  final (gvRows, gvStarts) =
      _flatRowScan(played, song, channels.length, (i) => rowStart[i]);
  _applyGlobalVolumeMix(mix, gvRows, gvStarts, song.initialSpeed);
  _applySongGlobalVolume(mix, song.globalVolume);
  _applyHardwareFilterMix(mix, gvRows, gvStarts);

  final starts = _variableRowStartMs(song, played);
  final timingMap = [
    for (var i = 0; i < n; i++)
      RowTiming(
        starts[i],
        played[i].orderIndex,
        played[i].patternIndex,
        played[i].row,
      ),
  ];
  return ReplayResult(_mixToPcm(mix, dither), timingMap);
}

/// The run length in SECONDS of the note (re)triggered at row [from] under
/// VARIABLE per-row durations — from its row start to the next trigger (or the
/// end), read from the [rowStart] sample boundaries. The variable sibling of
/// [_runSeconds].
double _runSecondsVariable(
  List<TrackerCell> cells,
  int from,
  int rows,
  List<int> rowStart,
) {
  final runEnd = _nextTriggerRow(cells, from);
  final endSample = runEnd < rows ? rowStart[runEnd] : rowStart[rows];
  final runSamples = endSample - rowStart[from];
  return runSamples > 0 ? runSamples / kSampleRate : 0.001;
}

/// Renders one channel's flattened [cells] into [mix] across VARIABLE row
/// boundaries [rowStart] (length `cells.length + 1`), each row using its own
/// [ticksPerRow]. The variable-timing sibling of [_renderChannelInto]: additive
/// voices synthesize per tick (honouring commands + per-cell timbre); other
/// instruments fall back to a per-note render over the variable spans.
void _renderChannelIntoVariable(
  List<double> mix,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticksPerRow,
  int stepsPerBeat, {
  List<TrackerInstrument>? pool,
}) {
  if (channel.muted || !cells.any((c) => !c.isEmpty)) return;
  final rows = cells.length;

  if (channel.instrument is MultiSampleInstrument &&
      (_hasPerTickEffect(cells) || _needsNnaVoices(channel.instrument))) {
    _renderMultiSampleChannelIntoVariable(
      mix,
      channel,
      cells,
      rowStart,
      ticksPerRow,
    );
    return;
  }

  final inst = _additiveOf(channel.instrument);
  if (inst == null) {
    // A sample channel with per-tick effects gets the variable-timing tick voice
    // (porta/vibrato/tremolo/Cxx/Axy over the variable spans); otherwise the
    // cheaper one-shot-per-note path (byte-identical when effect-free).
    if (channel.instrument is SampleInstrument &&
        (_hasPerTickEffect(cells) ||
            (channel.instrument as SampleInstrument).macros.isNotEmpty)) {
      _renderSampleChannelIntoVariable(
        mix,
        channel,
        cells,
        rowStart,
        ticksPerRow,
        pool,
      );
    } else {
      _renderNonAdditiveVariable(mix, channel, cells, rowStart, pool);
    }
    return;
  }

  var tp = _timbreParamsOf(inst);
  final gain = channel.gain;

  // §4 instrument macros (OPT-IN) — the variable-timing twin of the uniform
  // additive path. Empty (the default) → the vol/freq below are the originals.
  MacroSequence? volMacro, pitchMacro, arpMacro;
  if (channel.instrument is AdditiveInstrument) {
    for (final m in (channel.instrument as AdditiveInstrument).macros) {
      if (m.isEmpty) continue;
      switch (m.target) {
        case MacroTarget.volume:
          volMacro = m;
        case MacroTarget.pitch:
          pitchMacro = m;
        case MacroTarget.arpeggio:
          arpMacro = m;
        case MacroTarget.pan:
        case MacroTarget.duty:
          break;
      }
    }
  }
  final hasMacros = volMacro != null || pitchMacro != null || arpMacro != null;
  var macroTick = 0;

  final voice = ReplayVoice(profile: channel.profile);
  for (var r = 0; r < rows; r++) {
    final cellInst = cells[r].instrument;
    if (cellInst > 0 && pool != null && cellInst - 1 < pool.length) {
      final pi = _additiveOf(pool[cellInst - 1]);
      if (pi != null) tp = _timbreParamsOf(pi);
    }
    voice.armRow(cells[r]);
    if (voice.retriggeredThisRow) {
      voice.oscPhase = 0;
      voice.noteStartSample = rowStart[r];
      voice.noteSeconds = _runSecondsVariable(cells, r, rows, rowStart);
      macroTick = 0;
    }
    if (!voice.active && !voice.hasPendingNote) continue;

    final rowS = rowStart[r];
    final rowE = rowStart[r + 1];
    final tpr = ticksPerRow[r] < 1 ? 1 : ticksPerRow[r];
    for (var k = 0; k < tpr; k++) {
      final ts = rowS + ((rowE - rowS) * k) ~/ tpr;
      final te = rowS + ((rowE - rowS) * (k + 1)) ~/ tpr;
      final state = voice.tick(k, tpr);
      if (state.retrigger) {
        voice.oscPhase = 0;
        voice.noteStartSample = ts;
        voice.noteSeconds = _runSecondsVariable(cells, r, rows, rowStart);
        macroTick = 0;
      }
      if (!voice.active) continue;
      var pitch = state.pitch;
      var volScale = (state.volume / kMaxVolume) * voice.noteVolume * gain;
      if (hasMacros) {
        if (pitchMacro != null) pitch += pitchMacro.valueAt(macroTick);
        if (arpMacro != null) pitch += arpMacro.valueAt(macroTick);
        if (volMacro != null) {
          volScale *=
              volMacro.valueAt(macroTick, fallback: 64).clamp(0, 64) / 64.0;
        }
        macroTick++;
      }
      final freq = _freqOfMidi(pitch);
      final phaseInc = 2 * pi * freq / kSampleRate;
      for (var i = ts; i < te && i < mix.length; i++) {
        final t = (i - voice.noteStartSample) / kSampleRate;
        if (t < 0) continue;
        final attack = t < tp.attackSec ? t / tp.attackSec : 1.0;
        final env = attack * exp(-tp.decay * t / voice.noteSeconds);
        var sample = 0.0;
        for (var h = 0; h < tp.harmonics.length; h++) {
          sample += tp.harmonics[h] * sin(voice.oscPhase * (h + 1));
        }
        final el = channel.volumeEnvelope?.levelAt(t * 1000) ?? 1.0;
        mix[i] += (sample / tp.harmNorm) * env * volScale * el;
        voice.oscPhase += phaseInc;
      }
    }
  }
}

/// Renders a NON-additive channel across VARIABLE row spans: each note run is
/// rendered by its effective instrument over its OWN duration (the summed span of
/// its rows), then placed at the accumulated sample offset, unit-peaked × gain
/// like the uniform non-additive path. So a sample note that triggers after a
/// tempo change still lands at the correct offset.
void _renderNonAdditiveVariable(
  List<double> mix,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<TrackerInstrument>? pool,
) {
  final rows = cells.length;
  final stem = Float64List(rowStart[rows]);
  final env = channel.volumeEnvelope;
  final hasEnv = env != null && !env.isEmpty;
  var curInst = channel.instrument;
  var startStep = 0;
  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final sustainSteps = run.$2;
    final releaseSteps = run.$3;
    final steps = sustainSteps + releaseSteps;

    final trigger = cells[startStep];
    if (trigger.instrument > 0 &&
        pool != null &&
        trigger.instrument - 1 < pool.length) {
      curInst = pool[trigger.instrument - 1];
    }
    if (midi != null) {
      final s = rowStart[startStep];
      final e = rowStart[startStep + steps];
      final runSamples = e - s;
      if (runSamples > 0) {
        // A one-run timing sized to this note's actual span, so the instrument
        // renders the note over exactly runSamples (± a rounding sample).
        final runMs = (runSamples * 1000 / kSampleRate).round();
        final tempo =
            (runMs <= 0 ? 240 : (60000 / runMs).round()).clamp(1, 1 << 20);
        final noteTiming =
            TrackerTiming(tempoBpm: tempo, rows: steps, stepsPerBeat: steps);

        final capRow = sustainSteps;
        final one = List<TrackerCell>.filled(steps, TrackerCell.empty)
          ..[0] = trigger;
        if (capRow < steps) one[capRow] = TrackerCell.noteCut;

        final buf = curInst.renderChannel(one, noteTiming);
        final lim = min(runSamples, min(buf.length, stem.length - s));
        for (var i = 0; i < lim; i++) {
          final el = hasEnv ? env.levelAt(i / kSampleRate * 1000) : 1.0;
          stem[s + i] += buf[i] * el;
        }
      }
    }
    startStep += steps;
  }

  var peak = 0.0;
  for (final v in stem) {
    if (v.abs() > peak) peak = v.abs();
  }
  if (peak == 0) return;
  final scale = curInst is SampleInstrument && !curInst.normalize
      ? channel.gain
      : channel.gain / peak;
  final n = min(stem.length, mix.length);
  for (var i = 0; i < n; i++) {
    mix[i] += stem[i] * scale;
  }
}

/// Long-render fallback for native IT multi-sample channels. Unlike
/// [_renderNonAdditiveVariable], this writes each note run directly into the
/// destination, avoiding a second full-song Float64 stem. The exact NNA path
/// is reserved for preview-sized renders; this bounded path keeps the selected
/// native zone, timing, sample envelope, and channel gain without exhausting
/// memory on export-scale songs.
void _renderLongNativeVariable(
  List<double> mix,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticksPerRow,
) {
  final multi = channel.instrument;
  if (multi is! MultiSampleInstrument) return;
  var startStep = 0;
  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final sustainSteps = run.$2;
    final releaseSteps = run.$3;
    final steps = sustainSteps + releaseSteps;
    if (midi != null) {
      final zone = multi.zoneForNoteVelocity(
        cells[startStep].nativeNote ?? midi,
        cells[startStep].volume,
      );
      if (zone is SampleInstrument) {
        final start = rowStart[startStep];
        final end = rowStart[startStep + steps];
        final runSamples = end - start;
        if (runSamples > 0) {
          final runCells = cells.sublist(startStep, startStep + steps);
          if (sustainSteps < steps) {
            runCells[sustainSteps] = TrackerCell.noteCut;
          }
          final runTicks = ticksPerRow.sublist(startStep, startStep + steps);
          final runStarts = <int>[0];
          for (var row = 0; row < steps; row++) {
            runStarts.add(rowStart[startStep + row + 1] - start);
          }
          final buf = Float64List(runSamples);
          _renderSampleChannelIntoVariable(
            buf,
            TrackerChannel(
              id: '${channel.id}:native-zone',
              instrument: zone,
              rows: steps,
              gain: channel.gain,
              volumeEnvelope: channel.volumeEnvelope,
            ),
            runCells,
            runStarts,
            runTicks,
            null,
          );
          final limit = min(runSamples, buf.length);
          for (var i = 0; i < limit && start + i < mix.length; i++) {
            mix[start + i] += buf[i];
          }
        }
      }
    }
    startStep += steps;
  }
}

/// The stereo direct-accumulate sibling of [_renderLongNativeVariable]: each note
/// run is rendered into the SAME run-length buffer, then distributed straight
/// into [left]/[right] via the per-region pan gains [regions] and the SAME
/// Float32 truncation the whole-song `mono` buffer applied ([left]/[right] are
/// Float32List). This removes the whole-song per-channel `mono` buffer (the
/// export-scale memory blow-up) while producing byte-identical PCM: every sample
/// is written by exactly one run and lands in exactly one pan region, so the
/// mono-store-then-region-multiply and this in-place multiply agree bit-for-bit.
void _renderLongNativeVariableStereo(
  Float32List left,
  Float32List right,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticksPerRow,
  List<({int start, int end, double pan})> regions,
) {
  final multi = channel.instrument;
  if (multi is! MultiSampleInstrument) return;
  // Constant-power gains per region — the SAME cos/panG.right the mono pan loop
  // computes, precomputed once so the run walk is a plain region lookup.
  final regGain = [
    for (final reg in regions)
      (
        start: reg.start,
        end: reg.end,
        l: cos((reg.pan.clamp(-1.0, 1.0) + 1) / 2 * (pi / 2)),
        r: sin((reg.pan.clamp(-1.0, 1.0) + 1) / 2 * (pi / 2)),
      ),
  ];
  final f32 = Float32List(1);
  final total = left.length;
  // Per-sample native sink: truncate to Float32 (matching the whole-song mono
  // store), find the pan region, and accumulate straight into L/R. [runStart] is
  // updated before each native run so `runStart + i` is the global sample index.
  var runStart = 0;
  void sink(int i, double v) {
    final g = runStart + i;
    if (g >= total) return;
    f32[0] = v;
    final m = f32[0];
    for (final rg in regGain) {
      if (g >= rg.start && g < rg.end) {
        left[g] += m * rg.l;
        right[g] += m * rg.r;
        return;
      }
    }
  }

  // Buffered fallback (reused, grown lazily) — only for normalize==true zones,
  // which need the whole-run peak before scaling. Native zones never allocate.
  Float64List? buf;
  var startStep = 0;
  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final sustainSteps = run.$2;
    final releaseSteps = run.$3;
    final steps = sustainSteps + releaseSteps;
    if (midi != null) {
      final zone = multi.zoneForNoteVelocity(
        cells[startStep].nativeNote ?? midi,
        cells[startStep].volume,
      );
      if (zone is SampleInstrument) {
        final start = rowStart[startStep];
        final end = rowStart[startStep + steps];
        final runSamples = end - start;
        if (runSamples > 0) {
          final runCells = cells.sublist(startStep, startStep + steps);
          if (sustainSteps < steps) {
            runCells[sustainSteps] = TrackerCell.noteCut;
          }
          final runTicks = ticksPerRow.sublist(startStep, startStep + steps);
          final runStarts = <int>[0];
          for (var row = 0; row < steps; row++) {
            runStarts.add(rowStart[startStep + row + 1] - start);
          }
          final zoneChannel = TrackerChannel.derivedFrom(
            channel,
            id: '${channel.id}:native-zone',
            instrument: zone,
            rows: steps,
          );
          if (!zone.normalize) {
            // Native run: stream each sample straight into L/R, no run buffer.
            runStart = start;
            _renderSampleChannelIntoVariable(
              const <double>[],
              zoneChannel,
              runCells,
              runStarts,
              runTicks,
              null,
              nativeSink: sink,
            );
          } else {
            var b = buf;
            if (b == null || b.length < runSamples) {
              b = Float64List(runSamples);
              buf = b;
            }
            b.fillRange(0, runSamples, 0.0);
            _renderSampleChannelIntoVariable(
              b,
              zoneChannel,
              runCells,
              runStarts,
              runTicks,
              null,
            );
            final limit = min(runSamples, b.length);
            final runEnd = min(start + limit, total);
            for (final rg in regGain) {
              final s = max(rg.start, start);
              final e = min(rg.end, runEnd);
              for (var g = s; g < e; g++) {
                f32[0] = b[g - start];
                final m = f32[0];
                left[g] += m * rg.l;
                right[g] += m * rg.r;
              }
            }
          }
        }
      }
    }
    startStep += steps;
  }
}

/// The stereo sibling of [_replayVariable]: the mid-song per-row-duration render,
/// each channel panned (base pan + 8xx) into an interleaved mix — so a PANNED
/// song with a mid-song tempo/speed change stays in sync (length matches
/// [variableSongTotalMs]). Each channel is rendered mono over the variable
/// boundaries then split L/R, exactly like [_renderChannelIntoStereo] does for
/// the uniform case.
// Full-song native IT voice rendering keeps one waveform buffer per active
// NNA voice. That is valuable for normal previews, but becomes unbounded for
// long modules. Large renders use the bounded per-note path below instead of
// retaining every full-song voice waveform.
const _nativeTickFullBufferLimit = kSampleRate * 120;

({List<double> left, List<double> right, List<RowTiming> timingMap})
    _replayVariableStereoFloat(TrackerSong song) {
  final played = walkFlow(song);
  final channels = song.channels;
  final def = song.timing.tempoBpm;
  final n = played.length;

  // Sample boundaries straight from the exact row durations — NOT from the
  // per-row millisecond value, which rounds and compounds (see [rowOnsets]).
  final rowStart = rowOnsets(played, def, kSampleRate);
  final ticks = List<int>.filled(n, kDefaultTicksPerRow);
  for (var i = 0; i < n; i++) {
    ticks[i] = played[i].ticksPerRow;
  }
  final acc = rowStart[n];

  final left = Float32List(acc);
  final right = Float32List(acc);
  for (var c = 0; c < channels.length; c++) {
    final flatCells = [
      for (final pr in played) song.patterns[pr.patternIndex].cells[c][pr.row],
    ];
    if (channels[c].muted) continue;
    void render(Float32List left, Float32List right) {
      final multi = channels[c].instrument;
      if (acc <= _nativeTickFullBufferLimit &&
          multi is MultiSampleInstrument &&
          multi.nativeVoiceSemantics &&
          multi.zones.values.every((zone) => zone is SampleInstrument) &&
          _hasPerTickEffect(flatCells)) {
        final rendered = _renderNativeTickZoneVoices(
          multi,
          flatCells,
          rowStart,
          (zone, isolated) {
            final zoneChannel = TrackerChannel.derivedFrom(
              channels[c],
              id: '${channels[c].id}:zone',
              instrument: zone,
              rows: flatCells.length,
            );
            final stereo = _renderSampleChannelStereoTicks(
              zoneChannel,
              isolated,
              rowStart,
              ticks,
              null,
            );
            return (left: stereo.left, right: stereo.right);
          },
          profile: channels[c].profile,
          tickSamples: _tickSamplesFrom(rowStart, ticks),
        );
        final renderedRight = rendered.right ?? rendered.left;
        for (var i = 0; i < acc; i++) {
          left[i] += rendered.left[i];
          right[i] += renderedRight[i];
        }
        return;
      }
      if (channels[c].instrument is SampleInstrument &&
          _hasPerTickEffect(flatCells)) {
        final rendered = _renderSampleChannelStereoTicks(
          channels[c],
          flatCells,
          rowStart,
          ticks,
          song.instruments,
        );
        for (var i = 0; i < acc; i++) {
          left[i] += rendered.left[i];
          right[i] += rendered.right[i];
        }
        return;
      }
      final penvChk = channels[c].panEnvelope;
      final noPenv = penvChk == null || penvChk.isEmpty;
      final channelActive =
          !channels[c].muted && flatCells.any((cell) => !cell.isEmpty);
      final isNativeLong = acc > _nativeTickFullBufferLimit &&
          multi is MultiSampleInstrument &&
          multi.nativeVoiceSemantics;
      // Export-scale bounded path: a mute/empty channel contributes an all-zero
      // mono (adding 0.0 leaves L/R unchanged), so skip it entirely instead of
      // allocating a whole-song mono to add nothing. Byte-identical output.
      if (!channelActive) return;
      // DIRECT-ACCUMULATE (no whole-song per-channel mono): the bounded native
      // long path writes each note run straight into L/R with the SAME per-region
      // pan gains and the SAME Float32 truncation the mono buffer applied, so the
      // PCM is byte-identical while the ~1 buffer/channel churn is eliminated.
      // Only the non-pan-envelope case (pan is a per-sample region lookup) takes
      // this route; a pan ENVELOPE still uses the mono path below.
      if (isNativeLong && noPenv) {
        final regions = _panRegionsVariable(
          channels[c].pan,
          flatCells,
          rowStart,
          ticksPerRow: song.initialSpeed,
        );
        _renderLongNativeVariableStereo(
          left,
          right,
          channels[c],
          flatCells,
          rowStart,
          ticks,
          regions,
        );
        return;
      }
      final mono = Float32List(acc);
      if (isNativeLong) {
        // Avoid one full-song buffer per IT NNA voice. Each note run still uses
        // the correct mapped sample zone and timing, but old-voice actions are
        // intentionally bounded for export-scale renders.
        _renderLongNativeVariable(
          mono,
          channels[c],
          flatCells,
          rowStart,
          ticks,
        );
      } else {
        _renderChannelIntoVariable(
          mono,
          channels[c],
          flatCells,
          rowStart,
          ticks,
          song.timing.stepsPerBeat,
          pool: song.instruments,
        );
      }
      final penv = channels[c].panEnvelope;
      if (penv != null && !penv.isEmpty) {
        // Per-note auto-pan over the variable spans (onset = rowStart[startStep]).
        final basePan = channels[c].pan;
        var startStep = 0;
        for (final (midi, steps) in cellRuns(flatCells)) {
          if (midi != null) {
            final s = rowStart[startStep];
            final e = min(rowStart[startStep + steps], acc);
            for (var i = s; i < e; i++) {
              final pan = (basePan + penv.panAt((i - s) / kSampleRate * 1000))
                  .clamp(-1.0, 1.0);
              final panG = channels[c].profile.panLaw.gains(pan.toDouble());
              left[i] += mono[i] * panG.left;
              right[i] += mono[i] * panG.right;
            }
          }
          startStep += steps;
        }
      } else {
        for (final reg in _panRegionsVariable(
          channels[c].pan,
          flatCells,
          rowStart,
          ticksPerRow: song.initialSpeed,
        )) {
          final panG = song.channels.first.profile.panLaw
              .gains(reg.pan.clamp(-1.0, 1.0));
          final lGain = panG.left;
          final rGain = panG.right;
          final end = min(reg.end, acc);
          for (var i = reg.start; i < end; i++) {
            left[i] += mono[i] * lGain;
            right[i] += mono[i] * rGain;
          }
        }
      }
    }

    final chain = _replayInserts(channels[c]);
    if (chain.isEmpty) {
      render(left, right);
    } else {
      final stemL = Float32List(acc);
      final stemR = Float32List(acc);
      render(stemL, stemR);
      _addWetStereo(left, right, stemL, stemR, chain);
    }
  }

  final (gvRows, gvStarts) =
      _flatRowScan(played, song, channels.length, (i) => rowStart[i]);
  _applyGlobalVolumeStereo(left, right, gvRows, gvStarts, song.initialSpeed);
  _applySongGlobalVolume(left, song.globalVolume);
  _applySongGlobalVolume(right, song.globalVolume);
  _applyHardwareFilterStereo(left, right, gvRows, gvStarts);

  final starts = _variableRowStartMs(song, played);
  final timingMap = [
    for (var i = 0; i < n; i++)
      RowTiming(
        starts[i],
        played[i].orderIndex,
        played[i].patternIndex,
        played[i].row,
      ),
  ];
  return (left: left, right: right, timingMap: timingMap);
}

/// Variable-timing pan regions: like [_panRegions] (8xx set + Pxy slide) but the
/// row boundaries come from the per-row sample offsets [rowStart] (the flattened
/// length is `rowStart.last`). [ticksPerRow] scales the Pxy step.
List<({int start, int end, double pan})> _panRegionsVariable(
  double basePan,
  List<TrackerCell> cells,
  List<int> rowStart, {
  int ticksPerRow = kDefaultTicksPerRow,
}) {
  final total = rowStart.last;
  final regions = <({int start, int end, double pan})>[];
  var pan = basePan;
  var regionStart = 0;
  for (var r = 0; r < cells.length && r < rowStart.length - 1; r++) {
    final c = cells[r];
    double? newPan;
    if (c.fxCmd == kFxSetPan) {
      newPan = _panFromParam(c.fxParam);
    } else if (c.fxCmd == kFxPanSlide) {
      final rightAmt = (c.fxParam >> 4) & 0xF;
      final leftAmt = c.fxParam & 0xF;
      final t = ticksPerRow > 1 ? ticksPerRow : 1;
      newPan = (pan + (rightAmt - leftAmt) * t / 128.0).clamp(-1.0, 1.0);
    }
    if (newPan != null && newPan != pan) {
      final s = rowStart[r];
      if (s > regionStart) {
        regions.add((start: regionStart, end: s, pan: pan));
      }
      regionStart = s;
      pan = newPan;
    }
  }
  regions.add((start: regionStart, end: total, pan: pan));
  return regions;
}

// ===========================================================================
// Bounded-memory CHUNKED flow / variable render (flat RAM, carried voice state)
// ===========================================================================
//
// The whole-song flow/variable renders ([_replayFlow], [_replayVariable] and
// their stereo float siblings) allocate a WHOLE-SONG Float64/Float32 mix
// accumulator — for a long command module that is the memory floor (a 20-minute
// command song's Float64 stereo L/R is ~850 MB). The streamers below render the
// played rows in fixed-size ROW-CHUNKS, carrying each channel's persistent voice
// state ([ReplayVoice] + sample read-pointer / envelope cursors) ACROSS chunk
// boundaries, so no whole-song buffer is ever held. Each chunk is quantised to
// PCM16 and handed to [onBlock]; the concatenation is BYTE-IDENTICAL to the
// whole-song render because it is the same per-sample computation with the same
// carried state (mirroring MultiPLAY's per-frame streaming from per-voice state).
//
// SCOPE (see [songCanStreamFlowVariable]): only channels whose contribution is a
// pure sum with NO whole-channel dependency can stream byte-identically —
//   * ADDITIVE voices (peak-free: gain folded into the tick synthesis), and
//   * NATIVE ([SampleInstrument.normalize] == false) sample TICK voices, whose
//     final scale is a constant `channel.gain` (no whole-channel peak).
// A NORMALIZED sample (scale = gain / whole-song peak), an effect-free sample
// (whole-channel `renderChannel`), a multi-sample / NNA voice, or a Gxx/Hxy
// global-volume command (its level persists across chunks) all need whole-song
// information, so a song containing any of them stays on the whole-song path
// (already < 500 MB for the corpus). The stereo/mono routing mirrors
// [renderSongWav] exactly.

/// Bytes-of-audio target per streamed chunk (~1.5 s at 44.1 kHz). Rows are
/// greedily grouped until the chunk's sample span reaches this, so a chunk's
/// buffers stay O(1) in song length. Chunking is byte-neutral (row-aligned).
const int kStreamChunkFrames = 1 << 16;

/// Whether any played cell carries a Gxx (set) or Hxy (slide) GLOBAL-volume
/// command — the one cross-chunk coupling that would make a row-chunked render
/// diverge (the level persists across chunk boundaries). Scanned over the played
/// (flattened) rows so it matches the render's actual timeline.
bool _flatHasGlobalVolume(TrackerSong song, List<PlayedRow> played) {
  for (final pr in played) {
    final cols = song.patterns[pr.patternIndex].cells;
    for (var c = 0; c < cols.length; c++) {
      final cell = cols[c][pr.row];
      if (cell.fxCmd == kFxSetGlobalVolume || cell.fxCmd == kFxGlobalVolSlide) {
        return true;
      }
    }
  }
  return false;
}

/// Whether [channel] (over its flattened [cells]) can be rendered in resumable
/// row-chunks with carried voice state — see the section header. A muted or
/// silent channel is trivially safe (contributes nothing). [stereo] rejects an
/// ADDITIVE channel carrying a pan ENVELOPE (its per-note-run auto-pan is not
/// chunked); a native sample tick voice pans per sample internally, so it stays
/// safe with or without a pan envelope.
bool _channelChunkSafe(
  TrackerChannel channel,
  List<TrackerCell> cells, {
  required bool stereo,
  required bool nativeLongStereo,
  required bool nativeLongMono,
}) {
  if (channel.muted || !cells.any((c) => !c.isEmpty)) return true;
  // Gain without automation is local to each frame. Other racks may carry
  // filter state, delay tails or an automation clock across block boundaries.
  // Keep them on the continuous render used for hardware filters.
  if (_replayInserts(channel).any(
    (fx) => fx.enabled && (fx.type != FxType.gain || fx.automation.isNotEmpty),
  )) {
    return false;
  }
  if (channel.instrument is MultiSampleInstrument) {
    // A native multi-sample (NNA-zone) channel streams ONLY on the bounded
    // per-note-run render, gated to LONG songs whose whole-song NNA voice render
    // ([_renderNativeTickZoneVoices]) would exceed the memory budget:
    //   * STEREO via _renderLongNativeVariableStereo — a long (> 120 s)
    //     flow/variable stereo song, no pan envelope; and
    //   * MONO via _renderLongNativeVariable — a long (> 120 s) flow/variable
    //     mono song with a per-tick effect.
    // SHORT songs of either shape (and any not matching) stay on the whole-song
    // NNA render (already < the ceiling for the corpus) — byte-identical.
    if (stereo) {
      return _isNativeLongStreamChannel(
        channel,
        nativeLongStereo: nativeLongStereo,
      );
    }
    return _isNativeLongMonoStreamChannel(
      channel,
      cells,
      nativeLongMono: nativeLongMono,
    );
  }
  if (_additiveOf(channel.instrument) != null) {
    final penv = channel.panEnvelope;
    if (stereo && penv != null && !penv.isEmpty) return false;
    return true;
  }
  if (channel.instrument is SampleInstrument &&
      !(channel.instrument as SampleInstrument).normalize &&
      _hasPerTickEffect(cells)) {
    return true;
  }
  // A PROCEDURAL voice (FM / subtractive / Karplus / OPL) renders each note run
  // in one piece and peak-normalises the whole channel stem. The row-chunk
  // streamer reproduces that byte-for-byte in bounded memory by rendering each
  // run into a run-length buffer (see the _ProcChannelState section). It streams
  // ONLY in the whole-song render's cheap sub-case — no volume envelope and no
  // per-cell instrument swap — because [_renderChannelInto] otherwise routes
  // through [renderChannelPerNote], whose cap/envelope shaping this path does not
  // mirror; those songs stay on the whole-song render (byte-identical). A pan
  // ENVELOPE (stereo) is likewise left to the whole-song render (matching the
  // additive gate above). sfxr is intentionally excluded (its note duration can
  // exceed the run span and its sequential PRNG couples runs).
  if (_isProceduralStreamInstrument(channel.instrument)) {
    final env = channel.volumeEnvelope;
    if (env != null && !env.isEmpty) return false;
    if (cells.any((c) => c.instrument != 0)) return false;
    if (stereo) {
      final penv = channel.panEnvelope;
      if (penv != null && !penv.isEmpty) return false;
    }
    return true;
  }
  return false;
}

/// Whether [song] renders through the flow OR variable-timing path AND every
/// active channel is chunk-safe — i.e. the row-chunk streamer below produces
/// output byte-identical to the whole-song render. [stereo] selects the pan-aware
/// channel test. A Gxx/Hxy global-volume command is now carried across chunk
/// boundaries (its running level persists in a scalar, applied per-sample exactly
/// as [globalVolumeEnvelope] does), so it no longer forces the whole-song path.
bool songCanStreamFlowVariable(TrackerSong song, {required bool stereo}) {
  if (!(songNeedsWalkRender(song) || songUsesVariableTiming(song))) {
    return false;
  }
  // The Amiga/GUS hardware filter (E0x/S0x) is a whole-song time-varying output
  // filter whose one-pole state persists across order/chunk boundaries. The
  // bounded per-chunk streamer restarts state per chunk, so a filtered song
  // routes onto the WHOLE-SONG float streaming path instead (where the filter is
  // applied in one continuous pass) — byte-identical to the in-memory render.
  if (songUsesHardwareFilter(song)) return false;
  // §4 instrument macros modulate per tick from note-on; the per-chunk streamer
  // restarts voice state per chunk (so a macro's tick counter would reset mid-
  // note). A macro'd song routes onto the whole-song replay path instead — which
  // applies macros on every voice — keeping the feature airtight. Macro-free
  // songs are unaffected (byte-identical streaming as before).
  if (song.usesMacros) return false;
  final played = walkFlow(song);
  if (played.isEmpty) return false;
  final nativeLongStereo = _songUsesNativeLongStereo(song, played);
  final nativeLongMono = _songUsesNativeLongMono(song, played);
  final channels = song.channels;
  for (var c = 0; c < channels.length; c++) {
    final cells = [
      for (final pr in played) song.patterns[pr.patternIndex].cells[c][pr.row],
    ];
    if (!_channelChunkSafe(
      channels[c],
      cells,
      stereo: stereo,
      nativeLongStereo: nativeLongStereo,
      nativeLongMono: nativeLongMono,
    )) {
      return false;
    }
  }
  return true;
}

/// Whether a native multi-sample [channel] qualifies for the bounded per-note-run
/// stereo streamer (mirroring [_renderLongNativeVariableStereo]): its instrument
/// has native voice semantics, every zone is a NATIVE (`normalize == false`)
/// sample, and it carries no pan envelope (a pan envelope routes the whole-song
/// render through the mono long path instead). [nativeLongStereo] is the
/// song-level precondition (long flow / variable-timing stereo song).
bool _isNativeLongStreamChannel(
  TrackerChannel channel, {
  required bool nativeLongStereo,
}) {
  if (!nativeLongStereo) return false;
  final multi = channel.instrument;
  if (multi is! MultiSampleInstrument || !multi.nativeVoiceSemantics) {
    return false;
  }
  if (!multi.zones.values.every((z) => z is SampleInstrument && !z.normalize)) {
    return false;
  }
  final penv = channel.panEnvelope;
  return penv == null || penv.isEmpty;
}

/// Whether [song]'s render routes native multi-sample channels through the
/// bounded per-note-run STEREO stream ([_zoneRunRenderChunkStereo], mirroring the
/// whole-song bounded [_renderLongNativeVariableStereo]) instead of the whole-song
/// NNA voice render ([_renderNativeTickZoneVoices]): a STEREO (panned /
/// stereoOutput) flow OR variable-timing song longer than
/// [_nativeTickFullBufferLimit]. Below that length native multi channels use the
/// full NNA voice render (already < the ceiling for the corpus) — byte-identical;
/// only LONG songs — whose whole-song NNA render would retain a whole-song L/R
/// mix plus per-voice buffers — take the bounded stream. Both timings qualify (the
/// VARIABLE whole-song render already switched to [_renderLongNativeVariableStereo]
/// above the budget; the FLOW / uniform whole-song render did NOT, which is the
/// last unbounded shape this gate closes). Per-channel `noPenv` matching is left to
/// [_isNativeLongStreamChannel].
bool _songUsesNativeLongStereo(TrackerSong song, List<PlayedRow> played) {
  if (!(song.usesPan || song.stereoOutput)) return false;
  return _FlowVarLayout(song, played).totalSamples > _nativeTickFullBufferLimit;
}

/// Whether [song]'s MONO render should route native multi-sample channels through
/// the bounded per-note-run MONO stream ([_zoneRunRenderChunkMono], mirroring the
/// whole-song bounded [_renderLongNativeVariable]) instead of the whole-song NNA
/// voice render ([_renderNativeTickZoneVoices]): a MONO (unpanned) flow / variable
/// song longer than [_nativeTickFullBufferLimit] that carries a native
/// multi-sample channel. Below that length the whole-song NNA render fits the
/// budget and is kept (byte-identical); only LONG songs — whose whole-song render
/// would retain whole-song voice buffers per NNA voice — take the bounded stream.
/// The whole corpus renders STEREO, so this MONO gate never reclassifies it.
bool _songUsesNativeLongMono(TrackerSong song, List<PlayedRow> played) {
  if (song.usesPan || song.stereoOutput) return false;
  if (_FlowVarLayout(song, played).totalSamples <= _nativeTickFullBufferLimit) {
    return false;
  }
  for (final ch in song.channels) {
    final multi = ch.instrument;
    if (multi is MultiSampleInstrument &&
        multi.nativeVoiceSemantics &&
        multi.zones.values
            .every((z) => z is SampleInstrument && !z.normalize)) {
      return true;
    }
  }
  return false;
}

/// Whether a native multi-sample [channel] qualifies for the bounded per-note-run
/// MONO streamer (mirroring [_renderLongNativeVariable]): its instrument has
/// native voice semantics, every zone is a NATIVE (`normalize == false`) sample,
/// and its flattened [cells] carry a per-tick effect — the gate that routes the
/// whole-song render through the NNA voice path ([_renderNativeTickZoneVoices])
/// this bounded render replaces. [nativeLongMono] is the song-level precondition
/// (a LONG flow/variable MONO song, above the whole-song NNA memory budget).
bool _isNativeLongMonoStreamChannel(
  TrackerChannel channel,
  List<TrackerCell> cells, {
  required bool nativeLongMono,
}) {
  if (!nativeLongMono) return false;
  final multi = channel.instrument;
  if (multi is! MultiSampleInstrument || !multi.nativeVoiceSemantics) {
    return false;
  }
  if (!multi.zones.values.every((z) => z is SampleInstrument && !z.normalize)) {
    return false;
  }
  return _hasPerTickEffect(cells);
}

/// The per-row absolute sample boundaries ([rowStart], length `rows + 1`) and
/// per-row tick counts ([ticks], length `rows`) of [song]'s played sequence —
/// laid out EXACTLY as the whole-song render it mirrors: the accumulated per-row
/// durations for a variable-timing song ([_replayVariable]), else the uniform
/// flat timing for a flow / variable-length song ([_replayFlow]). [variable]
/// records which layout was used (it also selects the Float32 vs Float64 mix).
class _FlowVarLayout {
  _FlowVarLayout(TrackerSong song, this.played)
      : rowStart = List<int>.filled(played.length + 1, 0),
        ticks = List<int>.filled(played.length, kDefaultTicksPerRow),
        variable = songUsesVariableTiming(song) {
    final n = played.length;
    if (variable) {
      // Exact sample boundaries — see [rowOnsets]; deriving them from the
      // rounded per-row millisecond value compounded the error.
      final onsets = rowOnsets(played, song.timing.tempoBpm, kSampleRate);
      for (var i = 0; i <= n; i++) {
        rowStart[i] = onsets[i];
      }
      for (var i = 0; i < n; i++) {
        ticks[i] = played[i].ticksPerRow;
      }
      flatTiming = null;
    } else {
      final base = effectiveTiming(song);
      final flat = base.copyWith(rows: n == 0 ? 1 : n);
      flatTiming = flat;
      final flowTicks = songInitialSpeed(
        song,
        fallback:
            song.initialSpeed > 0 ? song.initialSpeed : kDefaultTicksPerRow,
      );
      for (var i = 0; i < n; i++) {
        rowStart[i] = flat.stepStartSample(i);
        ticks[i] = flowTicks;
      }
      rowStart[n] = flat.totalSamples;
    }
  }

  final List<PlayedRow> played;
  final List<int> rowStart;
  final List<int> ticks;
  final bool variable;

  /// The uniform FLOW timing (null for the variable layout). `rowStart[n]` above
  /// is capped to `flatTiming.totalSamples` (integer-truncated), which can differ
  /// by a sample from `flatTiming.stepStartSample(n)` (rounded) when `n` is odd.
  /// The whole-song per-note render bases a run's VOICE sample count on
  /// `stepStartSample`, so the procedural per-run render reads its exact run
  /// boundaries from here — not the capped `rowStart` — to stay bit-identical.
  late final TrackerTiming? flatTiming;

  int get totalSamples => rowStart.isEmpty ? 0 : rowStart.last;
}

/// Persistent additive-voice state carried across chunk boundaries.
class _AddChunkState {
  _AddChunkState({ReplayProfile profile = ReplayProfile.native})
      : voice = ReplayVoice(profile: profile);
  final ReplayVoice voice;
  ({
    List<double> harmonics,
    double attackSec,
    double decay,
    double harmNorm
  })? tp;
}

/// Persistent sample-voice state carried across chunk boundaries (the read
/// pointer + envelope cursors that make a note ring past a chunk edge).
class _SampChunkState {
  _SampChunkState(this.cur, {ReplayProfile profile = ReplayProfile.native})
      : voice = ReplayVoice(profile: profile);
  final ReplayVoice voice;
  TrackerInstrument? cur;
  double readPos = 0.0;
  int noteStartSample = 0;
  int releaseStartSample = 0;
  double rowPan = 0.0;
}

/// Renders additive rows `[rowFrom, rowTo)` into [dest] (chunk-local, base
/// absolute sample [sampleBase]) with the carried [st]. A LINE-FOR-LINE mirror
/// of the additive branch of [_renderChannelIntoVariable] (which is itself
/// byte-identical to [_renderChannelInto] under matched boundaries), restricted
/// to a row window with state carried in/out — so the concatenation matches the
/// whole-song render. [dest] may be Float32List or Float64List; the caller's
/// choice reproduces the whole-song accumulator's precision.
void _additiveRenderRows(
  List<double> dest,
  int sampleBase,
  _AddChunkState st,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticks,
  List<TrackerInstrument>? pool,
  int rowFrom,
  int rowTo,
) {
  final inst = _additiveOf(channel.instrument);
  if (inst == null) return;
  st.tp ??= _timbreParamsOf(inst);
  var tp = st.tp!;
  final gain = channel.gain;
  final voice = st.voice;
  final rows = cells.length;
  for (var r = rowFrom; r < rowTo; r++) {
    final cellInst = cells[r].instrument;
    if (cellInst > 0 && pool != null && cellInst - 1 < pool.length) {
      final pi = _additiveOf(pool[cellInst - 1]);
      if (pi != null) tp = _timbreParamsOf(pi);
    }
    voice.armRow(cells[r]);
    if (voice.retriggeredThisRow) {
      voice.oscPhase = 0;
      voice.noteStartSample = rowStart[r];
      voice.noteSeconds = _runSecondsVariable(cells, r, rows, rowStart);
    }
    if (!voice.active && !voice.hasPendingNote) continue;

    final rowS = rowStart[r];
    final rowE = rowStart[r + 1];
    final tpr = ticks[r] < 1 ? 1 : ticks[r];
    for (var k = 0; k < tpr; k++) {
      final ts = rowS + ((rowE - rowS) * k) ~/ tpr;
      final te = rowS + ((rowE - rowS) * (k + 1)) ~/ tpr;
      final state = voice.tick(k, tpr);
      if (state.retrigger) {
        voice.oscPhase = 0;
        voice.noteStartSample = ts;
        voice.noteSeconds = _runSecondsVariable(cells, r, rows, rowStart);
      }
      if (!voice.active) continue;
      final freq = _freqOfMidi(state.pitch);
      final volScale = (state.volume / kMaxVolume) * voice.noteVolume * gain;
      final phaseInc = 2 * pi * freq / kSampleRate;
      for (var i = ts; i < te; i++) {
        final t = (i - voice.noteStartSample) / kSampleRate;
        if (t < 0) continue;
        final attack = t < tp.attackSec ? t / tp.attackSec : 1.0;
        final env = attack * exp(-tp.decay * t / voice.noteSeconds);
        var sample = 0.0;
        for (var h = 0; h < tp.harmonics.length; h++) {
          sample += tp.harmonics[h] * sin(voice.oscPhase * (h + 1));
        }
        final el = channel.volumeEnvelope?.levelAt(t * 1000) ?? 1.0;
        dest[i - sampleBase] += (sample / tp.harmNorm) * env * volScale * el;
        voice.oscPhase += phaseInc;
      }
    }
  }
  st.tp = tp;
}

/// Renders native sample rows `[rowFrom, rowTo)` MONO into [dest] (chunk-local,
/// the per-channel stem — WITHOUT gain), carrying [st]. A mirror of the buffered
/// branch of [_renderSampleChannelIntoVariable] restricted to a row window. The
/// caller scales the stem by `channel.gain` once and adds it to the mix (native
/// `scale == gain`), so the arithmetic matches the whole-song `(Σ terms) * gain`
/// exactly (folding gain per-sample would not be bit-identical).
void _sampleRenderRowsMono(
  List<double> dest,
  int sampleBase,
  _SampChunkState st,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticks,
  List<TrackerInstrument>? pool,
  int rowFrom,
  int rowTo,
) {
  final tickSamplesLocal = _tickSamplesFrom(rowStart, ticks);
  final env = channel.volumeEnvelope;
  final hasEnv = env != null && !env.isEmpty;
  const declickSec = 0.003;
  final voice = st.voice;
  for (var r = rowFrom; r < rowTo; r++) {
    final cellInst = cells[r].instrument;
    if (cellInst > 0 &&
        pool != null &&
        cellInst - 1 < pool.length &&
        pool[cellInst - 1] is SampleInstrument) {
      st.cur = pool[cellInst - 1];
    }
    voice.armRow(cells[r]);
    if (voice.releasedThisRow) st.releaseStartSample = rowStart[r];
    if (voice.retriggeredThisRow) {
      final c = cells[r];
      final scur = st.cur;
      final os = scur is SampleInstrument ? scur.offsetScale : 1.0;
      if (scur is SampleInstrument) {
        voice.armFilterOnTrigger(
          scur.filterCutoff,
          scur.filterResonance,
          scur.nativeFilterEnvelope,
        );
      }
      st.readPos = voice.sampleReadStart(c, os);
      st.noteStartSample = rowStart[r];
    }
    final cur = st.cur;
    if ((!voice.active && !voice.released && !voice.hasPendingNote) ||
        cur is! SampleInstrument ||
        cur.sample.isEmpty) {
      continue;
    }

    final baseMidi = cur.baseMidi;
    final s = cur.sample;
    final loops = cur.loops;
    final pingPong = cur.pingPong;
    final loopStart = cur.loopStart;
    final loopLen = cur.loopLength;
    final useSustainLoop = cur.sustainLoops;
    final playbackLoopStart = useSustainLoop ? cur.sustainLoopStart : loopStart;
    final playbackLoopLength = useSustainLoop ? cur.sustainLoopLength : loopLen;
    final playbackPingPong = useSustainLoop ? cur.sustainPingPong : pingPong;
    final playbackLoops = useSustainLoop || loops;
    final rowS = rowStart[r];
    final rowE = rowStart[r + 1];
    final tpr = ticks[r] < 1 ? 1 : ticks[r];
    for (var k = 0; k < tpr; k++) {
      final ts = rowS + ((rowE - rowS) * k) ~/ tpr;
      final te = rowS + ((rowE - rowS) * (k + 1)) ~/ tpr;
      final state = voice.tick(k, tpr);
      if (state.retrigger) {
        st.readPos = 0.0;
        st.noteStartSample = ts;
      }
      if (!voice.active && !voice.released) continue;
      final vol = (state.volume / kMaxVolume) * voice.noteVolume * cur.volume;
      for (var i = ts; i < te; i++) {
        final activeLoopStart = voice.released ? loopStart : playbackLoopStart;
        final activeLoopLength = voice.released ? loopLen : playbackLoopLength;
        final activePingPong = voice.released ? pingPong : playbackPingPong;
        final activeLoops = voice.released ? loops : playbackLoops;
        final activeLoopEnd = activeLoopStart + activeLoopLength;
        if (activeLoops &&
            !activePingPong &&
            activeLoopLength > 0 &&
            st.readPos >= activeLoopEnd) {
          st.readPos = activeLoopStart +
              ((st.readPos - activeLoopStart) % activeLoopLength);
        }
        final sampleVal = _readLoopedSample(
          s,
          st.readPos,
          activeLoops,
          activePingPong,
          activeLoopStart,
          activeLoopLength,
        );
        if (sampleVal == null) break;
        final t = (i - st.noteStartSample) / kSampleRate;
        final attack = t < declickSec ? t / declickSec : 1.0;
        final nativeEnv = voice.volEnvEnabled ? cur.nativeVolumeEnvelope : null;
        final el = nativeEnv?.levelAt(t * 1000, released: voice.released) ??
            (hasEnv ? env.levelAt(t * 1000) : 1.0);
        final relSamples = max(0, i - st.releaseStartSample);
        final release = _releaseGain(
          released: voice.released,
          relSamples: relSamples,
          nativeFadeout: cur.nativeFadeout,
          hasVolumeEnvelope: cur.nativeVolumeEnvelope != null,
          profile: channel.profile,
          tickSamples: tickSamplesLocal,
        );
        // Accumulate the un-gained stem; the caller applies gain once. Anti-click
        // (mirror of the buffered [_renderSampleChannelInto]): residue tail on a
        // hard cut, soft-start fade-in on a trigger — voice state carries the
        // ramp/residue across chunk boundaries.
        voice.updateFilterEnv(t * 1000);
        if (voice.noteCut) {
          dest[i - sampleBase] += voice.residueStep();
        } else {
          final sg = voice.softStartGain();
          final out =
              voice.filterOut(sampleVal) * vol * attack * el * release * sg;
          dest[i - sampleBase] += voice.keepResidue(out);
        }
        final pitch = voice.pitchEnvEnabled
            ? (cur.nativePitchEnvelope?.semitonesAt(
                  t * 1000,
                  released: voice.released,
                ) ??
                0.0)
            : 0.0;
        st.readPos += pow(2.0, (state.pitch - baseMidi + pitch) / 12.0);
      }
    }
  }
}

/// Renders native sample rows `[rowFrom, rowTo)` STEREO into [destL]/[destR]
/// (chunk-local, the per-channel L/R stems — WITHOUT gain), carrying [st]. A
/// mirror of [_renderSampleChannelStereoTicks] restricted to a row window; the
/// caller scales the stems by `channel.gain` once and adds them to the mix
/// (native `scale == gain`), matching the whole-song per-channel-scale-then-`+=`.
void _sampleRenderRowsStereo(
  List<double> destL,
  List<double> destR,
  int sampleBase,
  _SampChunkState st,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticks,
  List<TrackerInstrument>? pool,
  int rowFrom,
  int rowTo,
) {
  final tickSamplesLocal = _tickSamplesFrom(rowStart, ticks);
  final env = channel.volumeEnvelope;
  final hasEnv = env != null && !env.isEmpty;
  const declickSec = 0.003;
  final voice = st.voice;
  for (var r = rowFrom; r < rowTo; r++) {
    final cell = cells[r];
    final cellInst = cell.instrument;
    if (cellInst > 0 &&
        pool != null &&
        cellInst - 1 < pool.length &&
        pool[cellInst - 1] is SampleInstrument) {
      st.cur = pool[cellInst - 1];
    }
    if (cell.fxCmd == kFxSetPan) {
      st.rowPan = _panFromParam(cell.fxParam);
    } else if (cell.fxCmd == kFxPanSlide) {
      final rightAmount = (cell.fxParam >> 4) & 0xF;
      final leftAmount = cell.fxParam & 0xF;
      st.rowPan = (st.rowPan + (rightAmount - leftAmount) * ticks[r] / 128.0)
          .clamp(-1.0, 1.0);
    }
    voice.armRow(cell);
    if (voice.releasedThisRow) st.releaseStartSample = rowStart[r];
    if (voice.retriggeredThisRow) {
      final scur = st.cur;
      final os = scur is SampleInstrument ? scur.offsetScale : 1.0;
      if (scur is SampleInstrument) {
        voice.armFilterOnTrigger(
          scur.filterCutoff,
          scur.filterResonance,
          scur.nativeFilterEnvelope,
        );
      }
      st.readPos = voice.sampleReadStart(cell, os);
      st.noteStartSample = rowStart[r];
    }
    final cur = st.cur;
    if ((!voice.active && !voice.released && !voice.hasPendingNote) ||
        cur is! SampleInstrument ||
        cur.sample.isEmpty) {
      continue;
    }

    final baseMidi = cur.baseMidi;
    final sample = cur.sample;
    final sampleRight = cur.sampleRight;
    final loops = cur.loops;
    final pingPong = cur.pingPong;
    final loopStart = cur.loopStart;
    final loopLen = cur.loopLength;
    final useSustainLoop = cur.sustainLoops;
    final playbackLoopStart = useSustainLoop ? cur.sustainLoopStart : loopStart;
    final playbackLoopLength = useSustainLoop ? cur.sustainLoopLength : loopLen;
    final playbackPingPong = useSustainLoop ? cur.sustainPingPong : pingPong;
    final playbackLoops = useSustainLoop || loops;
    final rowS = rowStart[r];
    final rowE = rowStart[r + 1];
    final tpr = ticks[r] < 1 ? 1 : ticks[r];
    for (var k = 0; k < tpr; k++) {
      final ts = rowS + ((rowE - rowS) * k) ~/ tpr;
      final te = rowS + ((rowE - rowS) * (k + 1)) ~/ tpr;
      final state = voice.tick(k, tpr);
      if (state.retrigger) {
        st.readPos = 0.0;
        st.noteStartSample = ts;
      }
      if (!voice.active && !voice.released) continue;
      final vol = (state.volume / kMaxVolume) * voice.noteVolume * cur.volume;
      for (var i = ts; i < te; i++) {
        final activeLoopStart = voice.released ? loopStart : playbackLoopStart;
        final activeLoopLength = voice.released ? loopLen : playbackLoopLength;
        final activePingPong = voice.released ? pingPong : playbackPingPong;
        final activeLoops = voice.released ? loops : playbackLoops;
        final activeLoopEnd = activeLoopStart + activeLoopLength;
        if (activeLoops &&
            !activePingPong &&
            activeLoopLength > 0 &&
            st.readPos >= activeLoopEnd) {
          st.readPos = activeLoopStart +
              ((st.readPos - activeLoopStart) % activeLoopLength);
        }
        final value = _readLoopedSample(
          sample,
          st.readPos,
          activeLoops,
          activePingPong,
          activeLoopStart,
          activeLoopLength,
        );
        if (value == null) break;
        final rightValue = sampleRight == null
            ? value
            : _readLoopedSample(
                  sampleRight,
                  st.readPos,
                  activeLoops,
                  activePingPong,
                  activeLoopStart,
                  activeLoopLength,
                ) ??
                0.0;
        // Per-voice resonant low-pass (carried across chunk boundaries via the
        // voice's biquad state). A no-op pass-through when unfiltered;
        // updateFilterEnv is a no-op without a filter envelope.
        voice.updateFilterEnv((i - st.noteStartSample) / kSampleRate * 1000);
        final fValue = voice.filterOut(value);
        final fRight =
            sampleRight == null ? fValue : voice.filterOutRight(rightValue);
        final t = (i - st.noteStartSample) / kSampleRate;
        final attack = t < declickSec ? t / declickSec : 1.0;
        final nativeEnv = voice.volEnvEnabled ? cur.nativeVolumeEnvelope : null;
        final level = nativeEnv?.levelAt(t * 1000, released: voice.released) ??
            (hasEnv ? env.levelAt(t * 1000) : 1.0);
        final pan = (st.rowPan +
                state.pan +
                (channel.panEnvelope?.panAt(t * 1000) ?? 0.0) +
                (voice.panEnvEnabled
                    ? (cur.nativePanEnvelope?.panAt(t * 1000) ?? 0.0)
                    : 0.0))
            .clamp(-1.0, 1.0);
        final relSamples = max(0, i - st.releaseStartSample);
        final release = _releaseGain(
          released: voice.released,
          relSamples: relSamples,
          nativeFadeout: cur.nativeFadeout,
          hasVolumeEnvelope: cur.nativeVolumeEnvelope != null,
          profile: channel.profile,
          tickSamples: tickSamplesLocal,
        );
        final amount = vol * attack * level * release;
        final di = i - sampleBase;
        // Anti-click — byte-for-byte mirror of the buffered
        // [_renderSampleChannelStereoTicks] emit (residue tail on a hard cut,
        // soft-start fade-in on a trigger); voice state carries across chunks.
        final double outL, outR;
        if (voice.noteCut) {
          voice.residueStepStereo();
          outL = voice.resOutL;
          outR = voice.resOutR;
        } else {
          final sg = voice.softStartGain();
          final double cl, cr;
          if (sampleRight != null) {
            final leftGain = pan > 0 ? 1.0 - pan : 1.0;
            final rightGain = pan < 0 ? 1.0 + pan : 1.0;
            cl = fValue * amount * leftGain * sg;
            cr = fRight * amount * rightGain * sg;
          } else {
            final panG = channel.profile.panLaw.gains(pan.toDouble());
            cl = fValue * amount * panG.left * sg;
            cr = fValue * amount * panG.right * sg;
          }
          voice.keepResidueStereo(cl, cr);
          outL = cl;
          outR = cr;
        }
        destL[di] += outL;
        destR[di] += outR;
        final pitch = voice.pitchEnvEnabled
            ? (cur.nativePitchEnvelope?.semitonesAt(
                  t * 1000,
                  released: voice.released,
                ) ??
                0.0)
            : 0.0;
        st.readPos += pow(2.0, (state.pitch - baseMidi + pitch) / 12.0);
      }
    }
  }
}

/// One note run of a native multi-sample (NNA-zone) channel — a single note
/// confined to its own row span `[startStep, startStep+steps)` and hard-cut at
/// its end, exactly as [_renderLongNativeVariableStereo] renders it. The resumable
/// tick-voice state (read pointer + envelope cursors) is carried across chunk
/// boundaries so a run that straddles a chunk edge stays continuous.
class _ZoneRun {
  _ZoneRun(
    this.startStep,
    this.steps,
    this.sustainSteps,
    this.zone, {
    ReplayProfile profile = ReplayProfile.native,
  }) : voice = ReplayVoice(profile: profile);
  final int startStep;
  final int steps;
  final int sustainSteps;
  final SampleInstrument zone;
  final ReplayVoice voice;
  double readPos = 0.0;
  int noteStartSample = 0;
  int releaseStartSample = 0;
}

/// A native multi-sample channel's chunk-render plan: its note runs (resolved
/// once) and the constant-power pan gains per region (precomputed once, the same
/// `cos/panG.right` [_renderLongNativeVariableStereo] uses).
class _ZoneChannelState {
  _ZoneChannelState(this.runs, this.regGain);
  final List<_ZoneRun> runs;
  final List<({int start, int end, double l, double r})> regGain;
}

// ===========================================================================
// Bounded-memory PROCEDURAL-voice streaming (per-note-run run-length buffers)
// ===========================================================================
//
// A procedural voice (FM / subtractive / Karplus / OPL) is not additive, not a
// sample, and not a native multi-sample voice, so its whole-song render
// ([_renderChannelInto] / [_renderNonAdditiveVariable]) synthesizes each note
// RUN in one piece and peak-normalises the WHOLE channel stem
// (`scale = gain / peak`). The row-chunk streamer keeps that byte-for-byte while
// bounding memory by:
//   (1) a PEAK pre-pass that renders each run into a bounded run-length buffer,
//       tracks the max |sample|, and discards it (one run buffer at a time), then
//   (2) a CHUNK render that renders each run lazily into a run-length buffer,
//       reads the chunk's window from it (caching across the chunks the run
//       spans, freeing it when the run ends), scaled by the pre-computed
//       `gain / peak`.
// Memory is the few concurrent run buffers (bounded by run length), never a
// whole-song stem. Because the whole-song stem is a NON-OVERLAPPING tiling of
// per-run windows (each voice returns exactly its run's sample count — FM /
// subtractive / Karplus fill it, OPL zero-pads its tail; none overflow), a
// chunk sample is written by exactly one run, so the per-run render agrees with
// the whole-song stem bit-for-bit.
//
// DEGENERATE CASE: a single run that rings for (nearly) the whole song has a run
// buffer ≈ whole-song — that one shape stays large. Every realistic song
// (bounded note runs, however many) is bounded.

/// A procedural instrument the streamer renders per note run. sfxr is excluded
/// (its ms-derived note length can exceed the run span → whole-song overflow,
/// and its sequential PRNG couples runs); an sfxr channel stays on the
/// whole-song render.
bool _isProceduralStreamInstrument(TrackerInstrument inst) =>
    inst is FmInstrument ||
    inst is SubtractiveInstrument ||
    inst is KarplusInstrument ||
    inst is OplInstrument;

/// One procedural note run — its row span, sustain split, EXACT absolute sample
/// bounds (from the layout), and trigger cell. [buf] caches the rendered
/// run-length buffer (raw, PRE `gain / peak`) across the chunks the run spans;
/// it is freed once the run ends.
class _ProcRun {
  _ProcRun(
    this.startStep,
    this.steps,
    this.sustainSteps,
    this.startSample,
    this.endSample,
    this.trigger,
  );
  final int startStep;
  final int steps;
  final int sustainSteps;
  final int startSample;
  final int endSample;
  final TrackerCell trigger;
  Float64List? buf;
}

/// A procedural channel's chunk-render plan: its note runs (midi runs only, in
/// order), the whole-channel `gain / peak` scale (0 ⇒ silent), and the render
/// mode ([variable] ⇒ the run-local-tempo per-run render mirroring
/// [_renderNonAdditiveVariable]; else the FLOW render over the exact flat layout
/// boundaries). [layout] supplies the exact per-row sample bounds.
class _ProcChannelState {
  _ProcChannelState(
    this.runs,
    this.scale,
    this.variable,
    this.layout,
    this.channel,
    this.cells,
  );
  final List<_ProcRun> runs;
  final double scale;
  final bool variable;
  final _FlowVarLayout layout;
  final TrackerChannel channel;
  final List<TrackerCell> cells;
}

/// The midi note runs of a procedural [cells], each tagged with its EXACT
/// absolute sample bounds from [layout] — the same `noteRuns` walk the
/// whole-song render performs (silent / null runs contribute nothing and are
/// dropped, as there).
List<_ProcRun> _planProcRuns(List<TrackerCell> cells, _FlowVarLayout layout) {
  final runs = <_ProcRun>[];
  var startStep = 0;
  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final sustainSteps = run.$2;
    final steps = run.$2 + run.$3;
    if (midi != null) {
      final s = layout.rowStart[startStep];
      final e = layout.rowStart[startStep + steps];
      if (e > s) {
        runs.add(
          _ProcRun(startStep, steps, sustainSteps, s, e, cells[startStep]),
        );
      }
    }
    startStep += steps;
  }
  return runs;
}

/// Renders one procedural note [run] into a run-length Float64 buffer
/// (`run.endSample - run.startSample`), RAW (pre `gain / peak`) — byte-identical
/// to the whole-song stem's window for that run.
///
///  * VARIABLE: a LINE-FOR-LINE mirror of [_renderNonAdditiveVariable]'s per-run
///    render — a one-run tempo sized to the run's ms, a `[trigger, noteCut@sustain]`
///    cell list, `instrument.renderChannel` over it. (Karplus seeds off row 0 and
///    OPL's sustain rounds through the run-local tempo, exactly as the whole-song
///    variable render does.)
///  * FLOW: `channel.instrument.renderChannel(runCells, runTiming)` where
///    `runTiming` carries the EXACT flat-layout sample boundaries
///    ([TrackerTiming.rowStartOverride]) so FM / subtractive / OPL render over the
///    identical sample count the whole-song flat timing produced (a run-local
///    UNIFORM tempo would round differently). Karplus' whole-channel PRNG seed is
///    `baseSeed + absoluteRow`, so a seed-shifted instrument reproduces it from
///    the run-local row 0.
Float64List _renderProcRun(_ProcChannelState state, _ProcRun run) {
  final channel = state.channel;
  final inst = channel.instrument;
  final runLen = run.endSample - run.startSample;
  final layout = state.layout;
  if (state.variable) {
    final runMs = (runLen * 1000 / kSampleRate).round();
    final tempo =
        (runMs <= 0 ? 240 : (60000 / runMs).round()).clamp(1, 1 << 20);
    final noteTiming = TrackerTiming(
      tempoBpm: tempo,
      rows: run.steps,
      stepsPerBeat: run.steps,
    );
    final one = List<TrackerCell>.filled(run.steps, TrackerCell.empty)
      ..[0] = run.trigger;
    if (run.sustainSteps < run.steps) {
      one[run.sustainSteps] = TrackerCell.noteCut;
    }
    return _copyRun(inst.renderChannel(one, noteTiming), runLen);
  }
  final runCells =
      state.cells.sublist(run.startStep, run.startStep + run.steps);
  // Base the run's boundaries on the flat timing's `stepStartSample` (exactly
  // what the whole-song per-note render uses for a voice's sample count) rather
  // than the layout's `rowStart`, whose LAST entry is capped to the truncated
  // `totalSamples` — a 1-sample difference that would re-normalise a
  // length-dependent voice (fmVoice / subtractiveVoice) across the whole run.
  final flat = layout.flatTiming!;
  final runBase = flat.stepStartSample(run.startStep);
  final rowStartOverride = <int>[
    for (var j = 0; j <= run.steps; j++)
      flat.stepStartSample(run.startStep + j) - runBase,
  ];
  final runTiming = TrackerTiming(
    rows: run.steps,
    rowStartOverride: rowStartOverride,
  );
  // Karplus' per-run PRNG seed is `baseSeed + absoluteRowIndex`; render from the
  // run-local row 0 with a seed-shifted copy so it reproduces exactly.
  final renderInst = inst is KarplusInstrument
      ? KarplusInstrument(
          inst.id,
          damping: inst.damping,
          blend: inst.blend,
          seed: inst.seed + run.startStep,
        )
      : inst;
  return _copyRun(renderInst.renderChannel(runCells, runTiming), runLen);
}

/// A run buffer of exactly [runLen] samples: [buf] as-is when already that
/// length, else zero-padded / truncated to it (the whole-song render leaves the
/// window's tail zero when a voice returns fewer than the run's samples).
Float64List _copyRun(Float64List buf, int runLen) {
  if (buf.length == runLen) return buf;
  final out = Float64List(runLen);
  final lim = min(runLen, buf.length);
  for (var i = 0; i < lim; i++) {
    out[i] = buf[i];
  }
  return out;
}

/// The whole-channel `gain / peak` scale for a procedural channel: a bounded
/// PEAK pre-pass that renders each run once (one run buffer at a time, discarded)
/// and tracks the max |sample|, mirroring the whole-song stem peak. 0 ⇒ silent.
double _procChannelScale(
  List<_ProcRun> runs,
  bool variable,
  _FlowVarLayout layout,
  TrackerChannel channel,
  List<TrackerCell> cells,
) {
  final peakState =
      _ProcChannelState(runs, 1.0, variable, layout, channel, cells);
  var peak = 0.0;
  for (final run in runs) {
    final buf = _renderProcRun(peakState, run);
    for (final v in buf) {
      final a = v.abs();
      if (a > peak) peak = a;
    }
  }
  return peak == 0 ? 0.0 : channel.gain / peak;
}

/// Adds a procedural channel's note runs for the sample window
/// `[chunkStartSample, chunkEndSample)` into the chunk-local mono [dest] (base
/// absolute sample [sampleBase]), each sample scaled by the pre-computed
/// `state.scale`. A run's buffer is rendered lazily on the first chunk it touches
/// and cached in [_ProcRun.buf] until the run ends (then freed), so a run that
/// straddles chunk boundaries stays continuous and memory stays bounded. Runs are
/// visited in order and each rendered exactly once. When [dest] is a Float32List
/// (the variable stereo mono stem) the per-sample write truncates to Float32 —
/// matching the whole-song variable render's Float32 mono accumulator.
void _procRunRenderChunkMono(
  List<double> dest,
  int sampleBase,
  _ProcChannelState state,
  int chunkStartSample,
  int chunkEndSample,
) {
  final scale = state.scale;
  if (scale == 0.0) return;
  for (final run in state.runs) {
    if (run.endSample <= chunkStartSample) {
      run.buf =
          null; // fully behind this chunk — release (read in prior chunks)
      continue;
    }
    if (run.startSample >= chunkEndSample) break; // ahead of this chunk
    run.buf ??= _renderProcRun(state, run);
    final buf = run.buf!;
    final s = max(run.startSample, chunkStartSample);
    final e = min(run.endSample, chunkEndSample);
    for (var i = s; i < e; i++) {
      final k = i - run.startSample;
      if (k < buf.length) dest[i - sampleBase] += buf[k] * scale;
    }
    // The run ends inside this chunk — release its buffer.
    if (run.endSample <= chunkEndSample) {
      run.buf = null;
    }
  }
}

/// One channel's chunk-render disposition, resolved once per render.
class _ChunkChannel {
  _ChunkChannel(
    this.index,
    this.channel,
    this.cells,
    this.additive,
    this.state, {
    this.zone,
    this.proc,
  });
  final int index;
  final TrackerChannel channel;
  final List<TrackerCell> cells;
  late final inserts = _replayInserts(channel);
  final bool additive; // false ⇒ native sample tick voice (unless [zone] set)
  final Object state; // _AddChunkState or _SampChunkState
  // Non-null ⇒ native multi-sample (NNA-zone) channel: render via [zone].runs.
  final _ZoneChannelState? zone;
  // Non-null ⇒ procedural channel: render via [proc] per-note-run buffers.
  final _ProcChannelState? proc;
  List<({int start, int end, double pan})>? panRegions; // stereo only
}

/// Builds the per-channel chunk-render plan for [song]'s played rows, skipping
/// muted/silent channels (they contribute nothing — byte-identical to the
/// whole-song path which renders them to zero). [stereo] arms the pan regions.
List<_ChunkChannel> _planChunkChannels(
  TrackerSong song,
  _FlowVarLayout layout, {
  required bool stereo,
}) {
  final out = <_ChunkChannel>[];
  final channels = song.channels;
  for (var c = 0; c < channels.length; c++) {
    final ch = channels[c];
    final cells = [
      for (final pr in layout.played)
        song.patterns[pr.patternIndex].cells[c][pr.row],
    ];
    if (ch.muted || !cells.any((x) => !x.isEmpty)) continue;
    // Native multi-sample (NNA-zone) channel — bounded per-note-run path
    // (mirrors _renderLongNativeVariableStereo for STEREO / _renderLongNative-
    // Variable for MONO). Gated by _isNativeLongStreamChannel (stereo) /
    // _isNativeLongMonoStreamChannel (mono) in songCanStreamFlowVariable, so it
    // reaches here only for a LONG song of the matching shape. [regGain] is the
    // per-region constant-power pan gain used by the STEREO render; the MONO
    // render ([_zoneRunRenderChunkMono]) ignores it.
    if (ch.instrument is MultiSampleInstrument) {
      final runs = _planZoneRuns(ch, cells);
      final regions = _panRegionsVariable(
        ch.pan,
        cells,
        layout.rowStart,
        ticksPerRow: song.initialSpeed,
      );
      final regGain = [
        for (final reg in regions)
          (
            start: reg.start,
            end: reg.end,
            l: cos((reg.pan.clamp(-1.0, 1.0) + 1) / 2 * (pi / 2)),
            r: sin((reg.pan.clamp(-1.0, 1.0) + 1) / 2 * (pi / 2)),
          ),
      ];
      final zoneCc = _ChunkChannel(
        c,
        ch,
        cells,
        false,
        _SampChunkState(ch.instrument, profile: ch.profile),
        zone: _ZoneChannelState(runs, regGain),
      );
      out.add(zoneCc);
      continue;
    }
    // Procedural (FM / subtractive / Karplus / OPL) channel — bounded per-note-run
    // path. Gated chunk-safe by [_channelChunkSafe] (no volume envelope, no
    // per-cell instrument swap), so it reaches here only in the whole-song
    // render's peak-normalised sub-case. The `gain / peak` scale is pre-computed
    // by a bounded peak pass; STEREO reuses the additive pan-region path (the
    // whole-song render pans the mono `gain/peak` stem the same way).
    if (_isProceduralStreamInstrument(ch.instrument)) {
      final runs = _planProcRuns(cells, layout);
      final scale = _procChannelScale(runs, layout.variable, layout, ch, cells);
      final procCc = _ChunkChannel(
        c,
        ch,
        cells,
        false,
        _SampChunkState(ch.instrument, profile: ch.profile),
        proc:
            _ProcChannelState(runs, scale, layout.variable, layout, ch, cells),
      );
      if (stereo) {
        procCc.panRegions = layout.variable
            ? _panRegionsVariable(
                ch.pan,
                cells,
                layout.rowStart,
                ticksPerRow: song.initialSpeed,
              )
            : _panRegions(
                ch.pan,
                cells,
                effectiveTiming(song).copyWith(rows: layout.played.length),
                layout.totalSamples,
                ticksPerRow: layout.ticks.isEmpty
                    ? kDefaultTicksPerRow
                    : layout.ticks[0],
              );
      }
      out.add(procCc);
      continue;
    }
    final additive = _additiveOf(ch.instrument) != null;
    final state = additive
        ? _AddChunkState(profile: ch.profile)
        : _SampChunkState(ch.instrument, profile: ch.profile);
    // A native sample tick voice pans per sample from `rowPan`, which the
    // whole-song _renderSampleChannelStereoTicks seeds with the channel's base
    // pan (8xx/Pxy then slide it). The mono path never reads rowPan, so seeding
    // it unconditionally is harmless there and correct for stereo.
    if (state is _SampChunkState) state.rowPan = ch.pan.clamp(-1.0, 1.0);
    final cc = _ChunkChannel(c, ch, cells, additive, state);
    if (stereo && additive) {
      cc.panRegions = layout.variable
          ? _panRegionsVariable(
              ch.pan,
              cells,
              layout.rowStart,
              ticksPerRow: song.initialSpeed,
            )
          : _panRegions(
              ch.pan,
              cells,
              effectiveTiming(song).copyWith(rows: layout.played.length),
              layout.totalSamples,
              ticksPerRow:
                  layout.ticks.isEmpty ? kDefaultTicksPerRow : layout.ticks[0],
            );
    }
    out.add(cc);
  }
  return out;
}

/// Resolves a native multi-sample channel's note runs ONCE (metadata only,
/// O(notes)) — the same `noteRuns` walk + `zoneForNote` mapping
/// [_renderLongNativeVariableStereo] performs, minus any audio. Runs whose note
/// maps to no zone (or a non-sample zone) contribute nothing and are dropped, as
/// in the whole-song render.
List<_ZoneRun> _planZoneRuns(TrackerChannel channel, List<TrackerCell> cells) {
  final multi = channel.instrument as MultiSampleInstrument;
  final runs = <_ZoneRun>[];
  var startStep = 0;
  for (final run in noteRuns(cells)) {
    final midi = run.$1;
    final sustainSteps = run.$2;
    final steps = run.$2 + run.$3;
    if (midi != null) {
      final zone = multi.zoneForNoteVelocity(
        cells[startStep].nativeNote ?? midi,
        cells[startStep].volume,
      );
      if (zone is SampleInstrument) {
        runs.add(
          _ZoneRun(
            startStep,
            steps,
            sustainSteps,
            zone,
            profile: channel.profile,
          ),
        );
      }
    }
    startStep += steps;
  }
  return runs;
}

/// Renders a native multi-sample channel's note runs for rows `[rowFrom, rowTo)`
/// into the chunk-local stereo mix (base absolute sample [sampleBase]), carrying
/// each run's resumable tick-voice state ([_ZoneRun.readPos] / envelope cursors)
/// across chunk boundaries. A row-windowed, per-run mirror of
/// [_renderLongNativeVariableStereo]'s NATIVE sink path: each run is confined to
/// its own `[startStep, startStep+steps)` span (hard-cut at its end), the note is
/// released by a note-cut injected at `sustainSteps`, each sample is truncated to
/// Float32 (× channel gain) and distributed straight into L/R by the precomputed
/// pan region — identical arithmetic in GLOBAL coordinates (every term is a sample
/// difference or a global-index write, so the run-local original agrees bit-wise).
void _zoneRunRenderChunkStereo(
  List<double> mixL,
  List<double> mixR,
  int sampleBase,
  _ZoneChannelState zc,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticks,
  int rowFrom,
  int rowTo,
) {
  final tickSamplesLocal = _tickSamplesFrom(rowStart, ticks);
  final gain = channel.gain;
  final env = channel.volumeEnvelope;
  final hasEnv = env != null && !env.isEmpty;
  const declickSec = 0.003;
  final f32 = Float32List(1);
  final regGain = zc.regGain;
  for (final run in zc.runs) {
    final runEndRow = run.startStep + run.steps;
    final r0 = max(run.startStep, rowFrom);
    final r1 = min(runEndRow, rowTo);
    if (r0 >= r1) continue;
    final runEndSample = rowStart[runEndRow];
    final cur = run.zone;
    if (cur.sample.isEmpty) continue;
    final voice = run.voice;
    final baseMidi = cur.baseMidi;
    final s = cur.sample;
    final loops = cur.loops;
    final pingPong = cur.pingPong;
    final loopStart = cur.loopStart;
    final loopLen = cur.loopLength;
    final useSustainLoop = cur.sustainLoops;
    final playbackLoopStart = useSustainLoop ? cur.sustainLoopStart : loopStart;
    final playbackLoopLength = useSustainLoop ? cur.sustainLoopLength : loopLen;
    final playbackPingPong = useSustainLoop ? cur.sustainPingPong : pingPong;
    final playbackLoops = useSustainLoop || loops;
    final cutRow =
        run.sustainSteps < run.steps ? run.startStep + run.sustainSteps : -1;
    for (var r = r0; r < r1; r++) {
      final cell = r == cutRow ? TrackerCell.noteCut : cells[r];
      voice.armRow(cell);
      if (voice.releasedThisRow) run.releaseStartSample = rowStart[r];
      if (voice.retriggeredThisRow) {
        final os = cur.offsetScale;
        run.readPos = voice.sampleReadStart(cell, os);
        run.noteStartSample = rowStart[r];
      }
      if (!voice.active && !voice.released && !voice.hasPendingNote) continue;
      final rowS = rowStart[r];
      final rowE = rowStart[r + 1];
      final tpr = ticks[r] < 1 ? 1 : ticks[r];
      for (var k = 0; k < tpr; k++) {
        final ts = rowS + ((rowE - rowS) * k) ~/ tpr;
        final te = rowS + ((rowE - rowS) * (k + 1)) ~/ tpr;
        final state = voice.tick(k, tpr);
        if (state.retrigger) {
          run.readPos = 0.0;
          run.noteStartSample = ts;
        }
        if (!voice.active && !voice.released) continue;
        final vol = (state.volume / kMaxVolume) * voice.noteVolume * cur.volume;
        for (var i = ts; i < te && i < runEndSample; i++) {
          final activeLoopStart =
              voice.released ? loopStart : playbackLoopStart;
          final activeLoopLength =
              voice.released ? loopLen : playbackLoopLength;
          final activePingPong = voice.released ? pingPong : playbackPingPong;
          final activeLoops = voice.released ? loops : playbackLoops;
          final activeLoopEnd = activeLoopStart + activeLoopLength;
          if (activeLoops &&
              !activePingPong &&
              activeLoopLength > 0 &&
              run.readPos >= activeLoopEnd) {
            run.readPos = activeLoopStart +
                ((run.readPos - activeLoopStart) % activeLoopLength);
          }
          final sampleVal = _readLoopedSample(
            s,
            run.readPos,
            activeLoops,
            activePingPong,
            activeLoopStart,
            activeLoopLength,
          );
          if (sampleVal == null) break;
          final t = (i - run.noteStartSample) / kSampleRate;
          final attack = t < declickSec ? t / declickSec : 1.0;
          final nativeEnv =
              voice.volEnvEnabled ? cur.nativeVolumeEnvelope : null;
          final el = nativeEnv?.levelAt(t * 1000, released: voice.released) ??
              (hasEnv ? env.levelAt(t * 1000) : 1.0);
          final relSamples = max(0, i - run.releaseStartSample);
          final release = _releaseGain(
            released: voice.released,
            relSamples: relSamples,
            nativeFadeout: cur.nativeFadeout,
            hasVolumeEnvelope: cur.nativeVolumeEnvelope != null,
            profile: channel.profile,
            tickSamples: tickSamplesLocal,
          );
          // Anti-click — mirror of the buffered [_renderSampleChannelIntoVariable]
          // native-sink emit that [_renderLongNativeVariableStereo] drives: a
          // hard-cut residue tail vs. a soft-start fade-in, on the pre-gain
          // scalar. (This path is unfiltered, matching that sink's no-op filter.)
          final double sv;
          if (voice.noteCut) {
            sv = voice.residueStep();
          } else {
            final sg = voice.softStartGain();
            sv =
                voice.keepResidue(sampleVal * vol * attack * el * release * sg);
          }
          // Native sink: truncate to Float32 (× gain), then distribute into L/R
          // via the pan region covering this global sample index.
          f32[0] = sv * gain;
          final m = f32[0];
          for (final rg in regGain) {
            if (i >= rg.start && i < rg.end) {
              final j = i - sampleBase;
              mixL[j] += m * rg.l;
              mixR[j] += m * rg.r;
              break;
            }
          }
          final pitch = voice.pitchEnvEnabled
              ? (cur.nativePitchEnvelope?.semitonesAt(
                    t * 1000,
                    released: voice.released,
                  ) ??
                  0.0)
              : 0.0;
          run.readPos += pow(2.0, (state.pitch - baseMidi + pitch) / 12.0);
        }
      }
    }
  }
}

/// The MONO sibling of [_zoneRunRenderChunkStereo]: renders a native
/// multi-sample channel's note runs for rows `[rowFrom, rowTo)` into the
/// chunk-local MONO mix (base absolute sample [sampleBase]), carrying each run's
/// resumable tick-voice state ([_ZoneRun.readPos] / envelope / filter cursors)
/// across chunk boundaries. Each run is confined to its own
/// `[startStep, startStep+steps)` span (hard-cut at its end), released by a
/// note-cut injected at `sustainSteps`, and its finished PRE-gain scalar is
/// scaled by `channel.gain` and summed into the mix — byte-identical to the
/// whole-song bounded per-note-run render [_renderLongNativeVariable] (which
/// renders each run into a run buffer via [_renderSampleChannelIntoVariable] then
/// adds `buf[i] == sv * gain`). The arithmetic is invariant to the run-local vs
/// GLOBAL sample origin (every term is a sample difference or a global-index
/// write), so this row-windowed global-coordinate render agrees bit-for-bit.
void _zoneRunRenderChunkMono(
  List<double> mix,
  int sampleBase,
  _ZoneChannelState zc,
  TrackerChannel channel,
  List<TrackerCell> cells,
  List<int> rowStart,
  List<int> ticks,
  int rowFrom,
  int rowTo,
) {
  final tickSamplesLocal = _tickSamplesFrom(rowStart, ticks);
  final gain = channel.gain;
  final env = channel.volumeEnvelope;
  final hasEnv = env != null && !env.isEmpty;
  const declickSec = 0.003;
  for (final run in zc.runs) {
    final runEndRow = run.startStep + run.steps;
    final r0 = max(run.startStep, rowFrom);
    final r1 = min(runEndRow, rowTo);
    if (r0 >= r1) continue;
    final runEndSample = rowStart[runEndRow];
    final cur = run.zone;
    if (cur.sample.isEmpty) continue;
    final voice = run.voice;
    final baseMidi = cur.baseMidi;
    final s = cur.sample;
    final loops = cur.loops;
    final pingPong = cur.pingPong;
    final loopStart = cur.loopStart;
    final loopLen = cur.loopLength;
    final useSustainLoop = cur.sustainLoops;
    final playbackLoopStart = useSustainLoop ? cur.sustainLoopStart : loopStart;
    final playbackLoopLength = useSustainLoop ? cur.sustainLoopLength : loopLen;
    final playbackPingPong = useSustainLoop ? cur.sustainPingPong : pingPong;
    final playbackLoops = useSustainLoop || loops;
    final cutRow =
        run.sustainSteps < run.steps ? run.startStep + run.sustainSteps : -1;
    for (var r = r0; r < r1; r++) {
      final cell = r == cutRow ? TrackerCell.noteCut : cells[r];
      voice.armRow(cell);
      if (voice.releasedThisRow) run.releaseStartSample = rowStart[r];
      if (voice.retriggeredThisRow) {
        final os = cur.offsetScale;
        run.readPos = voice.sampleReadStart(cell, os);
        run.noteStartSample = rowStart[r];
      }
      if (!voice.active && !voice.released && !voice.hasPendingNote) continue;
      final rowS = rowStart[r];
      final rowE = rowStart[r + 1];
      final tpr = ticks[r] < 1 ? 1 : ticks[r];
      for (var k = 0; k < tpr; k++) {
        final ts = rowS + ((rowE - rowS) * k) ~/ tpr;
        final te = rowS + ((rowE - rowS) * (k + 1)) ~/ tpr;
        final state = voice.tick(k, tpr);
        if (state.retrigger) {
          run.readPos = 0.0;
          run.noteStartSample = ts;
        }
        if (!voice.active && !voice.released) continue;
        final vol = (state.volume / kMaxVolume) * voice.noteVolume * cur.volume;
        for (var i = ts; i < te && i < runEndSample; i++) {
          final activeLoopStart =
              voice.released ? loopStart : playbackLoopStart;
          final activeLoopLength =
              voice.released ? loopLen : playbackLoopLength;
          final activePingPong = voice.released ? pingPong : playbackPingPong;
          final activeLoops = voice.released ? loops : playbackLoops;
          final activeLoopEnd = activeLoopStart + activeLoopLength;
          if (activeLoops &&
              !activePingPong &&
              activeLoopLength > 0 &&
              run.readPos >= activeLoopEnd) {
            run.readPos = activeLoopStart +
                ((run.readPos - activeLoopStart) % activeLoopLength);
          }
          final sampleVal = _readLoopedSample(
            s,
            run.readPos,
            activeLoops,
            activePingPong,
            activeLoopStart,
            activeLoopLength,
          );
          if (sampleVal == null) break;
          final t = (i - run.noteStartSample) / kSampleRate;
          final attack = t < declickSec ? t / declickSec : 1.0;
          final nativeEnv =
              voice.volEnvEnabled ? cur.nativeVolumeEnvelope : null;
          final el = nativeEnv?.levelAt(t * 1000, released: voice.released) ??
              (hasEnv ? env.levelAt(t * 1000) : 1.0);
          final relSamples = max(0, i - run.releaseStartSample);
          final release = _releaseGain(
            released: voice.released,
            relSamples: relSamples,
            nativeFadeout: cur.nativeFadeout,
            hasVolumeEnvelope: cur.nativeVolumeEnvelope != null,
            profile: channel.profile,
            tickSamples: tickSamplesLocal,
          );
          // Anti-click — mirror of the buffered [_renderSampleChannelIntoVariable]
          // emit that [_renderLongNativeVariable] drives: a hard-cut residue tail
          // vs. a soft-start fade-in, on the pre-gain filtered scalar. (filterOut
          // is a pass-through when the zone is unfiltered.)
          voice.updateFilterEnv(t * 1000);
          final double sv;
          if (voice.noteCut) {
            sv = voice.residueStep();
          } else {
            final sg = voice.softStartGain();
            final out =
                voice.filterOut(sampleVal) * vol * attack * el * release * sg;
            sv = voice.keepResidue(out);
          }
          mix[i - sampleBase] += sv * gain;
          final pitch = voice.pitchEnvEnabled
              ? (cur.nativePitchEnvelope?.semitonesAt(
                    t * 1000,
                    released: voice.released,
                  ) ??
                  0.0)
              : 0.0;
          run.readPos += pow(2.0, (state.pitch - baseMidi + pitch) / 12.0);
        }
      }
    }
  }
}

/// Greedily groups played rows into chunks whose sample span reaches
/// [kStreamChunkFrames], invoking [render] with each `[rowFrom, rowTo)` window
/// and its absolute sample bounds. Row-aligned, so a chunk boundary never splits
/// a tick — the concatenation is exactly the whole-song timeline.
void _forEachRowChunk(
  _FlowVarLayout layout,
  void Function(int rowFrom, int rowTo, int sampleFrom, int sampleTo) render,
) {
  final n = layout.played.length;
  var rowFrom = 0;
  while (rowFrom < n) {
    final base = layout.rowStart[rowFrom];
    var rowTo = rowFrom + 1;
    while (rowTo < n && layout.rowStart[rowTo] - base < kStreamChunkFrames) {
      rowTo++;
    }
    render(rowFrom, rowTo, base, layout.rowStart[rowTo]);
    rowFrom = rowTo;
  }
}

/// The running GLOBAL-volume level (0..64) carried across chunk boundaries — the
/// one scalar of state that couples a Gxx/Hxy render, mirroring the way
/// [globalVolumeEnvelope] threads `gv` across rows for the whole-song render.
class _GvChunkState {
  _GvChunkState(this.gv);
  int gv;
}

/// The first Gxx (set) / Hxy (slide) param on each played row (scanned across all
/// channels in channel order, first wins — the exact shape [globalVolumeEnvelope]
/// consumes). Precomputed ONCE per render (O(rows·channels), bounded), so the
/// per-chunk fill only walks a row window.
List<({int? setTo, int? slide})> _flatGvPerRow(
  TrackerSong song,
  List<PlayedRow> played,
) {
  final chCount = song.channels.length;
  final out = <({int? setTo, int? slide})>[];
  for (final pr in played) {
    final cols = song.patterns[pr.patternIndex].cells;
    int? setTo;
    int? slide;
    for (var c = 0; c < chCount; c++) {
      final cell = cols[c][pr.row];
      if (cell.fxCmd == kFxSetGlobalVolume) {
        setTo ??= cell.fxParam;
      } else if (cell.fxCmd == kFxGlobalVolSlide) {
        slide ??= cell.fxParam;
      }
    }
    out.add((setTo: setTo, slide: slide));
  }
  return out;
}

/// Fills the chunk-local global-volume scale [env] (`env[i-sampleBase]`) for rows
/// `[rowFrom, rowTo)`, advancing the running level [st] across the window — a
/// row-windowed, resumable mirror of [globalVolumeEnvelope] with the same per-tick
/// slide subdivision (a single [ticks] scalar, exactly as the whole-song render
/// uses `song.initialSpeed` / the flow speed). Byte-identical because the level is
/// threaded across chunk boundaries and boundaries are row-aligned.
void _fillGvChunk(
  Float64List env,
  int sampleBase,
  _GvChunkState st,
  List<({int? setTo, int? slide})> gv,
  List<int> rowStart,
  int rowFrom,
  int rowTo,
  int ticks,
  int totalSamples,
) {
  final tpr = ticks < 1 ? 1 : ticks;
  for (var r = rowFrom; r < rowTo; r++) {
    final row = gv[r];
    if (row.setTo != null) st.gv = row.setTo!.clamp(0, 64);
    final rowS = rowStart[r];
    final rowE = rowStart[r + 1];
    final slide = row.slide;
    if (slide == null) {
      final s = st.gv / 64.0;
      for (var i = rowS; i < rowE && i < totalSamples; i++) {
        env[i - sampleBase] = s;
      }
    } else {
      final up = (slide >> 4) & 0xF;
      final down = slide & 0xF;
      for (var k = 0; k < tpr; k++) {
        if (k > 0) st.gv = (st.gv + up - down).clamp(0, 64);
        final ts = rowS + ((rowE - rowS) * k) ~/ tpr;
        final te = rowS + ((rowE - rowS) * (k + 1)) ~/ tpr;
        final s = st.gv / 64.0;
        for (var i = ts; i < te && i < totalSamples; i++) {
          env[i - sampleBase] = s;
        }
      }
    }
  }
}

/// The single ticks-per-row scalar the whole-song render feeds to
/// [globalVolumeEnvelope] for the slide subdivision: `song.initialSpeed` for the
/// variable-timing path, the flow speed (uniform `layout.ticks`) for flow.
int _gvTicksFor(TrackerSong song, _FlowVarLayout layout) => layout.variable
    ? song.initialSpeed
    : (layout.ticks.isEmpty ? kDefaultTicksPerRow : layout.ticks.first);

/// Streams the MONO flow/variable render of [song] to [onStart] (total frame
/// count, once) then [onBlock] (PCM16 chunks) — byte-identical to
/// `replaySong(song).pcm`, in flat RAM. Precondition:
/// `songCanStreamFlowVariable(song, stereo: false)`.
void streamFlowVariableMonoPcm(
  TrackerSong song, {
  required void Function(int totalFrames) onStart,
  required void Function(Int16List block) onBlock,
  PcmDither? dither,
}) {
  song.syncCurrent();
  final played = walkFlow(song);
  final layout = _FlowVarLayout(song, played);
  onStart(layout.totalSamples);
  final channels = _planChunkChannels(song, layout, stereo: false);
  final pool = song.instruments;
  final gv = song.globalVolume;
  final total = layout.totalSamples;
  // Gxx/Hxy global-volume envelope, carried across chunks by [gvState].
  final hasGv = _flatHasGlobalVolume(song, played);
  final gvPerRow = hasGv ? _flatGvPerRow(song, played) : null;
  final gvState = hasGv ? _GvChunkState(64) : null;
  final gvTicks = hasGv ? _gvTicksFor(song, layout) : 0;
  _forEachRowChunk(layout, (rowFrom, rowTo, sampleFrom, sampleTo) {
    final frames = sampleTo - sampleFrom;
    if (frames <= 0) return;
    final mix = Float64List(frames);
    Float64List? stem; // reused per-channel un-gained sample stem
    for (final cc in channels) {
      final target = cc.inserts.isEmpty ? mix : Float64List(frames);
      if (cc.zone != null) {
        // Native multi-sample (NNA-zone) channel — bounded per-note-run MONO
        // render, writing each run's gained sample straight into the chunk target
        // (mirrors the whole-song bounded [_renderLongNativeVariable]).
        _zoneRunRenderChunkMono(
          target,
          sampleFrom,
          cc.zone!,
          cc.channel,
          cc.cells,
          layout.rowStart,
          layout.ticks,
          rowFrom,
          rowTo,
        );
      } else if (cc.proc != null) {
        // Procedural (FM / subtractive / Karplus / OPL) channel — bounded
        // per-note-run render, each run's `gain/peak`-scaled sample written
        // straight into the chunk target (mirrors the whole-song peak-normalised
        // [_renderChannelInto] / [_renderNonAdditiveVariable]).
        _procRunRenderChunkMono(
          target,
          sampleFrom,
          cc.proc!,
          sampleFrom,
          sampleTo,
        );
      } else if (cc.additive) {
        // Additive folds gain into volScale and writes the target directly (matches
        // the whole-song `_renderChannelInto`/Variable additive branch).
        _additiveRenderRows(
          target,
          sampleFrom,
          cc.state as _AddChunkState,
          cc.channel,
          cc.cells,
          layout.rowStart,
          layout.ticks,
          pool,
          rowFrom,
          rowTo,
        );
      } else {
        stem ??= Float64List(frames);
        stem.fillRange(0, frames, 0.0);
        _sampleRenderRowsMono(
          stem,
          sampleFrom,
          cc.state as _SampChunkState,
          cc.channel,
          cc.cells,
          layout.rowStart,
          layout.ticks,
          pool,
          rowFrom,
          rowTo,
        );
        final gain = cc.channel.gain;
        for (var j = 0; j < frames; j++) {
          target[j] += stem[j] * gain;
        }
      }
      if (cc.inserts.isNotEmpty) _addWetMono(mix, target, cc.inserts);
    }
    // Global volume: multiply the running Gxx/Hxy envelope in place (matching
    // _applyGlobalVolumeMix), then the song-level scalar (matching
    // _applySongGlobalVolume) — same order and buffer precision as whole-song.
    if (gvPerRow != null) {
      final gvEnv = Float64List(frames);
      _fillGvChunk(
        gvEnv,
        sampleFrom,
        gvState!,
        gvPerRow,
        layout.rowStart,
        rowFrom,
        rowTo,
        gvTicks,
        total,
      );
      for (var j = 0; j < frames; j++) {
        mix[j] *= gvEnv[j];
      }
    }
    if (gv < 1.0) {
      for (var j = 0; j < frames; j++) {
        mix[j] *= gv;
      }
    }
    final out = Int16List(frames);
    for (var j = 0; j < frames; j++) {
      out[j] = pcm16Sample(mix[j], dither);
    }
    onBlock(out);
  });
}

/// Streams the STEREO flow/variable render of [song] as interleaved L,R PCM16 —
/// byte-identical to `replaySongStereo(song).pcm`, in flat RAM. A variable-timing
/// song accumulates in Float32 (matching [_replayVariableStereoFloat]); a flow /
/// variable-length song in Float64 (matching [_replayFlowStereoFloat]).
/// Precondition: `songCanStreamFlowVariable(song, stereo: true)`.
void streamFlowVariableStereoPcm(
  TrackerSong song, {
  required void Function(int totalFrames) onStart,
  required void Function(Int16List block) onBlock,
  PcmDither? dither,
}) {
  song.syncCurrent();
  final played = walkFlow(song);
  final layout = _FlowVarLayout(song, played);
  onStart(layout.totalSamples);
  final channels = _planChunkChannels(song, layout, stereo: true);
  final pool = song.instruments;
  final gv = song.globalVolume;
  final f32 = layout.variable;
  final total = layout.totalSamples;
  // Gxx/Hxy global-volume envelope, carried across chunks by [gvState].
  final hasGv = _flatHasGlobalVolume(song, played);
  final gvPerRow = hasGv ? _flatGvPerRow(song, played) : null;
  final gvState = hasGv ? _GvChunkState(64) : null;
  final gvTicks = hasGv ? _gvTicksFor(song, layout) : 0;
  _forEachRowChunk(layout, (rowFrom, rowTo, sampleFrom, sampleTo) {
    final frames = sampleTo - sampleFrom;
    if (frames <= 0) return;
    // Chunk mix accumulators — Float32 for the variable path, Float64 for flow,
    // reproducing each whole-song sibling's precision exactly.
    List<double> buffer() => f32 ? Float32List(frames) : Float64List(frames);
    final mixL = buffer();
    final mixR = buffer();
    // Reused per-channel scratch: additive mono (matched precision) + a Float64
    // sample L/R pair (the stereo tick voice accumulates in Float64 before gain).
    List<double>? mono;
    Float64List? chL;
    Float64List? chR;
    for (final cc in channels) {
      final dry = cc.inserts.isEmpty;
      final targetL = dry ? mixL : buffer();
      final targetR = dry ? mixR : buffer();
      if (cc.zone != null) {
        // Native multi-sample (NNA-zone) channel — bounded per-note-run render,
        // writing straight into the chunk mix (Float32 truncation + pan region).
        _zoneRunRenderChunkStereo(
          targetL,
          targetR,
          sampleFrom,
          cc.zone!,
          cc.channel,
          cc.cells,
          layout.rowStart,
          layout.ticks,
          rowFrom,
          rowTo,
        );
      } else if (cc.additive || cc.proc != null) {
        // Additive OR procedural channel: fill a chunk-local mono stem, then pan
        // it into L/R by the precomputed regions — exactly the whole-song render
        // (mono then constant-power pan). The procedural stem carries the
        // `gain/peak` scale already; a Float32 mono (variable path) truncates
        // each write, matching the whole-song Float32 mono accumulator.
        mono ??= f32 ? Float32List(frames) : Float64List(frames);
        mono.fillRange(0, frames, 0.0);
        if (cc.proc != null) {
          _procRunRenderChunkMono(
            mono,
            sampleFrom,
            cc.proc!,
            sampleFrom,
            sampleTo,
          );
        } else {
          _additiveRenderRows(
            mono,
            sampleFrom,
            cc.state as _AddChunkState,
            cc.channel,
            cc.cells,
            layout.rowStart,
            layout.ticks,
            pool,
            rowFrom,
            rowTo,
          );
        }
        for (final reg in cc.panRegions!) {
          final s = max(reg.start, sampleFrom);
          final e = min(reg.end, sampleTo);
          if (s >= e) continue;
          final panG = song.channels.first.profile.panLaw
              .gains(reg.pan.clamp(-1.0, 1.0));
          final lGain = panG.left;
          final rGain = panG.right;
          for (var i = s; i < e; i++) {
            final j = i - sampleFrom;
            targetL[j] += mono[j] * lGain;
            targetR[j] += mono[j] * rGain;
          }
        }
      } else {
        chL ??= Float64List(frames);
        chR ??= Float64List(frames);
        chL.fillRange(0, frames, 0.0);
        chR.fillRange(0, frames, 0.0);
        _sampleRenderRowsStereo(
          chL,
          chR,
          sampleFrom,
          cc.state as _SampChunkState,
          cc.channel,
          cc.cells,
          layout.rowStart,
          layout.ticks,
          pool,
          rowFrom,
          rowTo,
        );
        // Scale the un-gained per-channel L/R stems by gain once, then add —
        // matching the whole-song per-channel `left *= scale; mix += left`.
        final gain = cc.channel.gain;
        for (var j = 0; j < frames; j++) {
          targetL[j] += chL[j] * gain;
          targetR[j] += chR[j] * gain;
        }
      }
      if (!dry) _addWetStereo(mixL, mixR, targetL, targetR, cc.inserts);
    }
    // Global volume: the running Gxx/Hxy envelope multiplies into both L and R in
    // place (matching _applyGlobalVolumeStereo), then the song-level scalar
    // (matching _applySongGlobalVolume) — same order + buffer precision as the
    // whole-song render (Float32 for variable, Float64 for flow).
    if (gvPerRow != null) {
      final gvEnv = Float64List(frames);
      _fillGvChunk(
        gvEnv,
        sampleFrom,
        gvState!,
        gvPerRow,
        layout.rowStart,
        rowFrom,
        rowTo,
        gvTicks,
        total,
      );
      for (var j = 0; j < frames; j++) {
        mixL[j] *= gvEnv[j];
        mixR[j] *= gvEnv[j];
      }
    }
    if (gv < 1.0) {
      for (var j = 0; j < frames; j++) {
        mixL[j] *= gv;
        mixR[j] *= gv;
      }
    }
    final out = Int16List(frames * 2);
    for (var j = 0; j < frames; j++) {
      // L,R,L,R order matches [_interleaveToPcm] so a dithered stream is
      // byte-identical to a dithered whole-render.
      out[j * 2] = pcm16Sample(mixL[j], dither);
      out[j * 2 + 1] = pcm16Sample(mixR[j], dither);
    }
    onBlock(out);
  });
}
