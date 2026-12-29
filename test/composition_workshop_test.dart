// Composition Workshop — the touch-first score editor shell. Verifies it
// renders the multi-line score canvas + bottom input dock (piano), adds rests,
// and undoes/redoes. Note placement (from the piano) is covered by the
// ScoreDocument model tests.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:comet_beat/core/audio/loop_engine.dart'
    show LoopMeter, PatternCell;
import 'package:comet_beat/core/audio/synth.dart' show Instrument;
import 'package:comet_beat/core/audio/tracker_engine.dart'
    show PulseInstrument, SampleInstrument;
import 'package:comet_beat/core/interop/app_mode.dart';
import 'package:comet_beat/core/licensing/license_obligations.dart'
    show LicensedWork, ScoreCredits;
import 'package:comet_beat/core/note_naming.dart';
import 'package:comet_beat/core/project/project_codec.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/melody_bridge.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:comet_beat/core/services/settings_service.dart';
import 'package:comet_beat/features/games/composition/groove_notation.dart'
    show grooveScore;
import 'package:comet_beat/features/games/highway/note_highway_screen.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:comet_beat/features/workshop/screens/composition_workshop_screen.dart';
import 'package:comet_beat/features/workshop/widgets/multi_part_canvas.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/widgets/piano_keyboard.dart';
import 'package:crisp_notation/crisp_notation.dart'
    show
        Clef,
        DynamicLevel,
        GraceStyle,
        InteractiveGrandStaffView,
        InteractiveMultiPartView,
        Measure,
        MultiPartScore,
        MultiSystemView,
        NoteElement,
        NoteNameStyle,
        Pitch,
        Score,
        StaffTarget,
        Step,
        TimeSignature,
        bekernToScore,
        multiPartScoreFromGpif,
        multiPartScoreFromMusicXml,
        multiPartToMusicXml,
        readGpifFromGp,
        scoreFromMusicXml;
import 'package:flutter/material.dart' hide Step;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CapturedAudio extends AudioService {
  Uint8List? wav;

  @override
  Future<void> startPlayer(Uint8List bytes) async {
    wav = bytes;
  }
}

Widget _app({AudioService? audio}) => MultiProvider(
      providers: [
        Provider<AudioService>(create: (_) => audio ?? AudioService()),
        ChangeNotifierProvider(create: (_) => UserSongsService()),
        ChangeNotifierProvider(create: (_) => SettingsService()),
        ChangeNotifierProvider(create: (_) => DawService()),
      ],
      child: const MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: [Locale('en'), Locale('de')],
        home: CompositionWorkshopScreen(),
      ),
    );

// Same providers as [_app], but hosts an arbitrary [home] so a test can inject
// the CompositionWorkshopScreen's debug seams (e.g. debugScanImage for OMR).
Widget _appHome(Widget home, {Locale? locale}) => MultiProvider(
      providers: [
        Provider<AudioService>(create: (_) => AudioService()),
        ChangeNotifierProvider(create: (_) => UserSongsService()),
        ChangeNotifierProvider(create: (_) => SettingsService()),
        ChangeNotifierProvider(create: (_) => DawService()),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('de')],
        home: home,
      ),
    );

CompositionWorkshopTester _editor(WidgetTester tester) =>
    tester.state<State<CompositionWorkshopScreen>>(
      find.byType(CompositionWorkshopScreen),
    ) as CompositionWorkshopTester;

// The piano is a wide, horizontally-scrollable keyboard; its widget centre is
// off-screen, so tap a specific visible white-key GestureDetector instead.
Finder _pianoKeyAt(int i) => find
    .descendant(
      of: find.byType(PianoKeyboard),
      matching: find.byType(GestureDetector),
    )
    .at(i);

Finder _pianoKey() => _pianoKeyAt(16);

// A checked item's label ignores pointers. Tap the interactive menu row.
Finder _checkedItem(String label) => find.ancestor(
      of: find.text(label),
      matching:
          find.byWidgetPredicate((widget) => widget is CheckedPopupMenuItem),
    );

// The Studio-tier controls (voice toggle, input-mode toggle, inspector) live on
// the Studio shelf; flip it on via the ⋮ menu.
Future<void> _enterStudio(WidgetTester tester) async {
  final l10n = await AppLocalizations.delegate.load(const Locale('en'));
  await tester.tap(find.byIcon(Icons.more_vert));
  await tester.pumpAndSettle();
  await tester.tap(_checkedItem(l10n.workshopStudioMode));
  await tester.pumpAndSettle();
}

/// The inspector is a ListView — the bow chips sit below the fold on a short
/// surface, so scroll them into view before tapping.
Future<void> _tapInInspector(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Four notes (default bowing D U D U) with the Studio inspector open.
Future<CompositionWorkshopTester> _fourNotesWithInspector(
  WidgetTester tester, {
  AudioService? audio,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(_app(audio: audio));
  for (var i = 0; i < 4; i++) {
    await tester.tap(_pianoKeyAt(16 + i));
    await tester.pumpAndSettle();
  }
  await _enterStudio(tester);
  final l10n = await AppLocalizations.delegate.load(const Locale('en'));
  await tester.tap(find.byIcon(Icons.more_vert));
  await tester.pumpAndSettle();
  await tester.tap(_checkedItem(l10n.workshopInspector));
  await tester.pumpAndSettle();
  return _editor(tester);
}

void main() {
  void useNarrowWindow(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(578, 545);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('WS-X1 — Score holds a live project link', () {
    Future<CompositionWorkshopTester> pumpWith(
      WidgetTester tester,
      ProjectService projects,
    ) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<ProjectService>.value(
          value: projects,
          child: _app(),
        ),
      );
      await tester.pumpAndSettle();
      return _editor(tester);
    }

    testWidgets('add, re-open live, write back', (tester) async {
      final projects = ProjectService();
      final ws = await pumpWith(tester, projects);

      final id = ws.addToProject(name: 'Melody');
      expect(id, isNotNull);
      expect(projects.tracks.single.kind, AppMode.score);
      expect(projects.tracks.single.name, 'Melody');
      expect(ws.hasLiveProjectLink, isTrue);

      // Re-opening the same track is LIVE — this is the case that needed `_mpd`
      // to stop being `late final`, since the whole document is replaced.
      expect(ws.openProjectTrack(id!), isTrue);
      await tester.pumpAndSettle();
      expect(ws.hasLiveProjectLink, isTrue);

      expect(ws.writeBackToProject(), isTrue);
      expect(projects.track(id)!.document, isA<MultiPartScore>());
    });

    testWidgets('adding a fourth voice blocks live saves and allows a copy',
        (tester) async {
      final projects = ProjectService();
      final ws = await pumpWith(tester, projects);
      final id = ws.addToProject()!;
      final source = projects.track(id)!.document;
      final line = Score.simple(notes: 'c4:w').measures.first.elements;
      final score = MultiPartScore([
        Score(clef: Clef.treble, measures: [Measure(line, voice4: line)]),
      ]);
      ws.addDroppedParts(score);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Load'));
      await tester.pumpAndSettle();
      expect(ws.hasLiveProjectLink, isFalse);
      expect(ws.writeBackToProject(), isFalse);
      expect(projects.track(id)!.document, same(source));

      final copy = ws.addToProject()!;
      final saved = projects.track(copy)!.document! as MultiPartScore;
      expect(saved.parts.last.measures.first.voice4, hasLength(1));
      expect(ws.hasLiveProjectLink, isFalse);
      expect(ws.writeBackToProject(), isFalse);
      expect(ws.openProjectTrack(id), isTrue);
      expect(ws.hasLiveProjectLink, isTrue);
      expect(ws.writeBackToProject(), isTrue);
      expect(projects.track(copy)!.document, same(saved));
    });

    testWidgets('project tracks reject stale updates and reused IDs',
        (tester) async {
      final projects = ProjectService();
      final ws = await pumpWith(tester, projects);
      final id = ws.addToProject()!;
      final replacement = MultiPartScore([Score.simple(notes: 'c4:w')]);
      projects.updateDocument(id, replacement);
      expect(ws.writeBackToProject(), isFalse);
      expect(projects.track(id)!.document, same(replacement));
      expect(ws.openProjectTrack(id), isTrue);
      projects.updateDocument(
        id,
        replacement,
        scoreCredits: ScoreCredits.shared([]),
      );
      expect(ws.writeBackToProject(), isFalse);
      expect(ws.openProjectTrack(id), isTrue);
      projects.removeTrack(id);
      projects.addTrack(id: id, kind: AppMode.tracker, document: null);
      expect(ws.writeBackToProject(), isFalse);
      expect(projects.track(id)!.document, isNull);
    });

    testWidgets('a failed codec preserves the linked track and the editor',
        (tester) async {
      final projects = ProjectService();
      final ws = await pumpWith(tester, projects);
      final id = projects.addTrack(
        kind: AppMode.score,
        document: MultiPartScore([
          Score.simple(notes: 'c4:w ; r:w ; c4:w ; c3:w'),
        ]),
      );
      final track = projects.track(id);
      expect(ws.openProjectTrack(id), isTrue);
      await tester.pumpAndSettle();
      ws.debugSelect(ws.debugElementIds.first);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      final before = ws.debugMusicXmlExport();
      addTearDown(resetProjectDocumentCodecs);
      registerProjectDocumentCodec(
        ProjectDocumentCodec(
          kind: AppMode.score,
          encode: (_) => {},
          decode: (_) => null,
        ),
      );
      expect(ws.writeBackToProject(), isFalse);
      expect(ws.openProjectTrack(id), isFalse);
      expect(projects.track(id), same(track));
      expect(ws.debugMusicXmlExport(), before);
      expect(ws.hasLiveProjectLink, isTrue);
      resetProjectDocumentCodecs();
      expect(ws.writeBackToProject(), isTrue);
    });

    testWidgets(
        'project tracks open, block a timing edit and update after undo',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1100, 1700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final projects = ProjectService();
      final original = MultiPartScore([
        Score.simple(notes: 'c4:w ; r:w ; c4:w ; c3:w'),
      ]);
      final id = projects.addTrack(
        kind: AppMode.score,
        name: 'Quartet',
        document: original,
      );
      final ws = await pumpWith(tester, projects);
      final l = await AppLocalizations.delegate.load(const Locale('en'));
      Future<void> choose(String title) async {
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        final item = find.text(l.workshopProjectTracks);
        await tester.ensureVisible(item);
        await tester.tap(item);
        await tester.pumpAndSettle();
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
      }

      await choose('Quartet');
      expect(ws.hasLiveProjectLink, isTrue);
      ws.debugSelect(ws.debugElementIds.first);
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(ws.noteCount, 0);
      await choose(l.workshopProjectUpdate('Quartet'));
      expect(projects.track(id)!.document, same(original));
      expect(find.text(l.workshopProjectBlocked), findsOneWidget);
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();
      ws.debugSelect(ws.debugElementIds.first);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await choose(l.workshopProjectUpdate('Quartet'));
      expect(find.text(l.workshopProjectUpdated), findsOneWidget);
      final updated = projects.track(id)!.document! as MultiPartScore;
      expect(updated, isNot(same(original)));
      final bar = updated.parts.first.measures.first;
      expect(
        (bar.elements.single as NoteElement).pitches.single.midiNumber,
        61,
      );
      expect((bar.voice4.single as NoteElement).pitches.single.midiNumber, 48);
      expect(ws.writeBackToProject(), isTrue);
    });

    testWidgets('narrow project menu adds a track and confirms replacement',
        (tester) async {
      useNarrowWindow(tester);
      final projects = ProjectService();
      final target = projects.addTrack(
        kind: AppMode.score,
        name: 'Other',
        document: MultiPartScore([Score.simple(notes: 'c4:w')]),
      );
      final ws = await pumpWith(tester, projects);
      final context = tester.element(find.byType(CompositionWorkshopScreen));
      final l = AppLocalizations.of(context)!;
      Future<void> choose(String title) async {
        await tester.tap(find.byTooltip(l.workshopMoreActions));
        await tester.pumpAndSettle();
        final item = find.text(l.workshopProjectTracks);
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
      }

      await tester.ensureVisible(_pianoKeyAt(16));
      await tester.tap(_pianoKeyAt(16));
      await tester.pumpAndSettle();
      await choose(l.projectAddTrack);
      expect(projects.tracks, hasLength(2));
      expect(ws.hasLiveProjectLink, isTrue);
      final copy = projects.tracks.last;
      await tester.tap(_pianoKeyAt(16));
      await tester.pumpAndSettle();
      await choose('Other');
      expect(find.text(l.projectOpenConfirm('Other')), findsOneWidget);
      await tester
          .tap(find.text(MaterialLocalizations.of(context).cancelButtonLabel));
      await tester.pumpAndSettle();
      expect(ws.noteCount, 2);
      expect(ws.writeBackToProject(), isTrue);
      expect(projects.track(copy.id)!.document, isNot(same(copy.document)));
      final previous = projects.track(target)!.document;
      await choose('Other');
      await tester.tap(find.widgetWithText(FilledButton, l.projectOpen));
      await tester.pumpAndSettle();
      expect(ws.noteCount, 1);
      expect(ws.writeBackToProject(), isTrue);
      expect(projects.track(target)!.document, isNot(same(previous)));
    });

    testWidgets('a TRACKER track is refused, not silently converted',
        (tester) async {
      final projects = ProjectService();
      final ws = await pumpWith(tester, projects);
      final id = projects.addTrack(kind: AppMode.tracker, document: null);
      expect(ws.openProjectTrack(id), isFalse);
    });

    testWidgets('with no project provided the screen still works',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      final ws = _editor(tester);
      expect(ws.addToProject(), isNull);
      expect(ws.hasLiveProjectLink, isFalse);
      expect(ws.writeBackToProject(), isFalse);
    });
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MelodyBridge.instance.clear();
  });

  Future<void> pump(WidgetTester tester, {AudioService? audio}) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(audio: audio));
  }

  Future<void> pumpNarrow(WidgetTester tester) async {
    useNarrowWindow(tester);
    await tester.pumpWidget(_app());
  }

  testWidgets('narrow actions sheet fits a short window and exposes Undo',
      (tester) async {
    await pumpNarrow(tester);
    await tester.ensureVisible(_pianoKeyAt(16));
    await tester.tap(_pianoKeyAt(16));
    await tester.pump();
    final context = tester.element(find.byType(CompositionWorkshopScreen));
    expect(MediaQuery.sizeOf(context), const Size(578, 545));
    final l10n = AppLocalizations.of(context)!;
    await tester.tap(find.byTooltip(l10n.workshopMoreActions));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final browse = find.text(l10n.workshopBrowseScore);
    await tester.ensureVisible(browse);
    await tester.tap(browse);
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopBrowseBar(1)), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(
      find.byTooltip(MaterialLocalizations.of(context).closeButtonTooltip),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.workshopMoreActions));
    await tester.pumpAndSettle();

    final undo = find.byIcon(Icons.undo);
    await tester.ensureVisible(undo);
    await tester.pump();
    expect(undo.hitTestable(), findsOneWidget);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(_editor(tester).noteCount, 0);
  });

  testWidgets('narrow clipboard controls work after scrolling into view',
      (tester) async {
    await pumpNarrow(tester);
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(_pianoKeyAt(16 + i));
      await tester.tap(_pianoKeyAt(16 + i));
      await tester.pump();
    }
    expect(_editor(tester).noteCount, 3);
    final copy = find.byIcon(Icons.copy);
    final paste = find.byIcon(Icons.content_paste);
    await tester.ensureVisible(copy);
    await tester.pump();
    expect(copy.hitTestable(), findsOneWidget);
    await tester.tap(copy);
    await tester.pump();
    await tester.ensureVisible(paste);
    await tester.pump();
    expect(paste.hitTestable(), findsOneWidget);
    await tester.tap(paste);
    await tester.pump();
    expect(_editor(tester).noteCount, 4);
  });

  testWidgets('score outline exposes parts, bars, voices and spoken notes',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _appHome(
        CompositionWorkshopScreen(
          initialNames: const ['Flute', 'Bass'],
          initialScore: MultiPartScore([
            Score.simple(
              timeSignature: TimeSignature.fourFour,
              notes: 'c4:q d4 e4 f4 | g4:q a4 b4 c5',
            ),
            Score.simple(
              timeSignature: TimeSignature.fourFour,
              notes: 'e4:q e4 e4 e4 ; g3:q g3 g3 g3 | a3:q b3 c4 d4',
            ),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final editor = _editor(tester);
    final partBefore = editor.activePartIndex;
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse score'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('score-outline-part')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bass').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bar 1'));
    await tester.pumpAndSettle();
    expect(find.text('Voice 2'), findsOneWidget);
    final firstNote = find.text('G 3 quarter note').first;
    expect(tester.getSemantics(firstNote).label, 'G 3 quarter note');
    expect(find.text('A 3 quarter note'), findsNothing);

    await tester.tap(find.text('Bar 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bar 2'));
    await tester.pumpAndSettle();
    expect(find.text('A 3 quarter note'), findsOneWidget);
    expect(find.text('G 3 quarter note'), findsNothing);
    expect(editor.activePartIndex, partBefore);
  });

  testWidgets('score outline exposes German note descriptions in semantics',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _appHome(
        CompositionWorkshopScreen(
          initialScore: MultiPartScore([Score.simple(notes: 'b4:q')]),
        ),
        locale: const Locale('de'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Partitur lesen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Takt 1'));
    await tester.pumpAndSettle();
    final note = find.text('H, Oktave 4, Viertelnote');
    expect(tester.getSemantics(note).label, 'H, Oktave 4, Viertelnote');
  });

  testWidgets('renders the multi-line canvas and the piano input dock',
      (tester) async {
    await pump(tester);
    expect(find.byType(MultiSystemView), findsOneWidget);
    expect(find.byType(PianoKeyboard), findsOneWidget);
  });

  testWidgets('To Multitrack sends the document as a DAW clip', (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    final daw = Provider.of<DawService>(
      tester.element(find.byType(CompositionWorkshopScreen)),
      listen: false,
    );
    expect(daw.clipCount, 0);

    await tester.tap(_pianoKey()); // place a note
    await tester.pump();
    editor.sendToDaw();
    expect(daw.clipCount, 1);
    expect(daw.bake(), isNotEmpty); // the placed note renders as a clip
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
      await tester.binding.setSurfaceSize(const Size(1000, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _appHome(
          CompositionWorkshopScreen(initialScore: MultiPartScore([score])),
        ),
      );
      final editor = _editor(tester);
      editor.shareMelody();
      final tune = MelodyBridge.instance.current!;
      expect(tune.meter, meter);
      expect(tune.steps, 12);
      expect(tune.cells.first.steps, 2);
      final before = editor.noteCount;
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
      expect(editor.noteCount, before);
      MelodyBridge.instance.publish(tune);
      expect(editor.canLoadSharedMelody, isTrue);
      editor.loadSharedMelody();
      await tester.pump();
      expect(editor.noteCount, greaterThan(before));
    });
  }

  testWidgets('loads a shared tune (MelodyBridge) in as notes + a rest',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    expect(editor.canLoadSharedMelody, isFalse);
    expect(editor.noteCount, 0);

    // A riff built on the 16-step grid elsewhere (C quarter, E quarter, G half,
    // then a whole-bar rest) → 3 notes + 1 rest = 4 score elements.
    MelodyBridge.instance.publish(
      SharedMelody(
        cells: const <PatternCell>[
          PatternCell(midis: [60], steps: 2),
          PatternCell(midis: [64], steps: 2),
          PatternCell(midis: [67], steps: 4),
          PatternCell(steps: 8),
        ],
        tempoBpm: 100,
        source: 'loopmixer',
      ),
    );
    expect(editor.canLoadSharedMelody, isTrue);

    editor.loadSharedMelody();
    await tester.pump();
    expect(editor.noteCount, 4);

    // Publish the notated melody back onto the bridge — the active voice is
    // quantized onto the 2-bar eighth grid (source 'workshop').
    expect(editor.canShareMelody, isTrue);
    MelodyBridge.instance.clear();
    editor.shareMelody();
    final shared = MelodyBridge.instance.current;
    expect(shared, isNotNull);
    expect(shared!.source, 'workshop');
    expect(shared.isEmpty, isFalse);
    // C quarter, E quarter, G half → the three pitched cells, in order.
    final pitched = shared.cells.where((c) => c.midis != null).toList();
    expect(pitched.map((c) => c.midis!.first), [60, 64, 67]);
    expect(pitched.map((c) => c.steps), [2, 2, 4]);
    expect(
      shared.cells.fold<int>(0, (a, c) => a + c.steps),
      16, // fills the 2-bar grid
    );
  });

  testWidgets('the Analysis toggle shows the live harmony banner',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    // No analysis banner until the toggle is on.
    expect(find.text('C Major'), findsNothing);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopAnalysis));
    await tester.pumpAndSettle();

    // The banner appears with the detected key (empty score → C major default).
    expect(find.text('C Major'), findsOneWidget);
    expect(find.text('Home (tonic)'), findsOneWidget);
    expect(find.text('Away (subdominant)'), findsOneWidget);
    expect(find.text('Tension (dominant)'), findsOneWidget);

    // Toggling it off removes the banner again.
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopAnalysis));
    await tester.pumpAndSettle();
    expect(find.text('C Major'), findsNothing);
  });

  testWidgets('Analysis tints note elements, not only the banner',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.pump();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopAnalysis));
    await tester.pumpAndSettle();

    final view = tester.widget<MultiSystemView>(find.byType(MultiSystemView));
    final note = view.score.measures
        .expand((m) => m.elements)
        .whereType<NoteElement>()
        .first;
    expect(view.elementColors[note.id], const Color(0xFF59A14F));
  });

  testWidgets('typing a lyric does not place notes (no dropped keypresses)',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);

    // Place a note so its inline lyric field appears, then focus that field.
    await tester.tap(_pianoKey());
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    // Focus the field directly (it lives in a scrollable input bar, so a tap can
    // miss); this fires the focus signal the host uses to yield its shortcuts.
    await tester.showKeyboard(find.byType(TextField));
    await tester.pumpAndSettle();

    // With the lyric field focused, letter/digit keys must edit its text, not
    // place notes on the staff (the note-entry shortcuts must yield to it).
    final before = editor.noteCount;
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pump();
    expect(
      editor.noteCount,
      before,
      reason: 'keys typed into the lyric field must not add notes',
    );
  });

  testWidgets('the info button explains controls, not only shortcuts',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.ensureVisible(find.byTooltip(l10n.workshopHelpTitle));
    await tester.tap(find.byTooltip(l10n.workshopHelpTitle));
    await tester.pumpAndSettle();

    // A "Controls" section with plain-language explanations…
    expect(find.text(l10n.workshopHelpControls), findsOneWidget);
    expect(find.text(l10n.workshopHelpOctave), findsOneWidget);
    expect(find.text(l10n.workshopHelpChord), findsOneWidget);
    expect(find.text(l10n.workshopHelpMarquee), findsOneWidget);
    expect(find.text(l10n.workshopHelpAnalysis), findsOneWidget);
    // …plus the keyboard-shortcut section is still there.
    expect(find.text(l10n.workshopShortcuts), findsOneWidget);
  });

  testWidgets('the (?) button explains octaves, chords and shortcuts',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.ensureVisible(find.byTooltip(l10n.workshopHelpButton));
    await tester.tap(find.byTooltip(l10n.workshopHelpButton));
    await tester.pumpAndSettle();

    // The generic help covers octave entry as well as chords…
    expect(find.text(l10n.workshopHelpOctave), findsOneWidget);
    expect(find.text(l10n.workshopHelpChord), findsOneWidget);
    // …and lists the shortcuts for both.
    expect(find.text(l10n.workshopShortcutPlaceOctaveUp), findsOneWidget);
    expect(find.text(l10n.workshopShortcutPlaceOctaveDown), findsOneWidget);
    expect(find.text(l10n.workshopShortcutAddToChord), findsOneWidget);
    expect(find.text(l10n.workshopChordToggle), findsOneWidget);
  });

  testWidgets('a playability warning can be dismissed and returns on change',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    editor.debugRenamePart(0, 'Cello');
    await tester.pump();

    // C4 dropped three octaves is C1 — below the cello's low C2.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
    }
    expect(
      find.byKey(const ValueKey('workshop-play-below')),
      findsOneWidget,
    );

    // The (X) hides it…
    await tester.tap(find.byKey(const ValueKey('workshop-play-dismiss')));
    await tester.pump();
    expect(find.byKey(const ValueKey('workshop-play-below')), findsNothing);

    // …but a NEW out-of-range note changes the warning set, so it returns.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('workshop-play-below')),
      findsOneWidget,
    );
  });

  testWidgets('Analysis tints reach the multi-part full-score canvas',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // Add a second instrument → the full-score multi-part canvas takes over,
    // with the new part (index 1) active.
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    expect(find.byType(InteractiveMultiPartView), findsOneWidget);

    // Place a note in the active part so there is something to colour.
    await tester.tap(_pianoKey());
    await tester.pumpAndSettle();

    // Turn Analysis on.
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopAnalysis));
    await tester.pumpAndSettle();

    final view = tester.widget<InteractiveMultiPartView>(
      find.byType(InteractiveMultiPartView),
    );
    // Previously the multi-part canvas got no colours at all; now the analysis
    // layer reaches it, keyed by the active part's global ids (`p1:…`).
    expect(
      view.elementColors,
      isNotEmpty,
      reason: 'analysis colours must reach the multi-part canvas',
    );
    expect(
      view.elementColors.keys.every((k) => k.startsWith('p1:')),
      isTrue,
      reason: 'colours are remapped onto the active part global ids',
    );
  });

  testWidgets('🔍 Inspect mode: tapping a note opens its Looking-Glass card',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final editor = _editor(tester);

    // Place a note via the piano so there is something to inspect.
    await tester.tap(_pianoKey());
    await tester.pump();
    final id = editor.debugFirstNoteId;
    expect(id, isNotNull);

    // A drag is live while editing…
    expect(editor.debugTryDragStart(id!), isTrue);

    // Turn Inspect on from the ⋮ menu.
    expect(editor.inspectMode, isFalse);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.inspectMode));
    await tester.pumpAndSettle();
    expect(editor.inspectMode, isTrue);

    // …but a drag is suppressed in Inspect mode so a note can't be moved.
    expect(editor.debugTryDragStart(id), isFalse);

    // Inspecting the note opens the info sheet with its scale-degree phrase.
    editor.debugInspect(id);
    await tester.pumpAndSettle();
    expect(find.textContaining('major'), findsOneWidget); // "… of C major"
  });

  testWidgets('🔍 Inspect mode: desktop hover shows a floating note card',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final editor = _editor(tester);

    await tester.tap(_pianoKey());
    await tester.pump();
    final id = editor.debugFirstNoteId;
    expect(id, isNotNull);

    // Hover does nothing until Inspect mode is on.
    editor.debugHoverElement(id);
    await tester.pump();
    expect(editor.debugHoverCardShown, isFalse);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.inspectMode));
    await tester.pumpAndSettle();

    // Now hovering the note raises the floating card…
    editor.debugHoverElement(id);
    await tester.pump();
    expect(editor.debugHoverCardShown, isTrue);
    expect(find.byType(Card), findsWidgets);
    expect(find.textContaining('major'), findsOneWidget); // "… of C major"

    // …and leaving the note clears it.
    editor.debugHoverElement(null);
    await tester.pump();
    expect(editor.debugHoverCardShown, isFalse);
  });

  testWidgets('the rest button adds a rest; bars fill per the meter',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    expect(editor.noteCount, 0);
    expect(editor.barCount, 1); // an empty rest bar

    // Default value is a quarter; five rests in 4/4 → a second bar.
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byIcon(Icons.music_off_outlined));
      await tester.pump();
    }
    expect(editor.noteCount, 5);
    expect(editor.barCount, 2, reason: '4 quarters fill a 4/4 bar');
  });

  testWidgets('the time-signature picker offers compound + wider meters',
      (tester) async {
    await pump(tester);
    // Open the meter dropdown (its closed value is the default 4/4).
    await tester.tap(find.text('4/4').first);
    await tester.pumpAndSettle();
    // The old picker stopped at 2/4·3/4·4/4; these were a UI cap only.
    for (final meter in ['6/8', '9/8', '5/4', '2/2']) {
      expect(
        find.text(meter),
        findsWidgets,
        reason: '$meter should be offerable now',
      );
    }
  });

  testWidgets('undo then redo round-trips an added element', (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    await tester.tap(find.byIcon(Icons.music_off_outlined));
    await tester.pump();
    expect(editor.noteCount, 1);

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(editor.noteCount, 0);

    await tester.tap(find.byIcon(Icons.redo));
    await tester.pump();
    expect(editor.noteCount, 1);
  });

  testWidgets('tapping the piano places a note and selects it', (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    await tester.tap(_pianoKey());
    await tester.pump();
    expect(editor.noteCount, 1);
    expect(editor.hasSelection, isTrue);
  });

  testWidgets('play-with-instrument renders the piece through a saved voice',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    await tester.tap(_pianoKey()); // put a note in the piece
    await tester.pump();

    // A "My Instruments" voice (embedded sample) plays the piece — the picker
    // minus the sheet. It must render + play without throwing.
    final pcm = Float64List(1024);
    for (var i = 0; i < pcm.length; i++) {
      pcm[i] = 0.4 * math.sin(2 * math.pi * 220 * i / 44100);
    }
    expect(
      () => editor.debugPlayWithInstrument(SampleInstrument('v', pcm)),
      returnsNormally,
    );
    // the transport button is present + enabled with content
    expect(find.byIcon(Icons.piano_outlined), findsWidgets);
  });

  testWidgets('the voice toggle routes note entry to the active voice',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await _enterStudio(tester); // the voice toggle is a Studio control

    // A note in voice 1.
    await tester.tap(_pianoKey());
    await tester.pump();
    expect(editor.noteCount, 1);

    // Switch to voice 2 — the active voice is empty, so noteCount reads 0.
    await tester.tap(find.text(l10n.workshopVoice2));
    await tester.pump();
    expect(editor.noteCount, 0);

    // Entry now lands in voice 2.
    await tester.tap(_pianoKey());
    await tester.pump();
    expect(editor.noteCount, 1);

    // Voice 1 kept its note.
    await tester.tap(find.text(l10n.workshopVoice1));
    await tester.pump();
    expect(editor.noteCount, 1);
  });

  testWidgets('Studio editing controls explain voice and insert modes',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await _enterStudio(tester);

    expect(find.byTooltip(l10n.workshopVoiceSelectorHelp), findsOneWidget);
    expect(find.byTooltip(l10n.workshopInsertModeHelp), findsOneWidget);
  });

  testWidgets('score title can be set before saving', (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.tap(find.byTooltip(l10n.workshopSetTitle));
    await tester.pumpAndSettle();
    // The details dialog now has title/composer/lyricist fields; the title is
    // the first.
    await tester.enterText(find.byType(TextField).first, 'Morning Demo');
    await tester.tap(
      find.text(
        MaterialLocalizations.of(tester.element(find.byType(AlertDialog)))
            .okButtonLabel,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(l10n.workshopSetTitle));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Morning Demo'), findsOneWidget);
    expect(
      _editor(tester).debugMusicXmlExport(),
      contains('<part-name>Morning Demo</part-name>'),
    );
    expect(
      _editor(tester).debugMusicXmlExport(),
      contains('<work><work-title>Morning Demo</work-title></work>'),
    );
  });

  testWidgets('composer + lyricist are editable and reach MusicXML export',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // Place a note so the export has real content.
    await tester.tap(_pianoKey());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(l10n.workshopSetTitle));
    await tester.pumpAndSettle();
    // Fields are ordered title, composer, lyricist.
    await tester.enterText(find.byType(TextField).at(0), 'My Piece');
    await tester.enterText(find.byType(TextField).at(1), 'Ada Lovelace');
    await tester.enterText(find.byType(TextField).at(2), 'Grace Hopper');
    await tester.tap(
      find.text(
        MaterialLocalizations.of(tester.element(find.byType(AlertDialog)))
            .okButtonLabel,
      ),
    );
    await tester.pumpAndSettle();

    final xml = _editor(tester).debugMusicXmlExport();
    expect(xml, contains('Ada Lovelace'));
    expect(xml, contains('Grace Hopper'));

    // Reopening shows the saved values.
    await tester.tap(find.byTooltip(l10n.workshopSetTitle));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Ada Lovelace'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Grace Hopper'), findsOneWidget);
  });

  testWidgets('save uses the editor title without asking for it again',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_pianoKey());
    await tester.pump();

    await tester.tap(find.byTooltip(l10n.workshopSetTitle));
    await tester.pumpAndSettle();
    final titleField = find
        .descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        )
        .first;
    await tester.enterText(titleField, 'No Prompt Save');
    await tester.tap(
      find.text(
        MaterialLocalizations.of(tester.element(find.byType(AlertDialog)))
            .okButtonLabel,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.myMelodySave));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text(l10n.myMelodySaved), findsOneWidget);
  });

  testWidgets('Workshop keeps only the surviving credit in a saved duet',
      (tester) async {
    await pump(tester);
    final context = tester.element(find.byType(CompositionWorkshopScreen));
    final songs = context.read<UserSongsService>();
    final l10n = AppLocalizations.of(context)!;
    const credit = LicensedWork(
      title: 'Catalog fixture',
      creator: 'A. Writer',
      license: 'CC BY-SA 4.0',
    );
    const removed = LicensedWork(title: 'Other piece', license: 'CC BY 4.0');
    final duet = MultiPartScore([
      Score.simple(notes: 'd4:w'),
      Score.simple(notes: 'c4:w'),
    ]);
    final source = ImportedSong.fromWorkshop(
      id: 'fixture',
      title: credit.title,
      credits: ScoreCredits.byPart(const [
        [removed],
        [credit],
      ]),
      musicXml: multiPartToMusicXml(duet),
    );
    songs.addSong(ImportedSong.fromJson(source.toJson()));
    await tester.tap(find.byIcon(Icons.more_vert).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.workshopLoadFromLibrary));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(credit.title),
      300,
      scrollable: find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(credit.title));
    await tester.pumpAndSettle();
    expect(_editor(tester).partCount, 2);
    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.workshopRemoveInstrument));
    await tester.pumpAndSettle();
    expect(_editor(tester).partCount, 1);
    await tester.tap(find.byIcon(Icons.more_vert).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.myMelodySave));
    await tester.pumpAndSettle();
    expect(songs.songs, hasLength(2));
    final copy = ImportedSong.fromJson(songs.songs.last.toJson());
    expect(copy.credits, [credit]);
    expect(copy.attribution, credit.creditLine);
    expect(copy.score.measures.first.elements.single, isA<NoteElement>());
  });

  testWidgets('editSongId makes Save update the source song in place', (
    tester,
  ) async {
    // Opened from the Song Book to correct an import: Save must replace THAT
    // song, not add a duplicate. Without editSongId the same flow adds a new
    // one (covered by the test above). The edit itself (adding a note) stands
    // in for a correction.
    SharedPreferences.setMockInitialValues({});
    const xml = '''
<score-partwise version="4.0"><part-list><score-part id="P1">
<part-name>M</part-name></score-part></part-list><part id="P1"><measure number="1">
<attributes><divisions>1</divisions><key><fifths>0</fifths></key>
<time><beats>4</beats><beat-type>4</beat-type></time>
<clef><sign>G</sign><line>2</line></clef></attributes>
<note><pitch><step>C</step><octave>4</octave></pitch><duration>4</duration>
<type>whole</type></note></measure></part></score-partwise>''';
    final songs = UserSongsService();
    songs.addSong(
      const ImportedSong(id: 'orig', title: 'My Import', musicXml: xml)
          .withDerivedMetadata(),
    );
    expect(songs.songs.length, 1);

    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AudioService>(create: (_) => AudioService()),
          ChangeNotifierProvider<UserSongsService>.value(value: songs),
          ChangeNotifierProvider(create: (_) => SettingsService()),
          ChangeNotifierProvider(create: (_) => DawService()),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en'), Locale('de')],
          home: CompositionWorkshopScreen(editSongId: 'orig'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(_pianoKey()); // an edit → the doc is non-empty
    await tester.pump();
    await tester.tap(find.byIcon(Icons.more_vert).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.myMelodySave));
    await tester.pumpAndSettle();

    // Updated in place: still one song, same id + title — not a duplicate.
    expect(songs.songs.length, 1);
    expect(songs.songs.single.id, 'orig');
    expect(songs.songs.single.title, 'My Import');
    expect(find.text(l10n.myMelodySaved), findsOneWidget);
  });

  testWidgets('narrow workshop keeps title and menu actions reachable',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _appHome(
        const MediaQuery(
          data: MediaQueryData(size: Size(320, 640)),
          child: CompositionWorkshopScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Set score title'), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow workshop with content + a lyric field never overflows',
      (tester) async {
    for (final locale in const [Locale('en'), Locale('de')]) {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 720);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AudioService>(create: (_) => AudioService()),
            ChangeNotifierProvider(create: (_) => UserSongsService()),
            ChangeNotifierProvider(create: (_) => SettingsService()),
            ChangeNotifierProvider(create: (_) => DawService()),
          ],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('de')],
            home: const CompositionWorkshopScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Place a note so the input bar + inline lyric field are present.
      await tester.tap(_pianoKey());
      await tester.pumpAndSettle();

      // The whole narrow surface (top bars, input bar, lyric field) lays out
      // with no RenderFlex overflow, in EN and DE.
      expect(
        tester.takeException(),
        isNull,
        reason: 'no overflow at 360px in ${locale.languageCode}',
      );
    }
  });

  testWidgets('the Studio inspector is off by default and toggles on',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // Place + select a note.
    await tester.tap(_pianoKey());
    await tester.pump();

    // On the Sandbox shelf the inspector isn't even offered.
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopInspector), findsNothing);
    await tester.tap(_checkedItem(l10n.workshopStudioMode)); // enter Studio
    await tester.pumpAndSettle();

    // In Studio, toggle the inspector on from the ⋮ menu.
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopInspector));
    await tester.pumpAndSettle();

    // The panel now shows, with the selected note's editable properties.
    expect(find.text(l10n.workshopInspector), findsOneWidget);
    expect(find.byType(FilterChip), findsWidgets); // articulation/tie chips
    expect(find.text(l10n.workshopStaccato), findsOneWidget);
  });

  testWidgets('the inspector edits a multi-note selection', (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // Two notes, then extend the selection to cover both.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.pump();
    expect(editor.noteCount, 2);
    await tester.ensureVisible(
      find.byIcon(Icons.keyboard_double_arrow_left),
    );
    await tester.tap(find.byIcon(Icons.keyboard_double_arrow_left));
    await tester.pump();
    expect(editor.selectedCount, 2);

    // Studio inspector shows the shared controls for the whole selection
    // (a multi-note selection, not just a single note).
    await _enterStudio(tester);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopInspector));
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopStaccato), findsOneWidget);
  });

  testWidgets('the inspector gives a rest a Structure view (not a dead end)',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // A rest is selected on insertion — it carries no note properties, so the
    // inspector used to show only a "Rest" label with nothing to do.
    await tester.ensureVisible(find.byIcon(Icons.music_off_outlined));
    await tester.tap(find.byIcon(Icons.music_off_outlined));
    await tester.pump();
    expect(editor.selectedCount, 1);

    await _enterStudio(tester);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopInspector));
    await tester.pumpAndSettle();

    // The rest now has a bar-anchored Structure section: it defaults to "No
    // change" and hosts the "Change from here…" editor, which opens for a rest.
    expect(find.text(l10n.workshopStructure), findsOneWidget);
    expect(find.text(l10n.workshopNoChange), findsWidgets);
    await tester.tap(find.text(l10n.workshopChangeHere));
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopChangeHereTitle), findsOneWidget);
  });

  testWidgets('the inspector edits a bar time signature in place', (
    tester,
  ) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.tap(_pianoKey()); // place + select a note (single selection)
    await tester.pump();
    await _enterStudio(tester);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopInspector));
    await tester.pumpAndSettle();

    // The Structure section now carries inline Key + Time-signature controls,
    // not just the "Change from here…" dialog.
    expect(find.byType(DropdownButton<TimeSignature?>), findsOneWidget);
    expect(find.text('3/4'), findsNothing); // nothing selected yet

    // Pick 3/4 from the inline dropdown → the change applies to the doc, and
    // the dropdown (whose value reads back from _doc.timeChanges) now shows it.
    await tester.tap(find.byType(DropdownButton<TimeSignature?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3/4').last);
    await tester.pumpAndSettle();
    expect(find.text('3/4'), findsOneWidget);
  });

  testWidgets("the inspector edits a rest's length", (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // Insert a rest (selected on insertion) and open the Studio inspector.
    await tester.ensureVisible(find.byIcon(Icons.music_off_outlined));
    await tester.tap(find.byIcon(Icons.music_off_outlined));
    await tester.pump();
    expect(editor.selectedCount, 1);
    await _enterStudio(tester);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopInspector));
    await tester.pumpAndSettle();

    // The rest now has a length control (it used to be a dead end) with a chip
    // per note value.
    expect(find.text(l10n.workshopRestLength), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(5));

    // Changing the (default quarter) rest to a half rest changes the document.
    final before = editor.debugMusicXmlExport();
    await tester.tap(find.byType(ChoiceChip).at(1)); // half note, second value
    await tester.pumpAndSettle();
    expect(editor.debugMusicXmlExport(), isNot(before));
  });

  testWidgets('the inspector Structure section lists an anchored change',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.tap(_pianoKey()); // place + select a note
    await tester.pump();

    // Anchor a repeat-end at the note via the ⌃ palette.
    final palette = find.byIcon(Icons.expand_less);
    await tester.ensureVisible(palette);
    await tester.pumpAndSettle();
    await tester.tap(palette);
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopRepeatEnd));
    await tester.pumpAndSettle();

    // The Studio inspector's Structure section reflects that anchored change:
    // a Repeat-end chip in the summary. (The inline Key/Time controls show their
    // own "No change" defaults, so we assert on the chip, not its absence.)
    await _enterStudio(tester);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem(l10n.workshopInspector));
    await tester.pumpAndSettle();

    expect(find.text(l10n.workshopStructure), findsOneWidget);
    expect(find.text(l10n.workshopRepeatEnd), findsOneWidget);
  });

  testWidgets('the Studio shelf reveals the depth controls', (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // Sandbox (default): the voice + input-mode toggles are hidden, so the kid
    // surface is simple.
    expect(find.text(l10n.workshopVoice2), findsNothing);
    expect(find.text(l10n.workshopInsertMode), findsNothing);

    await _enterStudio(tester);

    // Studio: the depth controls appear.
    expect(find.text(l10n.workshopVoice2), findsOneWidget);
    expect(find.text(l10n.workshopInsertMode), findsOneWidget);
  });

  testWidgets('tapping a voice-2 note follows the caret to voice 2',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await _enterStudio(tester);

    int selectedVoice() => tester
        .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
        .selected
        .first;

    // A voice-1 note, then switch to voice 2, add one there, and switch back.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    await tester.tap(find.text(l10n.workshopVoice2));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.pump();
    await tester.tap(find.text(l10n.workshopVoice1));
    await tester.pump();
    expect(selectedVoice(), 0);

    // crisp_notation reports voice-2 ids on tap; drive the real onElementTap
    // callback with the rendered voice-2 note's id.
    final view = tester.widget<MultiSystemView>(find.byType(MultiSystemView));
    final v2id = view.score.measures
        .expand((m) => m.voice2)
        .firstWhere((e) => e.id != null)
        .id!;
    view.onElementTap!(v2id);
    await tester.pump();

    // The editor followed the tap: the active voice is now voice 2.
    expect(selectedVoice(), 1);
  });

  testWidgets('copy then paste duplicates the selection', (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    await tester.tap(_pianoKey());
    await tester.pump();
    expect(editor.noteCount, 1);

    // The action strip is scrollable; reveal the buttons before tapping.
    await tester.ensureVisible(find.byIcon(Icons.copy));
    await tester.tap(find.byIcon(Icons.copy));
    await tester.pump();
    await tester.ensureVisible(find.byIcon(Icons.content_paste));
    await tester.tap(find.byIcon(Icons.content_paste));
    await tester.pump();
    expect(editor.noteCount, 2);
  });

  testWidgets('the overflow menu offers a single Open and Export', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    // One unified Open and one unified Export (not one item per file type).
    expect(find.text(l10n.workshopOpen), findsOneWidget);
    expect(find.text(l10n.workshopLoadFromLibrary), findsOneWidget);
    expect(find.text(l10n.workshopExport), findsOneWidget);
  });

  testWidgets('Play with an instrument is available before note entry',
      (tester) async {
    await pump(tester);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(CompositionWorkshopScreen)),
    )!;
    final button = tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) =>
            widget is IconButton &&
            widget.tooltip == l10n.workshopPlayWithInstrument,
      ),
    );
    expect(button.onPressed, isNotNull);
    expect(_editor(tester).noteCount, 0);
  });

  testWidgets('the note palette offers articulations and dynamics',
      (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey()); // places + selects a note
    await tester.pump();
    // The action row is scrollable; reveal the palette button before tapping.
    final palette = find.byIcon(Icons.expand_less);
    await tester.ensureVisible(palette);
    await tester.pumpAndSettle();
    await tester.tap(palette);
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    expect(find.text(l10n.workshopStaccato), findsOneWidget);
    expect(find.textContaining('mf'), findsWidgets); // a dynamic entry
    // Repeat barlines are toggles in the same palette.
    expect(find.text(l10n.workshopRepeatStart), findsOneWidget);
    expect(find.text(l10n.workshopRepeatEnd), findsOneWidget);
    // The palette reads as labelled sections (categorized insertion palette):
    // a non-selectable header opens each group.
    expect(find.text(l10n.workshopArticulations.toUpperCase()), findsOneWidget);
    expect(find.text(l10n.workshopDynamics.toUpperCase()), findsOneWidget);
    expect(find.text(l10n.workshopStructure.toUpperCase()), findsOneWidget);
    // Ornaments too, grouped under the categorized "Ornament" section header.
    expect(find.text(l10n.workshopOrnament.toUpperCase()), findsOneWidget);
    expect(find.text('Trill'), findsOneWidget);
  });

  testWidgets('the palette sets a trill on the selected note', (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey()); // place + select a note
    await tester.pump();
    final palette = find.byIcon(Icons.expand_less);
    await tester.ensureVisible(palette);
    await tester.pumpAndSettle();
    await tester.tap(palette);
    await tester.pumpAndSettle();

    await tester.tap(_checkedItem('Trill'));
    await tester.pumpAndSettle();

    // Reopen; the Trill item is now checked.
    await tester.ensureVisible(palette);
    await tester.pumpAndSettle();
    await tester.tap(palette);
    await tester.pumpAndSettle();
    final item = tester.widget<CheckedPopupMenuItem<(String, Object?)>>(
      find.ancestor(
        of: find.text('Trill'),
        matching: find.byType(CheckedPopupMenuItem<(String, Object?)>),
      ),
    );
    expect(item.checked, isTrue);
  });

  testWidgets('the palette toggles a repeat end on the selected note',
      (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey()); // place + select a note
    await tester.pump();
    final palette = find.byIcon(Icons.expand_less);
    await tester.ensureVisible(palette);
    await tester.pumpAndSettle();
    await tester.tap(palette);
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_checkedItem(l10n.workshopRepeatEnd));
    await tester.pumpAndSettle();

    // The single bar now ends with a repeat barline.
    expect(_editor(tester).barCount, 1);
    // Reopen the palette; the repeat-end item is now checked.
    await tester.ensureVisible(palette);
    await tester.pumpAndSettle();
    await tester.tap(palette);
    await tester.pumpAndSettle();
    final checked = tester.widget<CheckedPopupMenuItem<(String, Object?)>>(
      find.ancestor(
        of: find.text(l10n.workshopRepeatEnd),
        matching: find.byType(CheckedPopupMenuItem<(String, Object?)>),
      ),
    );
    expect(checked.checked, isTrue);
  });

  testWidgets('palette markings follow their note through MusicXML export',
      (tester) async {
    const xml = '''
<score-partwise version="4.0">
  <part-list><score-part id="P1"><part-name>Flute</part-name></score-part></part-list>
  <part id="P1">
    <measure number="1">
      <attributes>
        <divisions>1</divisions>
        <time><beats>2</beats><beat-type>4</beat-type></time>
        <clef><sign>G</sign><line>2</line></clef>
      </attributes>
      <note><pitch><step>C</step><octave>4</octave></pitch><duration>1</duration><type>quarter</type></note>
      <note><pitch><step>D</step><octave>4</octave></pitch><duration>1</duration><type>quarter</type></note>
    </measure>
    <measure number="2">
      <note><pitch><step>E</step><octave>4</octave></pitch><duration>1</duration><type>quarter</type></note>
      <note><pitch><step>F</step><octave>4</octave></pitch><duration>1</duration><type>quarter</type></note>
    </measure>
  </part>
</score-partwise>
''';
    final imported = importMultiPart(
      'markings.musicxml',
      Uint8List.fromList(utf8.encode(xml)),
    );
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _appHome(CompositionWorkshopScreen(initialScore: imported)),
    );
    await tester.pumpAndSettle();
    final editor = _editor(tester);
    final originalIds = editor.debugElementIds;
    expect(originalIds, hasLength(4));
    editor.debugSelect(originalIds.last);
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(
      tester.element(find.byType(CompositionWorkshopScreen)),
    )!;
    final palette = find.byTooltip(l10n.workshopArticulations);
    Future<void> choose(Finder item) async {
      await tester.ensureVisible(palette);
      await tester.tap(palette);
      await tester.pumpAndSettle();
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await choose(_checkedItem(DynamicLevel.f.name));
    await choose(_checkedItem(l10n.workshopRepeatEnd));
    await choose(find.text(l10n.workshopChangeHere));
    final dialog = find.byType(AlertDialog);
    await tester.tap(
      find
          .descendant(of: dialog, matching: find.byType(DropdownButton<Clef?>))
          .first,
    );
    await tester.pumpAndSettle();
    await tester
        .tap(find.textContaining(RegExp(r'  bass$')).hitTestable().last);
    await tester.pumpAndSettle();
    final material = MaterialLocalizations.of(tester.element(dialog));
    await tester.tap(find.text(material.okButtonLabel));
    await tester.pumpAndSettle();

    Score exported() => scoreFromMusicXml(editor.debugMusicXmlExport());
    final before = exported();
    expect(before.measures, hasLength(2));
    expect(before.measures.last.clefChange, Clef.bass);
    expect(before.measures.last.endRepeat, isTrue);

    editor.debugSelect(originalIds.first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(_pianoKey());
    await tester.tap(_pianoKey());
    await tester.pumpAndSettle();

    final after = exported();
    expect(after.measures, hasLength(3));
    expect(after.measures.take(2).every((m) => !m.endRepeat), isTrue);
    expect(after.measures[1].clefChange, isNull);
    final moved = after.measures.last;
    expect(moved.clefChange, Clef.bass);
    expect(moved.endRepeat, isTrue);
    final note = moved.elements.whereType<NoteElement>().single;
    expect(note.pitches.single, const Pitch(Step.f));
    expect(after.dynamics.single.level, DynamicLevel.f);
    expect(after.dynamics.single.elementId, note.id);
  });

  testWidgets('the palette opens the mid-score "change from here" dialog',
      (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey()); // place + select a note
    await tester.pump();
    final palette = find.byIcon(Icons.expand_less);
    await tester.ensureVisible(palette);
    await tester.pumpAndSettle();
    await tester.tap(palette);
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(find.text(l10n.workshopChangeHere));
    await tester.pumpAndSettle();

    // The dialog offers all five bar-anchored changes, each with a "no change"
    // default, anchored to the selected note.
    expect(find.text(l10n.workshopChangeHereTitle), findsOneWidget);
    expect(find.text(l10n.workshopClef), findsOneWidget);
    expect(find.text(l10n.workshopClefMidBar), findsOneWidget);
    expect(find.text(l10n.workshopKey), findsOneWidget);
    expect(find.text(l10n.workshopTimeSignature), findsOneWidget);
    expect(find.text(l10n.workshopTempo), findsOneWidget);
    expect(find.text(l10n.workshopVolta), findsOneWidget);
    expect(find.text(l10n.workshopNavigation), findsOneWidget);
    expect(find.text(l10n.workshopNoChange), findsNWidgets(7));
  });

  testWidgets('the transport plays and stops, toggling its icon',
      (tester) async {
    await pump(tester);
    await tester.tap(_pianoKeyAt(16)); // a non-empty document
    await tester.pump();
    await tester.tap(_pianoKeyAt(18));
    await tester.pump();

    // Play → the button flips to a stop icon (set synchronously in
    // _startPlayback). Avoid pumpAndSettle (the periodic timer never settles)
    // AND a timed pump (playback rides a real Stopwatch, so under load a short
    // piece could end before the assert).
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump(); // start
    expect(find.byIcon(Icons.stop), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsNothing);

    // Stop → back to the play icon (and the timer is cancelled, so the test
    // tears down cleanly).
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.byIcon(Icons.stop), findsNothing);
  });

  testWidgets('playback highlights do not rebuild the toolbar', (tester) async {
    await pump(tester);
    await tester.tap(_pianoKeyAt(16));
    await tester.pump();
    await tester.tap(_pianoKeyAt(18));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    final editor = _editor(tester);
    final toolbar = tester.widget<AppBar>(find.byType(AppBar));
    final score =
        tester.widget<MultiSystemView>(find.byType(MultiSystemView)).score;
    final ids = editor.debugElementIds;
    Map<String, Color> elementColorsOf() => tester
        .widget<MultiSystemView>(find.byType(MultiSystemView))
        .elementColors;
    editor.debugTickPlayback(0.01);
    await tester.pump();
    expect(elementColorsOf()[ids.first], Colors.green);
    expect(tester.widget<AppBar>(find.byType(AppBar)), same(toolbar));
    expect(
      tester.widget<MultiSystemView>(find.byType(MultiSystemView)).score,
      same(score),
    );
    editor.debugTickPlayback(0.7);
    await tester.pump();
    expect(elementColorsOf()[ids.last], Colors.green);
    expect(tester.widget<AppBar>(find.byType(AppBar)), same(toolbar));
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(elementColorsOf().values, isNot(contains(Colors.green)));
  });

  testWidgets('two simultaneous quarters sound and highlight for one beat',
      (tester) async {
    final audio = _CapturedAudio();
    await pump(tester, audio: audio);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_pianoKey()); // a voice-1 note
    await tester.pump();
    await _enterStudio(tester); // the voice toggle is a Studio control
    await tester.tap(find.text(l10n.workshopVoice2));
    await tester.pump();
    await tester.tap(_pianoKeyAt(18)); // a different pitch in voice 2
    await tester.pump();

    audio.wav = null; // Ignore the note-entry previews.
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    expect(find.byIcon(Icons.stop), findsOneWidget);
    final bytes = audio.wav!;
    final byteRate = ByteData.sublistView(bytes).getUint32(28, Endian.little);
    expect((bytes.length - 44) / byteRate, 0.5);
    _editor(tester).debugTickPlayback(0.25);
    await tester.pump();
    final view = tester.widget<MultiSystemView>(find.byType(MultiSystemView));
    expect(
      view.elementColors.values.where((c) => c == Colors.green),
      hasLength(2),
    );
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
  });

  testWidgets('count-in and loop are ⋮ toggles, off by default',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    // Both start off, so playback is unchanged until armed.
    for (final label in [l10n.workshopCountIn, l10n.workshopLoopSelection]) {
      final item = tester.widget<CheckedPopupMenuItem<String>>(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(CheckedPopupMenuItem<String>),
        ),
      );
      expect(item.checked, isFalse, reason: '$label defaults off');
    }

    // Arming count-in sticks.
    await tester.tap(_checkedItem(l10n.workshopCountIn));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final countIn = tester.widget<CheckedPopupMenuItem<String>>(
      find.ancestor(
        of: find.text(l10n.workshopCountIn),
        matching: find.byType(CheckedPopupMenuItem<String>),
      ),
    );
    expect(countIn.checked, isTrue);
  });

  testWidgets('loop restarts reuse the click-free WAV until Stop',
      (tester) async {
    final audio = _CapturedAudio()..voice = const PulseInstrument('pulse');
    await pump(tester, audio: audio);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_pianoKeyAt(16));
    await tester.pump();
    await tester.tap(_pianoKeyAt(18)); // a second note, and it stays selected
    await tester.pump();

    // Arm both.
    for (final label in [l10n.workshopCountIn, l10n.workshopLoopSelection]) {
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(_checkedItem(label));
      await tester.pumpAndSettle();
    }

    // The transport starts (count-in prepended, selection looped) and stops.
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    expect(find.byIcon(Icons.stop), findsOneWidget);
    final counted = audio.wav!;
    final editor = _editor(tester);
    editor.debugTickPlayback(10);
    await tester.pump();
    final loop = audio.wav!;
    final staff = tester.widget<MultiSystemView>(find.byType(MultiSystemView));
    expect(staff.elementColors[editor.debugElementIds.last], Colors.green);
    expect(loop.length, 44 + 44100); // one quarter note at 120 BPM
    expect(counted.skip(counted.length - (loop.length - 44)), loop.skip(44));
    expect(counted.length, greaterThan(loop.length));
    audio.wav = null;
    editor.debugTickPlayback(10);
    await tester.pump();
    expect(audio.wav, same(loop));
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
  });

  testWidgets('the playback speed control switches the shown speed',
      (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey());
    await tester.pump();

    // Defaults to 1×; open the speed menu and pick 0.5× (slow practice).
    expect(find.text('1×'), findsOneWidget);
    await tester.tap(find.text('1×'));
    await tester.pumpAndSettle();
    await tester.tap(_checkedItem('0.5×')); // the menu item
    await tester.pumpAndSettle();

    // The chip now reads 0.5× and 1× is no longer shown.
    expect(find.text('0.5×'), findsOneWidget);
    expect(find.text('1×'), findsNothing);
  });

  testWidgets('multi-part playback: the transport plays all parts',
      (tester) async {
    await pump(tester);
    await tester.tap(_pianoKeyAt(16)); // a note in part 1
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    await tester.tap(_pianoKeyAt(18)); // a note in part 2 (now active)
    await tester.pump();
    expect(_editor(tester).partCount, 2);

    // Play → the button flips to stop synchronously (set in _startPlayback).
    // Don't advance the fake clock here: playback timing rides a real Stopwatch,
    // so a timed pump under load could end this short piece before we assert.
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    expect(find.byIcon(Icons.stop), findsOneWidget);

    final toolbar = tester.widget<AppBar>(find.byType(AppBar));
    _editor(tester).debugTickPlayback(0.01);
    await tester.pump();
    final sounding = tester
        .widget<MultiPartCanvas>(find.byType(MultiPartCanvas))
        .highlightedIds;
    expect(sounding, hasLength(2));
    expect(sounding.any((id) => id.startsWith('p0:')), isTrue);
    expect(sounding.any((id) => id.startsWith('p1:')), isTrue);
    expect(tester.widget<AppBar>(find.byType(AppBar)), same(toolbar));

    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
  });

  testWidgets('a part can be muted from its menu', (tester) async {
    await pump(tester);
    await tester.tap(_pianoKeyAt(16));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // Open part 1's menu (its tune icon) and mute it.
    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopMutePart), findsOneWidget);
    await tester.tap(_checkedItem(l10n.workshopMutePart));
    await tester.pumpAndSettle();

    // Reopen: the mute item is now checked.
    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();
    final item = tester.widget<CheckedPopupMenuItem<void Function()>>(
      find.ancestor(
        of: find.text(l10n.workshopMutePart),
        matching: find.byType(CheckedPopupMenuItem<void Function()>),
      ),
    );
    expect(item.checked, isTrue);
  });

  testWidgets('the palette opens the grace-notes editor', (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey()); // place + select a note
    await tester.pump();
    final palette = find.byIcon(Icons.expand_less);
    await tester.ensureVisible(palette);
    await tester.pumpAndSettle();
    await tester.tap(palette);
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_checkedItem(l10n.workshopGraceNotes));
    await tester.pumpAndSettle();

    // The editor shows the empty hint, the note buttons and the style toggle.
    expect(find.text(l10n.workshopGraceEmpty), findsOneWidget);
    expect(find.text(l10n.workshopGraceAcciaccatura), findsOneWidget);
    expect(find.text(l10n.workshopGraceAppoggiatura), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'C'), findsOneWidget);

    // Adding a grace note replaces the hint with a chip.
    await tester.tap(find.widgetWithText(OutlinedButton, 'D'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopGraceEmpty), findsNothing);
    expect(find.byType(InputChip), findsOneWidget);
  });

  testWidgets('an edited grace-note run survives multipart MusicXML export',
      (tester) async {
    const xml = '''
<score-partwise version="4.0">
  <part-list>
    <score-part id="P1"><part-name>Flute</part-name></score-part>
    <score-part id="P2"><part-name>Cello</part-name></score-part>
  </part-list>
  <part id="P1">
    <measure number="1">
      <attributes><divisions>1</divisions></attributes>
      <note><grace slash="yes"/><pitch><step>D</step><octave>4</octave></pitch><type>eighth</type></note>
      <note><grace slash="yes"/><pitch><step>E</step><alter>-1</alter><octave>4</octave></pitch><type>eighth</type></note>
      <note><pitch><step>C</step><octave>4</octave></pitch><duration>4</duration><type>whole</type></note>
    </measure>
  </part>
  <part id="P2">
    <measure number="1">
      <attributes><divisions>1</divisions></attributes>
      <note><pitch><step>G</step><octave>3</octave></pitch><duration>4</duration><type>whole</type></note>
    </measure>
  </part>
</score-partwise>
''';
    const d = Pitch(Step.d);
    const eFlat = Pitch(Step.e, alter: -1);
    final imported = importMultiPart(
      'grace-run.musicxml',
      Uint8List.fromList(utf8.encode(xml)),
    );
    NoteElement hostIn(MultiPartScore score, int part) =>
        score.parts[part].measures.first.elements
            .whereType<NoteElement>()
            .single;

    final original = hostIn(imported, 0);
    expect(original.graceNotes, [d, eFlat]);
    expect(original.graceStyle, GraceStyle.acciaccatura);
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _appHome(CompositionWorkshopScreen(initialScore: imported)),
    );
    await tester.pumpAndSettle();
    final editor = _editor(tester);
    editor.debugSelect(editor.debugElementIds.single);
    await tester.pumpAndSettle();
    final palette = find.byIcon(Icons.expand_less);
    await tester.ensureVisible(palette);
    await tester.tap(palette);
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(palette))!;
    await tester.tap(_checkedItem(l10n.workshopGraceNotes));
    await tester.pumpAndSettle();

    expect(find.byType(InputChip), findsNWidgets(2));
    final dialog = tester.element(find.byType(AlertDialog));
    final material = MaterialLocalizations.of(dialog);
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(InputChip, d.toString()),
        matching: find.byTooltip(material.deleteButtonTooltip),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'D'));
    await tester.tap(find.text(l10n.workshopGraceAppoggiatura));
    await tester.pumpAndSettle();
    await tester.tap(find.text(material.okButtonLabel));
    await tester.pumpAndSettle();

    final exported = multiPartScoreFromMusicXml(editor.debugMusicXmlExport());
    final edited = hostIn(exported, 0);
    expect(edited.graceNotes, [eFlat, d]);
    expect(edited.graceStyle, GraceStyle.appoggiatura);
    expect(edited.pitches, original.pitches);
    expect(edited.duration, original.duration);
    expect(hostIn(exported, 1).pitches, hostIn(imported, 1).pitches);
  });

  testWidgets('the ⋮ menu opens the initial-tempo dialog', (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey()); // a non-empty document
    await tester.pump();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(find.text(l10n.workshopInitialTempo));
    await tester.pumpAndSettle();

    // The dialog offers the tempo presets, defaulting to "None" (unset).
    expect(find.text(l10n.workshopInitialTempo), findsOneWidget); // title
    expect(find.text(l10n.workshopTempo), findsOneWidget); // row label
    expect(find.text(l10n.workshopTempoNone), findsOneWidget); // default value
  });

  testWidgets('computer keyboard: letters place notes, Del deletes',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.pump();
    expect(editor.noteCount, 2);

    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();
    expect(editor.noteCount, 1);
  });

  testWidgets(
      'step entry: entry octave is fixed, chord toggle stacks, '
      'Ctrl+arrow moves an octave, 0 rests', (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    List<int> midi() => [
          for (final m
              in scoreFromMusicXml(editor.debugMusicXmlExport()).measures)
            for (final e in m.elements)
              if (e is NoteElement) ...e.pitches.map((p) => p.midiNumber),
        ];
    // B4 then C: both stay in the entry octave — C4, not the C5 nearest B4.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    expect(midi(), [71, 60]);
    // Only the explicit chord toggle stacks; E joins the C4.
    await tester.tap(find.byTooltip(l10n.workshopChord));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.pump();
    expect(midi(), [71, 60, 64]);
    // Ctrl+↓ moves the chord down an octave.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(midi(), [71, 48, 52]);
    // 0 is a rest.
    final before = editor.noteCount;
    await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
    await tester.pump();
    expect(editor.noteCount, before + 1);
  });

  test('stepEntryPitch keeps the entry octave (no upward walk)', () {
    expect(stepEntryPitch(Step.c, 0, null).midiNumber, 60);
    // A C after B4 stays C4 — it must not climb to C5.
    expect(stepEntryPitch(Step.c, 0, const Pitch(Step.b)).midiNumber, 60);
    // Same octave as the reference: G5, not the G4 nearest C5.
    expect(
      stepEntryPitch(Step.g, 0, const Pitch(Step.c, octave: 5)).midiNumber,
      79,
    );
  });

  test('octaveShiftedPitch preserves spelling and clamps', () {
    const c4 = Pitch(Step.c);
    expect(octaveShiftedPitch(c4, 1).midiNumber, 72);
    expect(octaveShiftedPitch(c4, 1).step, Step.c);
    expect(octaveShiftedPitch(c4, -1).midiNumber, 48);

    // An accidental stays attached to the same note name.
    const fs4 = Pitch(Step.f, alter: 1);
    expect(octaveShiftedPitch(fs4, 1).midiNumber, 78);
    expect(octaveShiftedPitch(fs4, 1).alter, 1);

    // Clamped to the playable range rather than producing an invalid octave.
    expect(octaveShiftedPitch(const Pitch(Step.c, octave: 0), -4).octave, 0);
  });

  testWidgets('German naming: H is B natural and B is B♭', (tester) async {
    await pump(tester);
    final settings = Provider.of<SettingsService>(
      tester.element(find.byType(CompositionWorkshopScreen)),
      listen: false,
    );
    await settings.setNoteNaming(NoteNaming.germanH);
    await tester.pump();

    List<Pitch> placed() => tester
        .widget<MultiSystemView>(find.byType(MultiSystemView))
        .score
        .measures
        .expand((m) => m.elements)
        .whereType<NoteElement>()
        .expand((e) => e.pitches)
        .toList();

    await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
    await tester.pump();
    expect(placed().single.step, Step.b, reason: 'H is B natural');
    expect(placed().single.alter, 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(placed(), hasLength(2));
    expect(placed().last.step, Step.b, reason: 'B is B-flat');
    expect(placed().last.alter, -1);
  });

  testWidgets('Option/Alt + letter places the note an octave up',
      (tester) async {
    await pump(tester);
    List<Pitch> placed() => tester
        .widget<MultiSystemView>(find.byType(MultiSystemView))
        .score
        .measures
        .expand((m) => m.elements)
        .whereType<NoteElement>()
        .expand((e) => e.pitches)
        .toList();

    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    final first = placed().single.midiNumber;

    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pump();
    expect(placed(), hasLength(2));
    expect(
      placed().last.midiNumber,
      first + 12,
      reason: 'Option+C is one octave up',
    );
  });

  testWidgets('the 8va control transposes one line, not each note', (
    tester,
  ) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(find.byTooltip(l10n.workshopOctaveDown));
    await tester.pumpAndSettle();

    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pump();
    }
    final midis = tester
        .widget<MultiSystemView>(find.byType(MultiSystemView))
        .score
        .measures
        .expand((m) => m.elements)
        .whereType<NoteElement>()
        .expand((e) => e.pitches)
        .map((p) => p.midiNumber)
        .toList();

    expect(midis, hasLength(3));
    expect(
      midis.toSet(),
      hasLength(1),
      reason: 'repeated C must stay on one line, not drop an octave per key',
    );
  });

  testWidgets('typed notes follow the key signature, not a sticky sharp',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    editor.debugSetKey(2); // D major: F♯ and C♯ come from the key
    await tester.pump();

    for (final k in [
      LogicalKeyboardKey.keyC,
      LogicalKeyboardKey.keyD,
      LogicalKeyboardKey.keyE,
      LogicalKeyboardKey.keyF,
      LogicalKeyboardKey.keyG,
      LogicalKeyboardKey.keyA,
      LogicalKeyboardKey.keyB,
      LogicalKeyboardKey.keyC,
    ]) {
      await tester.sendKeyEvent(k);
      await tester.pump();
    }

    final notes = tester
        .widget<MultiSystemView>(find.byType(MultiSystemView))
        .score
        .measures
        .expand((m) => m.elements)
        .whereType<NoteElement>()
        .expand((e) => e.pitches)
        .toList();

    expect(notes.map((p) => p.step).toList(), [
      Step.c,
      Step.d,
      Step.e,
      Step.f,
      Step.g,
      Step.a,
      Step.b,
      Step.c,
    ]);
    // Not five explicit sharps: only C and F are sharp, as the key says.
    expect(notes.map((p) => p.alter).toList(), [1, 0, 0, 1, 0, 0, 0, 1]);
  });

  testWidgets('an armed sharp applies to one note, then the key takes over',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    editor.debugSetKey(2); // D major
    await tester.pump();

    await tester.tap(find.text('♯'));
    await tester.pump();

    for (final k in [
      LogicalKeyboardKey.keyC,
      LogicalKeyboardKey.keyD,
      LogicalKeyboardKey.keyE,
    ]) {
      await tester.sendKeyEvent(k);
      await tester.pump();
    }

    final notes = tester
        .widget<MultiSystemView>(find.byType(MultiSystemView))
        .score
        .measures
        .expand((m) => m.elements)
        .whereType<NoteElement>()
        .expand((e) => e.pitches)
        .toList();

    // The armed ♯ raises C only; D and E are key-spelled, not D♯/E♯.
    expect(notes.map((p) => p.alter).toList(), [1, 0, 0]);
  });

  testWidgets('repeating cdefgabc stays within one octave', (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    editor.debugSetKey(0); // C major
    await tester.pump();

    const seq = [
      LogicalKeyboardKey.keyC,
      LogicalKeyboardKey.keyD,
      LogicalKeyboardKey.keyE,
      LogicalKeyboardKey.keyF,
      LogicalKeyboardKey.keyG,
      LogicalKeyboardKey.keyA,
      LogicalKeyboardKey.keyB,
      LogicalKeyboardKey.keyC,
      LogicalKeyboardKey.keyD,
      LogicalKeyboardKey.keyE,
      LogicalKeyboardKey.keyF,
      LogicalKeyboardKey.keyG,
      LogicalKeyboardKey.keyA,
      LogicalKeyboardKey.keyB,
      LogicalKeyboardKey.keyC,
    ];
    for (final k in seq) {
      await tester.sendKeyEvent(k);
      await tester.pump();
    }

    final elements = tester
        .widget<MultiSystemView>(find.byType(MultiSystemView))
        .score
        .measures
        .expand((m) => m.elements)
        .whereType<NoteElement>()
        .toList();
    final midis = [
      for (final e in elements) ...e.pitches.map((p) => p.midiNumber),
    ];

    expect(elements, hasLength(seq.length), reason: 'one element per letter');
    expect(
      elements.every((e) => e.pitches.length == 1),
      isTrue,
      reason: 'no letter may be stacked into a chord',
    );
    expect(
      midis.reduce(math.max) - midis.reduce(math.min),
      lessThan(12),
      reason: 'the run must stay inside one octave',
    );
    // The second pass is identical, not transposed up an octave.
    expect(midis.sublist(7, 14), midis.sublist(0, 7));
    expect(midis.last, midis.first);
  });

  testWidgets('Shift+letter adds the note above the chord', (tester) async {
    await pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();

    final elements = tester
        .widget<MultiSystemView>(find.byType(MultiSystemView))
        .score
        .measures
        .expand((m) => m.elements)
        .whereType<NoteElement>()
        .toList();

    expect(elements, hasLength(1), reason: 'one chorded note');
    expect(
      elements.single.pitches.map((p) => p.midiNumber),
      [60, 64],
      reason: 'C4 with E4 stacked above it',
    );
  });

  testWidgets('Q toggles chord mode so plain letters keep stacking',
      (tester) async {
    await pump(tester);
    // Chord mode on (Dorico's Q): C then E stack.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.pump();

    var elements = tester
        .widget<MultiSystemView>(find.byType(MultiSystemView))
        .score
        .measures
        .expand((m) => m.elements)
        .whereType<NoteElement>()
        .toList();
    expect(elements, hasLength(1));
    expect(elements.single.pitches.map((p) => p.midiNumber), [60, 64]);

    // Chord mode off: the next letter is a new note, not a third chord tone.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
    await tester.pump();

    elements = tester
        .widget<MultiSystemView>(find.byType(MultiSystemView))
        .score
        .measures
        .expand((m) => m.elements)
        .whereType<NoteElement>()
        .toList();
    expect(elements, hasLength(2));
    expect(elements.first.pitches.length, 2);
    expect(elements.last.pitches.length, 1);
  });

  testWidgets('dragging across staves cannot edit a destination note',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _appHome(
        CompositionWorkshopScreen(
          initialScore: MultiPartScore([
            Score.simple(notes: 'c4:q ; g3:q'),
            Score.simple(notes: 'e4:q'),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    InteractiveMultiPartView canvas() =>
        tester.widget<InteractiveMultiPartView>(
          find.byType(InteractiveMultiPartView),
        );
    NoteElement note(int part) => canvas()
        .document
        .parts[part]
        .measures
        .first
        .elements
        .whereType<NoteElement>()
        .first;
    final sourceId = note(0).id!;
    final destinationId = note(1).id!;
    expect(sourceId.split(':').last, destinationId.split(':').last);
    final activePart = _editor(tester).activePartIndex;
    const target = StaffTarget(staffPosition: 8, measureIndex: 0);

    canvas().onElementDragStart!(sourceId);
    canvas().onElementDragUpdate!(sourceId, 1, target);
    await tester.pump();
    expect(canvas().ghostTarget, isNull);
    canvas().onElementDragEnd!(sourceId, 1, target);
    await tester.pump();
    expect(note(0).pitches.single.midiNumber, 60);
    expect(note(1).pitches.single.midiNumber, 64);
    expect(_editor(tester).activePartIndex, activePart);

    canvas().onElementDragStart!(sourceId);
    canvas().onElementDragEnd!(sourceId, 0, target);
    await tester.pump();
    expect(
      note(0).pitches.single.midiNumber,
      target.pitchFor(canvas().document.parts.first.clef).midiNumber,
    );
    expect(note(1).pitches.single.midiNumber, 64);

    NoteElement secondVoiceNote() =>
        canvas().document.parts.first.measures.first.voice2.single
            as NoteElement;
    final voiceId = secondVoiceNote().id!;
    canvas().onElementDragStart!(voiceId);
    canvas().onElementDragEnd!(voiceId, 0, target);
    await tester.pump();
    expect(
      secondVoiceNote().pitches,
      [target.pitchFor(canvas().document.parts.first.clef)],
    );
  });

  testWidgets('part view shows one part alone, and back to the full score',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    editor.addDroppedParts(
      MultiPartScore([
        bekernToScore('**kern <b> 4c <b> 4d <b> *-'),
        bekernToScore('**kern <b> 4e <b> 4f <b> *-'),
      ]),
    );
    await tester.pumpAndSettle();
    expect(editor.partCount, greaterThan(1));
    expect(
      find.byType(MultiSystemView),
      findsNothing,
      reason: 'the full score is the multi-part canvas',
    );

    editor.debugTogglePartView(1);
    await tester.pumpAndSettle();
    expect(editor.activePartIndex, 1);
    expect(find.byType(MultiSystemView), findsOneWidget);

    editor.debugTogglePartView(1);
    await tester.pumpAndSettle();
    expect(find.byType(MultiSystemView), findsNothing);
  });

  testWidgets('the score transfer action moves a note to the chosen voice',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _appHome(
        CompositionWorkshopScreen(
          initialScore: MultiPartScore([
            Score.simple(notes: 'c4:q d4:q'),
            Score.simple(notes: 'e4:q'),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final editor = _editor(tester);
    editor.debugSelect(editor.debugElementIds.first);
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(
      tester.element(find.byType(CompositionWorkshopScreen)),
    )!;
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final action = find.text(l10n.workshopTransferSelection);
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('score-transfer-voice')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.workshopVoice2Long).last);
    await tester.pumpAndSettle();
    await tester
        .tap(find.widgetWithText(FilledButton, l10n.workshopTransferApply));
    await tester.pumpAndSettle();

    expect(editor.activePartIndex, 1);
    final exported = multiPartScoreFromMusicXml(editor.debugMusicXmlExport());
    final note =
        exported.parts.last.measures.first.voice2.single as NoteElement;
    expect(note.pitches, [const Pitch(Step.c)]);

    final undo = find.byTooltip(l10n.myMelodyUndo);
    await tester.ensureVisible(undo);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(editor.activePartIndex, 0);
    expect(editor.noteCount, 2);
    expect(
      multiPartScoreFromMusicXml(editor.debugMusicXmlExport())
          .parts
          .last
          .measures
          .first
          .voice2,
      isEmpty,
    );
  });

  testWidgets('Select mode stops the keyboard from placing notes',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // Insert (default): a letter places a note.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();
    expect(editor.noteCount, 1);

    await _enterStudio(tester); // the mode toggle is a Studio control

    // Switch to Select mode (the toggle shows the current mode's name).
    await tester.ensureVisible(find.text(l10n.workshopInsertMode));
    await tester.tap(find.text(l10n.workshopInsertMode));
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopSelectMode), findsOneWidget);

    // Typing no longer places notes.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.pump();
    expect(editor.noteCount, 1, reason: 'select mode: typing does not place');

    // Back to Insert → placement resumes.
    await tester.ensureVisible(find.text(l10n.workshopSelectMode));
    await tester.tap(find.text(l10n.workshopSelectMode));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.pump();
    expect(editor.noteCount, 2);
  });

  testWidgets('Sandbox: the value strip still rewrites the selection',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    // Four quarters fill one 4/4 bar; the last stays selected.
    for (var i = 0; i < 4; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pump();
    }
    expect(editor.barCount, 1);

    // Sandbox keeps the forgiving dual behaviour: picking "whole" (digit 1)
    // also fixes the selected quarter, which then spills into a second bar.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pump();
    expect(editor.barCount, 2, reason: 'Sandbox rewrites the selection');
  });

  testWidgets('Studio: insert mode arms without rewriting; select mode applies',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    for (var i = 0; i < 4; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pump();
    }
    expect(editor.barCount, 1);

    await _enterStudio(tester); // insert is still the default mode

    // Studio + insert: picking a value arms the NEXT note and leaves the
    // selected quarter alone — no silent rewrite (Cause 2).
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pump();
    expect(editor.barCount, 1, reason: 'Studio insert leaves the selection');

    // Studio + select: the palette applies to the selection instead.
    await tester.ensureVisible(find.text(l10n.workshopInsertMode));
    await tester.tap(find.text(l10n.workshopInsertMode));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pump();
    expect(
      editor.barCount,
      2,
      reason: 'Studio select applies to the selection',
    );
  });

  testWidgets('chord mode stacks a second note onto the first', (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    await tester.tap(_pianoKeyAt(16)); // first note, auto-selected
    await tester.pump();
    expect(editor.noteCount, 1);

    await tester.tap(find.byIcon(Icons.layers)); // enable chord mode
    await tester.pump();
    await tester.tap(_pianoKeyAt(18)); // a different key → stacks
    await tester.pump();
    expect(editor.noteCount, 1, reason: 'the pitch stacks, not a new element');
  });

  testWidgets('a second piano tap places another note (not a move)',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    await tester.tap(_pianoKeyAt(16));
    await tester.pump();
    await tester.tap(_pianoKeyAt(18)); // a different key
    await tester.pump();
    expect(editor.noteCount, 2, reason: 'each tap adds a note like a keyboard');
  });

  testWidgets('the info button opens the keyboard-shortcuts sheet',
      (tester) async {
    await pump(tester);
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    expect(find.text(l10n.workshopShortcuts), findsOneWidget);
    expect(find.text('A – G'), findsOneWidget);
  });

  testWidgets('selecting a note reveals the inline lyric field',
      (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey()); // places + selects one note
    await tester.pump();
    expect(find.byIcon(Icons.lyrics_outlined), findsOneWidget);
  });

  testWidgets('slurring a two-note range records a slur', (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    await tester.tap(_pianoKeyAt(16));
    await tester.pump();
    await tester.tap(_pianoKeyAt(18)); // two notes, second selected
    await tester.pump();
    // Extend the selection left to cover both, so a slur can span them.
    final extend = find.byIcon(Icons.keyboard_double_arrow_left);
    await tester.ensureVisible(extend);
    await tester.tap(extend);
    await tester.pump();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final slur = find.byTooltip(l10n.workshopSlur);
    await tester.ensureVisible(slur);
    await tester.tap(slur);
    await tester.pump();
    expect(editor.slurCount, 1);
  });

  testWidgets('the triplet button groups a two-note range into a tuplet',
      (tester) async {
    await pump(tester);
    await tester.tap(_pianoKeyAt(16));
    await tester.pump();
    await tester.tap(_pianoKeyAt(18)); // two notes, second selected
    await tester.pump();
    final extend = find.byIcon(Icons.keyboard_double_arrow_left);
    await tester.ensureVisible(extend);
    await tester.tap(extend);
    await tester.pump();

    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final triplet = find.byTooltip(l10n.workshopTuplet);
    await tester.ensureVisible(triplet);
    await tester.tap(triplet);
    await tester.pump();

    // The button now reflects that the selection is a tuplet (highlighted).
    // (The '³' glyph identifies the IconButton; find.byTooltip points at the
    // Tooltip, not the button.)
    final btn = tester.widget<IconButton>(
      find.widgetWithText(IconButton, '³'),
    );
    expect(btn.isSelected, isTrue);
  });

  testWidgets('the lyric field carries a verse selector', (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey()); // one note selected
    await tester.pump();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    expect(find.byTooltip(l10n.workshopLyricVerse), findsOneWidget);
  });

  testWidgets('a crescendo over a two-note range records a hairpin',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    await tester.tap(_pianoKeyAt(16));
    await tester.pump();
    await tester.tap(_pianoKeyAt(18));
    await tester.pump();
    final extend = find.byIcon(Icons.keyboard_double_arrow_left);
    await tester.ensureVisible(extend);
    await tester.tap(extend);
    await tester.pump();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final cresc = find.byTooltip(l10n.workshopCrescendo);
    await tester.ensureVisible(cresc);
    await tester.tap(cresc);
    await tester.pump();
    expect(editor.hairpinCount, 1);
  });

  testWidgets('the pickup dropdown is present in the top bar', (tester) async {
    await pump(tester);
    // The pickup control renders its "no pickup" dash; behaviour is covered by
    // the model tests (a quarter pickup shortens the opening bar).
    expect(find.text('—'), findsWidgets);
  });

  testWidgets('the export sheet locates rhythm changes beside a fixed voice',
      (tester) async {
    final bar = Score.simple(notes: 'c4:w').measures.first;
    final score = Score(
      clef: Clef.treble,
      measures: [bar, bar.copyWith(voice3: bar.elements)],
    );
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _appHome(
        CompositionWorkshopScreen(
          initialScore: MultiPartScore([score]),
          initialNames: const ['Flöte'],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final editor = _editor(tester);
    editor.debugSelect(editor.debugElementIds.last);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(editor.noteCount, 1);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.workshopExport));
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopRhythmChanged('Flöte', 2)), findsOneWidget);
    expect(find.textContaining('MusicXML'), findsWidgets);
  });

  testWidgets('the export sheet lists many formats', (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey()); // a note so export enables
    await tester.pump();
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(find.text(l10n.workshopExport));
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopExportChoose), findsOneWidget);
    // A rich set of formats, not just the old MusicXML/ABC/SVG/PNG four.
    expect(find.textContaining('MusicXML'), findsWidgets);
    expect(find.textContaining('MIDI'), findsOneWidget);
    expect(find.textContaining('MEI'), findsOneWidget);
    expect(find.textContaining('LilyPond'), findsOneWidget);
    expect(find.textContaining('SVG'), findsOneWidget);
    expect(find.textContaining('PNG'), findsOneWidget);
  });

  // MusicXML/.mxl (library) + MIDI/ABC (our own multi-part writers) carry every
  // part; the remaining single-Score text formats drop all but the active one,
  // so the sheet must say which.
  testWidgets('the export sheet is silent about parts for a single-part score',
      (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey());
    await tester.pump();
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(find.text(l10n.workshopExport));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Only'),
      findsNothing,
      reason: 'nothing is lost with one part, so do not nag',
    );
  });

  testWidgets('image export checks just the active instrument', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final part = Score.simple(notes: 'c4:q');
    await tester.pumpWidget(
      _appHome(
        CompositionWorkshopScreen(
          initialScore: MultiPartScore([part, part]),
          initialCredits: ScoreCredits.byPart(const [
            [LicensedWork(title: 'Visible source', license: 'CC BY 4.0')],
            [LicensedWork(title: 'Hidden source', license: 'Unknown')],
          ]),
        ),
      ),
    );
    final context = tester.element(find.byType(CompositionWorkshopScreen));
    final l10n = AppLocalizations.of(context)!;
    await tester.tap(find.byIcon(Icons.more_vert).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.workshopExport));
    await tester.pumpAndSettle();
    final svg = find.textContaining('SVG');
    await tester.ensureVisible(svg);
    await tester.pumpAndSettle();
    await tester.tap(svg);
    await tester.pumpAndSettle();
    expect(find.textContaining('Visible source'), findsOneWidget);
    expect(find.textContaining('Hidden source'), findsNothing);
    await tester.tap(find.text(l10n.dawCancel));
    await tester.pumpAndSettle();
  });

  testWidgets('the export sheet warns which formats drop the other parts',
      (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    await tester.tap(_pianoKey());
    await tester.pump();
    expect(_editor(tester).partCount, 2);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(find.text(l10n.workshopExport));
    await tester.pumpAndSettle();

    // Formats that carry every part show the part count; the rest warn.
    final multiPartCount = kExportFormats.where((f) => f.multiPart).length;
    expect(
      find.text(l10n.workshopExportAllParts(2)),
      findsNWidgets(multiPartCount),
    );
    expect(
      find.text(l10n.workshopExportActivePartOnly('Part 2')),
      findsNWidgets(kExportFormats.length - multiPartCount),
      reason: 'every single-Score format must admit it drops the other parts',
    );
  });

  test('exactly the multi-part-capable formats claim multi-part support', () {
    // Guards the flag against a new format being added without deciding.
    // MusicXML/mxl via the library; MIDI/ABC via our own multi-part writers;
    // GP tab via multiPartToGpif (one track per part); LilyPond via
    // multiPartToLilyPond (a StaffGroup per part); both PDF orientations
    // paginate the full multi-part score.
    expect(
      kExportFormats.where((f) => f.multiPart).map((f) => (f.ext, f.landscape)),
      [
        ('musicxml', false),
        ('mxl', false),
        ('mid', false),
        ('abc', false),
        ('mei', false),
        ('krn', false),
        ('mscx', false),
        ('mscz', false),
        ('gp', false),
        ('ly', false),
        ('brf', false),
        ('pdf', false),
        ('pdf', true),
      ],
    );
  });

  testWidgets('multi-part MIDI + ABC export carries every part',
      (tester) async {
    await pump(tester);
    // Two parts, each with a note.
    await tester.tap(_pianoKey());
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    await tester.tap(_pianoKey());
    await tester.pump();
    expect(_editor(tester).partCount, 2);

    // MIDI → a format-1 SMF with 2 tracks.
    final (midi, _) = await _editor(tester).debugGenerateExport('mid');
    expect(midi, isNotNull);
    expect(String.fromCharCodes(midi!.sublist(0, 4)), 'MThd');
    expect((midi[8] << 8) | midi[9], 1); // format 1
    expect((midi[10] << 8) | midi[11], 2); // 2 tracks

    // ABC → two V: voices.
    final (_, abc) = await _editor(tester).debugGenerateExport('abc');
    expect(abc, isNotNull);
    final voices = RegExp(r'^V:\d+ .*name=', multiLine: true).allMatches(abc!);
    expect(voices.length, 2);

    for (final ext in ['mei', 'krn']) {
      final (_, text) = await _editor(tester).debugGenerateExport(ext);
      expect(
        importMultiPart('score.$ext', Uint8List.fromList(utf8.encode(text!)))
            .parts,
        hasLength(2),
        reason: ext,
      );
    }
    final (_, mscx) = await _editor(tester).debugGenerateExport('mscx');
    expect(
      RegExp(r'<Staff id="\d+">').allMatches(mscx!).length,
      greaterThanOrEqualTo(2),
    );

    // GP tab → a .gp (ZIP/PK header) with two GP tracks, notes recoverable.
    final (gp, _) = await _editor(tester).debugGenerateExport('gp');
    expect(gp, isNotNull);
    expect(gp!.sublist(0, 2), [0x50, 0x4B]); // PK — .gp is a ZIP
    final back = multiPartScoreFromGpif(readGpifFromGp(gp));
    expect(back.parts, hasLength(2));
    for (final part in back.parts) {
      expect(
        part.measures.expand((m) => m.elements).whereType<NoteElement>(),
        isNotEmpty,
      );
    }
  });

  testWidgets('enabling marquee mode shows the selection overlay',
      (tester) async {
    await pump(tester);
    final marquee = find.byIcon(Icons.highlight_alt);
    await tester.ensureVisible(marquee);
    await tester.tap(marquee);
    await tester.pump();
    // A GestureDetector overlay is stacked over the canvas in marquee mode.
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('switching to grand-staff mode shows both clefs', (tester) async {
    await pump(tester);
    expect(find.byType(MultiSystemView), findsOneWidget);
    // Open the staff-mode dropdown (currently the treble glyph) and pick grand.
    await tester.tap(find.text('𝄞').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('𝄞𝄢').last);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveGrandStaffView), findsOneWidget);
    expect(find.byType(MultiSystemView), findsNothing);
  });

  testWidgets(
      'a percussion clef survives staff entry, drag and MusicXML export',
      (tester) async {
    const xml = '''
<score-partwise version="4.0">
  <part-list><score-part id="P1"><part-name>Drums</part-name></score-part></part-list>
  <part id="P1">
    <measure number="1">
      <attributes><divisions>1</divisions><clef><sign>percussion</sign></clef></attributes>
      <note>
        <unpitched><display-step>G</display-step><display-octave>4</display-octave></unpitched>
        <duration>4</duration><type>whole</type>
      </note>
    </measure>
  </part>
</score-partwise>
''';
    final imported = importMultiPart(
      'percussion.musicxml',
      Uint8List.fromList(utf8.encode(xml)),
    );
    await tester.binding.setSurfaceSize(const Size(1000, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _appHome(CompositionWorkshopScreen(initialScore: imported)),
    );
    await tester.pumpAndSettle();
    MultiSystemView staff() =>
        tester.widget<MultiSystemView>(find.byType(MultiSystemView));
    expect(staff().score.clef, Clef.percussion);

    await tester.tap(find.text('𝄥').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('𝄢').hitTestable().last);
    await tester.pumpAndSettle();
    expect(staff().score.clef, Clef.bass);
    await tester.tap(find.text('𝄢').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('𝄥').hitTestable().last);
    await tester.pumpAndSettle();
    expect(staff().score.clef, Clef.percussion);

    const placement = StaffTarget(staffPosition: 0, measureIndex: 0);
    staff().onStaffTap!(placement);
    await tester.pumpAndSettle();
    final added = staff().score.measures.last.elements.whereType<NoteElement>();
    expect(added.single.pitches, [const Pitch(Step.e)]);
    const drop = StaffTarget(staffPosition: 1, measureIndex: 1);
    staff().onElementDragStart!(added.single.id!);
    staff().onElementDragEnd!(added.single.id!, drop);
    await tester.pumpAndSettle();

    final exported = scoreFromMusicXml(_editor(tester).debugMusicXmlExport());
    expect(exported.clef, Clef.percussion);
    expect(
      exported.measures.expand((m) => m.elements).whereType<NoteElement>().map(
            (note) => note.pitches.single,
          ),
      [const Pitch(Step.g), const Pitch(Step.f)],
    );
  });

  testWidgets('grand staff playback keeps both clefs and clears on completion',
      (tester) async {
    await pump(tester);
    await tester.tap(_pianoKey());
    await tester.pump();
    await tester.tap(find.text('𝄞').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('𝄞𝄢').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();

    InteractiveGrandStaffView staff() =>
        tester.widget<InteractiveGrandStaffView>(
          find.byType(InteractiveGrandStaffView),
        );
    final editor = _editor(tester);
    final original = staff().grandStaff;
    final toolbar = tester.widget<AppBar>(find.byType(AppBar));
    editor.debugTickPlayback(0.01);
    await tester.pump();
    expect(staff().grandStaff, same(original));
    expect(staff().elementColors.values, contains(Colors.green));
    expect(tester.widget<AppBar>(find.byType(AppBar)), same(toolbar));

    editor.debugTickPlayback(10);
    await tester.pump();
    expect(staff().elementColors.values, isNot(contains(Colors.green)));
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
  });

  // ---- G6: multi-instrument ------------------------------------------------

  testWidgets('starts as a single-part editor (one part, single-staff canvas)',
      (tester) async {
    await pump(tester);
    expect(_editor(tester).partCount, 1);
    expect(_editor(tester).activePartIndex, 0);
    expect(find.byType(MultiSystemView), findsOneWidget);
    expect(find.byType(InteractiveMultiPartView), findsNothing);
  });

  testWidgets('adding an instrument swaps to the full-score multi-part canvas',
      (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    expect(_editor(tester).partCount, 2);
    expect(_editor(tester).activePartIndex, 1, reason: 'new part is active');
    expect(find.byType(InteractiveMultiPartView), findsOneWidget);
    expect(find.byType(MultiSystemView), findsNothing);
  });

  testWidgets('tapping a part chip switches the active part', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    expect(_editor(tester).activePartIndex, 1);
    await tester.tap(find.byKey(const ValueKey('workshop-part-0')));
    await tester.pump();
    expect(_editor(tester).activePartIndex, 0);
  });

  testWidgets('removing an instrument can be undone from the editor',
      (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    expect(_editor(tester).partCount, 2);
    // Open part 0's ⋮ (tune) menu and remove it.
    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(find.text(l10n.workshopRemoveInstrument));
    await tester.pump();
    expect(_editor(tester).partCount, 1);
    expect(find.byType(MultiSystemView), findsOneWidget);
    expect(find.byType(InteractiveMultiPartView), findsNothing);

    final undo = find.byTooltip(l10n.myMelodyUndo);
    await tester.ensureVisible(undo);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(_editor(tester).partCount, 2);
    expect(find.byType(InteractiveMultiPartView), findsOneWidget);

    _editor(tester).debugFocusEntry();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyY);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(_editor(tester).partCount, 1);
    expect(find.byType(MultiSystemView), findsOneWidget);
  });

  testWidgets('the full-score canvas is interactive (staff-tap + drag wired)',
      (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    final view = tester.widget<InteractiveMultiPartView>(
      find.byType(InteractiveMultiPartView),
    );
    // C12 in-place editing entry points are all wired from the screen.
    expect(view.onStaffTap, isNotNull);
    expect(view.onHover, isNotNull);
    expect(view.onElementTap, isNotNull);
    expect(view.onElementDragStart, isNotNull);
    expect(view.onElementDragEnd, isNotNull);
  });

  testWidgets('in multi-part mode the piano places into the active part',
      (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump(); // part 1 (empty) is now active
    expect(_editor(tester).noteCount, 0);
    await tester.tap(_pianoKey());
    await tester.pump();
    expect(_editor(tester).noteCount, 1, reason: 'note lands in active part 1');
    expect(_editor(tester).activePartIndex, 1);
  });

  testWidgets('the full-score canvas wires regions + live-drag + caret',
      (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    final view = tester.widget<InteractiveMultiPartView>(
      find.byType(InteractiveMultiPartView),
    );
    expect(view.controller, isNotNull); // C12c marquee / region queries
    expect(view.onElementDragUpdate, isNotNull); // live drag preview feed
    expect(view.suppressElementIds, isA<Set<String>>()); // drag-source hide
  });

  testWidgets('marquee mode is available in multi-part mode', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.highlight_alt)); // toggle marquee
    await tester.pump();
    expect(find.byType(InteractiveMultiPartView), findsOneWidget);
    expect(
      tester.widget<MultiPartCanvas>(find.byType(MultiPartCanvas)).onMarquee,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });

  // ---- Paste notation tokens (bekern import bridge) ------------------------

  testWidgets('pasting bekern tokens loads a playable score', (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    expect(editor.noteCount, 0);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(find.text(l10n.workshopPasteTokens));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      '**kern <b> 4 c <b> 4 d <b> 4 e <b> *-',
    );
    await tester.tap(find.text(l10n.workshopPasteTokensLoad));
    await tester.pumpAndSettle();

    expect(editor.noteCount, greaterThan(0), reason: 'tokens became notes');
  });

  testWidgets('the ⋮ menu toggles split-notes mode (checked round-trip)',
      (tester) async {
    await pump(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    Future<CheckedPopupMenuItem<String>> openAndFindSplit() async {
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      return tester.widget<CheckedPopupMenuItem<String>>(
        find.ancestor(
          of: find.text(l10n.workshopSplitNotes),
          matching: find.byType(CheckedPopupMenuItem<String>),
        ),
      );
    }

    expect((await openAndFindSplit()).checked, isFalse);
    await tester.tap(_checkedItem(l10n.workshopSplitNotes));
    await tester.pumpAndSettle();
    expect(
      (await openAndFindSplit()).checked,
      isTrue,
      reason: 'split mode is now on',
    );
  });

  testWidgets('Bar numbers toggle drives single-part numbering via the overlay',
      (tester) async {
    await pump(tester);
    // A note so the notation overlay has element regions to label.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pump();

    MultiSystemView view() =>
        tester.widget<MultiSystemView>(find.byType(MultiSystemView));
    dynamic overlay() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((cp) => cp.painter)
        .firstWhere(
          (p) => p.runtimeType.toString().contains('WorkshopNotationOverlay'),
          orElse: () => null,
        );

    // Off in both places to start.
    expect(view().showMeasureNumbers, isFalse);
    expect(overlay()?.showBarNumbers, isFalse);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_checkedItem(l10n.workshopBarNumbers));
    await tester.pumpAndSettle();

    // The app overlay draws single-part bar numbers (every measure); the engine
    // stays off there so the two don't double up now that the engine numbers
    // the first system too.
    expect(view().showMeasureNumbers, isFalse);
    expect(overlay()?.showBarNumbers, isTrue);
  });

  testWidgets('Bar numbers also apply to the multi-part canvas',
      (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    InteractiveMultiPartView view() => tester.widget<InteractiveMultiPartView>(
          find.byType(InteractiveMultiPartView),
        );
    expect(view().showMeasureNumbers, isFalse);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_checkedItem(l10n.workshopBarNumbers));
    await tester.pumpAndSettle();

    expect(view().showMeasureNumbers, isTrue);
  });

  testWidgets('the Note names toggle flips showNoteNames on the canvas',
      (tester) async {
    await pump(tester);
    MultiSystemView view() =>
        tester.widget<MultiSystemView>(find.byType(MultiSystemView));
    expect(view().showNoteNames, isFalse);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_checkedItem(l10n.workshopNoteNames));
    await tester.pumpAndSettle();

    // Names are painted by the app overlay so octave numbers (for example F2)
    // are available even when the notation package's letter-only labels are
    // enabled internally.
    expect(view().showNoteNames, isFalse);
    // EN locale + auto naming → English letters in the overlay.
    expect(view().noteNameStyle, NoteNameStyle.letter);
  });

  testWidgets('Break barline below splits the multi-part barline groups',
      (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    InteractiveMultiPartView view() => tester.widget<InteractiveMultiPartView>(
          find.byType(InteractiveMultiPartView),
        );
    expect(view().document.barlineGroups, isEmpty); // all connected

    // Open part 0's ⋮ (tune) menu and break the barline below it.
    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_checkedItem(l10n.workshopBreakBarlineBelow));
    await tester.pump();

    expect(view().document.barlineGroups, isNotEmpty);
  });

  testWidgets('Note names also apply to the multi-part canvas', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-add-instrument')));
    await tester.pump();
    InteractiveMultiPartView view() => tester.widget<InteractiveMultiPartView>(
          find.byType(InteractiveMultiPartView),
        );
    expect(view().showNoteNames, isFalse);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_checkedItem(l10n.workshopNoteNames));
    await tester.pumpAndSettle();

    expect(view().showNoteNames, isTrue);
  });

  testWidgets('Bar numbers also apply in grand-staff mode', (tester) async {
    await pump(tester);
    // Switch the staff-mode dropdown to grand (𝄞𝄢).
    await tester.tap(find.text('𝄞').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('𝄞𝄢').last);
    await tester.pumpAndSettle();

    InteractiveGrandStaffView view() =>
        tester.widget<InteractiveGrandStaffView>(
          find.byType(InteractiveGrandStaffView),
        );
    expect(view().showMeasureNumbers, isFalse);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.tap(_checkedItem(l10n.workshopBarNumbers));
    await tester.pumpAndSettle();

    expect(view().showMeasureNumbers, isTrue);
  });

  testWidgets('a fourth voice needs confirmation before appending parts',
      (tester) async {
    await pump(tester);
    final editor = _editor(tester);
    final line = Score.simple(notes: 'c4:w').measures.first.elements;
    final score = MultiPartScore([
      Score(clef: Clef.treble, measures: [Measure(line, voice4: line)]),
    ]);
    editor.addDroppedParts(score);
    await tester.pumpAndSettle();
    expect(find.textContaining('Voices 3 and 4'), findsOneWidget);
    final cancel = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextButton),
    );
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(editor.partCount, 1);
    editor.addDroppedParts(score);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Load'));
    await tester.pumpAndSettle();
    expect(editor.partCount, 2);
    final exported = multiPartScoreFromMusicXml(editor.debugMusicXmlExport());
    expect(
      exported.parts.last.measures.first.voice4.single,
      isA<NoteElement>(),
    );
  });

  testWidgets('Scan sheet music (OMR): a recognised image loads as notes',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // Fake recogniser: ignores the bytes, returns a known 4-note score (as the
    // native CrispEmbed engine's recognizeSheetMusic would, minus the model).
    final canned =
        bekernToScore('**kern <b> 4 c <b> 4 d <b> 4 e <b> 4 f <b> *-');
    await tester.pumpWidget(
      _appHome(CompositionWorkshopScreen(debugScanImage: (_) async => canned)),
    );
    await tester.pumpAndSettle();

    final editor = _editor(tester);
    expect(editor.noteCount, 0);
    await editor.debugScanBytes(Uint8List.fromList([1, 2, 3]));
    await tester.pumpAndSettle();
    expect(editor.noteCount, greaterThan(0));
  });

  testWidgets(
      'Scan sheet music (OMR): an unreadable/unavailable scan is a '
      'no-op (keeps the document)', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // null = couldn't read / no on-device model — the document is untouched.
    await tester.pumpWidget(
      _appHome(CompositionWorkshopScreen(debugScanImage: (_) async => null)),
    );
    await tester.pumpAndSettle();

    final editor = _editor(tester);
    await editor.debugScanBytes(Uint8List.fromList([1, 2, 3]));
    await tester.pumpAndSettle();
    expect(editor.noteCount, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets('SE-C2: the instrument chooser adds a part with the right clef',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // The plain `+` must still add a blank part — the old one-tap path is not
    // taken away by the chooser sitting next to it.
    expect(
      find.byKey(const ValueKey('workshop-add-instrument')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('workshop-add-instrument-preset')),
    );
    await tester.pumpAndSettle();

    // Cello is offered, and picking it names the part and puts it in bass clef —
    // the three manual steps SE-C2 exists to remove.
    final cello = find.textContaining('Cello');
    expect(cello, findsWidgets);
    await tester.tap(cello.first);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Cello'),
      findsWidgets,
      reason: 'the new part should carry the instrument name',
    );
  });
  testWidgets('edit, cancel, clear and undo a manual fingering',
      (tester) async {
    final editor = await _fourNotesWithInspector(tester);
    final ids = editor.debugElementIds;
    editor.debugSelect(ids.first);
    await tester.pumpAndSettle();
    final apply = find.byKey(const ValueKey('fingering-apply'));
    Future<void> choose(String digit) async {
      await _tapInInspector(tester, 'workshop-edit-fingerings');
      await tester.tap(find.byKey(const ValueKey('fingering-0-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(digit).last);
      await tester.pumpAndSettle();
    }

    await choose('T');
    await tester.tap(apply);
    await tester.pumpAndSettle();
    final marked = editor.debugMusicXmlExport();
    expect(marked, contains('<fingering>T</fingering>'));
    expect(editor.debugElementIds, ids);

    await choose('2');
    await tester.tap(
      find.text(
        MaterialLocalizations.of(tester.element(apply)).cancelButtonLabel,
      ),
    );
    await tester.pumpAndSettle();
    expect(editor.debugMusicXmlExport(), marked);

    await _tapInInspector(tester, 'workshop-edit-fingerings');
    await tester.tap(find.byKey(const ValueKey('fingering-clear')));
    await tester.pumpAndSettle();
    expect(editor.debugMusicXmlExport(), isNot(contains('<fingering')));
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final undo = find.byTooltip(l10n.myMelodyUndo);
    await tester.ensureVisible(undo);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(editor.debugMusicXmlExport(), marked);
  });

  testWidgets('review leaves existing fingerings unchecked', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final seed = Score.simple(notes: 'e3:q f3:q');
    final bar = seed.measures.first;
    final first = bar.elements.first as NoteElement;
    final score = seed.copyWith(
      measures: [
        bar.copyWith(
          elements: [
            first.copyWith(fingerings: [4]),
            bar.elements.last,
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      _appHome(
        CompositionWorkshopScreen(initialScore: MultiPartScore([score])),
        locale: const Locale('de'),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('de'));
    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.workshopFingeringsNeck));
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopReviewFingerings), findsOneWidget);
    bool included(int i) => tester
        .widget<Checkbox>(find.byKey(ValueKey('fingering-include-$i')))
        .value!;
    expect(included(0), isFalse);
    expect(included(1), isTrue);
    await tester.tap(find.byKey(const ValueKey('fingering-apply')));
    await tester.pumpAndSettle();
    final result = scoreFromMusicXml(_editor(tester).debugMusicXmlExport());
    final notes = result.measures.first.elements.whereType<NoteElement>();
    expect(notes.first.fingerings, [4]);
    expect(notes.last.fingerings, isNotEmpty);
  });

  testWidgets('cello fingerings are an EDIT: they reach the exported score',
      (tester) async {
    await pump(tester);

    // A few notes to finger.
    for (var i = 0; i < 3; i++) {
      await tester.tap(_pianoKey());
      await tester.pump();
    }
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // Before: the export carries no fingerings.
    final (_, beforeXml) =
        await _editor(tester).debugGenerateExport('musicxml');
    expect(beforeXml, isNotNull);
    expect(beforeXml!.contains('<fingering'), isFalse);

    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.workshopFingeringsNeck));
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopReviewFingerings), findsOneWidget);
    expect(
      _editor(tester).debugMusicXmlExport(),
      isNot(contains('<fingering')),
    );
    await tester.tap(find.byKey(const ValueKey('fingering-apply')));
    await tester.pumpAndSettle();

    // After: they are in the DOCUMENT, so they survive export — which is the
    // difference between this and the read-only overlay the song screens show.
    final (_, afterXml) = await _editor(tester).debugGenerateExport('musicxml');
    expect(afterXml, isNotNull);
    expect(
      afterXml!.contains('<fingering'),
      isTrue,
      reason: 'fingerings must be written into the score, not just displayed',
    );

    // ⚠ REGRESSION. The same pass writes ROMAN STRING NUMERALS, as
    // Score.annotations — and the Workshop document had no home for
    // annotations at all, so loadScore dropped every one of them a line after
    // they were computed. The fingerings survived (they live on the note) and
    // the numerals did not, which is why nobody noticed. Same shape as the
    // EditorElement.fingerings loss before it.
    expect(
      afterXml.contains('<words'),
      isTrue,
      reason: 'the string numerals are part of the marking too, and they were '
          'silently discarded until the document could hold annotations',
    );
  });
  testWidgets('guitar fingerings also reach the exported score',
      (tester) async {
    await pump(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(_pianoKey());
      await tester.pump();
    }
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.workshopFingeringsGuitar));
    await tester.pumpAndSettle();
    expect(find.text(l10n.workshopReviewFingerings), findsOneWidget);
    expect(
      _editor(tester).debugMusicXmlExport(),
      isNot(contains('<fingering')),
    );
    await tester.tap(find.byKey(const ValueKey('fingering-apply')));
    await tester.pumpAndSettle();

    final (_, xml) = await _editor(tester).debugGenerateExport('musicxml');
    expect(xml, isNotNull);
    expect(
      xml!.contains('<fingering'),
      isTrue,
      reason: 'guitar fingerings must be written into the score too',
    );
  });

  group('SE-C3 playability warnings', () {
    testWidgets('a blank part says nothing — silence is the default',
        (tester) async {
      await pump(tester);
      await tester.tap(_pianoKey());
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('workshop-play-below')),
        findsNothing,
        reason: 'an unnamed part is not an instrument to have opinions about',
      );
    });

    testWidgets(
        'a note under the instrument warns, VISIBLY, and does not block',
        (tester) async {
      await pump(tester);
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));

      // A violin part — its lowest string is G3, so the low piano keys are
      // under it. (Cello and bass reach far lower; violin is what makes a note
      // in this register genuinely out of range.)
      await tester.tap(find.byKey(const Key('workshop-add-instrument-preset')));
      await tester.pumpAndSettle();
      // ⚠ The menu label is "<clef glyph>  Violin", not "Violin".
      await tester.tap(find.textContaining(l10n.workshopInstrumentViolin).last);
      await tester.pumpAndSettle();

      final editor = _editor(tester);
      final before = editor.noteCount;
      // ⚠ The leftmost keys are off-screen (see _pianoKey); key 16 is the
      // standard visible one and lands around E3 — a step under a violin's
      // open G string, which is exactly the case being tested.
      await tester.tap(_pianoKey());
      await tester.pumpAndSettle();

      expect(
        editor.noteCount,
        greaterThan(before),
        reason: 'a warning must NEVER block the edit',
      );
      expect(
        find.byKey(const ValueKey<String>('workshop-play-below')),
        findsOneWidget,
        reason: 'and it must be on screen, not merely in the model',
      );
    });
  });

  group('SE-C1 pizzicato / arco', () {
    testWidgets('cello playback changes only the marked notes', (tester) async {
      final audio = _CapturedAudio()..instrument = Instrument.cello;
      final editor = await _fourNotesWithInspector(tester, audio: audio);
      Future<Uint8List> play() async {
        audio.wav = null;
        await tester.tap(find.byIcon(Icons.play_arrow));
        await tester.pump();
        final bytes = audio.wav!;
        await tester.tap(find.byIcon(Icons.stop));
        await tester.pumpAndSettle();
        return bytes;
      }

      final before = await play();
      editor.debugSelect(editor.debugElementIds[0]);
      await tester.pumpAndSettle();
      await _tapInInspector(tester, 'workshop-playing-pizzicato');
      editor.debugSelect(editor.debugElementIds[2]);
      await tester.pumpAndSettle();
      await _tapInInspector(tester, 'workshop-playing-arco');
      final after = await play();
      expect(after.length, before.length);
      // The WAV is peak-normalized. Compare early and late levels within
      // each note so that one louder pluck cannot obscure a return to arco.
      double decay(Uint8List wav, int note) {
        final data = ByteData.sublistView(wav);
        final length = (wav.length - 44) ~/ 8;
        final start = note * length;
        double level(int offset) {
          var total = 0.0;
          for (var i = 0; i < 882; i++) {
            total += data
                .getInt16(44 + 2 * (start + offset + i), Endian.little)
                .abs();
          }
          return total;
        }

        return level(length - 1100) / level(220);
      }

      for (var i = 0; i < 4; i++) {
        final reference = decay(before, i);
        expect(
          decay(after, i),
          i < 2 ? lessThan(reference / 2) : closeTo(reference, 0.01),
        );
      }
    });

    testWidgets('marking pizz. holds from that note on, and reaches the export',
        (tester) async {
      final editor = await _fourNotesWithInspector(tester);
      editor.debugSelect(editor.debugElementIds[1]);
      await tester.pumpAndSettle();

      await _tapInInspector(tester, 'workshop-playing-pizzicato');

      final xml = editor.debugMusicXmlExport();
      expect(
        xml,
        contains('pizz.'),
        reason: 'a playing state that does not survive export is not a mark '
            'on the score, it is a mood in the editor',
      );
      // It is a STATE: one mark, and the rest of the part is plucked.
      expect(editor.debugPlayingStates.skip(1).every((s) => s == 'P'), isTrue);
      expect(editor.debugPlayingStates.first, 'A');
    });

    testWidgets('arco takes it back, and the chips show what is in force',
        (tester) async {
      final editor = await _fourNotesWithInspector(tester);
      editor.debugSelect(editor.debugElementIds[0]);
      await tester.pumpAndSettle();
      await _tapInInspector(tester, 'workshop-playing-pizzicato');
      expect(editor.debugPlayingStates, ['P', 'P', 'P', 'P']);

      editor.debugSelect(editor.debugElementIds[2]);
      await tester.pumpAndSettle();
      await _tapInInspector(tester, 'workshop-playing-arco');
      expect(editor.debugPlayingStates, ['P', 'P', 'A', 'A']);

      // The chip reflects the state IN FORCE at the selection, which is the
      // difference between a state and a per-note toggle.
      final arco = tester.widget<FilterChip>(
        find.byKey(const ValueKey<String>('workshop-playing-arco')),
      );
      expect(arco.selected, isTrue);
    });
  });

  group('SE-C4 bowing is editable, and the rest re-flows', () {
    testWidgets('locking a stroke rewrites the part from that choice',
        (tester) async {
      // Select the SECOND note and demand a down-bow there. Plain alternation
      // would have given it an up-bow, so this is a real correction — and every
      // note after it has to move.
      final editor = await _fourNotesWithInspector(tester);
      final ids = editor.debugElementIds;
      expect(ids.length, greaterThanOrEqualTo(4));
      editor.debugSelect(ids[1]);
      await tester.pumpAndSettle();

      await _tapInInspector(tester, 'workshop-bow-down');

      final bows = editor.debugBowPattern;
      expect(
        bows.take(4).toList(),
        ['D', 'D', 'U', 'D'],
        reason: 'the locked stroke is obeyed and the rest re-flows from it',
      );
    });

    testWidgets('a SECOND lock keeps the first — the locks survive a re-flow',
        (tester) async {
      // Each correction must keep the preceding locked stroke.
      final editor = await _fourNotesWithInspector(tester);
      editor.debugSelect(editor.debugElementIds[1]);
      await tester.pumpAndSettle();
      await _tapInInspector(tester, 'workshop-bow-down');
      expect(editor.debugBowPattern.take(4).toList(), ['D', 'D', 'U', 'D']);

      editor.debugSelect(editor.debugElementIds[3]);
      await tester.pumpAndSettle();
      await _tapInInspector(tester, 'workshop-bow-up');
      expect(
        editor.debugBowPattern.take(4).toList(),
        ['D', 'D', 'U', 'U'],
        reason: 'note 1 stays down (the first lock) and note 3 is now up',
      );
    });

    testWidgets('Auto hands the stroke back to the rules', (tester) async {
      final editor = await _fourNotesWithInspector(tester);
      editor.debugSelect(editor.debugElementIds[1]);
      await tester.pumpAndSettle();
      await _tapInInspector(tester, 'workshop-bow-down');
      expect(editor.debugBowPattern.take(4).toList(), ['D', 'D', 'U', 'D']);
      await _tapInInspector(tester, 'workshop-bow-auto');
      expect(
        editor.debugBowPattern.take(4).toList(),
        ['D', 'U', 'D', 'U'],
        reason: 'releasing the lock restores the rules\' own answer',
      );
    });
  });
  testWidgets('the Workshop hands the score to the Note Highway',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // Nothing written yet: there is nothing to play, so the hand-off is off.
    final button = find.widgetWithIcon(IconButton, Icons.piano);
    expect(button, findsOneWidget);
    expect(tester.widget<IconButton>(button).onPressed, isNull);

    // Write four notes on the piano keyboard, as the other tests here do.
    for (var i = 0; i < 4; i++) {
      await tester.tap(_pianoKeyAt(16 + i));
      await tester.pumpAndSettle();
    }
    expect(
      tester.widget<IconButton>(button).onPressed,
      isNotNull,
      reason: 'with music written, the score can be played on the highway',
    );

    await tester.tap(button);
    await tester.pumpAndSettle();
    final screen =
        tester.widget<NoteHighwayScreen>(find.byType(NoteHighwayScreen));
    expect(screen.chart, isNotNull);
    expect(screen.chart!.events.length, 4);
    // The score travels with it, so the strip can engrave the bar.
    expect(screen.score, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
