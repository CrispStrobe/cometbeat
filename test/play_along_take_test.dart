import 'dart:convert';
import 'dart:math';

import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:comet_beat/core/audio/play_along.dart';
import 'package:comet_beat/core/audio/play_along_take.dart';
import 'package:comet_beat/core/services/learner_scope.dart';
import 'package:comet_beat/core/services/progress_service.dart';
import 'package:comet_beat/features/games/playalong/take_report.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

PitchReading _pitch(double cents) => PitchReading(
      frequency: 440 * pow(2, cents / 1200).toDouble(),
      clarity: 1,
      a4: 440,
    );

const _chart = PlayAlongChart(
  name: 'Two attacks',
  bpm: 60,
  notes: [
    TargetNote(midi: 69, startBeat: 0, beats: 1),
    TargetNote(midi: 69, startBeat: 1, beats: 1),
  ],
);

PlayAlongEngine _play({double tolerance = 25}) {
  final engine = PlayAlongEngine(
    _chart,
    leadInBeats: 0,
    centsTolerance: tolerance,
  );
  for (final (ms, cents) in [(0, 30.0), (250, -30.0), (500, 100.0)]) {
    engine.update(elapsedMs: ms.toDouble(), reading: _pitch(cents));
  }
  for (final ms in [750.0, 1000.0, 2000.0]) {
    engine.update(elapsedMs: ms, reading: PitchReading.silent());
  }
  return engine;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the boundary grades the last note before sampling the next pass', () {
    final engine = PlayAlongEngine(
      _chart,
      leadInBeats: 0,
      collectLoopPasses: true,
    )..setLoop(0, 2);
    engine.update(elapsedMs: 0, reading: _pitch(-20));
    engine.update(elapsedMs: 1000, reading: _pitch(30));
    engine.update(elapsedMs: 2000, reading: PitchReading.silent());
    final first = engine.lastPass!;
    expect(first.hits, 2);
    expect(first.notes.last.signedCents, closeTo(30, 1e-8));
    expect(engine.notes.last.result, NoteResult.pending);
    expect(engine.previousPass, isNull);
    engine.update(elapsedMs: 3000, reading: _pitch(-8));
    engine.update(elapsedMs: 4000, reading: _pitch(12));
    final second = engine.lastPass!;
    expect(second.number, 2);
    expect(second.hits, 1);
    expect(second.notes.first.signedCents, isNull);
    expect(second.notes.last.signedCents, closeTo(-8, 1e-8));
    expect(engine.previousPass, first);
    expect(engine.notes.first.avgCents, closeTo(12, 1e-8));
    final take = PlayAlongTake.loop(engine, second, a4: 440);
    final old = PlayAlongTake.loop(engine, first, a4: 440);
    expect(take.csv(previous: old), contains('previous,2,1.0,'));
    expect(take.csv(previous: old), contains('current,1,0.0,'));
    engine.reset();
    expect(engine.lastPass, isNull);
    expect(engine.previousPass, isNull);
    expect(take.notes.last.signedCents, closeTo(-8, 1e-8));
  });

  test('late selection, skipped notes and clock jumps do not invent passes',
      () {
    final engine = PlayAlongEngine(
      _chart,
      leadInBeats: 0,
      collectLoopPasses: true,
    );
    void sample(double ms) => engine.update(
          elapsedMs: ms,
          reading: PitchReading.silent(),
        );
    sample(500);
    engine.setLoop(0, 2);
    sample(1500);
    sample(2000);
    expect(engine.lastPass, isNull);
    sample(4000); // No scoring frame for the second note.
    expect(engine.lastPass, isNull);
    sample(5000);
    sample(6000); // A complete pass of silence counts as two misses.
    expect(engine.lastPass!.hits, 0);
    expect(engine.lastPass!.number, 1);
    sample(7000);
    sample(20000000);
    expect(engine.currentBeat, closeTo(0, 1e-8));
    expect(engine.lastPass!.number, 1);
    engine.setLoop(1, 2);
    expect(engine.lastPass, isNull);
    sample(20001000);
    sample(20002000);
    expect(engine.lastPass!.notes.single.beat, 1);
    engine.setLoop(null, null);
    expect(engine.lastPass, isNull);
  });

  test('selecting a past note skips the partial repetition after rewind', () {
    final engine = PlayAlongEngine(
      _chart,
      leadInBeats: 0,
      collectLoopPasses: true,
    );
    void sample(double ms) => engine.update(elapsedMs: ms, reading: _pitch(0));
    sample(1400);
    engine.setLoop(0, 1);
    sample(1500);
    expect(engine.currentBeat, 0.5);
    expect(engine.notes.last.avgCents, isNull);
    sample(2000);
    expect(engine.lastPass, isNull);
    sample(3000);
    expect(engine.lastPass!.number, 1);
    expect(engine.lastPass!.hits, 1);
    engine.setLoop(null, null);
    engine.update(elapsedMs: 4000, reading: PitchReading.silent());
    sample(5000);
    expect(engine.finished, isTrue);
    expect(engine.notes.last.result, NoteResult.missed);
  });

  test('the adjacent note stays outside a fractional loop boundary', () {
    const chart = PlayAlongChart(
      name: 'Adjacent notes',
      bpm: 60,
      notes: [
        TargetNote(midi: 69, startBeat: 0.1, beats: 0.2),
        TargetNote(midi: 69, startBeat: 0.3, beats: 0.2),
      ],
    );
    final engine = PlayAlongEngine(
      chart,
      leadInBeats: 0,
      collectLoopPasses: true,
    )..setLoop(0.1, chart.notes.first.endBeat);
    engine.update(elapsedMs: 100, reading: _pitch(0));
    engine.update(elapsedMs: 300, reading: _pitch(0));
    expect(engine.lastPass!.notes.single.beat, 0.1);
    expect(engine.currentBeat, 0.1);
    expect(engine.activeIndex, 0);
    expect(engine.notes.last.result, NoteResult.pending);
  });

  test('fractional beat lengths preserve the last note on every pass', () {
    for (final bpm in [60, 73, 90, 110, 120, 125, 137]) {
      final engine = PlayAlongEngine(
        _chart.copyWith(bpm: bpm),
        leadInBeats: 0,
        collectLoopPasses: true,
      )..setLoop(0, 2);
      for (var i = 0; i <= 12; i++) {
        engine.update(
          elapsedMs: i * engine.chart.beatMs,
          reading: _pitch(0),
        );
      }
      expect(engine.lastPass!.number, 6, reason: '$bpm BPM');
      expect(engine.lastPass!.hits, 2);
      expect(engine.currentBeat, 0);
    }
  });

  test('signed and absolute errors distinguish unstable pitch from silence',
      () {
    final engine = _play();
    final take = PlayAlongTake.completed(engine, a4: 440);
    engine.reset();
    expect(take.notes.first.signedCents, closeTo(0, 1e-8));
    expect(take.notes.first.absoluteCents, closeTo(30, 1e-8));
    expect(take.notes.first.coverage, 0.5);
    expect(take.notes.first.hit, isFalse);
    expect(take.notes.last.coverage, 0);
    expect(take.notes.last.signedCents, isNull);
    expect(take.notes.last.absoluteCents, isNull);
    expect(engine.notes.first.meanAbsoluteCents, isNull);
    expect(engine.notes.first.measuredCoverage, 0);
    expect(() => PlayAlongTake.completed(engine, a4: 440), throwsStateError);
  });

  test('the live coach and easy scoring agree across the semitone midpoint',
      () {
    final engine = _play(tolerance: 70);
    final target = _chart.notes.first;
    expect(engine.targetCents(_pitch(60), target), closeTo(60, 1e-8));
    expect(engine.targetCents(_pitch(-60), target), closeTo(-60, 1e-8));
    expect(engine.targetCents(_pitch(100), target), isNull);
    expect(engine.targetCents(PitchReading.silent(), target), isNull);
  });

  test('only matching passages and settings share a report', () {
    final take = PlayAlongTake.completed(_play(), a4: 440);
    final restored = PlayAlongTake.tryRead(jsonDecode(jsonEncode(take)))!;
    expect(restored.notes, take.notes);
    expect(restored.comparableTo(take), isTrue);
    for (final change in [
      {'bpm': 61},
      {'a4': 442},
      {'tolerance': 70},
      {'octaves': true},
      {'hitCoverage': 0.5},
    ]) {
      final other = PlayAlongTake.tryRead({...take.toJson(), ...change})!;
      expect(other.comparableTo(take), isFalse);
      expect(take.csv(previous: other), isNot(contains('previous,')));
    }
    final altered = jsonDecode(jsonEncode(take)) as Map<String, dynamic>;
    final rows = altered['notes'] as List<dynamic>;
    (rows.first as List<dynamic>)[0] = 68;
    expect(PlayAlongTake.tryRead(altered)!.comparableTo(take), isFalse);
    final csv = const LineSplitter().convert(take.csv(previous: restored));
    expect(csv, hasLength(5));
    expect(csv[1], startsWith('previous,1,'));
    expect(csv[3], startsWith('current,1,'));
    expect(csv[3], endsWith('30.00'));
    expect(csv[4], endsWith('0.0000,,'));
  });

  test('the most recent take reloads only for its learner', () async {
    addTearDown(() => setLearnerScope(kDefaultLearnerId));
    final progress = ProgressService();
    await progress.load();
    final take = PlayAlongTake.completed(_play(), a4: 440);
    progress.recordResult('voice', score: 0, stars: 0, take: take);
    setLearnerScope('another');
    await progress.load();
    expect(progress.progressFor('voice').lastTake, isNull);
    setLearnerScope(kDefaultLearnerId);
    await progress.load();
    expect(progress.progressFor('voice').lastTake!.notes, take.notes);
    final broken = GameProgress.fromJson({
      'stars': 3,
      'lastTake': {
        ...take.toJson(),
        'notes': [[]],
      },
    });
    expect(broken.lastTake, isNull);
    expect(broken.bestStars, 3);
  });

  test('long takes still export without expanding the stored progress', () {
    const count = PlayAlongTake.maxSavedNotes + 1;
    final engine = PlayAlongEngine(
      PlayAlongChart(
        name: 'Long passage',
        bpm: 60,
        notes: [
          for (var i = 0; i < count; i++)
            TargetNote(midi: 69, startBeat: i.toDouble(), beats: 1),
        ],
      ),
      leadInBeats: 0,
    );
    engine.update(elapsedMs: count * 1000.0, reading: PitchReading.silent());
    final take = PlayAlongTake.completed(engine, a4: 440);
    expect(take.csv(), contains('current,$count,'));
    expect(
      GameProgress(lastTake: take).toJson().containsKey('lastTake'),
      isFalse,
    );
  });

  testWidgets('a German pitch report remains readable at large text sizes',
      (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final take = PlayAlongTake.completed(_play(), a4: 440);
    await pumpGame(
      tester,
      Scaffold(body: TakeReport(current: take, previous: take)),
    );
    await tester.binding.setSurfaceSize(const Size(360, 720));
    await tester.pumpAndSettle();
    expect(find.text('CSV exportieren').hitTestable(), findsOneWidget);
    final previous =
        find.textContaining(RegExp(r'Zuvor\s+Zielton nicht erkannt'));
    await tester.scrollUntilVisible(previous, 180);
    await tester.pumpAndSettle();
    expect(previous.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the report separates missing pitch from measured error',
      (tester) async {
    final take = PlayAlongTake.completed(_play(), a4: 440);
    await pumpGame(
      tester,
      Scaffold(body: TakeReport(current: take, previous: take)),
    );
    expect(find.text('Export CSV'), findsOneWidget);
    expect(find.textContaining('Previous'), findsNWidgets(2));
    expect(find.textContaining('Mean error 30¢'), findsNWidgets(2));
    expect(find.textContaining('No target pitch detected'), findsNWidgets(2));
  });
}
