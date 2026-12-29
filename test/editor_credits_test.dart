import 'dart:convert';

import 'package:comet_beat/core/audio/daw_sources.dart';
import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/synth.dart' show Instrument;
import 'package:comet_beat/core/audio/tracker_song_codec.dart';
import 'package:comet_beat/core/interop/app_mode.dart';
import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/core/project/project_link.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:comet_beat/core/services/tray_store.dart';
import 'package:comet_beat/core/tray/tray.dart';
import 'package:comet_beat/features/games/composition/advanced_tracker_screen.dart';
import 'package:comet_beat/features/games/composition/groove_to_tracker.dart';
import 'package:comet_beat/features/games/composition/loop_mixer_screen.dart';
import 'package:comet_beat/features/games/composition/tab_document.dart'
    show TabDocument;
import 'package:comet_beat/features/games/composition/tab_document_codec.dart';
import 'package:comet_beat/features/games/composition/tab_workshop_screen.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:comet_beat/features/sound_lab/my_instruments_sheet.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/music/score_router.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart'
    show MultiPartScore, Score, multiPartToMusicXml;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

const _low = LicensedWork(title: 'Low source', license: 'CC BY 4.0');
const _high = LicensedWork(title: 'High source', license: 'CC BY-SA 4.0');

ImportedSong _duet() => ImportedSong.fromWorkshop(
      id: 'duet',
      title: 'Saved duet',
      musicXml: multiPartToMusicXml(
        MultiPartScore([
          Score.simple(notes: 'c4:q'),
          Score.simple(notes: 'g4:q'),
        ]),
      ),
      credits: ScoreCredits.byPart(const [
        [_low],
        [_high],
      ]),
    );

ImportedSong _reload(ImportedSong song) => ImportedSong.fromJson(
      jsonDecode(jsonEncode(song.toJson())) as Map<String, dynamic>,
    );

// Loop Studio has a perpetual ticker.
Future<void> _advance(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await _advance(tester);
}

Future<void> _chooseDuet(WidgetTester tester) async {
  final title = find.text('Saved duet');
  await tester.scrollUntilVisible(
    title,
    300,
    scrollable: find
        .descendant(
          of: find.byType(ListView).last,
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await _tap(tester, title);
  await _advance(tester);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a score on the clipboard retains the credit of each part after restart',
      () async {
    final song = _duet();
    final tray = TrayService()
      ..add(
        kind: AppMode.score,
        label: song.title,
        document: song.multiPart,
        credits: song.scoreCredits,
      );
    final store = TrayStore(await SharedPreferences.getInstance());
    await store.save(tray);
    final restored = TrayService();
    expect(await store.load(restored), 0);
    final payload = restored.items.single.payload!;
    expect(payload.melodyCredits.all, [_low]);
    expect(payload.credits.forPart(1, 2), [_high]);
  });

  test('project links preserve per-part sources and replace them on write-back',
      () {
    final projects = ProjectService();
    final linker = ProjectLinker(projects);
    final song = _duet();
    final id = linker.add(
      kind: AppMode.score,
      document: song.multiPart,
      scoreCredits: song.scoreCredits,
    );
    expect(projects.loadJsonString(projects.toJsonString()), isTrue);
    final opened = linker.open(id, AppMode.score);
    expect(opened.scoreCredits.forPart(0, 2), [_low]);
    expect(opened.scoreCredits.forPart(1, 2), [_high]);
    final tab = linker.open(id, AppMode.tab).document! as TabDocument;
    expect(tab.credits.all, [_low]);
    final tabId = linker.add(kind: AppMode.tab, document: tab);
    expect(linker.open(tabId, AppMode.score).scoreCredits.all, [_low]);
    expect(linker.open(id, AppMode.tracker).scoreCredits.all, [_low, _high]);
    expect(
      linker.writeBack(
        opened,
        MultiPartScore([song.score]),
        scoreCredits: ScoreCredits.shared([_low]),
      ),
      isTrue,
    );
    expect(projects.loadJsonString(projects.toJsonString()), isTrue);
    expect(linker.open(id, AppMode.score).scoreCredits.all, [_low]);
  });

  testWidgets('Sound Library to Tab keeps part credits through save and export',
      (tester) async {
    final songs = UserSongsService()..addSong(_duet());
    registerTabProjectCodec();
    final projects = ProjectService();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await pumpGame(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showMyInstrumentsSheet(context),
            child: const Text('Open library'),
          ),
        ),
      ),
      extraProviders: [
        ChangeNotifierProvider<UserSongsService>.value(value: songs),
        ChangeNotifierProvider<ProjectService>.value(value: projects),
      ],
    );
    await _tap(tester, find.text('Open library'));
    await _tap(tester, find.byIcon(Icons.library_music));
    await _chooseDuet(tester);
    await _tap(tester, find.text(l10n.workshopModeTab));
    final tab =
        tester.state<State<TabWorkshopScreen>>(find.byType(TabWorkshopScreen))
            as TabWorkshopTester;
    expect(tab.trackCount, 2);
    tab.saveToSongBook('Edited duet');
    final saved = _reload(songs.songs.last);
    expect(saved.scoreCredits.forPart(0, 2), [_low]);
    expect(saved.scoreCredits.forPart(1, 2), [_high]);

    await _tap(tester, find.byTooltip(l10n.tabExport));
    await _tap(tester, find.text(l10n.tabExportMusicXml));
    expect(find.textContaining(_low.title), findsOneWidget);
    expect(find.textContaining(_high.title), findsOneWidget);
    await _tap(tester, find.text(l10n.dawCancel));

    tab.selectTrack(1);
    final id = tab.addToProject()!;
    expect(projects.loadJsonString(projects.toJsonString()), isTrue);
    expect(tab.openProjectTrack(id), isTrue);
    await tester.pump();
    await _tap(tester, find.byTooltip(l10n.tabExport));
    await _tap(tester, find.text(l10n.tabExportMidi));
    expect(find.textContaining(_high.title), findsOneWidget);
    expect(find.textContaining(_low.title), findsNothing);
    await _tap(tester, find.text(l10n.dawCancel));
    final tray = TrayService();
    final firstPart = tray.add(
      kind: AppMode.score,
      label: saved.title,
      document: saved.multiPart,
      credits: saved.scoreCredits,
    );
    expect(tab.debugDrop(firstPart.payload!), isTrue);
    tab.saveToSongBook('Dropped');
    expect(songs.songs.last.credits, [_low]);
    tab.undo();
    tab.saveToSongBook('Undo');
    expect(songs.songs.last.credits, [_low, _high]);
    tab.removeTrack();
    tab.openSongMusicXml(
      saved.title,
      saved.musicXml,
      credits: saved.scoreCredits,
    );
    tab.saveToSongBook('First part');
    expect(songs.songs.last.credits, [_low]);
    await tester.pump();
    await _tap(tester, find.byTooltip(l10n.tabExport));
    await _tap(tester, find.text(l10n.tabExportMidi));
    expect(find.textContaining(_low.title), findsOneWidget);
    expect(find.textContaining(_high.title), findsNothing);
    await _tap(tester, find.text(l10n.dawCancel));
  });

  testWidgets(
      'Loop Studio selects the high part and checks its credit after token reload',
      (tester) async {
    final songs = UserSongsService()..addSong(_duet());
    await pumpGame(
      tester,
      const LoopMixerScreen(),
      extraProviders: [
        ChangeNotifierProvider<UserSongsService>.value(value: songs),
      ],
    );
    final game =
        tester.state<State<LoopMixerScreen>>(find.byType(LoopMixerScreen))
            as LoopMixerTester;
    await _tap(tester, find.byIcon(Icons.more_vert));
    await _tap(tester, find.text('Add music'));
    await _advance(tester);
    await _chooseDuet(tester);
    expect(game.hasVoiceTrack, isTrue);
    final token = game.grooveToken;
    expect(game.loadGrooveToken(encodeGrooveToken(const GrooveSpec())), isTrue);
    expect(game.hasVoiceTrack, isFalse);
    expect(game.loadGrooveToken(token), isTrue);
    game.debugSaveToSongBook(songs);
    expect(_reload(songs.songs.last).credits, [_high]);
    await _advance(tester);
    await _tap(tester, find.byIcon(Icons.more_vert));
    await _tap(tester, find.text('Share & export…'));
    await _advance(tester);
    await _tap(tester, find.text('Export sheet music (MusicXML)'));
    await _advance(tester);
    expect(find.textContaining(_high.title), findsOneWidget);
    expect(find.textContaining(_low.title), findsNothing);
    await _tap(tester, find.text('Cancel'));
  });

  testWidgets(
      'Tracker keeps the sources of a converted score in its native token',
      (tester) async {
    final song = _duet();
    await pumpGame(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => openScoreInTracker(
              context,
              song.multiPart,
              credits: song.scoreCredits,
            ),
            child: const Text('Open tracker'),
          ),
        ),
      ),
    );
    await _tap(tester, find.text('Open tracker'));
    final tracker = tester
        .widget<AdvancedTrackerScreen>(find.byType(AdvancedTrackerScreen));
    final restored =
        trackerSongFromToken(trackerSongToToken(tracker.initialSong!));
    expect(restored.scoreCredits.all, [_low, _high]);
  });

  test(
      'duplicated tune survives clearing the original and reopening the groove',
      () {
    final engine = LoopEngine()
      ..setUserTrack(
        const [
          PatternCell(midis: [67], steps: kPatternSteps),
        ],
        instrument: Instrument.musicBox,
        credits: ScoreCredits.shared([_high]),
      );
    final copy = engine.duplicateTrack(LoopEngine.userTrackId)!;
    engine.clearUserTrack();
    final restored = LoopEngine()
      ..applySpec(decodeGrooveToken(encodeGrooveToken(engine.spec))!);
    expect(restored.enabled, contains(copy));
    expect(restored.cellsFor(copy)!.single.midis, [67]);
    expect(restored.instrumentFor(copy), Instrument.musicBox);
    expect(restored.creditsFor(copy).all, [_high]);
    final song = trackerSongFromGroove(restored)!;
    final reloaded = trackerSongFromToken(trackerSongToToken(song));
    expect(reloaded.scoreCredits.all, [_high]);
    restored.removeExtraTrack(copy);
    expect(restored.spec.credits.all, isEmpty);
  });

  test('a copied loop keeps credits until the last credited pattern goes away',
      () {
    final engine = LoopEngine()
      ..setUserTrack(
        const [
          PatternCell(midis: [67], steps: kPatternSteps),
        ],
        credits: ScoreCredits.shared([_high]),
      );
    expect(engine.copyPattern(LoopEngine.userTrackId, 'melody'), isTrue);
    engine.clearUserTrack();
    final restored = LoopEngine()
      ..applySpec(decodeGrooveToken(encodeGrooveToken(engine.spec))!);
    expect(restored.creditsFor('melody').all, [_high]);
    final source = GrooveSource(restored.spec);
    final daw = DawService();
    final index = daw.addArrangement([(source: source, durationMs: 2000.0)]);
    expect(daw.timeline.tracks[index].clips.single.credits, [_high]);
    restored.clearTrackCells('melody');
    expect(restored.spec.toJson(), isNot(contains('trackCredits')));
    daw.replaceGrooveClipSource(source, restored.spec);
    expect(daw.timeline.tracks[index].clips.single.credits, isEmpty);
  });
}
