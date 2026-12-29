import 'dart:async';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/aec_engine.dart';
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/features/games/composition/daw_selection.dart';
import 'package:comet_beat/features/games/composition/loop_capture.dart';
import 'package:comet_beat/features/games/composition/tab_editor.dart';
import 'package:comet_beat/features/games/composition/tracker_playback.dart';
import 'package:flutter_test/flutter_test.dart';

class _DelayedEngine implements AecEngine {
  final permission = Completer<void>();
  bool stopped = false;
  @override
  Future<void> start({int sampleRate = 44100, int frame = 256}) =>
      permission.future;
  @override
  Stream<Uint8List> get cleaned => const Stream.empty();
  @override
  void reference(Uint8List pcm16) => fail('A closed jam must never pump audio');
  @override
  Future<void> stop() async => stopped = true;
}

void main() {
  test('late microphone startup after navigation is released', () async {
    final engine = _DelayedEngine();
    final capture = LoopCapture();
    final pending =
        capture.start((_) {}, aec: engine, reference: Uint8List(20));
    expect(await capture.start((_) {}), isFalse);
    capture.dispose();
    engine.permission.complete();
    expect(await pending, isFalse);
    expect(engine.stopped, isTrue);
    expect(capture.usesAec, isFalse);
  });

  test('tracker retains the pattern offset across pause and clears it on stop',
      () {
    final clock = TrackerPlayback()
      ..play(song: true, fromMs: 1200)
      ..pause();
    expect(clock.paused, isTrue);
    expect(clock.elapsedMs, greaterThanOrEqualTo(1200));
    clock.resume();
    expect(clock.running, isTrue);
    clock.stop();
    expect(clock.elapsedMs, 0);
    expect(clock.song, isFalse);
  });

  test('tab rests clear the highlight and loops restart at the chosen bar', () {
    final cursor = TabPlayhead()
      ..reset(
        [
          ([60], 100),
          (<int>[], 50),
        ],
        4,
      );
    expect(cursor.highlight(99), {'t4'});
    expect(cursor.highlight(100), isEmpty);
    expect(cursor.totalMs, 150);
    cursor.reset(
      [
        ([62], 120),
      ],
      7,
    );
    expect(cursor.highlight(0), {'t7'});
  });

  test('split ignores stale targets and starts at the last clip', () {
    final timeline = DawTimeline(
      tracks: [
        DawTrack(
          clips: List.generate(
            3,
            (_) => Clip(source: SampleSource(Float64List(8))),
          ),
        ),
      ],
    );
    final selection = DawSelection();
    selection.clips.addAll(
      [(track: 0, index: 0), (track: 0, index: 2), (track: 1, index: 1)],
    );
    final order = <int>[];
    expect(selection.singleLane(timeline), 0);
    expect(
      selection.split(timeline, (_) => true, (clip) => order.add(clip.index)),
      isTrue,
    );
    expect(order, [2, 0]);
  });
}
