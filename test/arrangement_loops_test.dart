import 'dart:typed_data';

import 'package:comet_beat/core/audio/daw_sources.dart';
import 'package:comet_beat/core/audio/fx/fx_spec.dart';
import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/wav_io.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/transport_service.dart';
import 'package:comet_beat/core/services/undo_service.dart';
import 'package:comet_beat/features/games/composition/daw_screen.dart';
import 'package:comet_beat/features/games/composition/loop_mixer_screen.dart';
import 'package:comet_beat/features/games/composition/loop_section_arrangement.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

LoopMixerTester _game(WidgetTester tester) =>
    tester.state<State<LoopMixerScreen>>(find.byType(LoopMixerScreen))
        as LoopMixerTester;

// Both editors have permanent tickers.
Future<void> _pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await _pump(tester);
}

Future<AppLocalizations> _open(
  WidgetTester tester,
  DawService daw,
  Widget editor,
) async {
  await pumpGame(
    tester,
    editor,
    extraProviders: [
      ChangeNotifierProvider<UndoService>.value(value: daw.history),
      ChangeNotifierProvider<DawService>.value(value: daw),
    ],
  );
  final context = tester.element(find.byWidget(editor));
  if (find.byType(BottomSheet).evaluate().isNotEmpty) {
    Navigator.pop(context);
    await _pump(tester);
  }
  return AppLocalizations.of(context)!;
}

Future<void> _loops(WidgetTester tester) async {
  await _tap(tester, find.byKey(const Key('loop-share-export')));
  await _tap(tester, find.byKey(const Key('loop-arrangement-loops')));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('section lookup follows a moved lane and rejects edited boundaries', () {
    final engine = LoopEngine(tempoBpm: 137, meter: LoopMeter.sixEight);
    final scene = engine.captureScene();
    final song = LoopSectionArrangement.capture(
      engine,
      [(scene: scene, repeats: 2), (scene: scene, repeats: 1)],
      1,
    );
    final daw = DawService();
    final track = daw.addArrangement(song.parts);
    final clips = daw.timeline.tracks[track].clips;
    final pass = engine.timing.totalMs;
    for (var i = 0; i < clips.length; i++) {
      clips[i] = clips[i].copyWith(startMs: clips[i].startMs + 500);
    }
    expect(
      song.findIn(daw.timeline),
      (track: track, startMs: 500.0 + 2 * pass, endMs: 500.0 + 3 * pass),
    );
    final middle = clips[1];
    for (final change in [
      middle.copyWith(startMs: middle.startMs + 100),
      middle.copyWith(trimEndMs: 200),
      middle.copyWith(warp: true),
      middle.copyWith(source: GrooveSource(const GrooveSpec(tempoBpm: 88))),
    ]) {
      clips[1] = change;
      expect(song.findIn(daw.timeline), isNull);
    }
    clips[1] = middle;
    expect(song.findIn(daw.timeline), isNotNull);
  });

  testWidgets(
      'a reordered section opens all its repeats and reuses the sent lane',
      (tester) async {
    final daw = DawService();
    final transport = TransportService();
    const spec = GrooveSpec(
      enabled: {'drums'},
      tempoBpm: 137,
      meter: LoopMeter.sixEight,
    );
    await pumpGame(
      tester,
      const LoopMixerScreen(initialSpec: spec),
      extraProviders: [
        ChangeNotifierProvider<DawService>.value(value: daw),
        ChangeNotifierProvider<TransportService>.value(value: transport),
      ],
    );
    final game = _game(tester)..debugFreezeSeams();
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      Navigator.pop(tester.element(find.byType(LoopMixerScreen)));
      await _pump(tester);
    }
    if (!game.inspectorVisible) game.toggleInspector();
    game
      ..captureScene(0)
      ..toggleTrack('bass')
      ..captureScene(2)
      ..cycleSceneRepeats(0)
      ..reorderSong(1, 0);
    await _pump(tester);
    expect(game.songOrder, [2, 0]);
    final firstBlock = find.byKey(const Key('loop-arrange-2'));
    final secondBlock = find.byKey(const Key('loop-arrange-0'));
    expect(
      tester.getSize(secondBlock).width,
      2 * tester.getSize(firstBlock).width,
    );
    final before = daw.timeline.tracks.length;
    final enabled = {...game.enabledTracks};
    await _tap(tester, secondBlock);
    await _tap(tester, find.text('Cancel').last);
    expect(daw.timeline.tracks.length, before);
    expect(daw.canUndo, isFalse);
    expect(game.enabledTracks, enabled);

    await _tap(tester, secondBlock);
    await _tap(tester, find.byKey(const Key('loop-section-add')));
    await _pump(tester);
    final screen = find.byType(DawScreen);
    final live = tester.state<State<DawScreen>>(screen) as DawTester;
    final pass = const LoopTiming(tempoBpm: 137, meter: LoopMeter.sixEight)
        .totalMs
        .toDouble();
    expect(live.playheadMs, pass);
    expect(transport.positionMs, pass);
    expect(find.byIcon(Icons.check_box), findsOneWidget);
    expect(
      tester.widget<DawScreen>(screen).initialRange,
      (track: before, startMs: pass, endMs: 3 * pass),
    );
    expect(
      daw.timeline.tracks.last.clips.map((clip) => clip.startMs),
      [0, pass, 2 * pass],
    );
    expect(
      tester.getSize(find.byKey(const Key('daw-marked-range'))).width,
      closeTo(2 * pass * live.pxPerSecond / 1000, .01),
    );
    live.toggleLoop();
    expect(live.loopsMarkedRange, isTrue);
    transport.play();
    await tester.pump();
    expect(game.isPlaying, isFalse);
    transport.pause();
    Navigator.pop(tester.element(screen));
    await _pump(tester);
    await _tap(tester, firstBlock);
    await _pump(tester);
    expect(
      tester.widget<DawScreen>(screen).initialRange,
      (track: before, startMs: 0.0, endMs: pass),
    );
    expect(daw.timeline.tracks.length, before + 1);
    Navigator.pop(tester.element(screen));
    await _pump(tester);
    daw.undo();
    expect(daw.timeline.tracks.length, before);
  });

  testWidgets('a section near the end fits the timeline and reveals its lane',
      (tester) async {
    final daw = DawService();
    for (var i = 0; i < 6; i++) {
      daw.addTrack();
    }
    const spec = GrooveSpec(enabled: {'drums'}, tempoBpm: 120);
    final duration = LoopTiming(tempoBpm: spec.tempoBpm).totalMs.toDouble();
    final part = (source: GrooveSource(spec), durationMs: duration);
    final track = daw.addArrangement(List.filled(16, part));
    await _open(
      tester,
      daw,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 600,
          height: 620,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(600, 620)),
            child: DawScreen(
              initialRange: (
                track: track,
                startMs: 8 * duration,
                endMs: 16 * duration
              ),
            ),
          ),
        ),
      ),
    );
    await _pump(tester);
    final live =
        tester.state<State<DawScreen>>(find.byType(DawScreen)) as DawTester;
    expect(live.playheadMs, 8 * duration);
    final mark = find.byKey(const Key('daw-marked-range'));
    final rect = tester.getRect(mark);
    expect(rect.left, greaterThan(110));
    expect(rect.right, lessThanOrEqualTo(600));
    expect(find.byKey(Key('daw-clip-$track-8')).hitTestable(), findsOneWidget);
    expect(find.byKey(Key('daw-clip-$track-15')).hitTestable(), findsOneWidget);
    live.seekTo(46000);
    live.zoomIn();
    await _pump(tester);
    expect(live.playheadMs, 46000);
    expect(tester.getRect(mark).width, greaterThan(rect.width));
  });

  testWidgets('dragging a block reorders without opening the Audio Editor',
      (tester) async {
    final daw = DawService();
    await _open(tester, daw, const LoopMixerScreen());
    final game = _game(tester)..debugFreezeSeams();
    if (!game.inspectorVisible) game.toggleInspector();
    game
      ..captureScene(0)
      ..captureScene(2);
    await _pump(tester);
    final block = find.byKey(const Key('loop-arrange-0'));
    await tester.ensureVisible(block);
    await tester.pump();
    expect(block.hitTestable(), findsOneWidget);
    final drag = await tester.startGesture(tester.getCenter(block));
    await tester.pump(const Duration(milliseconds: 600));
    for (var step = 0; step < 6; step++) {
      await drag.moveBy(const Offset(9, 0));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pump(const Duration(milliseconds: 300));
    await drag.up();
    await _pump(tester);
    expect(game.songOrder, [2, 0]);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(DawScreen), findsNothing);
    expect(daw.canUndo, isFalse);
  });

  const editor = LoopMixerScreen(simpleLayout: true);
  const cut = FxSpec(type: FxType.gain, params: {'gainDb': -6});
  const filter = FxSpec(type: FxType.lowpass, params: {'freq': 750});
  const first = GrooveSpec(enabled: {'drums'});
  const second = GrooveSpec(enabled: {'bass'}, tempoBpm: 120);

  testWidgets('a recorded pass is reused and added audio is never dropped',
      (tester) async {
    final daw = DawService();
    final labels = await _open(
      tester,
      daw,
      const LoopMixerScreen(initialSpec: first),
    );
    final game = _game(tester)..debugFreezeSeams();
    if (!game.inspectorVisible) game.toggleInspector();
    game
      ..setMasterFxChain([cut])
      ..captureScene(0)
      ..startArrangementRecording()
      ..debugLoopWrap()
      ..sendArrangementToDaw();
    await _pump(tester);
    final track = daw.timeline.tracks.length - 1;
    final block = find.byKey(const Key('loop-arrange-0'));
    await _tap(tester, block);
    await _pump(tester);
    final screen = find.byType(DawScreen);
    expect(tester.widget<DawScreen>(screen).initialRange?.track, track);
    expect(daw.timeline.tracks.length, track + 1);
    Navigator.pop(tester.element(screen));
    await _pump(tester);

    game.addAudioTrack(Float64List(4410)..[0] = .25);
    game.captureScene(0);
    await _pump(tester);
    await _tap(tester, block);
    expect(find.text(labels.loopSectionAudio), findsOneWidget);
    expect(screen, findsNothing);
    expect(find.byKey(const Key('loop-section-add')), findsNothing);
    expect(daw.timeline.tracks.length, track + 1);
  });

  testWidgets('a direct send captures the rack without altering the token',
      (tester) async {
    final daw = DawService();
    await _open(tester, daw, editor);
    final game = _game(tester)
      ..debugFreezeSeams()
      ..toggleTrack('drums');
    final token = game.grooveToken;
    game.setMasterFxChain([cut]);
    expect(game.grooveToken, token);
    final expected = wavToMonoFloat(readWavPcm16(game.debugRenderLoop()));
    game.sendToDaw();
    final source = daw.clipSourceAt(0, 0) as GrooveSource;
    expect(source.render(44100), expected);
    expect(source.cacheKey, isNot(GrooveSource(source.spec).cacheKey));
    game.undo();
    expect(game.masterFxChain, isEmpty);
    game.redo();
    expect(game.masterFxChain.single.type, FxType.gain);
    game.setMasterFxChain([]);
    expect(source.masterFxChain.single.type, FxType.gain);
  });

  testWidgets('rack changes separate otherwise identical recorded passes',
      (tester) async {
    final daw = DawService();
    await _open(tester, daw, editor);
    _game(tester)
      ..debugFreezeSeams()
      ..toggleTrack('drums')
      ..startArrangementRecording()
      ..debugLoopWrap()
      ..setMasterFxChain([cut])
      ..debugLoopWrap()
      ..setMasterFxChain([filter])
      ..sendArrangementToDaw();
    expect(daw.groovePasses.first.masterFxChain, isEmpty);
    expect(daw.groovePasses.last.masterFxChain.single.type, FxType.gain);
  });

  testWidgets(
      'record two identical passes, edit only the second and relaunch it',
      (tester) async {
    final daw = DawService();
    await _open(tester, daw, editor);
    _game(tester)
      ..debugFreezeSeams()
      ..toggleTrack('drums')
      ..setMasterFxChain([cut])
      ..startArrangementRecording()
      ..debugLoopWrap()
      ..debugLoopWrap()
      ..sendArrangementToDaw();
    await _pump(tester);
    final passes = daw.groovePasses;
    expect(passes, hasLength(2));
    expect(passes.first.clip.source.cacheKey, passes.last.clip.source.cacheKey);
    expect(passes.first.clip.source, isNot(same(passes.last.clip.source)));

    final l = await _open(tester, daw, const DawScreen());
    await _tap(tester, find.byKey(const Key('daw-clip-2-1')));
    await _tap(tester, find.text(l.dawOpenInEditor));
    await _pump(tester);
    final editing = _game(tester)..debugFreezeSeams();
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      Navigator.pop(tester.element(find.byType(LoopMixerScreen)));
      await _pump(tester);
    }
    expect(editing.masterFxChain.single.type, FxType.gain);
    editing
      ..setMasterFxChain([filter])
      ..toggleTrack('bass')
      ..setTempo(120);
    final revised = editing.debugRenderLoop();
    editing.sendToDaw();
    await _pump(tester);
    await _pump(tester);
    expect(find.byType(LoopMixerScreen), findsNothing);
    expect(daw.history.canUndoScope(kLoopUndoScope), isFalse);
    expect(daw.groovePasses.first.masterFxChain.single.type, FxType.gain);
    expect(daw.groovePasses.last.masterFxChain.single.type, FxType.lowpass);
    expect(daw.groovePasses.first.spec.enabled, {'drums'});
    expect(daw.groovePasses.last.spec.enabled, {'drums', 'bass'});
    expect(daw.groovePasses.last.clip.startMs, passes.last.clip.startMs);

    await _open(tester, daw, editor);
    final live = _game(tester)..debugFreezeSeams();
    await _loops(tester);
    await _tap(tester, find.byKey(const Key('loop-launch-2-1')));
    expect(live.isPlaying, isTrue);
    expect(live.tempoBpm, 120);
    expect(live.debugRenderLoop(), orderedEquals(revised));
    live.undo();
    await _pump(tester);
    expect(live.masterFxChain, isEmpty);
    expect(live.enabledTracks, isEmpty);
    expect(daw.groovePasses.last.spec.enabled, contains('bass'));
    live.redo();
    await _pump(tester);
    expect(live.masterFxChain.single.type, FxType.lowpass);
    expect(live.enabledTracks, contains('bass'));
  });

  testWidgets('replace from Loop Studio and undo in either view',
      (tester) async {
    final daw = DawService()
      ..addClip(GrooveSource(first))
      ..setClipGain(0, 0, 0.4)
      ..endCoalescedEdit();
    final l = await _open(tester, daw, editor);
    final game = _game(tester)
      ..debugFreezeSeams()
      ..toggleTrack('bass')
      ..setMasterFxChain([cut])
      ..setTempo(120);
    await _pump(tester);
    await _loops(tester);
    await _tap(tester, find.byKey(const Key('loop-replace-0-0')));
    expect(daw.clipGroove(0, 0)!.enabled, {'drums'});
    await _tap(tester, find.byKey(const Key('loop-confirm-replace')));
    expect(daw.clipGroove(0, 0)!.enabled, {'bass'});
    expect(daw.groovePasses.single.masterFxChain.single.type, FxType.gain);
    expect(daw.clipGain(0, 0), 0.4);
    expect(daw.clipCount, 1);
    expect(find.textContaining('120 BPM'), findsWidgets);

    await _tap(tester, find.byTooltip(l.loopArrangementUndo));
    expect(daw.clipGroove(0, 0)!.enabled, {'drums'});
    expect(game.enabledTracks, {'bass'});
    await _tap(tester, find.byTooltip(l.loopArrangementRedo));
    expect(daw.clipGroove(0, 0)!.enabled, {'bass'});
    daw.undo();
    await _pump(tester);
    await _tap(tester, find.byKey(const Key('loop-launch-0-0')));
    expect(game.enabledTracks, {'drums'});
    expect(
      game.debugRenderLoop(),
      orderedEquals((LoopEngine()..applySpec(first)).renderLoop()),
    );
  });

  testWidgets('a phone confirmation cannot overwrite a different pass',
      (tester) async {
    final daw = DawService()
      ..addClip(GrooveSource(first))
      ..addClip(GrooveSource(second));
    final l = await _open(tester, daw, editor);
    await tester.binding.setSurfaceSize(const Size(375, 667));
    _game(tester)
      ..debugFreezeSeams()
      ..toggleTrack('drums');
    await _pump(tester);
    await _loops(tester);
    await _tap(tester, find.byKey(const Key('loop-replace-0-0')));
    daw.removeClip(0, 0);
    await _pump(tester);
    await _tap(tester, find.byKey(const Key('loop-confirm-replace')));
    expect(daw.groovePasses.single.spec.enabled, {'bass'});
    expect(find.text(l.loopArrangementChanged), findsOneWidget);
    final dialog = tester.element(find.byType(AlertDialog));
    await _tap(
      tester,
      find.text(MaterialLocalizations.of(dialog).okButtonLabel),
    );
    await _tap(tester, find.byTooltip(l.loopArrangementUndo));
    expect(daw.groovePasses, hasLength(2));
  });

  test('timeline edits reorder the list and invalidate stale selections', () {
    final daw = DawService()
      ..addClip(GrooveSource(first))
      ..addClip(GrooveSource(second));
    final previous = daw.groovePasses.first;
    daw.moveClip(0, 0, 4000);
    daw.endCoalescedEdit();
    expect(daw.groovePasses.map((p) => p.index), [1, 0]);
    expect(daw.replaceGroovePass(previous, second), isFalse);
    final selected = daw.groovePasses.last;
    daw.removeClip(0, 0);
    expect(daw.replaceGroovePass(selected, first), isFalse);
    expect(daw.groovePasses.single.spec.enabled, {'bass'});
    daw.undo();
    expect(daw.groovePasses, hasLength(2));
    daw.redo();
    expect(daw.groovePasses, hasLength(1));
  });

  test('copied and split grooves share audio but have separate edit targets',
      () {
    final source = GrooveSource(first);
    final daw = DawService()
      ..addClip(source)
      ..addClip(source)
      ..duplicateClip(0, 0)
      ..splitClip(0, 0, 500);
    daw.pasteClipCopies(
      [(track: 0, clip: daw.timeline.tracks[0].clips.first)],
      6000,
    );
    final clips = daw.timeline.tracks[0].clips;
    expect(clips, hasLength(5));
    expect(clips.map((c) => c.source.cacheKey).toSet(), hasLength(1));
    for (var i = 1; i < clips.length; i++) {
      daw.replaceGrooveClipSource(daw.clipSourceAt(0, i), second);
      expect(daw.clipGroove(0, i)!.enabled, {'bass'});
      expect(daw.clipGroove(0, 0)!.enabled, {'drums'});
    }
  });

  test('saved projects expose the revised loop without a live mixer', () {
    final daw = DawService()..addClip(GrooveSource(first));
    expect(daw.replaceGroovePass(daw.groovePasses.single, second), isTrue);
    final reopened = DawService()..loadProject(daw.saveProject());
    expect(reopened.groovePasses.single.spec.enabled, {'bass'});
    expect(reopened.groovePasses.single.spec.tempoBpm, 120);
  });
}
