// Loop Studio style gallery + whole-groove dice, through the real screen: a
// card switches the band to that generated style (and makes it audible), the
// 🎲 rolls a different style, and each is one undoable edit.

import 'dart:convert';

import 'package:comet_beat/core/audio/loop_engine.dart';
import 'package:comet_beat/core/audio/loop_style_recipes.dart';
import 'package:comet_beat/features/games/composition/loop_mixer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

LoopMixerTester _game(WidgetTester tester) =>
    tester.state<State<LoopMixerScreen>>(find.byType(LoopMixerScreen))
        as LoopMixerTester;

Future<void> _settle(WidgetTester tester) async {
  // The screen animates forever (playhead), so pumpAndSettle never settles.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('gallery lists every style grouped, a card picks it',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    expect(game.recipeId, isNull);

    await tester.tap(find.byKey(const Key('loop-style-gallery')));
    await _settle(tester);
    expect(find.text('Pop & Rock'), findsOneWidget);
    // The first cards are on screen; scroll to reach the rest.
    await tester.scrollUntilVisible(
      find.byKey(const Key('loop-style-card-kinderlied')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text("Children's song"), findsOneWidget);
    await tester.tap(find.byKey(const Key('loop-style-card-kinderlied')));
    await _settle(tester);

    expect(game.recipeId, 'kinderlied');
    expect(game.tempoBpm, 100);
    expect(game.enabledTracks, containsAll(['drums', 'bass', 'melody']));
  });

  testWidgets('the 🎲 rolls a different style and undo restores the last',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester);
    game.pickStyleRecipe('funk', seed: 3);
    await tester.pump();
    expect(game.recipeId, 'funk');

    await tester.tap(find.byKey(const Key('loop-style-dice')));
    await tester.pump();
    expect(game.recipeId, isNot('funk'));
    expect(kStyleRecipes.map((r) => r.id), contains(game.recipeId));
    expect(find.byType(SnackBar), findsOneWidget);

    game.undo();
    await tester.pump();
    expect(game.recipeId, 'funk');
  });

  testWidgets('a meter change starts fresh and undo restores the entire chain',
      (tester) async {
    await pumpGame(tester, const LoopMixerScreen());
    final game = _game(tester)
      ..debugFreezeSeams()
      ..pickStyleRecipe('funk', seed: 9)
      ..toggleTrackLock('bass')
      ..captureScene(0)
      ..toggleTrack('chords')
      ..captureScene(1)
      ..cycleSceneRepeats(1)
      ..reorderSong(1, 0)
      ..toggleChain();
    await _settle(tester);
    final original = game.grooveToken;
    expect(game.songOrder, [1, 0]);
    expect(game.sceneRepeats(1), 2);
    await tester.tap(find.byKey(const Key('loop-style-gallery')));
    await _settle(tester);
    final waltz = find.byKey(const Key('loop-style-card-waltz'));
    await tester.scrollUntilVisible(
      waltz,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(waltz);
    await _settle(tester);
    expect(find.text('Start a new groove in 3/4?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    expect(game.grooveToken, original);
    expect(game.songOrder, [1, 0]);
    await tester.tap(waltz);
    await _settle(tester);
    await tester.tap(find.byKey(const Key('loop-style-start')));
    await _settle(tester);
    expect(game.recipeId, 'waltz');
    expect(game.loopSteps, 24);
    expect(game.songOrder, isEmpty);
    expect(game.isChaining, isFalse);
    expect(game.isTrackLocked('bass'), isFalse);
    final waltzToken = game.grooveToken;
    expect(decodeGrooveToken(waltzToken)!.meter, LoopMeter.threeFour);
    game.captureScene(2);
    game.undo();
    await _settle(tester);
    expect(game.grooveToken, original);
    expect(game.songOrder, [1, 0]);
    expect(game.sceneRepeats(1), 2);
    expect(game.isChaining, isTrue);
    expect(game.isTrackLocked('bass'), isTrue);
    game.redo();
    await _settle(tester);
    expect(game.grooveToken, waltzToken);
    expect(game.songOrder, [2]);
    game.rollStyleGroove();
    await _settle(tester);
    expect(game.recipeId, 'waltz');
    expect(game.songOrder, [2]);
    game.pickStyleRecipe('jig', seed: 11);
    await _settle(tester);
    expect(decodeGrooveToken(game.grooveToken)!.meter, LoopMeter.sixEight);
    expect(game.songOrder, isEmpty);
    expect(game.swing, 0);
    game.undo();
    await _settle(tester);
    expect(game.recipeId, 'waltz');
    expect(game.songOrder, [2]);
  });

  group('my presets (the save-slot store)', () {
    testWidgets('a saved groove shows with its style and loads',
        (tester) async {
      final token = encodeGrooveToken(
        const GrooveSpec(
          enabled: {'drums', 'bass'},
          tempoBpm: 120,
          recipeId: 'bossa',
          recipeSeed: 9,
        ),
      );
      SharedPreferences.setMockInitialValues({
        'loop_mixer_slots': jsonEncode([
          {'n': 'Mine', 't': token},
        ]),
      });
      await pumpGame(tester, const LoopMixerScreen());
      final game = _game(tester);

      await tester.tap(find.byKey(const Key('loop-style-gallery')));
      await _settle(tester);
      expect(find.text('Mine · Bossa nova'), findsOneWidget);
      await tester.tap(find.byKey(const Key('loop-style-preset-Mine')));
      await _settle(tester);
      expect(game.recipeId, 'bossa');
      expect(game.enabledTracks, {'drums', 'bass'});
    });

    testWidgets('"Save as my preset" stores the groove incl. style + seed',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await pumpGame(tester, const LoopMixerScreen());
      final game = _game(tester);
      game.pickStyleRecipe('march', seed: 21);
      await tester.pump();

      await tester.tap(find.byKey(const Key('loop-style-gallery')));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('loop-style-save-preset')));
      await _settle(tester);
      await tester.enterText(find.byType(TextField).last, 'Parade');
      await tester.tap(find.text('Save').last);
      await _settle(tester);

      final prefs = await SharedPreferences.getInstance();
      final raw = jsonDecode(prefs.getString('loop_mixer_slots')!) as List;
      final slot = raw.single as Map;
      expect(slot['n'], 'Parade');
      final spec = decodeGrooveToken(slot['t'] as String)!;
      expect(spec.recipeId, 'march');
      expect(spec.recipeSeed, 21);
    });
  });
}
