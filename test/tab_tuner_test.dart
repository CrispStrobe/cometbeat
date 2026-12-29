import 'dart:async';
import 'dart:typed_data';

import 'package:comet_beat/core/audio/microphone_pitch_service.dart';
import 'package:comet_beat/core/audio/pitch_analysis.dart';
import 'package:comet_beat/core/services/audio_service.dart';
import 'package:comet_beat/features/games/cello/tuner_screen.dart';
import 'package:comet_beat/features/games/composition/tab_workshop_screen.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart' show Tuning;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

class _TabPlayer extends AudioService {
  int ticks = 0;
  final stopped = Completer<void>();

  @override
  Future<void> startPlayer(Uint8List wav) async => ticks++;

  @override
  Future<void> stop() async {
    await stopped.future;
    await super.stop();
  }
}

class _TabMic extends MicrophonePitchService {
  final frames = StreamController<PitchReading>(onCancel: () async {});
  bool running = false;
  final stopped = Completer<void>();

  @override
  Future<bool> hasPermission() async => true;

  @override
  Stream<PitchReading> get readings => frames.stream;

  @override
  Future<void> start() async => running = true;

  @override
  Future<void> stop() async {
    await stopped.future;
    running = false;
  }

  @override
  Future<void> dispose() async => frames.close();
}

TabWorkshopTester _tab(WidgetTester tester) =>
    tester.state<State<TabWorkshopScreen>>(find.byType(TabWorkshopScreen))
        as TabWorkshopTester;

Future<void> _menu(WidgetTester tester, String item) async {
  await tester.tap(find.byTooltip('Tab editor menu'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.ancestor(
      of: find.text(item),
      matching: find.byWidgetPredicate((w) => w is PopupMenuItem<String>),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the active track keeps physical order and offers capo pitches',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final tab = _tab(tester)
      ..addTrack()
      ..setTuning(Tuning.ukulele)
      ..debugSetCapo(2);
    await tester.pump();
    await _menu(tester, 'Tuner');
    expect(find.text('Track 2 · Ukulele'), findsOneWidget);
    expect(find.text('Open strings (remove capo)'), findsOneWidget);
    final labels = tester
        .widgetList<ChoiceChip>(find.byType(ChoiceChip))
        .map((chip) => (chip.label as Text).data);
    expect(labels.skip(2), ['G4', 'C4', 'E4', 'A4']);
    await tester.tap(find.text('C4'));
    await tester.pumpAndSettle();
    expect(find.text('Play tone · C4'), findsOneWidget);
    await tester.tap(find.text('Capo 2'));
    await tester.pumpAndSettle();
    expect(find.text('Play tone · A4'), findsOneWidget);
    await tester.tap(find.text('D4'));
    await tester.pumpAndSettle();
    expect(find.text('Play tone · D4'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tab.activeTrack, 1);
    expect(tab.tuning, Tuning.ukulele);
    expect(tab.capo, 2);
    expect(tab.isListening, isFalse);
  });

  testWidgets('settings accepts a custom bass and A4 changes playable targets',
      (tester) async {
    await pumpGame(tester, const TabWorkshopScreen());
    final bass = Tuning(
      [...Tuning.standardBass.strings, Tuning.standardBass.strings.last],
      name: 'Double E',
    );
    _tab(tester).setTuning(bass);
    await tester.pump();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tuner'));
    await tester.pumpAndSettle();
    ChoiceChip chip(String label) =>
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));
    final low = tester.widgetList<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'E1'),
    );
    expect(low, hasLength(2));
    expect(low.every((string) => string.onSelected == null), isTrue);
    expect(chip('A1').onSelected, isNotNull);
    expect(find.textContaining('detection range'), findsOneWidget);
    await tester.tap(find.text('A1'));
    await tester.pumpAndSettle();
    expect(find.text('Play tone · A1'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.text('415 Hz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(chip('A1').onSelected, isNull);
    expect(chip('A1').selected, isFalse);
    expect(chip('D2').onSelected, isNotNull);
    expect(find.text('Play tone · A4'), findsOneWidget);
  });

  testWidgets('opening the tuner cancels the count-in and pending playback',
      (tester) async {
    final player = _TabPlayer();
    await pumpGame(
      tester,
      const TabWorkshopScreen(),
      extraProviders: [Provider<AudioService>.value(value: player)],
    );
    final tab = _tab(tester)
      ..setCountIn(true)
      ..play();
    await tester.pump();
    expect(tab.isCountingIn, isTrue);
    await _menu(tester, 'Tuner');
    expect(tab.isCountingIn, isFalse);
    expect(find.byType(TunerScreen), findsNothing);
    final ticks = player.ticks;
    expect(ticks, greaterThan(0));
    player.stopped.complete();
    await tester.pumpAndSettle();
    expect(find.byType(TunerScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(player.ticks, ticks);
    expect(tab.isPlaying, isFalse);
    expect(tab.highlightedIds, isEmpty);
  });

  testWidgets('tuner waits for note entry to release the microphone',
      (tester) async {
    final mic = _TabMic();
    await pumpGame(tester, TabWorkshopScreen(createMicrophone: () => mic));
    final tab = _tab(tester);
    await _menu(tester, 'Play it in (microphone)');
    expect(mic.running, isTrue);
    expect(mic.frames.hasListener, isTrue);
    await _menu(tester, 'Tuner');
    expect(mic.frames.hasListener, isFalse);
    expect(find.byType(TunerScreen), findsNothing);
    mic.stopped.complete();
    await tester.pumpAndSettle();
    expect(find.byType(TunerScreen), findsOneWidget);
    expect(mic.running, isFalse);
    expect(tab.isListening, isFalse);
  });
}
