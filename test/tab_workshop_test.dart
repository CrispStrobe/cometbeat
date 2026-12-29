// Tab Workshop (B0) — read-only tablature viewer. Pure-parse asserts on
// parseTabFile + widget asserts on the controls and the file-open seam
// (TabWorkshopTester). The tab render itself needs the bundled music font, so
// these assertions are on chrome/state, not painted output.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/loop_engine.dart'
    show LoopMeter, PatternCell;
import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:comet_beat/core/audio/synth.dart' show wavBytes;
import 'package:comet_beat/core/audio/tracker_engine.dart'
    show SampleInstrument;
import 'package:comet_beat/core/interop/app_mode.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/melody_bridge.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:comet_beat/core/services/settings_service.dart';
import 'package:comet_beat/features/games/composition/groove_notation.dart'
    show grooveScore;
import 'package:comet_beat/features/games/composition/tab_arranger.dart'
    show TabArranger, TabPositionModel;
import 'package:comet_beat/features/games/composition/tab_chords.dart';
import 'package:comet_beat/features/games/composition/tab_document.dart';
import 'package:comet_beat/features/games/composition/tab_patterns.dart';
import 'package:comet_beat/features/games/composition/tab_workshop_screen.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

const _abc = 'X:1\nT:Scale\nK:C\nCDEF|GABc|\n';

TabWorkshopTester _tab(WidgetTester tester) =>
    tester.state<State<TabWorkshopScreen>>(find.byType(TabWorkshopScreen))
        as TabWorkshopTester;

void main() {
  group('WS-X1 — Tab holds a live project link', () {
    testWidgets('add, re-open live, edit, write back', (tester) async {
      final projects = ProjectService();
      await pumpGame(
        tester,
        const TabWorkshopScreen(),
        extraProviders: [
          ChangeNotifierProvider<ProjectService>.value(value: projects),
        ],
      );
      await tester.pumpAndSettle();
      final tab = _tab(tester);

      final id = tab.addToProject(name: 'Riff');
      expect(id, isNotNull);
      expect(projects.tracks.single.kind, AppMode.tab);
      expect(projects.tracks.single.name, 'Riff');
      expect(tab.hasLiveProjectLink, isTrue);

      // Re-opening the same track is LIVE: no conversion, no copy.
      expect(tab.openProjectTrack(id!), isTrue);
      await tester.pumpAndSettle();
      expect(tab.hasLiveProjectLink, isTrue);

      expect(tab.writeBackToProject(), isTrue);
      expect(projects.track(id)!.document, isA<TabDocument>());
    });

    testWidgets('a TRACKER track is refused rather than silently converted',
        (tester) async {
      // A conversion belongs behind the "Open in…" menu, where its cost is
      // shown before the user commits — not inside a project-track open.
      final projects = ProjectService();
      await pumpGame(
        tester,
        const TabWorkshopScreen(),
        extraProviders: [
          ChangeNotifierProvider<ProjectService>.value(value: projects),
        ],
      );
      await tester.pumpAndSettle();
      final id = projects.addTrack(kind: AppMode.tracker, document: null);
      expect(_tab(tester).openProjectTrack(id), isFalse);
    });

    testWidgets('with no project provided the screen still works',
        (tester) async {
      await pumpGame(tester, const TabWorkshopScreen());
      await tester.pumpAndSettle();
      final tab = _tab(tester);
      expect(tab.addToProject(), isNull);
      expect(tab.hasLiveProjectLink, isFalse);
      expect(tab.writeBackToProject(), isFalse);
    });
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MelodyBridge.instance.clear();
  });

  testWidgets('a multi-part score opens one tab track per part',
      (tester) async {
    final part = parseTabFile('t.abc', utf8.encode(_abc)); // a Score
    await pumpGame(
      tester,
      TabWorkshopScreen(
        initialParts: MultiPartScore([part, part, part]),
        initialNames: const ['Lead', 'Rhythm', 'Bass'],
      ),
    );
    await tester.pumpAndSettle();
    // One editable tab track per part (not just the first).
    expect(_tab(tester).trackCount, 3);
  });

  testWidgets('Smart-tab-fingering OFF forces the heuristic (clears the model)',
      (tester) async {
    addTearDown(() => TabArranger.shared = null);
    TabArranger.shared = _StubModel(); // pretend a model was loaded earlier
    final off = SettingsService();
    await off.setSmartTabFingering(false);

    await pumpGame(
      tester,
      const TabWorkshopScreen(),
      extraProviders: [
        ChangeNotifierProvider<SettingsService>.value(value: off),
      ],
    );

    expect(off.smartTabFingering, isFalse);
    // initState saw the setting off and dropped the model → pure heuristic.
    expect(TabArranger.shared, isNull);
  });

  testWidgets('opens a recording as tab (injected transcriber)',
      (tester) async {
    // Fake audio→tab: ignores the audio, returns a canned one-note tab.
    const frets = {0: 7};
    final canned = TabDocument(
      tuning: Tuning.standardGuitar,
      columns: const [TabColumn(frets: frets)],
    );
    await pumpGame(
      tester,
      TabWorkshopScreen(debugAudioToTab: (mono, sr, tuning) async => canned),
    );
    final tab = _tab(tester);
    expect(tab.isTranscribingAudio, isFalse);

    // A valid (silent) mono WAV — readWavPcm16 must parse it; the fake ignores it.
    final wav = wavBytes(Int16List(2205), sampleRate: 22050);
    await tab.openAudioRecording(pickedName: 'riff.wav', pickedBytes: wav);
    await tester.pumpAndSettle();

    expect(tab.columnCount, 1);
    expect(tab.fretAt(0, 0), 7);
    expect(tab.isTranscribingAudio, isFalse);
  });

  testWidgets('recording → tab degrades gracefully when the model is absent',
      (tester) async {
    await pumpGame(
      tester,
      TabWorkshopScreen(debugAudioToTab: (mono, sr, tuning) async => null),
    );
    final tab = _tab(tester);
    final before = tab.columnCount;

    final wav = wavBytes(Int16List(2205), sampleRate: 22050);
    await tab.openAudioRecording(pickedName: 'r.wav', pickedBytes: wav);
    await tester.pumpAndSettle();

    expect(tab.columnCount, before); // unchanged
    expect(tester.takeException(), isNull); // a snackbar, no crash
  });

  for (final meter in [LoopMeter.threeFour, LoopMeter.sixEight]) {
    testWidgets('${meter.signature} workshop exchanges two bars of melody',
        (tester) async {
      final score = grooveScore(
        const [
          PatternCell(midis: [64], steps: 2),
          PatternCell(steps: 10),
        ],
        meter: meter,
      );
      await pumpGame(tester, TabWorkshopScreen(initialScore: score));
      final editor = _tab(tester);
      editor.shareMelody();
      final tune = MelodyBridge.instance.current!;
      expect(tune.meter, meter);
      expect(tune.steps, 12);
      expect(tune.cells.first.steps, 2);
      final before = editor.columnCount;
      MelodyBridge.instance.publish(
        SharedMelody(
          cells: tune.cells,
          tempoBpm: 120,
          meter: meter == LoopMeter.threeFour
              ? LoopMeter.sixEight
              : LoopMeter.threeFour,
        ),
      );
      expect(editor.canLoadSharedMelody, isFalse);
      editor.loadSharedMelody();
      expect(editor.columnCount, before);
      MelodyBridge.instance.publish(tune);
      expect(editor.canLoadSharedMelody, isTrue);
      editor.loadSharedMelody();
      await tester.pump();
      expect(editor.columnCount, greaterThan(before));
    });
  }

  testWidgets('shares the tab melody out and loads a shared tune in as frets',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    // The demo riff is non-empty, so its top voice publishes to the bridge.
    expect(tab.canShareMelody, isTrue);
    expect(tab.canLoadSharedMelody, isFalse);
    tab.shareMelody();
    final shared = MelodyBridge.instance.current;
    expect(shared, isNotNull);
    expect(shared!.source, 'tab');
    expect(shared.isEmpty, isFalse);

    // Now pull a controlled tune in — it lands as fretted columns.
    final before = tab.columnCount;
    MelodyBridge.instance.publish(
      SharedMelody(
        cells: const <PatternCell>[
          PatternCell(midis: [60], steps: 2), // C4
          PatternCell(midis: [64], steps: 2), // E4
          PatternCell(midis: [67], steps: 4), // G4
          PatternCell(steps: 8),
        ],
        tempoBpm: 120,
        source: 'loopmixer',
      ),
    );
    expect(tab.canLoadSharedMelody, isTrue);
    tab.loadSharedMelody();
    await tester.pump();
    expect(tab.columnCount, greaterThan(before));

    // Some placed fret sounds C4 (60) on the standard tuning (B3 string, fret 1).
    final soundsC4 = [
      for (var c = 0; c < tab.columnCount; c++)
        for (var s = 0; s < 6; s++)
          if (tab.fretAt(c, s) case final int f)
            tab.tuning.strings[s].midiNumber + f + tab.capo,
    ];
    expect(soundsC4, contains(60));
  });

  group('parseTabFile', () {
    test('reads an ABC file into a Score with notes', () {
      final score = parseTabFile('tune.abc', utf8.encode(_abc));
      final notes = score.measures
          .expand((m) => m.elements)
          .whereType<NoteElement>()
          .length;
      expect(notes, greaterThan(0));
    });

    test('throws on an unknown extension', () {
      expect(
        () => parseTabFile('weird.zzz', Uint8List(0)),
        throwsFormatException,
      );
    });

    test('accepts the documented tab import extensions', () {
      expect(tabImportExtensions, contains('gp'));
      expect(tabImportExtensions, contains('gpx'));
      expect(tabImportExtensions, contains('musicxml'));
    });
  });

  testWidgets('To Multitrack sends the tab band as a DAW clip', (tester) async {
    final daw = DawService();
    await pumpGame(
      tester,
      const TabWorkshopScreen(),
      extraProviders: [ChangeNotifierProvider<DawService>.value(value: daw)],
    );
    final tab = _tab(tester);

    // The demo riff is non-empty, so sending yields a clip that bakes.
    expect(daw.clipCount, 0);
    tab.sendToDaw();
    expect(daw.clipCount, 1);
    expect(daw.bake(), isNotEmpty);
  });

  testWidgets('opens with the demo riff and tuning/capo controls',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    expect(tab.sourceName, isNull); // demo, not a loaded file
    expect(tab.tuning.name, Tuning.standardGuitar.name);
    expect(tab.capo, 0);
    // The toolbar shows the active-track dropdown; tuning moved to Settings.
    expect(find.byType(DropdownButton<int>), findsOneWidget);
    await tester.tap(find.byIcon(Icons.tune)); // Settings, now in the app bar
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButton<Tuning>), findsOneWidget);
  });

  testWidgets('play-with-instrument renders the tab through a saved voice',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    // The demo riff has notes; a saved voice must render+play without throwing.
    final pcm = Float64List(1024);
    for (var i = 0; i < pcm.length; i++) {
      pcm[i] = 0.4 * math.sin(2 * math.pi * 220 * i / 44100);
    }
    expect(
      () => tab.debugPlayWithInstrument(SampleInstrument('v', pcm)),
      returnsNormally,
    );
  });

  testWidgets('the capo stepper is bounded at 0 and increments',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    // The capo stepper lives in the Settings sheet (app-bar gear); its + is the
    // first Icons.add there.
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pump();
    expect(tab.capo, 1);
  });

  testWidgets('opening a file updates the score + app-bar title',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    await tab.openScoreFile(
      pickedName: 'tune.abc',
      pickedBytes: utf8.encode(_abc),
    );
    await tester.pump();

    expect(tab.sourceName, 'tune.abc');
    expect(find.text('tune.abc'), findsWidgets);
  });

  testWidgets('a bad file surfaces an error and keeps the old score',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    await tab.openScoreFile(
      pickedName: 'broken.musicxml',
      pickedBytes: utf8.encode('<not-musicxml/>'),
    );
    await tester.pump();

    expect(tab.sourceName, isNull); // unchanged — still the demo
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('select a cell and enter a fret updates the grid',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    tab.selectCell(0, 0);
    await tester.pump();
    tab.enterFret(5);
    await tester.pump();
    expect(tab.fretAt(0, 0), 5);

    tab.deleteCell();
    await tester.pump();
    expect(tab.fretAt(0, 0), isNull);
  });

  testWidgets('the Tab Editor overflow menu owns utility actions',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    expect(find.byTooltip(l10n.tabMenu), findsOneWidget);
    await tester.tap(find.byTooltip(l10n.tabMenu));
    await tester.pumpAndSettle();

    expect(find.text(l10n.inspectMode), findsOneWidget);
    expect(find.text(l10n.tabPasteAscii), findsOneWidget);
    expect(find.text(l10n.tabSaveSongBook), findsOneWidget);
    expect(find.text(l10n.tabOpenWorkshop), findsOneWidget);
    expect(find.text(l10n.tabClear), findsOneWidget);

    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, l10n.inspectMode),
    );
    await tester.pump();
    expect(_tab(tester).inspectMode, isTrue);
  });

  testWidgets('D4 practice: the Loop and Speed-trainer toggles flip state',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    expect(_tab(tester).debugLoop, isFalse);
    expect(_tab(tester).debugSpeedTrainer, isFalse);

    await tester.tap(find.byTooltip(l10n.tabMenu));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Loop'),
    );
    await tester.pump();
    expect(_tab(tester).debugLoop, isTrue);

    await tester.tap(find.byTooltip(l10n.tabMenu));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Loop bar'),
    );
    await tester.pump();
    expect(_tab(tester).debugLoopBar, isTrue);

    await tester.tap(find.byTooltip(l10n.tabMenu));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Metronome'),
    );
    await tester.pump();
    expect(_tab(tester).debugMetronome, isTrue);

    await tester.tap(find.byTooltip(l10n.tabMenu));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Speed trainer'),
    );
    await tester.pump();
    expect(_tab(tester).debugSpeedTrainer, isTrue);
  });

  testWidgets('🔍 Inspect mode: a cell reports its fretted note',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    final open0 = tab.tuning.strings[0]; // string 0's open pitch

    expect(tab.inspectMode, isFalse);
    tab.toggleInspectMode();
    await tester.pump();
    expect(tab.inspectMode, isTrue);

    // Fret 0 sounds the open string; fret 3 is three semitones up.
    tab.selectCell(0, 0);
    tab.enterFret(0);
    await tester.pump();
    expect(tab.debugInspectInfo(0, 0)?.$1, open0.toString());

    tab.enterFret(3);
    await tester.pump();
    expect(
      tab.debugInspectInfo(0, 0)?.$1,
      Pitch.fromMidi(open0.midiNumber + 3).toString(),
    );
    // (Column-chord naming shares the Tracker's chordSymbolFor path, tested
    // there; here the single-note spelling is what's tab-specific.)
  });

  testWidgets('🔍 Inspect mode: desktop hover raises the corner card',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    // Inert until Inspect is on.
    tab.selectCell(0, 0);
    tab.enterFret(3);
    await tester.pump();
    tab.debugHoverCell(0, 0);
    await tester.pump();
    expect(tab.debugHoverCardShown, isFalse);

    tab.toggleInspectMode();
    await tester.pump();

    // Hovering a fretted cell shows the card; a fresh empty column clears it.
    tab.debugHoverCell(0, 0);
    await tester.pump();
    expect(tab.debugHoverCardShown, isTrue);

    tab.addColumn(); // inserts an empty column at index 1
    await tester.pump();
    tab.debugHoverCell(1, 0);
    await tester.pump();
    expect(tab.debugHoverCardShown, isFalse);
  });

  testWidgets('add and remove a column changes the count', (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    final before = tab.columnCount;
    tab.addColumn();
    await tester.pump();
    expect(tab.columnCount, before + 1);

    tab.removeColumnAtCursor();
    await tester.pump();
    expect(tab.columnCount, before);
  });

  testWidgets('duplicate bar copies the cursor bar after it', (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    tab.selectCell(0, 0);
    await tester.pump();
    final before = tab.columnCount;

    final added = tab.duplicateBar();
    await tester.pump();
    expect(added, greaterThan(0));
    expect(tab.columnCount, before + added);
  });

  testWidgets('transpose shifts the tab, and is blocked at the fret limit',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    tab.selectCell(0, 0);
    tab.enterFret(3); // a note at fret 3 on the top string
    await tester.pump();

    expect(tab.transposeBy(1), isTrue); // up one semitone
    await tester.pump();
    expect(tab.fretAt(0, 0), 4);

    expect(tab.transposeBy(-99), isFalse); // would fall off — refused
    await tester.pump();
    expect(tab.fretAt(0, 0), 4); // unchanged
  });

  testWidgets('undo reverts the last edit', (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    tab.selectCell(1, 2);
    await tester.pump();
    expect(tab.fretAt(1, 2), isNull);
    expect(tab.canUndo, isFalse);

    tab.enterFret(7);
    await tester.pump();
    expect(tab.fretAt(1, 2), 7);
    expect(tab.canUndo, isTrue);

    tab.undo();
    await tester.pump();
    expect(tab.fretAt(1, 2), isNull); // back to before the edit
    expect(tab.canUndo, isFalse);
    expect(tab.canRedo, isTrue);

    tab.redo();
    await tester.pump();
    expect(tab.fretAt(1, 2), 7); // the edit came back
    expect(tab.canRedo, isFalse);

    // A NEW edit clears the redo history.
    tab.undo();
    tab.enterFret(2);
    await tester.pump();
    expect(tab.canRedo, isFalse);

    // A refused transpose leaves no undo entry to burn.
    final undoDepth = tab.canUndo;
    tab.transposeBy(-99);
    await tester.pump();
    expect(tab.canUndo, undoDepth); // unchanged
  });

  testWidgets('generative insert adds a run after the cursor and moves it',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    tab.selectCell(0, 0);
    await tester.pump();
    final before = tab.columnCount;

    // Strum = one column; the cursor lands on it (the fret keypad now shows it).
    final strummed = tab.insertChordStyle('C', ChordStyle.strum);
    await tester.pump();
    expect(strummed, 1);
    expect(tab.columnCount, before + 1);

    // A one-octave major scale = 8 single-note columns.
    final scaled = tab.insertScale(48, 'Major');
    await tester.pump();
    expect(scaled, 8);
    expect(tab.columnCount, before + 1 + 8);

    // A Travis roll = 8 eighth-note columns, ×2 = 16.
    final travis = tab.insertChordStyle('C', ChordStyle.travis, repeat: 2);
    await tester.pump();
    expect(travis, 16);
    expect(tab.columnCount, before + 1 + 8 + 16);

    // A progression voiced as a strum = one column per chord (Pop = 4).
    final prog = tab.insertProgression('Pop (C–G–Am–F)', ChordStyle.strum);
    await tester.pump();
    expect(prog, 4);
    expect(tab.columnCount, before + 1 + 8 + 16 + 4);
  });

  testWidgets('the insert sheet previews without inserting', (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    final before = tab.columnCount;

    // Insert (pattern) is directly in the toolbar now.
    await tester.tap(find.widgetWithIcon(OutlinedButton, Icons.auto_awesome));
    await tester.pumpAndSettle();

    // Preview plays one pass through the transport — the document is untouched
    // and the sheet stays open (its Insert button is still showing).
    await tester.tap(find.widgetWithIcon(OutlinedButton, Icons.play_arrow));
    await tester.pump();
    expect(tab.columnCount, before); // nothing inserted
    // The sheet is still open (its Preview button is still showing).
    expect(
      find.widgetWithIcon(OutlinedButton, Icons.play_arrow),
      findsOneWidget,
    );
  });

  testWidgets('chord picker previews a chord without attaching it',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    tab.selectCell(0, 0);
    await tester.pump();
    expect(tab.chordNameAt(0), isNull);

    // Chord is directly in the toolbar now.
    await tester
        .tap(find.widgetWithIcon(OutlinedButton, Icons.grid_goldenratio));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithIcon(TextButton, Icons.play_arrow).first);
    await tester.pump();

    // Nothing attached; the picker is still open ("No chord" clear is showing).
    expect(tab.chordNameAt(0), isNull);
    expect(find.byIcon(Icons.clear), findsOneWidget);
  });

  testWidgets('tapping a fret keypad button writes to the selected cell',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    tab.selectCell(1, 2);
    await tester.pump();

    await tester.tap(find.widgetWithText(OutlinedButton, '7'));
    await tester.pump();
    expect(tab.fretAt(1, 2), 7);
  });

  testWidgets('toggling a technique chip marks the selected note',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    tab.selectCell(0, 0);
    tab.enterFret(5);
    await tester.pump();

    tab.toggleTechnique(TabTechnique.bend);
    await tester.pump();
    expect(tab.techniquesAt(0), contains(TabTechnique.bend));

    tab.toggleTechnique(TabTechnique.bend);
    await tester.pump();
    expect(tab.techniquesAt(0), isEmpty);
  });

  testWidgets('attaching a chord shows its name above the column',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    tab.selectCell(2, 0);
    await tester.pump();

    tab.setChordByName('G');
    await tester.pump();
    expect(tab.chordNameAt(2), 'G');
    expect(tab.fretAt(2, 0), 3);
    expect(tab.fretAt(2, 1), 0);
    expect(tab.fretAt(2, 4), 2);
    expect(tab.fretAt(2, 5), 3);

    tab.setChordByName(null);
    await tester.pump();
    expect(tab.chordNameAt(2), isNull);
    expect(tab.fretAt(2, 0), isNull);
  });

  testWidgets('Save to Song Book stores the tab as a song', (tester) async {
    final svc = UserSongsService();
    await pumpGame(
      tester,
      const TabWorkshopScreen(),
      extraProviders: [
        ChangeNotifierProvider<UserSongsService>.value(value: svc),
      ],
    );
    final tab = _tab(tester);

    expect(svc.songs, isEmpty);
    tab.saveToSongBook('My Riff');
    await tester.pump();
    expect(svc.songs, hasLength(1));
    expect(svc.songs.single.title, 'My Riff');
    expect(svc.songs.single.musicXml, contains('<score-partwise'));
  });

  testWidgets('a MusicXML tab edit preserves its string and fret on reimport',
      (tester) async {
    const xml = '''
<score-partwise version="4.0">
  <part-list><score-part id="P1"><part-name>Guitar</part-name></score-part></part-list>
  <part id="P1">
    <measure number="1">
      <attributes><divisions>1</divisions><clef><sign>TAB</sign><line>5</line></clef></attributes>
      <note>
        <pitch><step>E</step><octave>4</octave></pitch>
        <duration>4</duration><type>whole</type>
        <notations><technical><string>2</string><fret>5</fret></technical></notations>
      </note>
    </measure>
  </part>
</score-partwise>
''';
    final songs = UserSongsService();
    await pumpGame(
      tester,
      const TabWorkshopScreen(),
      extraProviders: [
        ChangeNotifierProvider<UserSongsService>.value(value: songs),
      ],
    );
    final tab = _tab(tester);
    await tab.openScoreFile(
      pickedName: 'guitar.musicxml',
      pickedBytes: utf8.encode(xml),
    );
    await tester.pumpAndSettle();
    expect(tab.sourceName, 'guitar.musicxml');
    expect(tab.fretAt(0, 1), 5);
    expect(tab.fretAt(0, 0), isNull);

    tab.selectCell(0, 1);
    tab.enterFret(7);
    await tester.pumpAndSettle();
    tab.saveToSongBook('Edited tab');
    final exported = songs.songs.single.musicXml;
    final note = scoreFromMusicXml(exported)
        .measures
        .first
        .elements
        .whereType<NoteElement>()
        .single;
    expect(note.pitches.single.midiNumber, 66);

    await tab.openScoreFile(
      pickedName: 'edited.musicxml',
      pickedBytes: utf8.encode(exported),
    );
    await tester.pumpAndSettle();
    expect(tab.sourceName, 'edited.musicxml');
    expect(tab.fretAt(0, 1), 7);
    expect(tab.fretAt(0, 0), isNull);
  });

  testWidgets('tracks: add, switch, edit independently, remove',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    expect(tab.trackCount, 1);
    expect(tab.activeTrack, 0);

    // Edit track 1.
    tab.selectCell(0, 0);
    tab.enterFret(5);
    await tester.pump();
    expect(tab.fretAt(0, 0), 5);

    // A new track is blank and becomes active.
    tab.addTrack();
    await tester.pump();
    expect(tab.trackCount, 2);
    expect(tab.activeTrack, 1);
    expect(tab.fretAt(0, 0), isNull);

    tab.selectCell(0, 0);
    tab.enterFret(7);
    await tester.pump();
    expect(tab.fretAt(0, 0), 7);

    // Track 1 kept its own edit.
    tab.selectTrack(0);
    await tester.pump();
    expect(tab.fretAt(0, 0), 5);

    // Removing drops to one track and never goes below one.
    tab.selectTrack(1);
    tab.removeTrack();
    await tester.pump();
    expect(tab.trackCount, 1);
    tab.removeTrack();
    await tester.pump();
    expect(tab.trackCount, 1);
  });

  testWidgets('saving a two-track band writes multi-part MusicXML',
      (tester) async {
    final svc = UserSongsService();
    await pumpGame(
      tester,
      const TabWorkshopScreen(),
      extraProviders: [
        ChangeNotifierProvider<UserSongsService>.value(value: svc),
      ],
    );
    final tab = _tab(tester)..addTrack();
    await tester.pump();
    tab.selectCell(0, 0);
    tab.enterFret(3);
    await tester.pump();

    tab.saveToSongBook('Band');
    await tester.pump();
    expect(svc.songs, hasLength(1));
    // Two parts in the score-partwise part-list.
    expect('<score-part '.allMatches(svc.songs.single.musicXml).length, 2);
  });

  testWidgets('mic readings land on the fretboard and advance the cursor',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);
    tab.selectCell(0, 0);
    await tester.pump();

    expect(tab.isListening, isFalse); // mic is off until toggled

    // Three agreeing frames of the open bottom string commit one placement.
    final lowE = Tuning.standardGuitar.strings[5].midiNumber;
    final freq = 440.0 * math.pow(2, (lowE - 69) / 12.0);
    for (var i = 0; i < 3; i++) {
      tab.debugFeedReading(
        PitchReading(frequency: freq, clarity: 0.99, a4: 440, rms: 0.2),
      );
    }
    await tester.pump();

    expect(tab.fretAt(0, 5), 0); // open, bottom string, at the cursor column
  });

  testWidgets('Open from Song Book loads a song as editable tab',
      (tester) async {
    final svc = UserSongsService();
    final xml = scoreToMusicXml(Score.simple(notes: 'c4:q d4 e4 f4'));
    svc.addSong(ImportedSong(id: 's1', title: 'Loaded Song', musicXml: xml));

    await pumpGame(
      tester,
      const TabWorkshopScreen(),
      extraProviders: [
        ChangeNotifierProvider<UserSongsService>.value(value: svc),
      ],
    );
    final tab = _tab(tester);
    expect(tab.sourceName, isNull); // demo

    tab.openSongMusicXml('Loaded Song', xml);
    await tester.pump();
    expect(tab.sourceName, 'Loaded Song');
    expect(tab.columnCount, greaterThan(0)); // notes became fretted columns
  });

  testWidgets('per-track mute/solo toggles on the active track',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester)..addTrack();
    await tester.pump();

    expect(tab.isMuted(1), isFalse);
    tab.toggleMute();
    await tester.pump();
    expect(tab.isMuted(1), isTrue);

    tab.toggleSolo();
    await tester.pump();
    expect(tab.isSoloed(1), isTrue);
  });

  testWidgets('pasting ASCII tab loads it into the active track',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    tab.pasteAsciiTab('e|-0-3-|\nB|-----|\nG|-----|\n'
        'D|-----|\nA|-----|\nE|-----|');
    await tester.pump();
    // The two events (open + 3rd fret on the top string) become fretted cells.
    final topRow = [
      for (var c = 0; c < tab.columnCount; c++) tab.fretAt(c, 0),
    ];
    expect(topRow, contains(0)); // the open note
    expect(topRow, contains(3)); // the 3rd-fret note
  });

  testWidgets('Open in Score Workshop hands over one part per track',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester)..addTrack();
    await tester.pump();

    final score = tab.debugWorkshopScore();
    expect(score.parts, hasLength(2)); // one Score per tab track
  });

  testWidgets('tempo control starts at 120', (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    expect(_tab(tester).bpm, 120);
  });

  testWidgets('ChordDiagramView paints a preset', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ChordDiagramView(kGuitarChords['C']!))),
    );
    expect(find.byType(ChordDiagramView), findsOneWidget);
  });

  testWidgets('play lights the sounding column, then stops', (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    // A note in the first column (a quarter = 500ms at 120bpm).
    tab.selectCell(0, 0);
    tab.enterFret(3);
    await tester.pump();

    tab.play();
    await tester.pump(); // kick the ticker
    await tester.pump(const Duration(milliseconds: 100));
    expect(tab.isPlaying, isTrue);
    expect(tab.highlightedIds, contains('t0'));

    // Tapping play again stops and clears the highlight.
    tab.play();
    await tester.pump();
    expect(tab.isPlaying, isFalse);
    expect(tab.highlightedIds, isEmpty);
  });

  testWidgets('count-in: enabling it counts in before playback, stop cancels',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester);

    expect(tab.countInOn, isFalse);
    tab.setCountIn(true);
    await tester.pump();
    expect(tab.countInOn, isTrue);

    // Play → the metronome count-in runs first (counting-in, not yet playing).
    tab.play();
    await tester.pump();
    expect(tab.isCountingIn, isTrue);
    expect(tab.isPlaying, isFalse);

    // Stopping during the count-in cancels it cleanly.
    tab.play(); // toggles stop
    await tester.pump();
    expect(tab.isCountingIn, isFalse);
    expect(tab.isPlaying, isFalse);
    // Let any pending count-in timer fire; it must not resume playback.
    await tester.pump(const Duration(seconds: 3));
    expect(tab.isPlaying, isFalse);
  });

  testWidgets('Tab and Notation are independent, combinable view toggles',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());

    // Default: standard notation staff + tab, together.
    expect(find.byType(StaffView), findsOneWidget);
    expect(find.byType(TabStaffView), findsOneWidget);
    expect(find.byType(GrandStaffView), findsNothing);

    // Switch Notation to grand staff — the TAB is still shown alongside it.
    await tester.tap(find.byIcon(Icons.piano)); // grand segment
    await tester.pump();
    expect(find.byType(GrandStaffView), findsOneWidget);
    expect(find.byType(StaffView), findsNothing);
    expect(find.byType(TabStaffView), findsOneWidget); // tab still there
    expect(tester.takeException(), isNull);

    // Turn the tab off (its FilterChip) — only the grand staff remains.
    await tester.tap(find.widgetWithIcon(FilterChip, Icons.grid_on));
    await tester.pump();
    expect(find.byType(TabStaffView), findsNothing);
    expect(find.byType(GrandStaffView), findsOneWidget);

    // Notation off — with tab off too, nothing but an empty pane.
    await tester.tap(find.byIcon(Icons.not_interested));
    await tester.pump();
    expect(find.byType(GrandStaffView), findsNothing);
    expect(find.byType(StaffView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('left-hand fingerings (B10, automatic)', () {
    testWidgets('names a finger per fret WITHOUT re-fretting the notes',
        (tester) async {
      await pumpGame(tester, const TabWorkshopScreen());
      final tab = _tab(tester);

      // Frets 1,2,3,4 on the low E string — one hand, one finger per fret.
      for (var i = 0; i < 4; i++) {
        if (i > 0) tab.addColumn();
        tab.selectCell(i, 5);
        await tester.pump();
        tab.enterFret(i + 1);
        await tester.pump();
      }
      final before = [for (var c = 0; c < 4; c++) tab.fretAt(c, 5)];
      expect(before, [1, 2, 3, 4]);

      tab.addLeftFingerings();
      await tester.pump();

      expect(
        [for (var c = 0; c < 4; c++) tab.leftFingersAt(c)?.single],
        [1, 2, 3, 4],
        reason: 'four consecutive frets under one hand',
      );
      expect(
        [for (var c = 0; c < 4; c++) tab.fretAt(c, 5)],
        before,
        reason: 'fingering a tab must NEVER move a note — the frets are the '
            "player's, not the arranger's",
      );

      // …and they must reach the ENGRAVED score, not stop at the tab grid —
      // the Score Editor twin of this silently did nothing until a test asked.
      final handed = tab.debugWorkshopScore().parts.first;
      final notes = handed.measures
          .expand((m) => m.elements)
          .whereType<NoteElement>()
          .toList();
      // Every noteful column is fingered — the screen opens on a demo tab, so
      // this is the whole document, not only the four columns edited above.
      expect(notes.every((n) => n.fingerings.isNotEmpty), isTrue);
      expect(
        [for (final n in notes.take(4)) n.fingerings.single],
        [1, 2, 3, 4],
      );
      expect(scoreToMusicXml(handed), contains('<fingering'));
    });

    testWidgets('the digits are VISIBLE on the tab grid, not just in the data',
        (tester) async {
      await pumpGame(tester, const TabWorkshopScreen());
      final tab = _tab(tester);
      tab.selectCell(0, 5);
      await tester.pump();
      tab.enterFret(3);
      await tester.pump();

      // Nothing is drawn before the action…
      expect(
        find.byKey(const ValueKey<String>('tab-finger-0-5')),
        findsNothing,
      );

      tab.addLeftFingerings();
      await tester.pumpAndSettle();

      // …and after it the cell carries its finger. This is the assertion that
      // matters: the action WROTE the digits correctly all along, but the grid
      // drew only the fret, so from the player's seat nothing had happened.
      final digit = find.byKey(const ValueKey<String>('tab-finger-0-5'));
      expect(digit, findsOneWidget);
      expect(tester.widget<Text>(digit).data, '1');
    });

    testWidgets('a barre is NAMED and SHOWN when the fingering pass runs',
        (tester) async {
      await pumpGame(tester, const TabWorkshopScreen());
      final tab = _tab(tester);

      // An F barre shape on the first column: strings 5..0 at frets
      // 1,3,3,2,1,1 — three notes share fret 1, which IS the barre.
      for (final (string, fret) in const [
        (5, 1),
        (4, 3),
        (3, 3),
        (2, 2),
        (1, 1),
        (0, 1),
      ]) {
        tab.selectCell(0, string);
        await tester.pump();
        tab.enterFret(fret);
        await tester.pump();
      }

      expect(
        find.byKey(const ValueKey<String>('tab-barre-0')),
        findsNothing,
        reason: 'no barre row until something has a barre',
      );

      tab.addLeftFingerings();
      await tester.pumpAndSettle();

      final mark = find.byKey(const ValueKey<String>('tab-barre-0'));
      expect(mark, findsOneWidget);
      expect(
        tester.widget<Text>(mark).data,
        'CI',
        reason: 'the barre lies at the first fret, printed as an engraver does',
      );
    });

    testWidgets('an open string shows no digit — a 0 beside a 0 fret is noise',
        (tester) async {
      await pumpGame(tester, const TabWorkshopScreen());
      final tab = _tab(tester);
      tab.selectCell(0, 5);
      await tester.pump();
      tab.enterFret(0);
      await tester.pump();
      tab.addLeftFingerings();
      await tester.pumpAndSettle();

      expect(tab.leftFingersAt(0), [0], reason: 'the data still records it');
      expect(
        find.byKey(const ValueKey<String>('tab-finger-0-5')),
        findsNothing,
        reason: 'but the grid does not print it',
      );
    });

    testWidgets('an open string is finger 0, and it is one undo step',
        (tester) async {
      await pumpGame(tester, const TabWorkshopScreen());
      final tab = _tab(tester);
      tab.selectCell(0, 5);
      await tester.pump();
      tab.enterFret(0);
      await tester.pump();

      tab.addLeftFingerings();
      await tester.pump();
      expect(tab.leftFingersAt(0), [0]);

      tab.undo();
      await tester.pump();
      expect(tab.leftFingersAt(0), isNull);
      expect(tab.fretAt(0, 5), 0, reason: 'undo restores only the digits');
    });
  });
}

/// A do-nothing [TabPositionModel] — stands in for a loaded labeler so the test
/// can prove the OFF toggle clears it.
class _StubModel implements TabPositionModel {
  @override
  List<Map<(int, int), double>?>? score(
    List<List<int>> columns,
    Tuning tuning, {
    int capo = 0,
    int maxFret = 20,
  }) =>
      null;
}
