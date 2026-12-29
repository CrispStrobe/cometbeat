import 'package:comet_beat/core/audio/daw_sources.dart';
import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/synth.dart' show Drum;
import 'package:comet_beat/core/audio/tracker_engine.dart';
import 'package:comet_beat/core/audio/tracker_song.dart';
import 'package:comet_beat/core/interop/drag_payload.dart';
import 'package:comet_beat/core/interop/project_bridge.dart';
import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/tray/tray.dart';
import 'package:comet_beat/features/games/composition/advanced_tracker_screen.dart';
import 'package:comet_beat/features/games/composition/daw_screen.dart';
import 'package:comet_beat/features/games/composition/tab_document.dart';
import 'package:comet_beat/features/games/composition/tab_workshop_screen.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:crisp_notation/crisp_notation.dart'
    show MultiPartScore, Score, TimeSignature;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

AdvancedTrackerTester _tracker(WidgetTester t) =>
    t.state<State<AdvancedTrackerScreen>>(
      find.byType(AdvancedTrackerScreen),
    ) as AdvancedTrackerTester;

TabWorkshopTester _tab(WidgetTester t) => t.state<State<TabWorkshopScreen>>(
      find.byType(TabWorkshopScreen),
    ) as TabWorkshopTester;

Future<void> _pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _pump(tester);
}

Future<AppLocalizations> _open(
  WidgetTester tester,
  AppMode mode,
  TrayService tray,
  DawService daw,
) async {
  final screen = switch (mode) {
    AppMode.audio => const DawScreen(),
    AppMode.tracker => const AdvancedTrackerScreen(),
    AppMode.tab => const TabWorkshopScreen(),
    _ => throw ArgumentError.value(mode),
  };
  await pumpGame(
    tester,
    screen,
    extraProviders: [
      Provider<TrayService>.value(value: tray),
      ChangeNotifierProvider<DawService>.value(value: daw),
    ],
  );
  final context = tester.element(find.byWidget(screen));
  if (find.byType(BottomSheet).evaluate().isNotEmpty) {
    Navigator.pop(context);
    await _pump(tester);
  }
  return AppLocalizations.of(context)!;
}

const _credit = LicensedWork(title: 'Clipboard test', license: 'CC BY 4.0');

Future<void> _copy(WidgetTester t, AppMode from, TrayService tray) async {
  final daw = DawService();
  if (from == AppMode.audio) {
    daw.addClip(
      ScoreSource.single(
        Score.simple(timeSignature: TimeSignature.fourFour, notes: 'c4:q e4'),
      ),
      provenance: _credit,
    );
  }
  final l = await _open(t, from, tray, daw);
  if (from == AppMode.audio) {
    await _tap(t, find.byKey(const Key('daw-clip-0-0')));
    await _tap(t, find.byKey(const Key('daw-clip-music-to-tray')));
    expect(tray.items.single.document, isA<MultiPartScore>());
    expect(tray.items.single.payload!.credits.all.single.title, _credit.title);
  } else if (from == AppMode.tracker) {
    _tracker(t).setNote(0, 0, 60);
    await t.pump();
    await _tap(t, find.byKey(const ValueKey('tracker-tray-put')));
    _tracker(t).setNote(0, 0, 67);
    final copy = tray.items.single.document! as TrackerSong;
    expect(copy.engine.cellAt(0, 0).midi, 60);
  } else {
    _tab(t)
      ..selectCell(0, 0)
      ..enterFret(3);
    await t.pump();
    await _tap(t, find.byTooltip(l.tabMenu));
    await _tap(t, find.text(l.trayPutTab));
    _tab(t)
      ..selectCell(0, 0)
      ..enterFret(7);
    final copy = tray.items.single.document! as TabDocument;
    expect(copy.columns.first.frets[0], 3);
  }
  await _pump(t);
}

List<String> _warnings(WidgetTester t) {
  if (find.byType(AlertDialog).evaluate().isEmpty) return [];
  final dialog = t.widget<AlertDialog>(find.byType(AlertDialog));
  return (dialog.content! as Column)
      .children
      .cast<Text>()
      .map((w) => w.data!)
      .toList();
}

// Compare the actual placed music, including the selected lane and position.
Object _music(WidgetTester tester, AppMode to, DawService daw) {
  if (to == AppMode.audio) {
    return (daw.clipStartMs(0, 0), daw.clipSourceAt(0, 0).cacheKey);
  }
  if (to == AppMode.tab) {
    final tab = _tab(tester);
    return [
      for (var c = 0; c < tab.columnCount; c++)
        for (var s = 0; s < tab.tuning.stringCount; s++) tab.fretAt(c, s),
    ];
  }
  final game = _tracker(tester);
  return [
    for (var c = 0; c < game.channelCount; c++)
      for (var r = 0; r < game.rows; r++) game.noteAt(c, r),
  ];
}

Future<void> _drag(
  WidgetTester t,
  Finder chip,
  AppMode to, {
  String? preview,
}) async {
  final target = find.byType(DragTarget<MusicDragPayload>).first;
  final point = to == AppMode.audio
      ? t.getTopLeft(target) + const Offset(120, 25)
      : t.getCenter(target);
  final gesture = await t.startGesture(t.getCenter(chip));
  await gesture.moveBy(const Offset(0, 30));
  await t.pump();
  await gesture.moveTo(point);
  await t.pump();
  if (preview != null) expect(find.textContaining(preview), findsOneWidget);
  await gesture.up();
  await _pump(t);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  const modes = [AppMode.audio, AppMode.tracker, AppMode.tab];
  for (final from in modes) {
    for (final to in modes.where((mode) => mode != from)) {
      testWidgets('Clipboard $from to $to by tap and drag', (tester) async {
        final tray = TrayService();
        await _copy(tester, from, tray);
        final daw = DawService();
        final l = await _open(tester, to, tray, daw);
        if (to == AppMode.tab) {
          await _tap(tester, find.byTooltip(l.tabMenu));
          await _tap(tester, find.text(l.trayTitle));
        } else {
          await _tap(tester, find.byTooltip(l.trayTitle));
        }
        final chip = find.byKey(Key('tray-chip-${tray.items.single.id}'));
        int count() => switch (to) {
              AppMode.tracker => _tracker(tester).noteCount,
              AppMode.tab => _tab(tester).columnCount,
              _ => daw.clipCount,
            };
        if (to == AppMode.audio) {
          final editor = tester.state<State<DawScreen>>(find.byType(DawScreen))
              as DawTester;
          daw.snapMs = 250;
          editor.seekTo(710);
          await tester.pump();
        }
        final before = count();
        await _tap(tester, chip);
        final warnings = _warnings(tester);
        if (from == AppMode.audio) expect(warnings, isNotEmpty);
        if (warnings.isNotEmpty) {
          expect(count(), before);
          await _tap(
            tester,
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextButton),
            ),
          );
          expect(count(), before);
          await _tap(tester, chip);
          await _tap(tester, find.text(l.trackerDropAnyway));
        }
        final after = count();
        final music = _music(tester, to, daw);
        expect(after, isNot(before));
        if (to == AppMode.audio) {
          expect(daw.clipCount, 1);
          expect(daw.clipStartMs(0, 0), 750);
          final source = daw.clipSourceAt(0, 0);
          if (from == AppMode.tracker) {
            expect((source as TrackerSource).song.engine.cellAt(0, 0).midi, 60);
          } else {
            expect(source, isA<ScoreSource>());
          }
          daw.undo();
        } else if (to == AppMode.tracker) {
          _tracker(tester).undo();
        } else {
          _tab(tester).undo();
        }
        await _pump(tester);
        expect(count(), before);
        await _drag(
          tester,
          chip,
          to,
          preview: warnings.isEmpty ? null : l.trackerDropLossyTitle,
        );
        expect(_warnings(tester), warnings);
        if (warnings.isNotEmpty) {
          expect(count(), before);
          await _tap(tester, find.text(l.trackerDropAnyway));
        }
        expect(count(), after);
        expect(_music(tester, to, daw), music);
        if (from == AppMode.audio) {
          if (to == AppMode.tracker) {
            _tracker(tester).putOnTray();
          } else {
            _tab(tester).putOnTray();
          }
          expect(
            tray.items.first.payload!.credits.all.single.title,
            _credit.title,
          );
        }
      });
    }
  }

  testWidgets('copying a tracker clip detaches the live song', (tester) async {
    final tray = TrayService();
    final song = TrackerSong();
    song.engine.setCell(0, 0, const TrackerCell(midi: 62));
    final daw = DawService()..addClip(TrackerSource(song));
    await _open(tester, AppMode.audio, tray, daw);
    await _tap(tester, find.byKey(const Key('daw-clip-0-0')));
    await _tap(tester, find.byKey(const Key('daw-clip-music-to-tray')));
    song.engine.setCell(0, 0, TrackerCell.empty);
    final copy = tray.items.single.document! as TrackerSong;
    expect(copy.engine.cellAt(0, 0).midi, 62);
  });

  testWidgets('copying a groove keeps its native timing and layers',
      (tester) async {
    final tray = TrayService();
    const spec = GrooveSpec(enabled: {'bass', 'drums'}, tempoBpm: 117);
    final daw = DawService()..addClip(GrooveSource(spec));
    await _open(tester, AppMode.audio, tray, daw);
    await _tap(tester, find.byKey(const Key('daw-clip-0-0')));
    await _tap(tester, find.byKey(const Key('daw-clip-music-to-tray')));
    final item = tray.items.single;
    expect(item.kind, AppMode.loop);
    expect((item.document! as GrooveSpec).cacheKey, spec.cacheKey);
  });

  testWidgets('a drum clip keeps hits on percussion and reports collisions',
      (tester) async {
    final tray = TrayService();
    final daw = DawService()
      ..addClip(
        DrumSource(
          const DrumRowsPattern({
            Drum.kick: [true, false],
            Drum.hat: [true, true],
          }),
          const LoopTiming(tempoBpm: 120),
        ),
      );
    await _open(tester, AppMode.audio, tray, daw);
    await _tap(tester, find.byKey(const Key('daw-clip-0-0')));
    await _tap(tester, find.byKey(const Key('daw-clip-music-to-tray')));
    final payload = tray.items.single.payload!;
    expect(dropDecisionFor(payload, AppMode.tab).canDrop, isFalse);
    final l = await _open(tester, AppMode.tracker, tray, daw);
    await _tap(tester, find.byTooltip(l.trayTitle));
    final chip = find.byKey(Key('tray-chip-${tray.items.single.id}'));
    await _drag(
      tester,
      chip,
      AppMode.tracker,
      preview: l.trackerDropLossyTitle,
    );
    expect(_warnings(tester).join(' '), contains('1 note'));
    await _tap(tester, find.text(l.trackerDropAnyway));
    final game = _tracker(tester);
    final drums = defaultTrackerChannels().indexWhere(
      (c) => c.instrument is PercussionInstrument,
    );
    expect(game.noteAt(0, 0), isNull);
    expect(game.noteAt(drums, 0), Drum.kick.index);
    expect(game.noteAt(drums, 1), Drum.hat.index);
  });

  test('whole grooves can reach notation and the tracker with a loss report',
      () {
    const spec = GrooveSpec(
      enabled: {LoopEngine.userTrackId},
      userCells: [
        PatternCell(midis: [60], steps: 2),
      ],
    );
    for (final target in [AppMode.tracker, AppMode.tab, AppMode.score]) {
      final result = ProjectBridge.convert(
        from: AppMode.loop,
        to: target,
        document: spec,
      );
      expect(result.document, isNotNull, reason: result.unsupportedReason);
      expect(result.report.lossless, isFalse);
    }
  });

  test('snapshot retains the selected pattern, live cells and mute state', () {
    final song = TrackerSong(patternCount: 2)
      ..selectPattern(1)
      ..toggleMute(0);
    song.engine.setCell(0, 2, const TrackerCell(midi: 67));
    final copy = song.snapshot();
    song.engine.setCell(0, 2, TrackerCell.empty);
    song.toggleMute(0);
    expect(copy.currentIndex, 1);
    expect(copy.isMuted(0), isTrue);
    expect(copy.current.cells.first[2].midi, 67);
    expect(copy.engine.cellAt(0, 2).midi, 67);
  });
}
