import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_timeline.dart' show kDawSampleRate;
import 'package:comet_beat/core/audio/synth.dart' show wavBytesStereo;
import 'package:comet_beat/core/audio/wav_io.dart';
import 'package:comet_beat/core/project/project.dart';
import 'package:comet_beat/core/project/project_link.dart';
import 'package:comet_beat/core/project/project_render.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:flutter/foundation.dart' show listEquals;

/// Monitors one live editor performance. Keep the original, unmixed buffer so
/// changing the console never rebuilds a score, advances a variation or applies
/// an insert twice. A new performance replaces the previous subscription.
class ProjectMonitor {
  ProjectService? _projects;
  void Function()? _refresh;

  void stop() {
    final refresh = _refresh;
    if (refresh != null) _projects?.removeListener(refresh);
    _refresh = null;
    _projects = null;
  }

  /// A gapless player receives a whole loop and seeks on its own clock.
  /// A one-shot player supplies [positionMs] to receive only the remainder.
  void playWav(
    Uint8List wav, {
    required ProjectService? projects,
    required ProjectLink? link,
    required void Function(Uint8List) emit,
    double Function()? positionMs,
  }) {
    final id = link?.trackId;
    if (projects == null || link?.live != true || id == null) {
      stop();
      emit(wav);
      return;
    }
    final input = readWavPcm16(wav);
    playPcm(
      wavToMonoFloat(input),
      projects: projects,
      trackId: id,
      sampleRate: input.sampleRate,
      emit: emit,
      positionMs: positionMs,
    );
  }

  /// The DAW already has float samples. Avoid an intermediate PCM16 clip.
  void playPcm(
    Float64List pcm, {
    required ProjectService projects,
    required String trackId,
    required void Function(Uint8List) emit,
    int sampleRate = kDawSampleRate,
    double Function()? positionMs,
    double startMs = 0,
  }) {
    stop();
    final performance = ProjectPerformance(trackId, pcm);
    ProjectTrackMix? previous;
    List<ProjectBus>? previousBuses;

    void refresh() {
      final project = projects.project;
      final track = project.track(trackId);
      final mix = track != null &&
              projectTrackAudible(
                track.mix,
                anySolo: project.tracks.any((t) => t.mix.soloed),
              )
          ? track.mix
          : null;
      final buses = [
        if (mix != null)
          for (final bus in project.buses)
            if (mix.sendTo(bus.id) > 0) bus,
      ];
      final initial = previousBuses == null;
      if (!initial && previous == mix && listEquals(previousBuses, buses)) {
        return;
      }
      previous = mix;
      previousBuses = buses;
      final output = renderProject(
        project,
        performance: performance,
        sampleRate: sampleRate,
      );
      final ms = initial ? startMs : positionMs?.call() ?? 0;
      final from = (ms * sampleRate / 1000).round().clamp(0, pcm.length);
      if (from == pcm.length) return;
      if (output.isSilent) {
        // Keep the player advancing while the strip is muted or excluded by solo.
        emit(
          wavBytesStereo(
            Int16List((pcm.length - from) * 2),
            sampleRate: sampleRate,
          ),
        );
      } else {
        emit(output.toWav(fromSample: from));
      }
    }

    _projects = projects;
    _refresh = refresh;
    projects.addListener(refresh);
    refresh();
  }
}
