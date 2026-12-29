import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_sources.dart' show trackerCacheKey;
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/audio/tracker_engine.dart';
import 'package:comet_beat/core/audio/tracker_song_codec.dart';
import 'package:comet_beat/core/audio/wav_io.dart';
import 'package:comet_beat/core/interop/daw_lane.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/features/games/composition/advanced_tracker_screen.dart';
import 'package:comet_beat/features/games/composition/daw_screen.dart';
import 'package:flutter/material.dart' hide Clip;
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

const _first = LicensedWork(title: 'Left', license: 'CC BY 4.0');
const _second = LicensedWork(title: 'Right', license: 'CC BY-SA 4.0');

int _frame(int ms) => ms * kDawSampleRate ~/ 1000;

DawService _session() {
  final daw = DawService()..setBpm(119.7);
  final pcm = Float64List(_frame(100))..fillRange(0, _frame(100), .8);
  pcm.fillRange(_frame(20), _frame(70), .2);
  final source = SampleSource(pcm);
  daw.timeline.buses.add(DawBus(name: 'Return'));
  final lane = daw.timeline.tracks.first;
  lane.busSends[0] = .5;
  lane.clips.addAll([
    Clip(
      source: source,
      startMs: 100,
      trimStartMs: 20,
      trimEndMs: 70,
      pan: -1,
      provenance: _first,
    ),
    Clip(
      source: source,
      startMs: 300,
      trimStartMs: 20,
      trimEndMs: 70,
      pan: 1,
      provenance: _second,
    ),
  ]);
  daw.timeline.tracks.last.clips.add(Clip(source: source));
  return daw;
}

void main() {
  test('two trimmed clips retain offsets, stereo, send and credits on reopen',
      () {
    final daw = _session();
    final song = trackerSongFromLane(daw, 0)!;
    final sample = song.channels.single.instrument as SampleInstrument;
    final stem = daw.bakeTrackStereo(0);
    expect(sample.sample, orderedEquals(stem.left));
    expect(sample.sampleRight, orderedEquals(stem.right));
    expect(sample.sample.length, _frame(350));
    expect(sample.sample[_frame(100)], closeTo(.3, 1e-8));
    expect(sample.sampleRight![_frame(300)], closeTo(.3, 1e-8));
    expect(song.timing.tempoBpm, 120);
    expect(song.rows, 3);
    expect(
      song.timing.totalSamples,
      greaterThanOrEqualTo(sample.sample.length),
    );

    final saved = trackerSongFromJsonString(trackerSongToJsonString(song));
    expect(saved.scoreCredits.all, [_first, _second]);
    expect(saved.stereoOutput, isTrue);
    for (final bytes in [
      saved.renderCurrentPatternWav(),
      saved.renderSongWav(),
    ]) {
      final wav = readWavPcm16(bytes);
      expect(wav.channels, 2);
      int at(int ms, int side) => wav.samples[_frame(ms) * 2 + side];
      expect(at(120, 0), greaterThan(0));
      expect(at(120, 1), 0);
      expect(at(320, 0), 0);
      expect(at(320, 1), greaterThan(0));
      for (final ms in [50, 150, 200, 290, 360]) {
        expect(at(ms, 0), 0);
        expect(at(ms, 1), 0);
      }
    }
    daw.timeline.tracks.first.gain = .5;
    final quieter = trackerSongFromLane(daw, 0)!;
    expect(trackerCacheKey(quieter), isNot(trackerCacheKey(song)));
    expect(sample.sample[_frame(100)], closeTo(.3, 1e-8));
  });

  test('a right-only lane plays and credits just the audible clips', () {
    final daw = _session();
    final clips = daw.timeline.tracks.first.clips;
    clips[0] = clips.first.copyWith(muted: true);
    clips[1] = clips.last.copyWith(
      source: StereoSampleSource(
        Float64List(_frame(100)),
        Float64List(_frame(100))..[_frame(40)] = .2,
      ),
    );
    final song = trackerSongFromLane(daw, 0)!;
    final sample = song.channels.single.instrument as SampleInstrument;
    expect(song.scoreCredits.all, [_second]);
    expect(sample.sample.every((v) => v == 0), isTrue);
    expect(sample.sampleRight![_frame(320)], closeTo(.3, 1e-8));
  });

  test('empty, muted and silent lanes do not open a blank song', () {
    final daw = DawService();
    expect(trackerSongFromLane(daw, 0), isNull);
    final lane = daw.timeline.tracks.first;
    lane.clips.add(Clip(source: SampleSource(Float64List(100))));
    expect(trackerSongFromLane(daw, 0), isNull);
    lane.clips.addAll(_session().timeline.tracks.first.clips);
    lane.muted = true;
    expect(trackerSongFromLane(daw, 0), isNull);
  });

  testWidgets('cancel keeps the lane intact, confirm opens a detached copy',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final daw = _session();
    await pumpGame(
      tester,
      const DawScreen(),
      extraProviders: [ChangeNotifierProvider<DawService>.value(value: daw)],
    );
    await tester.pumpAndSettle();
    final before = daw.saveProject();
    final undo = daw.canUndo;
    final tracker = find.byType(AdvancedTrackerScreen);
    Future<void> tap(String key) async {
      final button = find.byKey(Key(key));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('A').first);
    await tester.pumpAndSettle();
    await tap('daw-send-lane-tracker');
    expect(find.textContaining('one stereo sample'), findsOneWidget);
    expect(tracker, findsNothing);
    await tap('daw-lane-cancel');
    expect(tracker, findsNothing);
    expect(daw.saveProject(), before);
    expect(daw.canUndo, undo);

    await tap('daw-send-lane-tracker');
    await tester.tap(find.byKey(const Key('daw-lane-confirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    final screen = tester.widget<AdvancedTrackerScreen>(tracker);
    expect(screen.onReturnToDaw, isNull);
    final copy = screen.initialSong!;
    expect(copy.channels.single.name, 'A');
    (copy.channels.single.instrument as SampleInstrument)
        .sample
        .fillRange(0, _frame(350), 0);
    expect(daw.saveProject(), before);
    expect(daw.canUndo, undo);
  });
}
