// Render an engraved [Score] / [MultiPartScore] with an arbitrary
// [TrackerInstrument] voice, instead of the default synth timbre
// ([renderScore] in daw_sources.dart). This is the bridge that lets a saved
// "My Instruments" voice play a piece: every note is rendered through the
// instrument (held for its notated duration) and placed at its time offset, so
// Score/TAB/Workshop content can sound with any voice the tracker can make.
//
// Pure Dart — no Flutter — so it is unit-testable and web-safe.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/cello.dart';
import 'package:comet_beat/core/audio/crisp_dsp/resample.dart'
    show resampleCubic;
import 'package:comet_beat/core/audio/score_schedule.dart';
import 'package:comet_beat/core/audio/score_voice.dart';
import 'package:comet_beat/core/audio/synth.dart' show Instrument, kSampleRate;
import 'package:comet_beat/core/audio/tracker_engine.dart';

// The Flutter-free notation core (a dependency_override, re-exported via
// crisp_notation) — import it directly so this stays usable under plain
// `dart run` (the CLI bin/rendersong.dart), matching bin/notaconv.dart.
// ignore: depend_on_referenced_packages
import 'package:crisp_notation_core/crisp_notation_core.dart';

// A free-running preview has room for a release. The transport must land
// exactly on its loop boundary, so it tapers within the written note.
const _releaseMs = 140;

void _addNote(
  Float64List mix,
  TrackerInstrument inst,
  int midi, {
  required int startMs,
  required ScoreStrike strike,
  required int sampleRate,
  required bool release,
}) {
  final start = (startMs * sampleRate / 1000).round();
  if (start >= mix.length) return;
  final tail = release && strike.trimMs == 0 ? _releaseMs : 0;
  final ms = strike.sourceMs + tail;
  // Tracker voices synthesize at 44.1 kHz. Set the exact span of this one
  // attack instead of rounding its length to the nearest 125 ms tracker row.
  final native = inst.renderChannel(
    [TrackerCell(midi: midi)],
    TrackerTiming(
      rows: 1,
      rowStartOverride: [0, (ms * kSampleRate / 1000).round()],
      rowOnsetMsOverride: [0, ms.toDouble()],
    ),
  );
  final pcm = sampleRate == kSampleRate
      ? native
      : resampleCubic(native, kSampleRate / sampleRate);
  final skip = (strike.skipMs * sampleRate / 1000).round();
  if (skip >= pcm.length) return;
  final end = ((startMs + strike.ms + tail) * sampleRate / 1000).round();
  final n = math.min(pcm.length - skip, math.min(end, mix.length) - start);
  final fade = math.min(n, ((tail > 0 ? tail : 3) * sampleRate / 1000).round());
  final fadeIn = skip > 0 ? math.min(n, sampleRate * 3 ~/ 1000) : 0;
  for (var i = 0; i < n; i++) {
    final level = i < n - fade ? 1.0 : (n - 1 - i) / fade;
    final entry = i < fadeIn ? i / fadeIn : 1.0;
    mix[start + i] += pcm[skip + i] * strike.gain * entry * level * level;
  }
}

/// Render [score] at a fixed quarter length for callers with an external
/// clock. Keep support for notes without ids in imported and generated scores.
Float64List renderScoreWithInstrument(
  Score score,
  TrackerInstrument inst, {
  int quarterMs = 500,
  int sampleRate = kSampleRate,
}) =>
    renderFixedScoreParts(
      [score],
      inst,
      quarterMs: quarterMs,
      sampleRate: sampleRate,
    ).single;

/// Render aligned staves at the project clock. A null instrument uses the
/// default piano and ends at the clip boundary. Auditions include releases.
/// Independently sized tracks have no shared bar grid, so each keeps its
/// own written lengths and repeat order.
Iterable<Float64List> renderFixedScoreParts(
  List<Score> parts,
  TrackerInstrument? instrument, {
  required int quarterMs,
  required int sampleRate,
}) sync* {
  if (parts.isEmpty) return;
  if (parts.any((p) => p.measures.length != parts.first.measures.length)) {
    for (final part in parts) {
      yield* renderFixedScoreParts(
        [part],
        instrument,
        quarterMs: quarterMs,
        sampleRate: sampleRate,
      );
    }
    return;
  }
  final plan = scheduleScore(parts, quarterMs: quarterMs);
  final frames = (plan.endSeconds * sampleRate).round();
  for (final stems in plan.stemsByPart) {
    yield renderScoreStems(
      stems,
      instrument ?? const AdditiveInstrument('piano', Instrument.piano),
      sampleRate: sampleRate,
      timelineSamples: instrument == null ? frames : null,
      minimumSamples: frames,
    );
  }
}

/// Reduce freshly rendered buffers in place. Retain only the running mix
/// and the next part even for a long arrangement.
Float64List mixScoreParts(Iterable<Float64List> parts) {
  var mix = Float64List(0);
  for (final pcm in parts) {
    final shorter = pcm.length > mix.length ? mix : pcm;
    if (pcm.length > mix.length) mix = pcm;
    for (var i = 0; i < shorter.length; i++) {
      mix[i] += shorter[i];
    }
  }
  return mix;
}

/// Render parallel voices whose timing and expression have already been
/// resolved. Mix before applying a part's effects so voices share its rack.
/// Supply [timelineSamples] for a transport pass with a fixed end.
/// For an audition, [minimumSamples] keeps trailing rests while allowing
/// releases beyond the written end. Both pad short parts before effects.
Float64List renderScoreStems(
  List<List<ScoreStrike>> stems,
  TrackerInstrument inst, {
  int sampleRate = kSampleRate,
  int? timelineSamples,
  int minimumSamples = 0,
}) {
  final cello =
      inst is AdditiveInstrument && inst.instrument == Instrument.cello;
  final release = timelineSamples == null && !cello;
  int freeLength() {
    var endMs = 0;
    for (final strikes in stems) {
      var cursor = 0;
      for (final strike in strikes) {
        cursor += strike.ms;
        final tail = release && strike.midis.isNotEmpty ? _releaseMs : 0;
        endMs = math.max(endMs, cursor + tail);
      }
    }
    return (endMs * sampleRate / 1000).round();
  }

  // Mix as we go. Retaining every rendered note until the final sum
  // duplicates the entire score in memory for each simultaneous voice.
  final length = timelineSamples ?? math.max(minimumSamples, freeLength());
  Float64List? mix;
  for (final strikes in stems) {
    if (cello) {
      final samples = renderCello(strikes, sampleRate: sampleRate);
      if (mix == null && samples.length == length) {
        mix = samples;
        continue;
      }
      mix ??= Float64List(length);
      for (var i = 0; i < samples.length && i < length; i++) {
        mix[i] += samples[i];
      }
      continue;
    }
    mix ??= Float64List(length);
    var elapsed = 0;
    for (final strike in strikes) {
      for (final midi in strike.midis) {
        _addNote(
          mix,
          inst,
          midi,
          startMs: elapsed,
          strike: strike,
          sampleRate: sampleRate,
          release: release,
        );
      }
      elapsed += strike.ms;
    }
  }
  return mix ?? Float64List(length);
}

/// Render each `(score, voice)` pair through its OWN instrument and sum them —
/// the per-part voicing a General-MIDI song needs (piano on one part, bass on
/// another, a drum kit on a third). [quarterMs] sets the shared tempo.
Float64List renderPartsWithVoices(
  List<(Score, TrackerInstrument)> parts, {
  int quarterMs = 500,
  int sampleRate = kSampleRate,
}) =>
    mixScoreParts(
      parts.map(
        (pair) => renderScoreWithInstrument(
          pair.$1,
          pair.$2,
          quarterMs: quarterMs,
          sampleRate: sampleRate,
        ),
      ),
    );

/// Render each `(score, voice)` pair to its OWN mono buffer (not summed) — so a
/// caller can pan the parts across the stereo field ([panPartsToStereo]).
List<Float64List> renderPartsSeparate(
  List<(Score, TrackerInstrument)> parts, {
  int quarterMs = 500,
  int sampleRate = kSampleRate,
}) =>
    [
      for (final (score, voice) in parts)
        renderScoreWithInstrument(
          score,
          voice,
          quarterMs: quarterMs,
          sampleRate: sampleRate,
        ),
    ];

/// Pan [parts] across the stereo field with a constant-power law and sum into
/// (left, right). Parts are spread evenly within ±[spread] (0 = mono-centred,
/// 1 = hard L/R); a single part is centred. Constant-power keeps the summed
/// loudness even as a part moves off-centre.
(Float64List left, Float64List right) panPartsToStereo(
  List<Float64List> parts, {
  double spread = 0.6,
}) {
  var len = 0;
  for (final p in parts) {
    if (p.length > len) len = p.length;
  }
  final left = Float64List(len);
  final right = Float64List(len);
  for (var k = 0; k < parts.length; k++) {
    final pan = parts.length < 2
        ? 0.0
        : (-spread + 2 * spread * k / (parts.length - 1));
    // pan −1..1 → angle 0..π/2; cos/sin give the L/R gains (equal at centre).
    final theta = (pan + 1) * 0.25 * math.pi;
    final lg = math.cos(theta);
    final rg = math.sin(theta);
    final p = parts[k];
    for (var i = 0; i < p.length; i++) {
      left[i] += p[i] * lg;
      right[i] += p[i] * rg;
    }
  }
  return (left, right);
}

/// Render every part of [mp] through [inst] and sum.
Float64List renderMultiPartWithInstrument(
  MultiPartScore mp,
  TrackerInstrument inst, {
  int quarterMs = 500,
  int sampleRate = kSampleRate,
}) =>
    mixScoreParts(
      renderFixedScoreParts(
        mp.parts,
        inst,
        quarterMs: quarterMs,
        sampleRate: sampleRate,
      ),
    );
