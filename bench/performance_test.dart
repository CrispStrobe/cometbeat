// Run explicitly with flutter test bench/performance_test.dart. Keep noisy
// wall-clock assertions off shared CI runners.
import 'dart:io';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_project_codec.dart';
import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/interop/app_mode.dart';
import 'package:comet_beat/core/project/project.dart';
import 'package:comet_beat/core/services/project_store.dart';
import 'package:comet_beat/core/storage/database_io.dart';
import 'package:comet_beat/core/storage/learner_data.dart';
import 'package:comet_beat/features/workshop/model/score_import.dart';
import 'package:comet_beat/shared/music_io/score_export.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> measure(
  String name,
  int limitMs,
  Future<void> Function() task,
) async {
  await task();
  final samples = <int>[];
  for (var i = 0; i < 5; i++) {
    final clock = Stopwatch()..start();
    await task();
    samples.add(clock.elapsedMicroseconds);
  }
  samples.sort();
  final median = samples[2] / 1000;
  // ignore: avoid_print
  print('$name median ${median.toStringAsFixed(2)} ms (budget $limitMs ms)');
  expect(median, lessThan(limitMs), reason: name);
}

void main() {
  test('render, interchange and project loading budgets', () async {
    await measure('loop render', 650, () async {
      // A repeated render on one engine would time only its WAV cache.
      final loop = LoopEngine()..enabled.addAll(['drums', 'bass', 'melody']);
      expect(loop.renderLoop().length, greaterThan(44100));
    });
    final score = Score(
      clef: Clef.treble,
      measures: [
        for (var bar = 0; bar < 128; bar++)
          Measure([
            RestElement(NoteDuration.whole, id: 'rest-$bar'),
          ]),
      ],
    );
    final input = ScoreExport(score: score, names: const ['Part']);
    final xml = await ExportFormat.musicxml.bytes(input);
    await measure('MusicXML import', 200, () async {
      expect(importScore('score.musicxml', xml).measures, hasLength(128));
    });
    await measure('MusicXML export', 100, () async {
      expect((await ExportFormat.musicxml.bytes(input)).length, xml.length);
    });
    registerAudioProjectCodec();
    final dir = Directory.systemTemp.createTempSync('comet-bench');
    LearnerData.database = FileLearnerDatabase(dir);
    addTearDown(() {
      LearnerData.database!.close();
      LearnerData.database = null;
      dir.deleteSync(recursive: true);
    });
    // This opt-in flutter_test benchmark lives outside test/.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final store = ProjectStore(await SharedPreferences.getInstance());
    final clip = Clip(source: SampleSource(Float64List(44100 * 30)));
    await store.save(
      'session',
      Project(
        tracks: [
          ProjectTrack(
            id: 'audio',
            kind: AppMode.audio,
            document: DawTimeline(
              tracks: [
                DawTrack(clips: [clip]),
              ],
            ),
          ),
        ],
      ),
    );
    await measure('30 s project load', 600, () async {
      final audio =
          (await store.open('session'))!.tracks.single.document as DawTimeline;
      expect(
        (audio.tracks.single.clips.single.source as SampleSource).pcm,
        hasLength(44100 * 30),
      );
    });
  });
}
