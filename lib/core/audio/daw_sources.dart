// lib/core/audio/daw_sources.dart
//
// Per-module ClipSource adapters — the "vector clip" layer that lets each
// module's MODEL sit on a DAW track. Each wraps the module's existing OFFLINE
// renderer and derives a cacheKey from the model's value, so the timeline
// re-renders a clip only when its source model actually changes (the whole
// point of the vector, not bitmap, design — see docs/DAW_SCOPING.md).

import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/score_fx.dart';
import 'package:comet_beat/core/audio/synth.dart' show Drum;
import 'package:comet_beat/core/audio/tracker_engine.dart'
    show TrackerInstrument;
import 'package:comet_beat/core/audio/tracker_song.dart' show TrackerSong;
import 'package:comet_beat/core/audio/wav_io.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart'
    show MultiPartScore, Score;

/// A DrumKit beat — a [DrumRowsPattern] played at a [LoopTiming] — as a clip
/// source. Renders directly via the pattern's own offline renderer.
class DrumSource implements ClipSource {
  DrumSource(this.pattern, this.timing);

  final DrumRowsPattern pattern;
  final LoopTiming timing;

  @override
  Float64List render(int sampleRate) => pattern.render(timing);

  @override
  Object get cacheKey => drumCacheKey(pattern, timing);
}

/// Cache identity for a drum beat: the grid rows + the timing that renders them
/// (tempo/swing/bars). Equal key ⇒ identical audio.
String drumCacheKey(DrumRowsPattern p, LoopTiming t) {
  final rows = [
    for (final d in Drum.values)
      (p.rows[d] ?? const <bool>[]).map((b) => b ? '1' : '0').join(),
  ].join('|');
  final meter = t.meter == LoopMeter.fourFour ? '' : 'm${t.meter.signature}';
  // A ghost edit changes the audio even if all the hits stayed in place.
  // Leave the original cache key untouched for beats without dynamics.
  final velocities = p.velocities;
  final dynamics = StringBuffer();
  if (velocities != null && velocities.isNotEmpty) {
    for (final drum in Drum.values) {
      final values = velocities[drum];
      if (values != null) dynamics.write('v${drum.name}:${values.join(',')}');
    }
  }
  return 'drum:$rows@${t.tempoBpm}s${t.swing}b${t.bars}$meter$dynamics';
}

/// A Loop Mixer groove — a [GrooveSpec] — as a clip source. Rendered offline by
/// a fresh [LoopEngine] (the same restore path the KU1 share token uses), then
/// decoded to mono PCM. The master rack runs inside the loop renderer so
/// delays and reverb wrap through the seam before clip edits are applied.
class GrooveSource implements ClipSource {
  GrooveSource(this.spec, {List<FxSpec> masterFxChain = const []})
      : masterFxChain = List.unmodifiable(masterFxChain);

  final GrooveSpec spec;
  final List<FxSpec> masterFxChain;

  GrooveSource copyWith({GrooveSpec? spec, List<FxSpec>? masterFxChain}) =>
      GrooveSource(
        spec ?? this.spec,
        masterFxChain: masterFxChain ?? this.masterFxChain,
      );

  @override
  Float64List render(int sampleRate) {
    final wav = (LoopEngine()
          ..applySpec(spec)
          ..masterFxChain = masterFxChain)
        .renderLoop();
    return wavToMonoFloat(readWavPcm16(wav));
  }

  @override
  Object get cacheKey {
    final base = 'groove:${spec.cacheKey}';
    return masterFxChain.isEmpty
        ? base
        : (base, loopMasterFxKey(masterFxChain));
  }
}

// --- Score rendering (Song Book / Workshop / TAB all engrave to a Score) -----

/// Render a score at the project tempo, with one shared clock for all voices.
Float64List renderScore(
  Score score, {
  int quarterMs = 500,
  int sampleRate = kDawSampleRate,
}) =>
    renderMultiPartScore(
      MultiPartScore([score]),
      quarterMs: quarterMs,
      sampleRate: sampleRate,
    );

/// Mix the default piano through each part's own effects.
Float64List renderMultiPartScore(
  MultiPartScore mp, {
  int quarterMs = 500,
  int sampleRate = kDawSampleRate,
}) =>
    renderMultiPartWithScoreFx(
      mp,
      null,
      quarterMs: quarterMs,
      sampleRate: sampleRate,
    );

/// Any engraved music — a Song Book song, a Workshop document, a TAB score — as
/// a clip source. Renders faithfully (chords + rests + all voices/parts). By
/// default the plain synth timbre is used; pass an [instrument] (e.g. one picked
/// from the assets library) to voice the score through it instead — this is how
/// an Audio Editor track/clip gets a real instrument SOUND. Pass an explicit
/// [key] such as a song id and revision to skip comparing score contents.
/// The project clock and instrument always participate in the cache key.
class ScoreSource implements ClipSource {
  ScoreSource(
    this.score, {
    this.quarterMs = 500,
    this.instrument,
    Object? key,
  })  : _key = key,
        _take = null;

  /// Retain the notation and the exact take when an external instrument
  /// cannot be reconstructed. Editing or assigning a voice makes a new
  /// source, so stale audio cannot follow the edit.
  ScoreSource.withSavedAudio(
    this.score,
    Float64List pcm, {
    required this.quarterMs,
  })  : _take = SampleSource(pcm),
        _key = null,
        instrument = null;

  final SampleSource? _take;
  bool get usesSavedAudio => _take != null;

  /// Wrap a single-part [score] as a source.
  factory ScoreSource.single(
    Score score, {
    int quarterMs = 500,
    TrackerInstrument? instrument,
    Object? key,
  }) =>
      ScoreSource(
        MultiPartScore([score]),
        quarterMs: quarterMs,
        instrument: instrument,
        key: key,
      );

  final MultiPartScore score;
  final int quarterMs;

  /// Without an instrument, play the saved take or the default piano.
  final TrackerInstrument? instrument;
  final Object? _key;

  /// A copy voiced through [inst] (null restores the default synth). Keeps the
  /// same score + explicit key; used by the Audio Editor to (re)assign a clip's
  /// or track's instrument.
  ScoreSource withInstrument(TrackerInstrument? inst) => ScoreSource(
        score,
        quarterMs: quarterMs,
        instrument: inst,
        key: _key,
      );

  // The score's structural equality covers voice boundaries, tuplets,
  // transposition, ties, expression and effects. Different samples can
  // share an instrument id, so retain the instrument itself in the key.
  @override
  Object get cacheKey =>
      _take?.cacheKey ??
      (
        score: _key ?? score,
        quarterMs: quarterMs,
        instrument: instrument,
      );

  @override
  Float64List render(int sampleRate) =>
      _take?.render(sampleRate) ??
      renderMultiPartWithScoreFx(
        score,
        instrument,
        quarterMs: quarterMs,
        sampleRate: sampleRate,
      );
}

// --- Tracker song -----------------------------------------------------------

/// Structural cache identity for a [TrackerSong]: timing + order + instrument
/// ids + channel effects + the LIVE current-pattern cells ([TrackerEngine.exportCells], what
/// `renderSongWav` syncs in) + every pattern's cells (all value-hashed). NB two
/// DIFFERENT recorded samples sharing one instrument id would collide — pass an
/// explicit key (a change counter) if a song's instrument SAMPLES are edited in
/// place.
String trackerCacheKey(TrackerSong s) {
  final b =
      StringBuffer('trk@${s.timing.tempoBpm}r${s.rows};o${s.order.join(',')};');
  final timing = s.timing;
  b.write('m${timing.meter.signature}q${timing.stepsPerBeat}s${timing.swing};');
  for (final inst in s.instruments) {
    b.write('i${inst.id};');
  }
  for (final channel in s.channels) {
    b.write('instrument:${channel.instrument.id};fx:');
    for (final effect in channel.effects) {
      b.write(effect.name);
      b.write(',');
    }
    for (final stage in channel.fxChain) {
      b.write(stage.cacheKey);
    }
    b.write(';');
  }
  for (final chan in s.engine.exportCells()) {
    for (final c in chan) {
      b.write('${c.hashCode},');
    }
  }
  b.write('#');
  for (final p in s.patterns) {
    for (final chan in p.cells) {
      for (final c in chan) {
        b.write('${c.hashCode},');
      }
    }
    b.write('|');
  }
  return b.toString();
}

/// A Tracker song ([TrackerSong]) as a clip source: rendered offline by its own
/// `renderSongWav` and decoded to mono PCM. [cacheKey] defaults to a structural
/// hash (see [trackerCacheKey]); pass an explicit [key] for a song whose
/// instrument samples change in place.
class TrackerSource implements ClipSource {
  TrackerSource(this.song, {Object? key}) : _key = key;

  final TrackerSong song;
  final Object? _key;

  // A getter so a live edit to [song] invalidates the timeline cache.
  @override
  Object get cacheKey => _key ?? trackerCacheKey(song);

  @override
  Float64List render(int sampleRate) =>
      wavToMonoFloat(readWavPcm16(song.renderSongWav()));
}
