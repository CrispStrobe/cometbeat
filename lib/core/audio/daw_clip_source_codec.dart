// lib/core/audio/daw_clip_source_codec.dart
//
// C1 — what a clip IS, not just what it sounded like.
//
// The DAW's timeline is a "vector, not bitmap" arranger: a clip holds a MODEL
// (a tracker song, a groove spec, a drum grid, engraved music) and the mix is
// rasterized on demand. Saving, however, baked every clip to PCM — so the whole
// design survived exactly until the user pressed Save. Reopen a project and the
// tracker song you spent an hour on is a waveform: it still plays, it can still
// be trimmed and faded, but "Open in Tracker" is gone and so is every other
// editor. That is the single biggest hole in the five-mode interop promise, and
// it is what this file closes.
//
// The approach is deliberately NOT a new serialization format. Every source type
// already has a codec that something else depends on — the Tracker's song JSON,
// the Loop Mixer's `GrooveSpec` (its share token is that JSON), MusicXML for
// engraved music — so this is a dispatch over the codecs that exist, plus a
// `kind` tag to route them back. Nothing here knows how to encode music; it
// knows which encoder owns each kind.
//
// Two rules that keep it honest:
//
//   * **A source that cannot be encoded is not an error.** It simply gets no
//     entry, and the project's baked PCM carries it as before. New source types
//     therefore degrade to the old behaviour instead of breaking saves.
//   * **A source that cannot be DECODED is not an error either.** A project
//     written by a newer build, a corrupt entry, a codec that has moved on — all
//     fall back to the PCM that is still in the file. Losing editability is bad;
//     losing the audio would be much worse.
//
// Pure Dart, no Flutter.

import 'dart:convert';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_sources.dart';
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/audio/loop_engine.dart'
    show
        DrumRowsPattern,
        GrooveSpec,
        LoopMeter,
        LoopTiming,
        kMaxTempoBpm,
        kMinTempoBpm;
import 'package:comet_beat/core/audio/synth.dart' show Drum;
import 'package:comet_beat/core/audio/tracker_instrument_codec.dart'
    show instrumentFromJson, instrumentToJson, isSerializableInstrument;
import 'package:comet_beat/core/audio/tracker_song_codec.dart'
    show trackerSongFromJson, trackerSongToJson;
import 'package:comet_beat/core/notation/musicxml_import.dart';
import 'package:crisp_notation/crisp_notation.dart' show multiPartToMusicXml;

/// The tag that routes a stored source back to its codec.
///
/// These strings are an ON-DISK representation: rename one and every project
/// saved before the rename loses its models (silently, falling back to PCM).
/// Add, never rename.
abstract final class ClipSourceKind {
  static const tracker = 'tracker';
  static const meteredTracker = 'meteredTracker';
  static const groove = 'groove';
  // Older decoders must use the rendered take instead of restoring a dry
  // model and seeding its cache with processed audio.
  static const grooveWithFx = 'grooveWithFx';
  static const meteredGrooveWithFx = 'meteredGrooveWithFx';
  static const meteredGroove = 'meteredGroove';
  static const drum = 'drum';

  // Older decoders assume 4/4. An unfamiliar kind makes them use the baked
  // audio instead of silently shifting barlines and truncating the grid.
  static const meteredDrum = 'meteredDrum';
  static const score = 'score';
  // Older readers play the baked clip instead of opening a voiced score
  // as a default piano and caching that instrument's audio under its key.
  static const voicedScore = 'voicedScore';
  static const bakedScore = 'bakedScore';
}

/// Encode [source] as a restorable model, or null when it has none.
///
/// Null is the normal answer for a [SampleSource]: a recording or a bounce IS
/// its audio, so the PCM the project already stores is the whole truth and a
/// second copy would be waste.
Map<String, dynamic>? clipSourceToJson(ClipSource source) {
  if (source is TrackerSource) {
    return {
      'kind': source.song.timing.meter == LoopMeter.fourFour
          ? ClipSourceKind.tracker
          : ClipSourceKind.meteredTracker,
      'data': trackerSongToJson(source.song),
    };
  }
  if (source is GrooveSource) {
    final metered = source.spec.meter != LoopMeter.fourFour;
    final hasFx = source.masterFxChain.isNotEmpty;
    return {
      'kind': switch ((metered, hasFx)) {
        (false, false) => ClipSourceKind.groove,
        (true, false) => ClipSourceKind.meteredGroove,
        (false, true) => ClipSourceKind.grooveWithFx,
        (true, true) => ClipSourceKind.meteredGrooveWithFx,
      },
      'data': source.spec.toJson(),
      if (hasFx)
        'masterFx': [for (final fx in source.masterFxChain) fx.toJson()],
    };
  }
  if (source is DrumSource) {
    return {
      'kind': source.timing.meter == LoopMeter.fourFour
          ? ClipSourceKind.drum
          : ClipSourceKind.meteredDrum,
      'data': {
        'rows': {
          for (final entry in source.pattern.rows.entries)
            entry.key.name: entry.value.map((on) => on ? 1 : 0).toList(),
        },
        if (source.pattern.velocities case final velocities?)
          'velocities': {
            for (final entry in velocities.entries) entry.key.name: entry.value,
          },
        'timing': {
          'tempoBpm': source.timing.tempoBpm,
          'swing': source.timing.swing,
          'bars': source.timing.bars,
          if (source.timing.meter != LoopMeter.fourFour)
            'meter': source.timing.meter.signature,
        },
      },
    };
  }
  if (source is ScoreSource) {
    // MusicXML rather than a private encoding: it is the format the Workshop
    // already reads and writes, so a project's music stays openable by every
    // route that accepts a score — including outside this app.
    final voice = source.instrument;
    // Keep the editable score for external SoundFonts. Their bank cannot
    // be embedded by the tracker codec, so the project retains the take.
    final embedded = voice != null && isSerializableInstrument(voice);
    return {
      'kind': embedded
          ? ClipSourceKind.voicedScore
          : source.usesSavedAudio || voice != null
              ? ClipSourceKind.bakedScore
              : ClipSourceKind.score,
      if (embedded) 'instrument': instrumentToJson(voice),
      'quarterMs': source.quarterMs,
      'data': multiPartToMusicXml(source.score),
    };
  }
  return null;
}

/// Rebuild a source from [raw], or null when it cannot be restored.
///
/// Never throws: a caller has PCM to fall back on, and a project that refuses to
/// open because one clip's model went stale would be a far worse outcome than
/// one clip arriving as audio.
ClipSource? clipSourceFromJson(Object? raw, {Float64List? savedAudio}) {
  if (raw is! Map) return null;
  final kind = raw['kind'];
  final data = raw['data'];
  if (kind is! String) return null;
  try {
    switch (kind) {
      case ClipSourceKind.tracker:
      case ClipSourceKind.meteredTracker:
        if (data is! Map) return null;
        final song = trackerSongFromJson(Map<String, dynamic>.from(data));
        final metered = song.timing.meter != LoopMeter.fourFour;
        if (metered != (kind == ClipSourceKind.meteredTracker)) return null;
        return TrackerSource(song);
      case ClipSourceKind.groove:
      case ClipSourceKind.meteredGroove:
      case ClipSourceKind.grooveWithFx:
      case ClipSourceKind.meteredGrooveWithFx:
        if (data is! Map) return null;
        final spec = GrooveSpec.fromEnvelope(
          data,
          metered: kind == ClipSourceKind.meteredGroove ||
              kind == ClipSourceKind.meteredGrooveWithFx,
        );
        if (spec == null) return null;
        final hasFx = kind == ClipSourceKind.grooveWithFx ||
            kind == ClipSourceKind.meteredGrooveWithFx;
        if (!hasFx) return GrooveSource(spec);
        final rack = raw['masterFx'];
        if (rack is! List || rack.isEmpty) return null;
        final chain = <FxSpec>[];
        for (final stage in rack) {
          final fx = FxSpec.fromJson(stage);
          if (fx == null) return null;
          chain.add(fx);
        }
        return GrooveSource(spec, masterFxChain: chain);
      case ClipSourceKind.drum:
      case ClipSourceKind.meteredDrum:
        if (data is! Map) return null;
        return _drumFromJson(data, metered: kind == ClipSourceKind.meteredDrum);
      case ClipSourceKind.score:
      case ClipSourceKind.voicedScore:
      case ClipSourceKind.bakedScore:
        if (data is! String) return null;
        final quarterMs = raw['quarterMs'];
        if (quarterMs != null &&
            (quarterMs is! num || !quarterMs.isFinite || quarterMs < 1)) {
          return null;
        }
        final voice = raw['instrument'];
        if (kind == ClipSourceKind.voicedScore && voice is! Map) return null;
        if (kind != ClipSourceKind.voicedScore && voice != null) return null;
        final clock = quarterMs is num ? quarterMs.toInt() : 500;
        final score = readMusicXmlParts(data);
        if (kind == ClipSourceKind.bakedScore) {
          if (savedAudio == null) return null;
          return ScoreSource.withSavedAudio(
            score,
            savedAudio,
            quarterMs: clock,
          );
        }
        return ScoreSource(
          score,
          quarterMs: clock,
          instrument: voice is Map
              ? instrumentFromJson(Map<String, dynamic>.from(voice))
              : null,
        );
    }
  } catch (_) {
    // A codec that rejects its own older output, a truncated entry, a format
    // that has moved on — all mean "no model", not "no project".
    return null;
  }
  return null;
}

DrumSource? _drumFromJson(Map<dynamic, dynamic> data, {required bool metered}) {
  final raw = data['timing'];
  final timing = raw is Map ? raw : const {};
  final signature = timing['meter'];
  final meter = signature == null && !metered
      ? LoopMeter.fourFour
      : LoopMeter.fromSignature(signature);
  if (meter == null) return null;

  // Decode timing before sizing rows. Drum Kit supports up to eight bars.
  // Bad dimensions must never allocate an unbounded grid from project data.
  final bars = timing['bars'] ?? 2;
  final bpm = timing['tempoBpm'] ?? 100;
  final swing = timing['swing'] ?? 0;
  if (bars is! int ||
      bars < 1 ||
      bars > 8 ||
      bpm is! int ||
      bpm < kMinTempoBpm ||
      bpm > kMaxTempoBpm ||
      swing is! num ||
      !swing.isFinite ||
      swing < 0 ||
      swing > 0.6) {
    return null;
  }
  final clock = LoopTiming(
    tempoBpm: bpm,
    swing: swing.toDouble(),
    bars: bars,
    meter: meter,
  );
  final width = clock.totalSteps;
  final rowsJson = data['rows'];
  if (rowsJson is! Map) return null;
  final drumsByName = {for (final drum in Drum.values) drum.name: drum};
  final rows = <Drum, List<bool>>{};
  for (final entry in rowsJson.entries) {
    final drum = drumsByName[entry.key];
    final steps = entry.value;
    if (drum == null || steps is! List) continue;
    rows[drum] = [
      for (var i = 0; i < width; i++)
        i < steps.length && steps[i] != 0 && steps[i] != false,
    ];
  }
  if (rows.isEmpty) return null;

  Map<Drum, List<double>>? velocities;
  final velocitiesJson = data['velocities'];
  if (velocitiesJson is Map) {
    velocities = {};
    for (final entry in velocitiesJson.entries) {
      final drum = drumsByName[entry.key];
      final values = entry.value;
      if (drum == null || values is! List) continue;
      velocities[drum] = List.generate(width, (i) {
        final v = i < values.length ? values[i] : null;
        return v is num && v.isFinite ? v.toDouble().clamp(0.0, 1.0) : 1.0;
      });
    }
    if (velocities.isEmpty) velocities = null;
  }

  return DrumSource(DrumRowsPattern(rows, velocities: velocities), clock);
}

/// A stable text form of an encoded source, for tests and debugging.
String clipSourceDebugString(ClipSource source) {
  final json = clipSourceToJson(source);
  return json == null ? '${source.runtimeType}(no model)' : jsonEncode(json);
}
