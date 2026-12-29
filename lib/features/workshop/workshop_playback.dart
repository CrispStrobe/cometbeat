import 'dart:typed_data';

import 'package:comet_beat/core/audio/score_fx.dart';
import 'package:comet_beat/core/audio/score_instrument_render.dart';
import 'package:comet_beat/core/audio/score_schedule.dart';
import 'package:comet_beat/core/audio/synth.dart';
import 'package:comet_beat/core/audio/tracker_engine.dart'
    show TrackerInstrument;
import 'package:comet_beat/features/workshop/workshop_playhead.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart';

/// Independent voices that all begin at the same instant.
typedef WorkshopStem = ScoreStem;

/// Keep the level of quiet passages and attenuate only if the combined
/// voices exceed the headroom available to the player.
Int16List workshopPcm16(Float64List mix) {
  var peak = 0.0;
  for (final sample in mix) {
    if (sample.abs() > peak) peak = sample.abs();
  }
  final scale = (peak > 0.9 ? 0.9 / peak : 1.0) * 32767;
  final out = Int16List(mix.length);
  for (var i = 0; i < mix.length; i++) {
    out[i] = (mix[i] * scale).round();
  }
  return out;
}

class WorkshopPlayback {
  WorkshopPlayback({
    required this.stemsByPart,
    required this.metadata,
    required this.schedule,
    required this.endSeconds,
    required this.looping,
    required this.quarterBpm,
    required this.meter,
  });

  final List<List<WorkshopStem>> stemsByPart;
  final List<ScoreMetadata> metadata;
  late final List<WorkshopStem> stems = [
    for (final part in stemsByPart) ...part,
  ];
  final List<ScheduledElement> schedule;
  final double endSeconds;
  final bool looping;
  final double quarterBpm;
  final TimeSignature meter;

  /// Keep the metronome independent of instrument choice and part effects.
  /// Its final sample is followed by the same PCM as every later loop pass.
  Int16List withCountIn(Int16List music, {required int totalMs}) {
    if (totalMs <= 0) return music;
    final beats = meter.beats.clamp(2, 8);
    final lead = (totalMs * kSampleRate / 1000).round();
    final out = Int16List(lead + music.length);
    final tick = metronomeClickSamples();
    for (var i = 0; i < beats; i++) {
      final start = (lead * i / beats).round();
      final end = (lead * (i + 1) / beats).round();
      final click = i == 0 ? metronomeClickSamples(accent: true) : tick;
      for (var j = 0; j < click.length && start + j < end; j++) {
        out[start + j] = (click[j] * 0.35 * 32767).round();
      }
    }
    out.setRange(lead, out.length, music);
    return out;
  }

  /// Each part goes through its rack once. A transport pass ends with the
  /// cursor. A whole-score audition lets the instrument release ring out.
  Float64List render(TrackerInstrument instrument, {bool audition = false}) {
    final frames = (endSeconds * kSampleRate).round();
    Iterable<Float64List> renderedParts() sync* {
      for (final (index, voices) in stemsByPart.indexed) {
        if (voices.isEmpty) continue;
        yield applyScoreFx(
          renderScoreStems(
            voices,
            instrument,
            timelineSamples: audition ? null : frames,
            minimumSamples: frames,
          ),
          metadata[index],
        );
      }
    }

    final mix = mixScoreParts(renderedParts());
    return mix.isEmpty ? Float64List(frames) : mix;
  }
}

/// The leading staff sets the tempo and repeat order even if muted.
WorkshopPlayback workshopPlayback(
  List<Score> parts, {
  double speed = 1,
  Set<int> mutedParts = const {},
  Set<String> loopIds = const {},
}) {
  final plan = scheduleScore(
    parts,
    speed: speed,
    mutedParts: mutedParts,
    loopIds: loopIds,
  );
  return WorkshopPlayback(
    stemsByPart: plan.stemsByPart,
    metadata: [for (final part in parts) part.metadata],
    schedule: plan.schedule,
    endSeconds: plan.endSeconds,
    looping: plan.looping,
    quarterBpm: plan.quarterBpm,
    meter: plan.meter,
  );
}

/// Whole-score audition uses the same repeat order, tempo map, bar grid
/// and concert pitches as the transport. Each part keeps its own effects.
Float64List workshopInstrumentPreview(
  List<Score> parts,
  TrackerInstrument instrument,
) =>
    workshopPlayback(parts).render(instrument, audition: true);
