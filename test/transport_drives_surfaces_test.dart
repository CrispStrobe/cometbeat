// Drive the service and verify both the editor clock and audio start points.
// A readout can follow a shared command even when playback ignores it.

import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_tempo_map.dart';
import 'package:comet_beat/core/audio/loop_timing.dart';
import 'package:comet_beat/core/audio/tracker_engine.dart' show TrackerTiming;
import 'package:comet_beat/core/audio/tracker_song.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/gapless_loop_player.dart';
import 'package:comet_beat/core/services/transport_service.dart';
import 'package:comet_beat/features/games/composition/advanced_tracker_screen.dart';
import 'package:comet_beat/features/games/composition/daw_screen.dart';
import 'package:comet_beat/features/games/composition/loop_mixer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'support/game_test_support.dart';

AdvancedTrackerTester _tracker(WidgetTester tester) =>
    tester.state<State<AdvancedTrackerScreen>>(
      find.byType(AdvancedTrackerScreen),
    ) as AdvancedTrackerTester;

DawTester _daw(WidgetTester tester) =>
    tester.state<State<DawScreen>>(find.byType(DawScreen)) as DawTester;

class _Clicks extends AudioService {
  final accents = <bool>[];

  @override
  Future<void> playTick({bool accent = false}) async {
    accents.add(accent);
  }
}

class _Loop extends GaplessLoopPlayer {
  final starts = <Duration>[];

  @override
  Future<void> playLoop(
    Uint8List wav, {
    Duration position = Duration.zero,
  }) async {
    starts.add(position);
  }

  @override
  Future<void> pause() async {}

  @override
  void dispose() {}
}

void main() {
  group('the Tracker', () {
    testWidgets('transport.play() starts it — the inert-button fix', (
      tester,
    ) async {
      final transport = TransportService();
      await pumpGame(
        tester,
        const AdvancedTrackerScreen(),
        extraProviders: [
          ChangeNotifierProvider<TransportService>.value(value: transport),
        ],
      );
      final game = _tracker(tester);
      game.setNote(0, 0, 60); // something to play
      await tester.pump();
      expect(game.isPlaying, isFalse);

      transport.play();
      await tester.pump();

      expect(game.isPlaying, isTrue, reason: 'the surface followed');
      transport.stop();
      await tester.pump();
    });

    testWidgets('shared count-in holds a seek and starts the tracker once',
        (tester) async {
      final song = TrackerSong();
      final loop = _Loop();
      final t = TransportService()..countInBars = 1;
      await pumpGame(
        tester,
        AdvancedTrackerScreen(initialSong: song, loopPlayerFactory: () => loop),
        extraProviders: [
          ChangeNotifierProvider<TransportService>.value(value: t),
        ],
      );
      final game = _tracker(tester);
      game.setNote(0, 0, 60);
      t
        ..tempo = TempoMap.constant(120)
        ..play();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(t.countInRemainingMs, 1500);
      expect(game.isPlaying, isFalse);
      t.seekMs(800);
      await tester.pump(const Duration(milliseconds: 1499));
      expect(t.positionMs, 800);
      expect(loop.starts, isEmpty);
      expect(game.isPlaying, isFalse);
      await tester.pump(const Duration(milliseconds: 1));
      expect(game.isPlaying, isTrue);
      expect(t.isCountingIn, isFalse);
      expect(loop.starts.single.inMilliseconds, greaterThanOrEqualTo(800));
      t.tempo = TempoMap.constant(150);
      expect(song.timing.tempoBpm, 150);
      await tester.pump();
      expect(t.positionMs, greaterThanOrEqualTo(800));
      t.pause();
      expect(game.isPaused, isTrue);
      t.seekMs(450);
      final before = loop.starts.length;
      game.togglePlay();
      expect(loop.starts, hasLength(before + 1));
      expect(loop.starts.last.inMilliseconds, greaterThanOrEqualTo(450));
      expect(t.isCountingIn, isFalse);
      t
        ..pause()
        ..play()
        ..stop();
      expect(game.isPaused, isFalse);
      await tester.pump(const Duration(seconds: 3));
      expect(game.isPlaying, isFalse);
      expect(t.positionMs, 0);
      t.seekMs(650);
      game.togglePlay();
      expect(loop.starts.last.inMilliseconds, greaterThanOrEqualTo(650));
      game.stop();
    });

    testWidgets('6/8 count-in clicks twice over three quarters',
        (tester) async {
      final audio = _Clicks();
      final t = TransportService()..countInBars = 1;
      final song = TrackerSong(
        timing: const TrackerTiming(meter: LoopMeter.sixEight),
      );
      await pumpGame(
        tester,
        AdvancedTrackerScreen(initialSong: song),
        extraProviders: [
          Provider<AudioService>.value(value: audio),
          ChangeNotifierProvider<TransportService>.value(value: t),
        ],
      );
      t.play();
      await tester.pump();
      expect(t.countInRemainingMs, 1500);
      await tester.pump(const Duration(milliseconds: 500));
      expect(audio.accents, [true]);
      await tester.pump(const Duration(milliseconds: 250));
      expect(audio.accents, [true, false]);
      await tester.pump(const Duration(milliseconds: 750));
      expect(_tracker(tester).isPlaying, isTrue);
      expect(audio.accents, [true, false]);
      t.stop();
    });

    testWidgets('transport.stop() stops it', (tester) async {
      final transport = TransportService();
      await pumpGame(
        tester,
        const AdvancedTrackerScreen(),
        extraProviders: [
          ChangeNotifierProvider<TransportService>.value(value: transport),
        ],
      );
      final game = _tracker(tester);
      game.setNote(0, 0, 60);
      game.togglePlay();
      await tester.pump();
      expect(game.isPlaying, isTrue);

      transport.stop();
      await tester.pump();
      expect(game.isPlaying, isFalse);
    });

    testWidgets('its own play still reaches the transport — both ways now', (
      tester,
    ) async {
      // The direction that already worked must keep working: the point is two
      // ways, not a swap.
      final transport = TransportService();
      await pumpGame(
        tester,
        const AdvancedTrackerScreen(),
        extraProviders: [
          ChangeNotifierProvider<TransportService>.value(value: transport),
        ],
      );
      final game = _tracker(tester);
      game.setNote(0, 0, 60);
      game.togglePlay();
      await tester.pump();

      expect(transport.isPlaying, isTrue);
      game.stop();
      await tester.pump();
      expect(transport.isPlaying, isFalse);
    });
  });

  testWidgets('⚠️ record-arm goes BOTH ways now', (tester) async {
    // I made it one-way in WS-T7: arming here told the transport, and arming
    // the transport told nobody — so a shared record button would light up and
    // record nothing, which is the inert-control shape one level down.
    final transport = TransportService();
    await pumpGame(
      tester,
      const AdvancedTrackerScreen(),
      extraProviders: [
        ChangeNotifierProvider<TransportService>.value(value: transport),
      ],
    );
    final game = _tracker(tester);
    expect(game.isRecording, isFalse);

    transport.setRecordArmed(true);
    await tester.pump();
    expect(game.isRecording, isTrue, reason: 'the surface armed');

    transport.setRecordArmed(false);
    await tester.pump();
    expect(game.isRecording, isFalse);
  });

  testWidgets('and the direction that already worked still does', (
    tester,
  ) async {
    final transport = TransportService();
    await pumpGame(
      tester,
      const AdvancedTrackerScreen(),
      extraProviders: [
        ChangeNotifierProvider<TransportService>.value(value: transport),
      ],
    );
    _tracker(tester).toggleRecord();
    await tester.pump();
    expect(transport.isRecordArmed, isTrue);
  });

  group('the Audio Editor', () {
    Future<(DawTester, TransportService)> open(WidgetTester tester) async {
      final transport = TransportService();
      await pumpGame(
        tester,
        MultiProvider(
          providers: [
            ChangeNotifierProvider<TransportService>.value(value: transport),
            ChangeNotifierProvider(create: (_) => DawService()),
          ],
          child: const DawScreen(),
        ),
      );
      return (_daw(tester), transport);
    }

    testWidgets('transport.play() starts it', (tester) async {
      final (game, transport) = await open(tester);
      game.addDemoBeat();
      await tester.pump();
      expect(game.isPlaying, isFalse);

      transport.play();
      await tester.pump();
      expect(game.isPlaying, isTrue);

      transport.stop();
      await tester.pump();
      expect(game.isPlaying, isFalse);
    });

    testWidgets(
        'seek rebases the ticker, loop retains overshoot and pause holds',
        (tester) async {
      final (game, t) = await open(tester);
      game.addDemoBeat();
      t
        ..setLoop(200, 600)
        ..setLoopEnabled(true)
        ..play();
      await tester.pump();
      t.seekMs(520);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(game.playheadMs, 270);
      expect(t.positionMs, 270);
      t.tempo = TempoMap.constant(140);
      expect(game.bpm, 140);
      expect(game.playheadMs, 270);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      t.pause();
      expect(game.playheadMs, 320);
      expect(t.positionMs, 320);
      t.stop();
      expect(game.playheadMs, 200);
      expect(t.positionMs, 200);
      expect(game.isPlaying, isFalse);
    });

    testWidgets('no feedback loop — one press does not ping-pong', (
      tester,
    ) async {
      // Our play() tells the transport, which notifies us, which would tell it
      // again. The guard is what keeps that from recursing.
      final (game, transport) = await open(tester);
      game.addDemoBeat();
      await tester.pump();

      game.play();
      await tester.pump();
      expect(game.isPlaying, isTrue);
      expect(transport.isPlaying, isTrue);

      game.stop();
      await tester.pump();
      expect(game.isPlaying, isFalse);
      expect(transport.isPlaying, isFalse);
    });
  });

  testWidgets('Loop Studio holds a paused seek through tempo and count-in',
      (tester) async {
    final t = TransportService();
    await pumpGame(
      tester,
      const LoopMixerScreen(),
      extraProviders: [
        ChangeNotifierProvider<TransportService>.value(value: t),
      ],
    );
    final game =
        tester.state<State<LoopMixerScreen>>(find.byType(LoopMixerScreen))
            as LoopMixerTester;
    game.toggleTrack('drums');
    await tester.pump();
    expect(t.isPlaying, isTrue);
    t.tempo = TempoMap.constant(280);
    expect(game.tempoBpm, 240);
    expect(t.bpm, 240);
    expect(game.isPlaying, isTrue);
    t
      ..pause()
      ..seekMs(350)
      ..tempo = TempoMap.constant(120);
    await tester.pump();
    expect(game.tempoBpm, 120);
    expect(game.isPlaying, isFalse);
    expect(t.positionMs, 350);
    t
      ..countInBars = 1
      ..play();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(game.isPlaying, isFalse);
    expect(t.isCountingIn, isTrue);
    expect(t.positionMs, 350);
    await tester.pump(const Duration(seconds: 1));
    expect(game.isPlaying, isTrue);
    t
      ..setLoop(100, 500)
      ..setLoopEnabled(true)
      ..stop();
    await tester.pump();
    expect(t.positionMs, 100);
    expect(game.isPlaying, isFalse);
  });

  testWidgets(
      'a pushed editor takes playback and restores the paused tracker cursor',
      (tester) async {
    final t = TransportService();
    await pumpGame(
      tester,
      const AdvancedTrackerScreen(),
      extraProviders: [
        ChangeNotifierProvider<TransportService>.value(value: t),
        ChangeNotifierProvider(create: (_) => DawService()),
      ],
    );
    final tracker = _tracker(tester);
    final navigator =
        Navigator.of(tester.element(find.byType(AdvancedTrackerScreen)));
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
    t
      ..seekMs(720)
      ..play();
    expect(tracker.isPlaying, isTrue);
    final popped = navigator
        .push<void>(MaterialPageRoute(builder: (_) => const DawScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(tracker.isPlaying, isFalse);
    expect(t.isPlaying, isFalse);
    final daw = _daw(tester);
    daw.addDemoBeat();
    t
      ..seekMs(100)
      ..play();
    await tester.pump();
    expect(daw.isPlaying, isTrue);
    expect(tracker.isPlaying, isFalse);
    expect(t.positionMs, 100);
    navigator.pop();
    await popped;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(t.isPlaying, isFalse);
    expect(t.positionMs, greaterThanOrEqualTo(720));
    t.play();
    expect(tracker.isPlaying, isTrue);
    t.stop();
  });

  testWidgets('a surface with no transport in scope is unaffected', (
    tester,
  ) async {
    // The common path: most of these screens' tests mount them bare.
    await pumpGame(tester, const AdvancedTrackerScreen());
    final game = _tracker(tester);
    game.setNote(0, 0, 60);
    game.togglePlay();
    await tester.pump();
    expect(game.isPlaying, isTrue);
    game.stop();
    await tester.pump();
  });
}
