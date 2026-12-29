import 'package:comet_beat/core/audio/beat_to_tracker.dart';
import 'package:comet_beat/core/audio/daw_sources.dart';
import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/synth.dart' show Drum, kSampleRate;
import 'package:comet_beat/core/audio/tracker_engine.dart';
import 'package:comet_beat/core/audio/tracker_replayer.dart';
import 'package:comet_beat/core/audio/tracker_song.dart';
import 'package:comet_beat/core/audio/tracker_song_codec.dart';
import 'package:comet_beat/core/interop/drum_tracker.dart';
import 'package:comet_beat/core/services/beat_bridge.dart';
import 'package:comet_beat/features/games/composition/groove_to_tracker.dart';
import 'package:comet_beat/features/games/composition/tracker_meter.dart';
import 'package:comet_beat/features/games/composition/tracker_notation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const part = TrackerTiming(tempoBpm: 137, rows: 12, stepsPerBeat: 2);
  test('legacy twelve-row parts stay in 4/4 and retain their clock', () {
    final json = trackerSongToJson(TrackerSong(timing: part));
    final timing = json['timing'] as Map<String, dynamic>;
    expect(timing.containsKey('meter'), isFalse);
    final old = trackerSongFromJson(json).timing;
    expect(old.meter, LoopMeter.fourFour);
    expect(old.totalMs, 12 * (60000 ~/ 137 ~/ 2));
    expect(TrackerMeter.fromTiming(old).rowsPerBar, 8);
    for (final invalid in [null, 34, '7/8']) {
      timing['meter'] = invalid;
      expect(
        () => trackerSongFromJson(json),
        throwsA(isA<TrackerSongCodecException>()),
      );
    }
  });

  test('a 12-step part in a 4/4 groove retains eight-row bars', () {
    final engine = LoopEngine();
    engine.enabled
      ..clear()
      ..add('bass');
    expect(engine.setTrackSteps('bass', 12), isTrue);
    final song = trackerSongFromGroove(engine)!;
    expect(song.timing.meter, LoopMeter.fourFour);
    expect(song.timing.rowsPerBar, 8);
    expect(song.rows, 48);
  });

  test('the Audio Editor distinguishes otherwise identical clocks', () {
    final song = TrackerSong(timing: part);
    final keys = <String>{};
    for (final meter in LoopMeter.values) {
      song.engine.timing = part.copyWith(meter: meter);
      keys.add(trackerCacheKey(song));
    }
    expect(keys, hasLength(3));
  });

  for (final meter in [LoopMeter.threeFour, LoopMeter.sixEight]) {
    group(meter.signature, () {
      test('Tracker pulse and bar lines follow the signature', () {
        final grid = TrackerMeter.fromTiming(part.copyWith(meter: meter));
        expect(grid.label, startsWith(meter.signature));
        expect(grid.rowsPerBar, 6);
        expect(grid.isBar(6), isTrue);
        expect(grid.isBar(8), isFalse);
        expect(
          [
            for (var i = 0; i < 12; i++)
              if (grid.isBeat(i)) i,
          ],
          meter == LoopMeter.threeFour ? [0, 2, 4, 6, 8, 10] : [0, 3, 6, 9],
        );
        final odd = TrackerMeter.fromTiming(
          part.copyWith(meter: meter, stepsPerBeat: 3),
        );
        expect(odd.isBar(9), isTrue);
        expect(odd.isBeat(9), isTrue);
      });

      test('137 BPM drum onsets survive playback, save and share', () {
        final loop = LoopTiming(tempoBpm: 137, meter: meter, swing: 0.3);
        final song = drumSongFromBeat(
          SharedBeat(
            rows: {
              Drum.kick: List.filled(12, false)..[11] = true,
            },
            velocities: {
              Drum.kick: List<double>.filled(12, 1)..[11] = 0.4,
            },
            meter: meter,
            tempoBpm: 137,
            swing: 0.3,
          ),
        );
        final restored = trackerSongFromToken(trackerSongToToken(song));
        final timing = restored.timing;
        expect(timing.meter, meter);
        expect(timing.stepsPerBeat, 2);
        expect(timing.swing, meter == LoopMeter.sixEight ? 0 : 0.3);
        expect(timing.totalMs, loop.totalMs);
        expect(timing.rowAtMs(loop.totalMs), 0);
        final rendered = replaySong(restored);
        final map = resolveTimingMap(restored);
        expect(rendered.pcm, hasLength(loop.totalSamples));
        for (var i = 0; i < 12; i++) {
          final ms = loop.boundaryMs(i);
          expect(timing.rowAtMs(ms), i);
          expect(timing.rowAtMs(loop.boundaryMs(i + 1) - 1), i);
          expect(timing.stepStartSample(i), ms * kSampleRate ~/ 1000);
          expect(rendered.timing[i].startMs, ms);
          expect(map[i].startMs, ms);
        }
        final last = loop.boundaryMs(11) * kSampleRate ~/ 1000;
        expect(rendered.pcm.take(last).every((v) => v == 0), isTrue);
        expect(rendered.pcm.skip(last).any((v) => v != 0), isTrue);
        final back = sharedBeatFromTrackerSong(restored).beat!;
        expect(back.meter, meter);
        expect(back.rows[Drum.kick]!.last, isTrue);
        expect(back.velocityAt(Drum.kick, 11), 0.4);
      });

      test('a drum clip keeps trailing silent bars and ghost notes', () {
        final timing = LoopTiming(tempoBpm: 137, meter: meter, bars: 4);
        const pattern = DrumRowsPattern(
          {
            Drum.kick: [true],
          },
          velocities: {
            Drum.kick: [0.25],
          },
        );
        final song = drumSongFromClip(pattern, timing);
        expect(song.timing.totalSamples, timing.totalSamples);
        final shared = sharedBeatFromTrackerSong(song).beat!;
        expect(shared.meter, meter);
        expect(shared.steps, 24);
        expect(shared.velocityAt(Drum.kick, 0), 0.25);
        expect(shared.rows[Drum.kick]!.skip(1), everyElement(isFalse));
      });

      test('groove transfers preserve the last note and notated bars', () {
        final engine = LoopEngine(meter: meter, tempoBpm: 137);
        engine.setUserTrack(const [
          PatternCell(steps: 11),
          PatternCell(midis: [67], steps: 1, velocity: 0.4),
        ]);
        engine.enabled
          ..clear()
          ..add(LoopEngine.userTrackId);
        final song = trackerSongFromGroove(engine)!;
        expect(song.timing.meter, meter);
        expect(song.timing.totalSamples, engine.timing.totalSamples);
        expect(song.channels.single.cells[11].midi, 67);
        expect(song.channels.single.cells[11].volume, 0.4);
        final score = trackerChannelToScore(song.channels.single, song.timing);
        expect(score.timeSignature?.beats, meter.numerator);
        expect(score.timeSignature?.beatUnit, meter.denominator);
        expect(score.measures, hasLength(2));
      });
    });
  }
}
