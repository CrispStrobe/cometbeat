import 'package:comet_beat/core/audio/crisp_dsp/envelope.dart';
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/audio/synth.dart' show kSampleRate;
import 'package:comet_beat/core/audio/tracker_engine.dart';
import 'package:comet_beat/core/audio/tracker_song.dart';
import 'package:comet_beat/core/audio/tracker_song_codec.dart'
    show kMaxTrackerRows;
import 'package:comet_beat/core/services/daw_service.dart';

/// Render from project zero so a late entrance stays late. The tracker grid
/// determines only when playback loops, never where individual clips start.
TrackerSong? trackerSongFromLane(DawService daw, int index) {
  final tracks = daw.timeline.tracks;
  if (index < 0 || index >= tracks.length) return null;
  final lane = tracks[index];
  if (lane.muted || !lane.clips.any((clip) => !clip.muted)) return null;

  final mix = daw.bakeTrackStereo(index);
  if (!mix.left.any((v) => v != 0) && !mix.right.any((v) => v != 0)) {
    return null;
  }
  assert(kDawSampleRate == kSampleRate);
  final tempo = daw.bpm.round();
  final stepMs = TrackerTiming(tempoBpm: tempo).stepMs;
  final rows = (mix.left.length * 1000 / (kSampleRate * stepMs)).ceil();
  if (rows > kMaxTrackerRows) return null;

  // Separate bounces of a lane can have identical names, notes and durations
  // but different PCM. Give each a fresh instrument identity for the DAW cache.
  final sample = SampleInstrument(
    'lane-${DateTime.now().microsecondsSinceEpoch}',
    mix.left,
    sampleRight: mix.right,
    normalize: false,
    envelope: Envelope.none,
  );
  final pattern = TrackerPattern.empty(name: lane.name, channels: 1, rows: rows)
    ..cells[0][0] = TrackerCell(midi: sample.baseMidi);
  return TrackerSong.fromParts(
    channels: [
      TrackerChannel(
        id: 'lane',
        name: lane.name,
        rows: rows,
        instrument: sample,
        gain: 1,
      ),
    ],
    timing: TrackerTiming(tempoBpm: tempo, rows: rows),
    patterns: [pattern],
    order: [0],
    stereoOutput: true,
  )..scoreCredits = ScoreCredits.shared([
      for (final clip in lane.clips)
        if (!clip.muted) ...clip.credits,
    ]);
}
