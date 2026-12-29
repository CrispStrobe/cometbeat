// lib/core/project/project_render.dart
//
// WS-W5b — the project mix, made audible.
//
// `WS-W5` shipped a mixer whose level, pan, mute and solo **no render path
// honoured**, so it was a settings screen you could not hear. That is the same
// inert-feature shape as the shared count-in, `Project` itself and
// `ProjectTrackMix` — the fourth time on this ladder — and this closes it.
//
// IT DOES NOT WRITE A SECOND RENDERER, deliberately. `core/audio/daw_sources.dart`
// already turns every kind into PCM: `TrackerSource`, `GrooveSource` and
// `ScoreSource` each implement `ClipSource.render(sampleRate)`, complete with
// their own caching. A project mixdown is therefore nothing more than *map each
// track's document to the source that already renders it, apply the track's
// mix, sum* — no new DSP, no new per-kind knowledge, and no existing render
// path modified, which is what makes the byte-identical guard hold by
// construction rather than by testing.
//
// IT REPORTS WHAT IT COULD NOT RENDER. A tab has no direct PCM source: it is
// notation plus fingering, and turning it into sound means choosing an
// instrument — a decision that belongs to a caller, not to a mixdown. Such
// tracks are named in [ProjectMixdown.skipped] rather than quietly omitted, on
// the principle that a mix which silently drops a part is worse than one that
// says which part it dropped. (Audio tracks DO sound as of WS-W1c — a timeline
// already knows how to render itself.)
//
// THE PAN LAW MATCHES THE REST OF THE APP — constant power, pan −1..1 mapped to
// an angle 0..π/2 with cos/sin gains, the same shaping `panPartsToStereo` uses
// in `score_instrument_render.dart`. A mixer whose centre was louder than the
// app's other panners would be a bug nobody could name.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_sources.dart';
import 'package:comet_beat/core/audio/daw_timeline.dart'
    show ClipSource, DawTimeline, kDawSampleRate, renderTimeline;
import 'package:comet_beat/core/audio/fx/fx_chain.dart' show applyFxChain;
import 'package:comet_beat/core/audio/fx/fx_chain_codec.dart' show parseFxChain;
import 'package:comet_beat/core/audio/loop_engine.dart' show GrooveSpec;
import 'package:comet_beat/core/audio/synth.dart' show wavBytesStereo;
import 'package:comet_beat/core/audio/tracker_song.dart' show TrackerSong;
import 'package:comet_beat/core/interop/app_mode.dart';
import 'package:comet_beat/core/project/project.dart';
import 'package:crisp_notation/crisp_notation.dart' show MultiPartScore;

/// A track the mixdown could not turn into sound, and why.
class SkippedTrack {
  const SkippedTrack(this.trackId, this.reason);

  final String trackId;

  /// Plain enough to show a user — "this track has no sound yet" is a thing a
  /// person can act on; a type name is not.
  final String reason;

  @override
  String toString() => 'SkippedTrack($trackId: $reason)';
}

/// The summed project, in stereo, plus an honest account of what is missing.
class ProjectMixdown {
  const ProjectMixdown({
    required this.left,
    required this.right,
    required this.sampleRate,
    this.skipped = const [],
  });

  final Float64List left;
  final Float64List right;
  final int sampleRate;

  /// Tracks that contributed nothing, and why. Empty is the happy case.
  final List<SkippedTrack> skipped;

  /// Length in samples (both channels are the same length by construction).
  int get lengthInSamples => left.length;

  double get durationMs =>
      sampleRate <= 0 ? 0 : left.length * 1000 / sampleRate;

  /// Whether anything at all was rendered — false for an empty project, a
  /// fully-muted one, or one where nothing could be rendered.
  bool get isSilent => left.isEmpty;

  /// Use exactly the console's clipping and quantisation for editor playback.
  /// Slice after processing so a seek retains the state of delays and filters.
  Uint8List toWav({int fromSample = 0}) {
    final start = fromSample.clamp(0, lengthInSamples);
    final out = Int16List((lengthInSamples - start) * 2);
    for (var i = start; i < lengthInSamples; i++) {
      final j = (i - start) * 2;
      out[j] = (left[i].clamp(-1.0, 1.0) * 32767).round();
      out[j + 1] = (right[i].clamp(-1.0, 1.0) * 32767).round();
    }
    return wavBytesStereo(out, sampleRate: sampleRate);
  }
}

/// Renders [project] to a stereo mix, honouring each track's
/// [ProjectTrackMix]. Pass [performance] to monitor just that editor's
/// current playback through its project strip. Other tracks still determine
/// solo eligibility, but do not feed the buses during isolated playback.
///
/// Solo wins over mute in the usual way: if ANY track is soloed, only soloed
/// tracks are heard, and a soloed track that is also muted stays silent —
/// muting something you soloed is a deliberate act, not a contradiction to
/// resolve in the user's favour.
///
/// Tracks are summed from sample 0; a shorter track simply stops. No
/// normalisation is applied, because a mixdown that quietly changed the level
/// the user set would make the fader a lie.
ProjectMixdown renderProject(
  Project project, {
  ProjectPerformance? performance,
  int sampleRate = kDawSampleRate,
}) {
  final skipped = <SkippedTrack>[];
  final rendered = <(Float64List, ProjectTrackMix)>[];

  final anySolo = project.tracks.any((t) => t.mix.soloed);

  for (final track in project.tracks) {
    if (performance != null && performance.trackId != track.id) continue;
    if (!projectTrackAudible(track.mix, anySolo: anySolo)) continue;
    if (performance != null) {
      rendered.add((performance._samples(track.mix, sampleRate), track.mix));
      continue;
    }

    final source = _sourceFor(track);
    if (source == null) {
      skipped.add(SkippedTrack(track.id, _whyNoSound(track)));
      continue;
    }
    final pcm = source.render(sampleRate);
    if (pcm.isEmpty) continue;
    rendered.add((_insert(pcm, track.mix, sampleRate), track.mix));
  }
  return _sum(rendered, project.buses, sampleRate, skipped);
}

bool projectTrackAudible(ProjectTrackMix mix, {required bool anySolo}) =>
    !mix.muted && mix.level > 0 && (!anySolo || mix.soloed);

Float64List _insert(Float64List pcm, ProjectTrackMix mix, int sampleRate) =>
    mix.fxChain.isEmpty
        ? pcm
        : applyFxChain(pcm, parseFxChain(mix.fxChain).chain, sampleRate);

/// One editor playback buffer at the project input. Create a fresh instance
/// whenever the editor changes the audio. Faders and sends sit after the track
/// inserts, so changing them can reuse the processed samples.
class ProjectPerformance {
  ProjectPerformance(this.trackId, this._pcm);

  final String trackId;
  final Float64List _pcm;
  String? _chain;
  int? _rate;
  Float64List? _processed;

  Float64List _samples(ProjectTrackMix mix, int sampleRate) {
    if (_chain != mix.fxChain || _rate != sampleRate) {
      _processed = _insert(_pcm, mix, sampleRate);
      _chain = mix.fxChain;
      _rate = sampleRate;
    }
    return _processed!;
  }
}

ProjectMixdown _sum(
  List<(Float64List, ProjectTrackMix)> rendered,
  List<ProjectBus> buses,
  int sampleRate,
  List<SkippedTrack> skipped,
) {
  var length = 0;
  for (final (pcm, _) in rendered) {
    if (pcm.length > length) length = pcm.length;
  }
  final left = Float64List(length);
  final right = Float64List(length);

  for (final (pcm, mix) in rendered) {
    // pan −1..1 → angle 0..π/2; cos/sin give the L/R gains, equal at centre.
    final theta = (mix.pan.clamp(-1.0, 1.0) + 1) * 0.25 * math.pi;
    final lg = math.cos(theta) * mix.level;
    final rg = math.sin(theta) * mix.level;
    for (var i = 0; i < pcm.length; i++) {
      left[i] += pcm[i] * lg;
      right[i] += pcm[i] * rg;
    }
  }

  // WS-W5 — effects buses. Each live bus sums its sends (post-fader: a send
  // follows its track's level), runs its own chain over the sum, and returns
  // to the mix at the centre with the same constant-power law as a centred
  // track. No bus, or no sends: nothing is added, so the mixdown is exactly
  // what it was.
  for (final bus in buses) {
    if (bus.muted || bus.level <= 0) continue;
    Float64List? input;
    for (final (pcm, mix) in rendered) {
      final amount = mix.sendTo(bus.id) * mix.level;
      if (amount <= 0) continue;
      input ??= Float64List(length);
      for (var i = 0; i < pcm.length; i++) {
        input[i] += pcm[i] * amount;
      }
    }
    if (input == null) continue;
    final out = bus.fxChain.isEmpty
        ? input
        : applyFxChain(input, parseFxChain(bus.fxChain).chain, sampleRate);
    final g = math.cos(0.25 * math.pi) * bus.level;
    final n = out.length < length ? out.length : length;
    for (var i = 0; i < n; i++) {
      left[i] += out[i] * g;
      right[i] += out[i] * g;
    }
  }

  return ProjectMixdown(
    left: left,
    right: right,
    sampleRate: sampleRate,
    skipped: skipped,
  );
}

/// The already-existing source that renders this track's document, or null
/// when there is none.
ClipSource? _sourceFor(ProjectTrack track) {
  final doc = track.document;
  if (doc == null || !track.isReadable) return null;
  return switch (track.kind) {
    AppMode.tracker => doc is TrackerSong ? TrackerSource(doc) : null,
    AppMode.loop => doc is GrooveSpec ? GrooveSource(doc) : null,
    AppMode.score => doc is MultiPartScore ? ScoreSource(doc) : null,
    // WS-W1c: an audio track is a whole timeline, which already knows how to
    // render itself; wrapping it as a source keeps this switch uniform.
    AppMode.audio => doc is DawTimeline ? _TimelineSource(doc) : null,
    // Tab still has no direct PCM source — see the header.
    AppMode.tab => null,
  };
}

/// Renders an Audio Editor timeline, so a project mix can carry a recording.
class _TimelineSource implements ClipSource {
  const _TimelineSource(this.timeline);

  final DawTimeline timeline;

  @override
  Float64List render(int sampleRate) =>
      renderTimeline(timeline, sampleRate: sampleRate);

  @override
  Object get cacheKey => timeline;
}

String _whyNoSound(ProjectTrack track) {
  if (!track.isReadable) {
    return 'made by a newer version and kept as-is';
  }
  if (track.document == null) {
    return 'no document to play';
  }
  return switch (track.kind) {
    AppMode.tab => 'a tab needs an instrument chosen before it can sound',
    _ => 'the document is not the type this kind renders',
  };
}
