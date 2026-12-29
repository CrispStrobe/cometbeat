import 'package:comet_beat/core/audio/fx/fx_chain_codec.dart';
import 'package:comet_beat/core/audio/score_fx.dart';
import 'package:comet_beat/core/services/daw_service.dart';
import 'package:comet_beat/core/services/fx_preset_store.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:comet_beat/features/games/composition/loop_mixer_screen.dart';
import 'package:comet_beat/features/games/composition/tab_workshop_screen.dart';
import 'package:comet_beat/features/games/composition/tracker_screen.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:comet_beat/features/workshop/screens/composition_workshop_screen.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/widgets/fx_rack.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart'
    show scoreFromMusicXml;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_test_support.dart';

void main() {
  testWidgets(
      'a saved chain travels from Tracker through Loop and Tab to Score and back',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = FxPresetStore(await SharedPreferences.getInstance());
    final source = parseFxChain('gain gainDb=-3.5 | !reverb mix=20%');
    expect(source.ok, isTrue);
    final expected = formatFxChain(source.chain);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    // Tracker animates continuously. Allow both the menu and the sheet
    // transitions to finish without waiting for its ticker to stop.
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
    }

    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
      await settle();
    }

    Future<void> open(Widget screen) async {
      // Close all routes, preserving only the actual shared preset store.
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpGame(
        tester,
        screen,
        extraProviders: [
          ChangeNotifierProvider(create: (_) => ProjectService()),
          ChangeNotifierProvider(create: (_) => UserSongsService()),
          ChangeNotifierProvider(create: (_) => DawService()),
        ],
      );
      await settle();
    }

    Future<void> save(String host) async {
      await tap(find.byKey(Key('$host-fx-presets')));
      await tap(find.byKey(const Key('fx-preset-save')));
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        host,
      );
      await tap(find.widgetWithText(FilledButton, l10n.fxPresetSave));
      expect(store.find(host)?.chain, expected);
    }

    Future<void> load(String host, String from) async {
      await tap(find.byKey(Key('$host-fx-presets')));
      await tap(find.byKey(Key('fx-preset-$from')));
      final rack = tester.widget<FxRack>(find.byType(FxRack));
      expect(formatFxChain(rack.chain), expected, reason: host);
    }

    await open(const TrackerScreen());
    final tracker =
        tester.state<State<TrackerScreen>>(find.byType(TrackerScreen))
            as TrackerTester;
    tracker.setChannelFxChain(source.chain);
    await settle();
    await tap(find.byIcon(Icons.graphic_eq).first);
    await save('tracker');

    await open(const LoopMixerScreen());
    await tap(find.byIcon(Icons.more_vert).last);
    await tap(find.text(l10n.loopMixerMasterFx));
    await load('loop', 'tracker');
    await save('loop');

    await open(const TabWorkshopScreen());
    await tap(find.byIcon(Icons.more_vert));
    await tap(find.text(l10n.tabRig));
    await load('tab', 'loop');
    final tab = tester.state<State<TabWorkshopScreen>>(
      find.byType(TabWorkshopScreen),
    ) as TabWorkshopTester;
    final band = tab.debugWorkshopScore();
    expect(scoreFxChainString(band.parts.single.metadata), expected);
    await open(TabWorkshopScreen(initialParts: band));
    await tap(find.byIcon(Icons.more_vert));
    await tap(find.text(l10n.tabRig));
    await save('tab');

    await open(const CompositionWorkshopScreen());
    await tap(find.byIcon(Icons.tune).first);
    await tap(find.byKey(const Key('workshop-part-fx')));
    await load('workshop', 'tab');
    final score = tester.state<State<CompositionWorkshopScreen>>(
      find.byType(CompositionWorkshopScreen),
    ) as CompositionWorkshopTester;
    final (_, xml) = await score.debugGenerateExport('musicxml');
    expect(
      formatFxChain(scoreFxChain(scoreFromMusicXml(xml!).metadata)),
      expected,
    );
    await save('workshop');

    await open(const TrackerScreen());
    await tap(find.byIcon(Icons.graphic_eq).first);
    await tap(find.byKey(const Key('tracker-fx-advanced')));
    await load('tracker', 'workshop');
    final reopened =
        tester.state<State<TrackerScreen>>(find.byType(TrackerScreen))
            as TrackerTester;
    expect(formatFxChain(reopened.channelFxChain), expected);
  });
}
