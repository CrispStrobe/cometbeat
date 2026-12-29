import 'dart:async';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:comet_beat/core/audio/play_along.dart';
import 'package:comet_beat/core/audio/play_along_backing.dart';
import 'package:comet_beat/core/audio/practice/practice_mix.dart';
import 'package:comet_beat/core/audio/transcription/separated_stem.dart';
import 'package:comet_beat/core/services/band_stream_player.dart';
import 'package:comet_beat/features/games/practice/stem_player.dart';
import 'package:flutter_test/flutter_test.dart';

class _Track implements PlayAlongAudioBacking {
  final clips = <(int, int?)>[];
  int stops = 0;
  Completer<void>? hold;

  @override
  Future<void> start({required Duration from, Duration? until}) async {
    clips.add((from.inMilliseconds, until?.inMilliseconds));
    await hold?.future;
  }

  @override
  Future<void> stop() async => stops++;
}

class _Mixer extends Fake implements BandStreamPlayer {
  final windows = <Float32List>[];
  int ends = 0;

  @override
  set onBuffering(void Function(bool)? value) {}

  @override
  Future<bool> start(
    int sampleRate, {
    int voices = 3,
    bool stereo = false,
  }) async =>
      true;

  @override
  void setVolume(int voice, double volume) {}

  @override
  void add(List<Float32List> perVoice) => windows.add(perVoice.single);

  @override
  void end() => ends++;

  @override
  Future<void> stop() async {}
}

const _chart = PlayAlongChart(
  name: 'Spacing',
  bpm: 60,
  notes: [
    TargetNote(midi: 69, startBeat: 0.25, beats: 0.5),
    TargetNote(midi: 69, startBeat: 1, beats: 1),
  ],
);

void main() {
  test('synth keeps rests and cuts both ends at the selected tempo', () {
    final events = accompanimentEvents(
      _chart,
      from: const Duration(milliseconds: 600),
      until: const Duration(milliseconds: 1300),
    );
    expect(
      events.map((e) => e.$1),
      [
        [69],
        <int>[],
        [69],
      ],
    );
    expect(events.map((e) => e.$2), [150, 250, 300]);
    final slow = accompanimentEvents(_chart.copyWith(bpm: 30));
    expect(slow.map((e) => e.$2), [500, 1000, 500, 2000]);
    final fractional = _chart.copyWith(bpm: 137);
    expect(
      accompanimentEvents(fractional).fold<int>(0, (n, e) => n + e.$2),
      fractional.totalMs.round(),
    );
  });

  test('tracks the count-in, rewinds, overshoot, and clearing mid-note',
      () async {
    final engine = PlayAlongEngine(_chart, leadInBeats: 1)..setLoop(0.25, 0.75);
    final track = _Track();
    final transport =
        BackingTransport(engine, track, onError: (e) => fail('$e'));
    Future<void> tick(double ms) async {
      engine.update(elapsedMs: ms, reading: PitchReading.silent());
      transport.update();
      await Future<void>.delayed(Duration.zero);
    }

    await tick(999);
    expect(track.clips, isEmpty);
    await tick(1000);
    await tick(1600);
    await tick(1750);
    await tick(2275);
    engine.setLoop(null, null);
    await tick(2300);
    await tick(2400);
    expect(track.clips, [(0, 750), (250, 750), (275, 750), (300, null)]);
    await transport.stop();
    expect(track.stops, 1);
  });

  test('coalesces slow starts and discards queued seeks on Stop', () async {
    final engine = PlayAlongEngine(_chart, leadInBeats: 0)..setLoop(0, 1);
    final track = _Track()..hold = Completer<void>();
    final transport =
        BackingTransport(engine, track, onError: (e) => fail('$e'));
    void tick(double ms) {
      engine.update(elapsedMs: ms, reading: PitchReading.silent());
      transport.update();
    }

    tick(0);
    tick(1000);
    tick(2000);
    tick(2100);
    expect(track.clips, [(0, 1000)]);
    track.hold!.complete();
    track.hold = Completer<void>();
    await Future<void>.delayed(Duration.zero);
    expect(track.clips, [(0, 1000), (100, 1000)]);
    tick(3000);
    final stopped = transport.stop();
    track.hold!.complete();
    await stopped;
    tick(4000);
    await transport.stop();
    expect(track.clips, hasLength(2));
    expect(track.stops, 1);
  });

  test('sub-500 ms recorded loop queues only the selected stereo frames',
      () async {
    final band = _Mixer();
    final samples = Float32List.fromList([0, 1, 2, 3, 4, 5]);
    final player = StemPlayer.source(
      StemListSource([SeparatedStem('test', samples, samples, 10)]),
      band: band,
    );
    addTearDown(player.stop);
    const from = Duration(milliseconds: 200);
    const until = Duration(milliseconds: 400);
    expect(await player.play(from: from, until: until), isTrue);
    expect(band.windows.single, [2, 2, 3, 3]);
    expect(band.ends, 1);
    expect(await player.play(from: until), isTrue);
    expect(band.windows.last, [4, 4, 5, 5]);
    expect(band.ends, 2);
    expect(await player.play(from: until, until: until), isFalse);
    expect(band.windows, hasLength(2));
  });
}
