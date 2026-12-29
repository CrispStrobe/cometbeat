import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_timeline.dart';
import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/wav_io.dart';
import 'package:comet_beat/core/interop/app_mode.dart';
import 'package:comet_beat/core/project/project.dart';
import 'package:comet_beat/core/project/project_link.dart';
import 'package:comet_beat/core/project/project_monitor.dart';
import 'package:comet_beat/core/project/project_render.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/gapless_loop_player.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:comet_beat/features/games/composition/advanced_tracker_screen.dart';
import 'package:comet_beat/features/games/composition/daw_screen.dart';
import 'package:comet_beat/features/games/composition/loop_mixer_screen.dart';
import 'package:comet_beat/features/games/composition/tab_workshop_screen.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:comet_beat/features/workshop/screens/composition_workshop_screen.dart';
import 'package:crisp_notation/crisp_notation.dart' show MultiPartScore, Score;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart' hide Clip;
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

class _Audio extends AudioService {
  final buffers = <Uint8List>[];

  @override
  Future<void> startPlayer(Uint8List wav) async {
    buffers.add(wav);
  }
}

class _Loop extends GaplessLoopPlayer {
  final buffers = <Uint8List>[];

  @override
  Future<void> playLoop(
    Uint8List wav, {
    Duration position = Duration.zero,
  }) async {
    buffers.add(wav);
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> pause() async {}
  @override
  void dispose() {}
}

class _Session {
  final projects = ProjectService();
  final audio = _Audio();
  final loop = _Loop();
  final daw = DawService();

  Future<void> open(WidgetTester tester, Widget editor) async {
    await pumpGame(
      tester,
      editor,
      extraProviders: [
        Provider<AudioService>.value(value: audio),
        ChangeNotifierProvider<ProjectService>.value(value: projects),
        ChangeNotifierProvider<DawService>.value(value: daw),
        ChangeNotifierProvider(create: (_) => UserSongsService()),
      ],
    );
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      Navigator.pop(tester.element(find.byWidget(editor)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
    }
  }

  void setMix(String id, ProjectTrackMix mix) {
    final track = projects.track(id)!;
    projects.updateTrack(id, track.copyWith(mix: mix));
  }

  String route(String id) {
    final bus = projects.addBus(name: 'Return');
    projects
        .updateBus(ProjectBus(id: bus, level: .4, fxChain: 'gain gainDb=-3'));
    setMix(
      id,
      ProjectTrackMix(
        level: .6,
        pan: -1,
        fxChain: 'gain gainDb=-6',
        sends: {bus: .5},
      ),
    );
    return bus;
  }
}

void _sameAudio(Uint8List actual, Uint8List expected, {int seam = 0}) {
  final a = readWavPcm16(actual);
  final b = readWavPcm16(expected);
  expect(a.channels, 2);
  expect(a.sampleRate, b.sampleRate);
  expect(a.samples.length, b.samples.length);
  expect(a.samples.any((s) => s != 0), isTrue);
  final end = a.samples.length - seam;
  expect(
    listEquals(
      Int16List.sublistView(a.samples, seam, end),
      Int16List.sublistView(b.samples, seam, end),
    ),
    isTrue,
  );
}

void _silent(Uint8List wav) {
  final data = readWavPcm16(wav);
  expect(data.samples, isNotEmpty);
  expect(data.samples.every((s) => s == 0), isTrue);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
      'solo, removed tracks and buses follow the console without stale subscriptions',
      () {
    final session = _Session();
    final projects = session.projects;
    const groove = GrooveSpec(enabled: {'drums'});
    final id =
        projects.addTrack(kind: AppMode.loop, document: groove, name: 'A');
    final bus = session.route(id);
    final monitor = ProjectMonitor();
    final output = <Uint8List>[];
    final dry = (LoopEngine()..applySpec(groove)).renderLoop();
    monitor.playWav(
      dry,
      projects: projects,
      link: ProjectLink(document: groove, trackId: id, live: true),
      emit: output.add,
    );
    _sameAudio(output.single, renderProject(projects.project).toWav());
    final other =
        projects.addTrack(kind: AppMode.loop, document: groove, name: 'B');
    projects.rename('Unrelated change');
    expect(output.length, 1);
    session.setMix(other, const ProjectTrackMix(soloed: true));
    _silent(output.last);
    expect(output.last.length, output.first.length);
    projects.removeTrack(other);
    _sameAudio(output.last, output.first);
    projects.removeBus(bus);
    _sameAudio(output.last, renderProject(projects.project).toWav());
    projects.removeTrack(id);
    _silent(output.last);
    monitor.playWav(
      dry,
      projects: projects,
      link: const ProjectLink(document: groove, trackId: null, live: false),
      emit: output.add,
    );
    expect(identical(output.last, dry), isTrue);
    final count = output.length;
    projects.rename('No listener');
    expect(output.length, count);
  });

  testWidgets('Audio Editor remixes from the running playhead after a seek',
      (tester) async {
    final session = _Session();
    const editor = DawScreen();
    await session.open(tester, editor);
    final game =
        tester.state<State<DawScreen>>(find.byWidget(editor)) as DawTester;
    final pcm = Float64List(44100)..fillRange(0, 44100, .25);
    final timeline = DawTimeline(
      tracks: [
        DawTrack(clips: [Clip(source: SampleSource(pcm))]),
      ],
    );
    final id = session.projects
        .addTrack(kind: AppMode.audio, document: timeline, name: 'Take');
    final bus = session.route(id);
    expect(game.openProjectTrack(id), isTrue);
    game.seekTo(100);
    game.play();
    final output = session.audio.buffers;
    _sameAudio(
      output.last,
      renderProject(session.projects.project).toWav(fromSample: 4410),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(game.playheadMs, 250);
    session.projects.updateBus(ProjectBus(id: bus, muted: true));
    _sameAudio(
      output.last,
      renderProject(session.projects.project).toWav(fromSample: 11025),
    );
    expect(game.playheadMs, 250);
    final strip = session.projects.track(id)!.mix;
    session.setMix(id, strip.copyWith(fxChain: 'gain gainDb=-12'));
    _sameAudio(
      output.last,
      renderProject(session.projects.project).toWav(fromSample: 11025),
    );
    session.setMix(id, strip.copyWith(fxChain: ''));
    _sameAudio(
      output.last,
      renderProject(session.projects.project).toWav(fromSample: 11025),
    );
    session.setMix(id, const ProjectTrackMix(muted: true));
    _silent(output.last);
    game.stop();
    final count = output.length;
    session.setMix(id, const ProjectTrackMix());
    expect(output.length, count);
  });

  testWidgets(
      'Tracker keeps a live pattern in phase and picks up changes after pause',
      (tester) async {
    final session = _Session();
    final editor = AdvancedTrackerScreen(loopPlayerFactory: () => session.loop);
    await session.open(tester, editor);
    final game =
        tester.state<State<AdvancedTrackerScreen>>(find.byWidget(editor))
            as AdvancedTrackerTester;
    game.setNote(0, 0, 60);
    final id = game.addSongToProject()!;
    session.route(id);
    game.togglePlay();
    final output = session.loop.buffers;
    _sameAudio(output.last, renderProject(session.projects.project).toWav());
    session.setMix(id, const ProjectTrackMix(muted: true));
    _silent(output.last);
    game.togglePlay();
    final count = output.length;
    session.setMix(id, const ProjectTrackMix(level: .25));
    expect(output.length, count);
    game.togglePlay();
    _sameAudio(output.last, renderProject(session.projects.project).toWav());
    game.stop();
  });

  testWidgets(
      'Loop Studio applies inserts and returns without changing its groove',
      (tester) async {
    final session = _Session();
    final editor = LoopMixerScreen(loopPlayerFactory: () => session.loop);
    await session.open(tester, editor);
    final game = tester.state<State<LoopMixerScreen>>(find.byWidget(editor))
        as LoopMixerTester;
    game
      ..debugFreezeSeams()
      ..toggleTrack('drums');
    final id = game.addToProject()!;
    final token = game.grooveToken;
    session.route(id);
    final output = session.loop.buffers;
    // The loop player crossfades its seam after console processing.
    _sameAudio(
      output.last,
      renderProject(session.projects.project).toWav(),
      seam: 4096,
    );
    session.setMix(id, const ProjectTrackMix(muted: true));
    _silent(output.last);
    expect(game.grooveToken, token);
    final count = output.length;
    session.audio.soundOn = false;
    session.setMix(id, const ProjectTrackMix());
    expect(output.length, count);
    game.stopAll();
  });

  testWidgets(
      'Tab fader changes use the unplayed remainder of the current pass',
      (tester) async {
    final session = _Session();
    const editor = TabWorkshopScreen();
    await session.open(tester, editor);
    final tab = tester.state<State<TabWorkshopScreen>>(find.byWidget(editor))
        as TabWorkshopTester;
    tab
      ..selectCell(0, 0)
      ..enterFret(3);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tab editor menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Loop bar'));
    await tester.pumpAndSettle();
    expect(tab.debugLoopBar, isTrue);
    tab.play();
    final output = session.audio.buffers;
    final dry = wavToMonoFloat(readWavPcm16(output.last));
    tab.play();
    final id = tab.addToProject()!;
    session.route(id);
    tab.play();
    final mix = session.projects.track(id)!.mix;
    _sameAudio(
      output.last,
      renderProject(
        session.projects.project,
        performance: ProjectPerformance(id, dry),
      ).toWav(),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final lower = mix.copyWith(level: .2);
    session.setMix(id, lower);
    _sameAudio(
      output.last,
      renderProject(
        session.projects.project,
        performance: ProjectPerformance(id, dry),
      ).toWav(fromSample: 4410),
    );
    expect(tab.highlightedIds, contains('t0'));
    // On the next pass the old elapsed offset must be gone.
    await tester
        .pump(Duration(milliseconds: (dry.length * 1000 / 44100).ceil()));
    expect(tab.isPlaying, isTrue);
    _sameAudio(
      output.last,
      renderProject(
        session.projects.project,
        performance: ProjectPerformance(id, dry),
      ).toWav(),
    );
    session.setMix(id, lower.copyWith(muted: true));
    _silent(output.last);
    tab.play();
    final count = output.length;
    session.setMix(id, mix);
    expect(output.length, count);
  });

  testWidgets(
      'Score monitors the local performance and stops listening on stop',
      (tester) async {
    final session = _Session();
    final editor = CompositionWorkshopScreen(
      initialScore: MultiPartScore([Score.simple(notes: 'c4:w')]),
    );
    await session.open(tester, editor);
    final score =
        tester.state<State<CompositionWorkshopScreen>>(find.byWidget(editor))
            as CompositionWorkshopTester;
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    final output = session.audio.buffers;
    final dry = wavToMonoFloat(readWavPcm16(output.last));
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    final id = score.addToProject()!;
    session.route(id);
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    final mix = session.projects.track(id)!.mix;
    _sameAudio(
      output.last,
      renderProject(
        session.projects.project,
        performance: ProjectPerformance(id, dry),
      ).toWav(),
    );
    session.setMix(id, mix.copyWith(muted: true));
    _silent(output.last);
    expect(find.byIcon(Icons.stop), findsOneWidget);
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    final count = output.length;
    session.setMix(id, mix);
    expect(output.length, count);
  });
}
