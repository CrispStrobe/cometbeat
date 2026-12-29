import 'dart:async';

import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/midi/controller_midi_input.dart';
import 'package:comet_beat/core/midi/midi_input.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:comet_beat/features/games/composition/advanced_tracker_screen.dart';
import 'package:comet_beat/features/games/composition/loop_mixer_screen.dart';
import 'package:comet_beat/features/games/composition/loop_pattern_editor.dart';
import 'package:comet_beat/features/workshop/screens/composition_workshop_screen.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:crisp_notation/crisp_notation.dart'
    show MultiSystemView, NoteElement;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'support/game_test_support.dart';

class _Controller implements MidiControllerBackend {
  final setup = StreamController<void>.broadcast(sync: true);
  final data = StreamController<MidiControllerPacket>.broadcast(sync: true);
  final connected = <String>{};
  bool plugged = true;

  @override
  Stream<void> get changes => setup.stream;
  @override
  Stream<MidiControllerPacket> get packets => data.stream;

  @override
  Future<List<MidiController>> scan() async => [
        if (plugged)
          (
            id: 'keys',
            name: 'Test keyboard',
            connected: connected.contains('keys')
          ),
        (
          id: 'other',
          name: 'Other controller',
          connected: connected.contains('other')
        ),
      ];

  @override
  Future<void> connect(String id) async => connected.add(id);

  @override
  Future<void> disconnect(String id) async => connected.remove(id);

  void send(List<int> bytes, {String id = 'keys'}) =>
      data.add((id: id, bytes: bytes));

  @override
  Future<void> dispose() async {
    await setup.close();
    await data.close();
  }
}

void main() {
  test('selected port reconnects and releases only its held notes', () async {
    final backend = _Controller();
    final input = ControllerMidiInput(backend)..setActive(true);
    final messages = <MidiMessage>[];
    final sub = input.messages.listen(messages.add);
    await input.select('keys');
    backend
      ..send([0x93, 60, 127])
      ..send([0x91, 62, 120])
      ..send([0x91, 62, 0])
      ..send([0x90, 67, 100], id: 'other')
      ..send([0x90, 72]);
    expect(messages.map((m) => (m.channel, m.note, m.isNoteOn)), [
      (3, 60, true),
      (1, 62, true),
      (1, 62, false),
    ]);

    backend.plugged = false;
    backend.setup.add(null);
    await input.refresh();
    expect(input.selected, 'keys');
    expect(input.isAvailable, isFalse);
    expect(messages.last.isNoteOff, isTrue);
    expect(messages.last.channel, 3);
    expect(messages.last.note, 60);
    expect(backend.connected, isEmpty);

    backend.plugged = true;
    backend.setup.add(null);
    await input.refresh();
    expect(input.isAvailable, isTrue);
    expect(backend.connected, {'keys'});
    backend.send([0xB3, 64, 127]);
    expect(messages.last.kind, MidiMessageKind.controlChange);
    expect(messages.last.channel, 3);

    backend
      ..send([0x93, 65, 100])
      ..send([0x94, 65, 100])
      ..send([0xB3, 123, 0]);
    expect(messages.last.isNoteOff, isTrue);
    expect(messages.last.channel, 3);

    input.setActive(false);
    final mutedCount = messages.length;
    expect(messages.last.isNoteOff, isTrue);
    expect(messages.last.channel, 4);
    backend.send([0x90, 65, 100]);
    expect(messages, hasLength(mutedCount));
    await sub.cancel();
    await input.dispose();
    expect(backend.connected, isEmpty);
  });

  testWidgets('controller input follows Tracker and Score routes',
      (tester) async {
    final backend = _Controller();
    await pumpGame(
      tester,
      AdvancedTrackerScreen(midiControllerFactory: () => backend),
    );
    final tracker = find.byType(AdvancedTrackerScreen);
    final navigator = Navigator.of(tester.element(tracker));
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
    final game = tester.state<State<AdvancedTrackerScreen>>(tracker)
        as AdvancedTrackerTester;
    final button = find.byKey(const ValueKey('tracker-midi-input'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Test keyboard'));
    await tester.pump();
    expect(backend.connected, {'keys'});
    await tester.tap(find.text('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    backend.send([0x90, 63, 100]);
    await tester.pump();
    expect(game.noteCount, 1);

    final scoreBackend = _Controller();
    final cover = navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => CompositionWorkshopScreen(
          midiControllerFactory: () => scoreBackend,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final scoreFinder = find.byType(CompositionWorkshopScreen);
    final score = tester.state<State<CompositionWorkshopScreen>>(scoreFinder)
        as CompositionWorkshopTester;
    final scoreMidi = find.byKey(const ValueKey('score-midi-input'));
    await tester.tap(scoreMidi);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Test keyboard'));
    await tester.pump();
    await tester.tap(find.text('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    backend.send([0x90, 68, 100]);
    expect(game.noteCount, 1);
    expect(score.noteCount, 0);
    scoreBackend
      ..send([0xB0, 7, 100])
      ..send([0x90, 66, 0]);
    expect(score.noteCount, 0);
    scoreBackend
      ..send([0x90, 67, 100])
      ..send([0x80, 67, 0]);
    await tester.pump();
    expect(score.noteCount, 1);
    expect(game.noteCount, 1);

    await navigator.maybePop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Discard'));
    await tester.pump();
    await cover;
    final leaving = find.byType(CompositionWorkshopScreen, skipOffstage: false);
    for (var frame = 0; frame < 5 && leaving.evaluate().isNotEmpty; frame++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(leaving, findsNothing);
    backend.send([0x90, 70, 100]);
    await tester.pump();
    expect(game.noteCount, 2);
    expect(scoreBackend.connected, isEmpty);
    await tester.pumpWidget(const SizedBox());
    expect(tracker, findsNothing);
    await tester.pump();
    expect(backend.connected, isEmpty);
  });

  testWidgets('Score MIDI follows the active part, chord mode and edit mode',
      (tester) async {
    final backend = _Controller();
    final audio = AudioService()..soundOn = false;
    addTearDown(audio.dispose);
    await pumpGame(
      tester,
      CompositionWorkshopScreen(midiControllerFactory: () => backend),
      extraProviders: [Provider<AudioService>.value(value: audio)],
    );
    final screen = find.byType(CompositionWorkshopScreen);
    final editor = tester.state<State<CompositionWorkshopScreen>>(screen)
        as CompositionWorkshopTester;
    final l10n = AppLocalizations.of(tester.element(screen))!;

    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pumpAndSettle();
    expect(editor.activePartIndex, 1);
    editor.debugTogglePartView(1);
    await tester.pumpAndSettle();

    List<List<int>> pitches() => [
          for (final measure in tester
              .widget<MultiSystemView>(find.byType(MultiSystemView))
              .score
              .measures)
            for (final note in measure.elements.whereType<NoteElement>())
              [for (final pitch in note.pitches) pitch.midiNumber],
        ];

    await tester.tap(find.byKey(const ValueKey('score-midi-input')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test keyboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    editor.debugFocusEntry();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    backend
      ..send([0x90, 60, 100])
      ..send([0x90, 64, 100])
      ..send([0x80, 60, 0])
      ..send([0x80, 64, 0]);
    await tester.pumpAndSettle();
    expect(pitches(), [
      [60, 64],
    ]);
    expect(editor.activePartIndex, 1);

    final undo = find.byIcon(Icons.undo);
    await tester.ensureVisible(undo);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(pitches(), [
      [60],
    ]);

    final play = find.byTooltip(l10n.myMelodyPlay);
    await tester.ensureVisible(play);
    await tester.tap(play);
    await tester.pump();
    expect(find.byTooltip(l10n.workshopStop), findsOneWidget);
    backend.send([0x90, 67, 100]);
    await tester.pump();
    expect(pitches(), [
      [60],
    ]);
    await tester.tap(find.byTooltip(l10n.workshopStop));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text(l10n.workshopStudioMode),
        matching:
            find.byWidgetPredicate((widget) => widget is CheckedPopupMenuItem),
      ),
    );
    await tester.pumpAndSettle();
    final insertMode = find.text(l10n.workshopInsertMode);
    await tester.ensureVisible(insertMode);
    await tester.tap(insertMode);
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopSelectMode), findsOneWidget);
    backend.send([0x90, 69, 100]);
    await tester.pumpAndSettle();
    expect(pitches(), [
      [60],
    ]);

    await tester.tap(find.byKey(const ValueKey('workshop-part-0')));
    await tester.pumpAndSettle();
    expect(editor.activePartIndex, 0);
    expect(editor.noteCount, 0);
  });

  testWidgets('Loop Studio records sounding pitch and wraps the MIDI step',
      (tester) async {
    final backend = _Controller();
    final engine = LoopEngine()
      ..key = 5
      ..swing = .25;
    final steps = engine.patternSteps;
    engine.setTrackCells('melody', [
      PatternCell(steps: steps - 1),
      const PatternCell(midis: [72], steps: 1),
    ]);
    var writes = 0;
    await pumpGame(
      tester,
      LoopPatternEditorScreen(
        engine: engine,
        initialTrackId: 'melody',
        labelOf: (id) => id,
        onChanged: () => writes++,
        midiControllerFactory: () => backend,
      ),
    );
    final midiStep = find.byKey(const ValueKey('loop-pattern-midi-step'));
    await tester.tap(midiStep);
    await tester.pumpAndSettle();
    final lastStep = barBeatOf(steps - 1, meter: engine.meter);
    await tester.tap(find.text('MIDI step $lastStep').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('loop-pattern-midi-input')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test keyboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    backend
      ..send([0x90, 65, 64])
      ..send([0x90, 65, 0])
      ..send([0x90, 67, 127]);
    await tester.pump();
    final cells = engine.trackCellsOverride('melody')!;
    expect(cells.first.midis, [62]);
    expect(cells.first.steps, 1);
    expect(cells.last.midis, [60]);
    expect(cells.last.velocity, closeTo(64 / 127, 1e-9));
    expect(cells.fold(0, (steps, cell) => steps + cell.steps), steps);
    expect(engine.swing, .25);
    expect(writes, 2);
    expect(find.text('MIDI step 1.1+'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
  testWidgets('Loop Studio undoes MIDI notes and releases the editor port',
      (tester) async {
    final backends = <_Controller>[];
    final groove = LoopEngine()
      ..swing = .25
      ..key = 5;
    final stepCount = groove.patternSteps;
    groove.setTrackCells('melody', [
      const PatternCell(midis: [72], steps: 1),
      PatternCell(steps: stepCount - 1),
    ]);
    groove.enabled.add('melody');
    final audio = AudioService()..soundOn = false;
    addTearDown(audio.dispose);
    await pumpGame(
      tester,
      LoopMixerScreen(
        initialSpec: groove.spec,
        midiControllerFactory: () {
          final backend = _Controller();
          backends.add(backend);
          return backend;
        },
      ),
      extraProviders: [Provider<AudioService>.value(value: audio)],
    );
    final studio = tester.state<State<LoopMixerScreen>>(
      find.byType(LoopMixerScreen),
    ) as LoopMixerTester;

    Future<void> transition() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
    }

    Future<_Controller> connect() async {
      await tester.tap(find.byKey(const ValueKey('loop-pattern-midi-input')));
      await transition();
      await tester.tap(find.text('Test keyboard'));
      await tester.pump();
      final backend = backends.last;
      expect(backend.connected, {'keys'});
      await tester.tap(find.text('Close'));
      await transition();
      return backend;
    }

    studio.editTrack('melody');
    await transition();
    final editor = find.byType(LoopPatternEditorScreen);
    final engine = tester.widget<LoopPatternEditorScreen>(editor).engine;
    expect(studio.canUndo, isFalse);
    final first = await connect();
    first.send([0x90, 65, 110]);
    await tester.pump();
    expect(engine.trackCellsOverride('melody')!.first.midis, [60]);
    expect(engine.timing.boundaryMs(1), groove.timing.boundaryMs(1));
    expect(studio.canUndo, isTrue);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Drums'));
    await transition();
    expect(find.byKey(const ValueKey('loop-pattern-midi-input')), findsNothing);
    expect(first.connected, isEmpty);
    expect(engine.trackCellsOverride('melody')!.first.midis, [60]);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Melody'));
    await transition();
    final second = await connect();
    Navigator.of(tester.element(editor)).pop();
    await transition();
    expect(editor, findsNothing);
    expect(second.connected, isEmpty);

    studio.undo();
    await tester.pump();
    expect(engine.trackCellsOverride('melody')!.first.midis, [72]);
    expect(studio.swing, .25);
    studio.redo();
    await tester.pump();
    expect(engine.trackCellsOverride('melody')!.first.midis, [60]);
    expect(studio.swing, .25);
    expect(engine.timing.boundaryMs(1), groove.timing.boundaryMs(1));
  });
}
