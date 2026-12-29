import 'dart:math';
import 'dart:typed_data';

import 'package:comet_beat/features/games/composition/advanced_tracker_screen.dart';
import 'package:comet_beat/features/games/composition/tracker_screen.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

// The playhead keeps ticking even when the editor is idle.
Future<void> _animate(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump();
}

Future<AppLocalizations> _phone(
  WidgetTester tester,
  Widget screen,
  Size size,
) async {
  await pumpGame(tester, screen);
  final context = tester.element(find.byWidget(screen));
  if (find.byType(BottomSheet).evaluate().isNotEmpty) {
    // Close the first-run tutorial.
    Navigator.of(context).pop();
    await _animate(tester);
  }
  await tester.binding.setSurfaceSize(size);
  await _animate(tester);
  return AppLocalizations.of(context)!;
}

Finder _inSheet(String label) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(label),
    );

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await _animate(tester);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (language, size) in [
    ('en', const Size(320, 568)),
    ('de', const Size(320, 568)),
    ('de', const Size(568, 320)),
  ]) {
    testWidgets('Tracker actions are reachable on a phone ($language, $size)',
        (tester) async {
      tester.platformDispatcher.localesTestValue = [Locale(language)];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      final l = await _phone(tester, const AdvancedTrackerScreen(), size);
      expect(l.localeName, language);
      final game = tester.state<State<AdvancedTrackerScreen>>(
        find.byType(AdvancedTrackerScreen),
      ) as AdvancedTrackerTester;
      game.renamePattern(0, 'An unusually long pattern name on a phone');
      await tester.pump();
      final menu = find.byKey(const ValueKey('tracker-actions'));
      expect(menu.hitTestable(), findsOneWidget);
      for (final tooltip in [
        l.trackerPlay,
        l.trackerStop,
        l.trackerRecordLive,
        l.trackerPattern,
      ]) {
        expect(find.byTooltip(tooltip).hitTestable(), findsOneWidget);
      }
      await tester.tap(menu);
      await _animate(tester);

      for (final (heading, labels) in [
        (
          l.trackerMenuOpenLibrary,
          [l.trackerImportScore, l.trackerImportMod, l.trackerSoundLibrary]
        ),
        (l.trackerMenuPlayback, [l.trackerPlaySong, l.trackerMixer]),
        (
          l.trackerMenuView,
          [l.trackerPianoRoll, l.trackerFollow, l.trackerFlowTimeline]
        ),
        (l.trackerMenuShareSend, [l.trackerShareSong]),
      ]) {
        await _tap(tester, _inSheet(heading));
        for (final label in labels) {
          final item = _inSheet(label);
          await tester.ensureVisible(item);
          await tester.pump();
          expect(item.hitTestable(), findsOneWidget);
          final tile = find.ancestor(of: item, matching: find.byType(ListTile));
          expect(tester.widget<ListTile>(tile.first).enabled, isTrue);
        }
        await _tap(tester, _inSheet(heading));
      }
      expect(game.followPlay, isTrue);
      await _tap(tester, _inSheet(l.trackerMenuView));
      await _tap(tester, _inSheet(l.trackerFollow));
      expect(game.followPlay, isFalse);
      await _tap(tester, menu);
      final before = game.channelCount;
      await _tap(tester, _inSheet(l.trackerMenuEdit));
      await _tap(tester, _inSheet(l.trackerAddTrack));
      expect(game.channelCount, before + 1);
      await _tap(tester, menu);
      await _tap(tester, _inSheet(l.trackerMenuSaveExport));
      await _tap(tester, _inSheet(l.audioExportTitle));
      expect(_inSheet(l.exportSoundFile), findsOneWidget);
      expect(_inSheet(l.exportTrackerModule), findsOneWidget);
    });
  }

  testWidgets('Record a voice, arrange A B A and play on a narrow phone',
      (tester) async {
    final clip = Float64List.fromList(
      List.generate(4410, (i) => sin(2 * pi * 220 * i / 44100)),
    );
    final l = await _phone(
      tester,
      TrackerScreen(captureVoice: () async => clip),
      const Size(320, 568),
    );
    final game = tester.state<State<TrackerScreen>>(
      find.byType(TrackerScreen),
    ) as TrackerTester;
    Future<void> tap(String key) =>
        _tap(tester, find.byKey(ValueKey('tracker-$key')));
    await tap('record');
    expect(_inSheet(l.workshopPlaybackSpeed), findsOneWidget);
    expect(_inSheet(l.trackerChannelVoice), findsOneWidget);
    await _tap(tester, find.widgetWithText(ActionChip, l.trackerVoiceNormal));
    expect(game.hasVoiceRecording, isTrue);
    final voice = game.selectedChannel;
    expect(game.channelIds[voice], 'voice');
    await tap('cell-0-0');
    await tap('append-slot');
    await tap('slot-1');
    await tap('cell-1-2');
    await tap('append-slot');
    await tap('slot-0');
    await tap('append-slot');
    expect(game.songOrder, [0, 1, 0]);
    await tap('play-song');
    expect(game.isPlaying, isTrue);
    final song = game.debugPromoteToSong();
    expect(song.order, [0, 1, 0]);
    expect(song.patterns[0].cells[voice][0].midi, isNotNull);
    expect(song.patterns[1].cells[voice][2].midi, isNotNull);
  });
}
