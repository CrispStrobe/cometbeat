import 'package:comet_beat/core/audio/fx/fx_spec.dart';
import 'package:comet_beat/core/audio/tracker_engine.dart';
import 'package:comet_beat/core/audio/tracker_song.dart';
import 'package:comet_beat/core/services/fx_preset_store.dart';
import 'package:comet_beat/features/games/composition/advanced_tracker_screen.dart';
import 'package:comet_beat/features/sound_lab/my_instruments_sheet.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

// The playhead ticker runs while sheets are open.
Future<void> _pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump();
}

Future<AdvancedTrackerTester> _open(
  WidgetTester tester,
  TrackerSong song,
) async {
  await pumpGame(tester, AdvancedTrackerScreen(initialSong: song));
  final editor = find.byType(AdvancedTrackerScreen);
  if (find.byType(BottomSheet).evaluate().isNotEmpty) {
    Navigator.pop(tester.element(editor));
    await _pump(tester);
  }
  return tester.state<State<AdvancedTrackerScreen>>(editor)
      as AdvancedTrackerTester;
}

Future<void> _tap(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await _pump(tester);
}

Future<void> _drag(WidgetTester tester, String key, int channel) async {
  final source = find.byKey(Key(key));
  final target = find.byKey(Key('tracker-browser-channel-$channel'));
  await tester.ensureVisible(source);
  await tester.pump();
  final point = tester.getCenter(target);
  final gesture = await tester.startGesture(tester.getCenter(source));
  await gesture.moveBy(const Offset(30, 0));
  await tester.pump();
  await gesture.moveTo(point);
  await tester.pump();
  await gesture.up();
  await _pump(tester);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final store = FxPresetStore(await SharedPreferences.getInstance());
    await store.save('Warm', [
      const FxSpec(type: FxType.lowpass, params: {'freq': 400}),
    ]);
  });

  testWidgets(
      'docked voice and FX target individual channels and undo independently',
      (tester) async {
    final song = TrackerSong(patternCount: 2);
    song.engine.setCell(1, 0, const TrackerCell(midi: 61, instrument: 2));
    song.patterns[1].cells[1][2] = const TrackerCell(midi: 64, instrument: 3);
    song.engine.setChannelEffects(2, [TrackerChannelEffect.chorus]);
    final before = song.channels[1].instrument;
    final other = song.channels[2].instrument;
    final game = await _open(tester, song);

    await _tap(tester, 'tracker-browser-toggle');
    await _tap(tester, 'browser-tab-instruments');
    await _drag(tester, 'browser-voice-Piano', 1);
    expect(game.debugInstrumentId(1), 'piano');
    expect(song.channels[2].instrument, same(other));
    expect(game.instrumentAt(1, 0), 0);
    expect(song.patterns[1].cells[1][2].instrument, 0);

    await _tap(tester, 'browser-tab-presets');
    await _drag(tester, 'fx-preset-Warm', 2);
    expect(game.channelFxChain(2).single.type, FxType.lowpass);
    expect(game.channelFxChain(2).single.params['freq'], 400);
    expect(game.channelFxChain(1), isEmpty);
    expect(song.channels[2].effects, isEmpty);

    game.undo();
    await _pump(tester);
    expect(song.channels[2].effects, [TrackerChannelEffect.chorus]);
    expect(game.channelFxChain(2), isEmpty);
    expect(game.debugInstrumentId(1), 'piano');

    game.undo();
    await _pump(tester);
    expect(song.channels[1].instrument, same(before));
    expect(game.instrumentAt(1, 0), 2);
    expect(song.patterns[1].cells[1][2].instrument, 3);
    expect(song.patterns[1].cells[1][2].midi, 64);

    game.redo();
    game.redo();
    await _pump(tester);
    expect(game.debugInstrumentId(1), 'piano');
    expect(game.instrumentAt(1, 0), 0);
    expect(game.channelFxChain(2).single.type, FxType.lowpass);
  });

  testWidgets('phone keeps the channel voice and saved chain pickers',
      (tester) async {
    final game = await _open(tester, TrackerSong());
    await tester.binding.setSurfaceSize(const Size(375, 667));
    await _pump(tester);
    expect(find.byKey(const Key('tracker-browser-toggle')), findsNothing);
    final editor = tester.element(find.byType(AdvancedTrackerScreen));
    final l10n = AppLocalizations.of(editor)!;

    await _tap(tester, 'tracker-channel-voice-0');
    final library = find.widgetWithText(ActionChip, l10n.trackerSoundLibrary);
    await tester.ensureVisible(library);
    await tester.tap(library);
    await _pump(tester);
    expect(find.byType(MyInstrumentsSheet), findsOneWidget);
    Navigator.pop(editor);
    await _pump(tester);

    await tester.longPress(find.byKey(const Key('tracker-channel-voice-0')));
    await _pump(tester);
    await _tap(tester, 'tracker-channel-fx-presets');
    await _tap(tester, 'fx-preset-Warm');
    Navigator.pop(editor);
    await _pump(tester);
    expect(game.channelFxChain(0).single.type, FxType.lowpass);
    game.undo();
    await _pump(tester);
    expect(game.channelFxChain(0), isEmpty);
  });
}
