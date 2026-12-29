import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/tracker_engine.dart';
import 'package:comet_beat/core/audio/tracker_song.dart';
import 'package:comet_beat/core/interop/loop_tracker.dart';
import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/features/games/composition/groove_notation.dart';

/// Open enabled pitched parts on the original eighth-note grid. Each chord
/// voice needs its own monophonic channel. A saved instrument overrides the
/// synth preset on all of those channels, just as it does in Loop Studio.
TrackerSong? trackerSongFromGroove(LoopEngine engine) {
  final ids = pitchedGrooveTrackIds(engine).toList();
  if (ids.isEmpty) return null;
  final loop = engine.timing;
  final timing = TrackerTiming(
    rows: loop.totalSteps,
    meter: loop.meter,
    stepsPerBeat: kLoopStepsPerBeatGrid,
    tempoBpm: loop.tempoBpm,
    swing: loop.swing,
  );
  final tracks = {for (final track in engine.tracks) track.id: track};
  final channels = <TrackerChannel>[];
  for (final id in ids) {
    final synth = engine.instrumentFor(id)!;
    final voices = trackerChannelsFromLoopCells(
      engine.engravedCellsFor(id)!,
      timing,
      idPrefix: id,
      instrument:
          engine.trackVoice(id) ?? AdditiveInstrument(synth.name, synth),
    );
    final gain = tracks[id]!.gain * (engine.levels[id] ?? 1.0).clamp(0.0, 1.0);
    for (final voice in voices) {
      channels.add(
        TrackerChannel.derivedFrom(
          voice,
          id: 'part${channels.length + 1}',
          name: engine.trackName(id),
          cells: voice.cells,
          gain: gain / voices.length,
          pan: engine.panOf(id),
        ),
      );
    }
  }
  return TrackerSong.fromParts(
    channels: channels,
    timing: timing,
    patterns: [
      TrackerPattern(
        name: '00',
        cells: [for (final c in channels) List.of(c.cells)],
      ),
    ],
    order: const [0],
  )..scoreCredits = ScoreCredits.shared(engine.creditsForParts(ids).all);
}
